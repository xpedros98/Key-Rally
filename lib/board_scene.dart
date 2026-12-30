import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'mini_icons.dart';
import 'minigames.dart' show label, starPath;
import 'party.dart';

/// The colours of the meadow.
class Meadow {
  static const light = Color(0xFF8FC25A);
  static const grass = Color(0xFF5E9E45);
  static const deep = Color(0xFF356B37);
  static const shade = Color(0xFF1F4A2C);
  static const stone = Color(0xFFE3DAC6);
  static const stoneDark = Color(0xFFA99C86);
  static const wood = Color(0xFFD9A35B);
  static const woodDark = Color(0xFF9A6430);
  static const ink = Color(0xFF3B2A20);
  static const water = Color(0xFF5DA9C4);
  static const gold = Color(0xFFF2C14B);
  static const cream = Color(0xFFFFF6E0);
}

double _hash(num n) {
  final x = math.sin(n * 113.3 + 7) * 43758.5;
  return x - x.floorToDouble();
}

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Rect _oval(Offset at, double w, double h) =>
    Rect.fromCenter(center: at, width: w, height: h);

/// Where everything goes on a board of a given size: the stones follow the
/// edge once around and then turn inside, below the wheels.
class BoardLayout {
  BoardLayout(this.size, [this.count = boardSquares]) {
    final w = size.width, h = size.height;
    // The path's length depends on the step and the step on the length: a
    // few rounds are enough for them to agree.
    step = math.min(w, h) / 8;
    late ui.PathMetric way;
    // On a low, wide screen (a laptop's) the squares stop growing before
    // the three rows of them touch: the path spreads them out instead, and
    // the middle keeps its room.
    final most = math.min(h / 6.2, w / 9);
    for (var i = 0; i < 12; i++) {
      way = _way(w, h, step).computeMetrics().first;
      step = math.min(most, (step + way.length / (count - 1)) / 2);
    }
    final gap = way.length / (count - 1);
    stones = [
      for (var i = 0; i < count; i++)
        way.getTangentForOffset(math.min(way.length, i * gap))!.position
    ];

    // The wheels fill what the path leaves free.
    final area = Rect.fromLTRB(step * 1.45, step * 1.45, w - step * 1.45,
        h - step * (_edge + _row + .75));
    wheel = math.max(0, math.min(area.height * .45, area.width / 6.1));
    final dx = wheel * 1.84, dy = area.height / 2 - wheel;
    // A little to the left, to leave the volcano at the end its room.
    final mid = area.center - Offset(step * 1.1, 0);
    wheels = [
      mid + Offset(-dx, dy * .8),
      mid + Offset(0, -dy * .8),
      mid + Offset(dx, dy * .8),
    ];
  }

  static const _edge = .78, _row = 1.42; // in steps

  static Path _way(double w, double h, double step) {
    final m = step * _edge, r = step * .95;
    final corner = Radius.circular(r);
    final inside = h - m - step * _row;
    final p = Path()
      ..moveTo(m, h - m)
      ..lineTo(w - m - r, h - m)
      ..arcToPoint(Offset(w - m, h - m - r), radius: corner, clockwise: false)
      ..lineTo(w - m, m + r)
      ..arcToPoint(Offset(w - m - r, m), radius: corner, clockwise: false)
      ..lineTo(m + r, m)
      ..arcToPoint(Offset(m, m + r), radius: corner, clockwise: false)
      ..lineTo(m, inside - r)
      ..arcToPoint(Offset(m + r, inside), radius: corner, clockwise: false);
    // A gentle wave to the last stone.
    final x0 = m + r, x1 = w - m - step * 1.55;
    for (var i = 1; i <= 40; i++) {
      final f = i / 40;
      p.lineTo(x0 + (x1 - x0) * f,
          inside - math.sin(f * math.pi * 4).abs() * step * .14);
    }
    return p;
  }

  final Size size;

  /// How many squares the path has.
  final int count;

  /// From one stone to the next.
  late double step;
  late final List<Offset> stones;
  late final List<Offset> wheels;
  late final double wheel; // their radius

  /// Whether whoever stands on stone [i] looks to the left.
  bool looksLeft(int i) {
    final j = math.min(count - 1, i + 1);
    final dx = stones[j].dx - stones[j - 1].dx;
    return dx.abs() < step * .3 ? stones[j].dx > size.width / 2 : dx < 0;
  }
}

/// What part of the board is in sight: how many times bigger than whole it
/// is, and where its top left corner falls on the screen.
class BoardCamera {
  static const most = 4.0;

  double zoom = 1;
  Offset shift = Offset.zero;

  /// Where the board was last painted, and the pawn that is walking.
  BoardLayout? layout;
  Offset? pawn;

  bool get whole => zoom < 1.01;

  /// From the screen to the board, and back.
  Offset toBoard(Offset p) => (p - shift) / zoom;
  Offset toScreen(Offset p) => p * zoom + shift;

  /// Nothing past the edges of the board is ever shown.
  void _hold(Size size) {
    zoom = zoom.clamp(1.0, most);
    shift = Offset(shift.dx.clamp(size.width * (1 - zoom), 0.0),
        shift.dy.clamp(size.height * (1 - zoom), 0.0));
  }

  void pan(Offset by, Size size) {
    shift += by;
    _hold(size);
  }

  /// Nearer or further, with what is under [focal] staying under it.
  void zoomTo(double next, Offset focal, Size size) {
    final at = toBoard(focal);
    zoom = next.clamp(1.0, most);
    shift = focal - at * zoom;
    _hold(size);
  }

  /// A step of [f] (0 to 1) of the way to having [at] in the middle, [to]
  /// times bigger. Whether it is there already.
  bool glide(Offset at, double to, double f, Size size) {
    final was = (zoom, shift);
    // The point in the middle moves in a straight line and the zoom goes
    // after it, so that nothing swings about.
    final mid = Offset.lerp(toBoard(size.center(Offset.zero)), at, f)!;
    zoom = zoom + (to - zoom) * f;
    shift = size.center(Offset.zero) - mid * zoom;
    _hold(size);
    final done =
        (zoom - was.$1).abs() < .002 && (shift - was.$2).distance < .2;
    return done;
  }
}

/// The whole meadow, with the icon of the minigame of each square, [games],
/// on its stone. What does not move is painted once and kept as an image;
/// only the wheels and the butterflies are drawn on every frame. Seen from
/// near, by [camera], a sharp image of the part in sight is made as soon as
/// it stays still. The canvas is already moved to where the camera looks.
BoardLayout paintMeadow(
    Canvas c, Size size, double clock, String start, String end,
    {int count = boardSquares,
    List<String> games = const [],
    BoardCamera? camera}) {
  final ratio =
      ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1.0;
  final key = (size, ratio, start, end, count, games.join(' '));
  if (_kept == null || _keptFor != key) {
    _kept?.dispose();
    _layout = BoardLayout(size, count);
    final rec = ui.PictureRecorder();
    final still = Canvas(rec)..scale(ratio);
    _paintStill(still, _layout!, start, end, games);
    final picture = rec.endRecording();
    _kept = picture.toImageSync(
        (size.width * ratio).ceil(), (size.height * ratio).ceil());
    _picture?.dispose();
    _picture = picture;
    _keptFor = key;
  }
  final l = _layout!;
  final all = Rect.fromLTWH(0, 0, size.width * ratio, size.height * ratio);
  final near = camera != null && !camera.whole;
  final view = near ? (key, camera.zoom, camera.shift) : null;
  if (near && _nearFor != view && _asked == view) {
    // The same view twice running: it has stopped.
    final rec = ui.PictureRecorder();
    Canvas(rec)
      ..translate(camera.shift.dx * ratio, camera.shift.dy * ratio)
      ..scale(camera.zoom)
      ..drawPicture(_picture!);
    final picture = rec.endRecording();
    _near?.dispose();
    _near = picture.toImageSync(all.width.ceil(), all.height.ceil());
    picture.dispose();
    _nearFor = view;
  }
  _asked = view;
  final smooth = Paint()..filterQuality = FilterQuality.medium;
  if (near && _nearFor == view) {
    c.drawImageRect(
        _near!,
        all,
        Rect.fromPoints(camera.toBoard(Offset.zero),
            camera.toBoard(size.bottomRight(Offset.zero))),
        smooth);
  } else {
    c.drawImageRect(_kept!, all, Offset.zero & size, smooth);
  }
  if (l.wheel > 24) _paintWheels(c, l, clock);
  _volcanoAlive(c, l, clock);
  for (var i = 0; i < 3; i++) {
    _butterfly(c, l, clock, i);
  }
  return l;
}

ui.Image? _kept, _near;
ui.Picture? _picture;
Object? _keptFor, _nearFor, _asked;
BoardLayout? _layout;

// ------------------------------------------------------------- what is still

/// The five lands the path crosses, each with its own ground: the green
/// coast, the desert, the land of blossom, the mountains and the volcano.
class _Land {
  const _Land(this.light, this.mid, this.deep, this.shade, this.blades,
      this.stone, this.tuftA, this.tuftB);
  final Color light, mid, deep, shade;
  final List<Color> blades;
  final Color stone; // what its squares are tinted with
  final Color tuftA, tuftB;
}

const _lands = [
  _Land(Meadow.light, Meadow.grass, Meadow.deep, Meadow.shade,
      [Color(0x66284F26), Color(0x7742803A), Color(0x88B9DD78)],
      Meadow.stone, Color(0xFFA9D069), Meadow.deep),
  _Land(Color(0xFFF3DC9C), Color(0xFFE2BE72), Color(0xFFC0934A),
      Color(0xFF8F6A34),
      [Color(0x55A87A36), Color(0x66C79A4E), Color(0x99FFF0C2)],
      Color(0xFFF0D9A0), Color(0xFFD9C27A), Color(0xFF9A8440)),
  _Land(Color(0xFFCFE6B0), Color(0xFF8FC29A), Color(0xFF4F8F78),
      Color(0xFF2F5F58),
      [Color(0x663A6F5A), Color(0x7758A07A), Color(0x99F7C6D6)],
      Color(0xFFF3DCDC), Color(0xFFBFE0A0), Color(0xFF3F7F66)),
  _Land(Color(0xFFE9EEF2), Color(0xFFAFBBC6), Color(0xFF75838F),
      Color(0xFF4A5560),
      [Color(0x665A6670), Color(0x778796A2), Color(0xCCFFFFFF)],
      Color(0xFFD5DEE6), Color(0xFFC9D6C0), Color(0xFF5F7468)),
  _Land(Color(0xFF6E5750), Color(0xFF4E3C38), Color(0xFF2E2422),
      Color(0xFF1A1312),
      [Color(0x66140E0C), Color(0x77705A52), Color(0xAAFF8A3A)],
      Color(0xFFB9A49A), Color(0xFF6E5A52), Color(0xFF241A18)),
];

/// Which land a spot belongs to: that of the square nearest to it.
int _landAt(BoardLayout l, Offset at) {
  var near = 0;
  var best = double.infinity;
  for (var i = 0; i < l.count; i++) {
    final d = (l.stones[i] - at).distanceSquared;
    if (d < best) {
      best = d;
      near = i;
    }
  }
  return sceneOf(near, l.count);
}

void _paintStill(
    Canvas c, BoardLayout l, String start, String end, List<String> games) {
  final size = l.size, step = l.step;
  final all = Offset.zero & size;
  final sheet = RRect.fromRectAndRadius(
      all.deflate(3), Radius.circular(step * .32));
  c.save();
  c.clipRRect(sheet);

  // Where each land lies, in small squares: whatever is nearest to its
  // stretch of the path. The edges are blurred when painted, so that one
  // ground runs into the next as it does out of doors.
  final cell = math.max(6.0, step / 5);
  final regions = [for (final _ in _lands) Path()];
  for (var y = 0.0; y < size.height; y += cell) {
    var from = 0.0, was = -1;
    for (var x = 0.0; x <= size.width + cell; x += cell) {
      final z = x > size.width
          ? -1
          : _landAt(l, Offset(x + cell / 2, y + cell / 2));
      if (z != was) {
        if (was >= 0) {
          regions[was].addRect(Rect.fromLTRB(from, y, x + .5, y + cell + .5));
        }
        from = x;
        was = z;
      }
    }
  }
  _ground(c, l, 0);
  for (var z = 1; z < _lands.length; z++) {
    if (regions[z].getBounds().isEmpty) continue;
    c.saveLayer(all, Paint());
    _ground(c, l, z);
    c.saveLayer(all, Paint()..blendMode = BlendMode.dstIn);
    c.drawPath(
        regions[z],
        Paint()
          ..color = Colors.white
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, step * .22));
    c.restore();
    c.restore();
  }
  _bushes(c, l);

  // The path: trodden earth under the stones.
  final trail = Path()..addPolygon(l.stones, false);
  c.drawPath(trail, _line(const Color(0x33201810), step * .8));
  c.drawPath(trail, _line(const Color(0x55C9A468), step * .56));

  _volcano(c, l);
  _scatter(c, l);
  for (var i = 0; i < l.count; i++) {
    _stone(c, l, i, start, end, i < games.length ? games[i] : '');
  }
  c.restore();
  // The board's edge: dark wood with a light thread.
  c.drawRRect(sheet, _line(const Color(0xFF6B4322), 6));
  c.drawRRect(sheet.deflate(4), _line(const Color(0x99F2D9A0), 1.4));
}

/// The ground of land [z] over the whole board: its light, its patches of
/// shade and whatever covers it, blade by blade.
void _ground(Canvas c, BoardLayout l, int z) {
  final w = l.size.width, h = l.size.height, step = l.step;
  final land = _lands[z];
  final all = Offset.zero & l.size;
  c.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
                radius: .8,
                colors: [land.light, land.mid, land.deep],
                stops: const [0, .55, 1])
            .createShader(all));
  // Soft patches of light and shade.
  for (var i = 0; i < 26; i++) {
    final at = Offset(_hash(i + z * 200) * w, _hash(i + 50 + z * 200) * h);
    final r = step * (1 + _hash(i + 90) * 1.8);
    final col = i.isEven ? land.light : land.deep;
    c.drawCircle(
        at,
        r,
        Paint()
          ..shader =
              RadialGradient(colors: [col.withAlpha(80), col.withAlpha(0)])
                  .createShader(Rect.fromCircle(center: at, radius: r)));
  }
  final n = (w * h / 520).clamp(200, 2600).round();
  for (var g = 0; g < land.blades.length; g++) {
    final p = Path();
    final dots = Path();
    for (var i = 0; i < n ~/ 3; i++) {
      final k = i * 3 + g + 1000 + z * 77;
      final x = _hash(k) * w, y = _hash(k + 5000) * h;
      final tall = step * (.09 + _hash(k + 9000) * .13);
      final lean = (_hash(k + 13000) - .5) * tall * 1.1;
      switch (z) {
        case 1: // the wind's ripples on the sand, and grains
          if (i % 3 == 0) {
            p
              ..moveTo(x - tall * 1.6, y)
              ..quadraticBezierTo(x, y - tall * .7, x + tall * 1.6, y);
          } else {
            dots.addOval(Rect.fromCircle(
                center: Offset(x, y), radius: step * .012));
          }
        case 2: // short grass, and petals fallen on it
          if (g == 2) {
            dots.addOval(Rect.fromCenter(
                center: Offset(x, y), width: tall * .5, height: tall * .32));
          } else {
            p
              ..moveTo(x, y)
              ..quadraticBezierTo(x, y - tall * .5, x + lean, y - tall * .8);
          }
        case 3: // thin grass among the rock, and snow lying in the hollows
          if (g == 2) {
            if (i % 4 == 0) {
              dots.addOval(Rect.fromCenter(
                  center: Offset(x, y), width: tall * 4.5, height: tall * 1.5));
            }
          } else if (i.isEven) {
            p
              ..moveTo(x, y)
              ..quadraticBezierTo(x, y - tall * .5, x + lean, y - tall * .8);
          } else {
            dots.addOval(Rect.fromCircle(
                center: Offset(x, y), radius: step * .014));
          }
        case 4: // ash, and cracks with fire under them
          if (g == 2) {
            if (i % 5 == 0) {
              p
                ..moveTo(x - tall * 1.4, y)
                ..lineTo(x - tall * .4, y - tall * .6)
                ..lineTo(x + tall * .3, y + tall * .2)
                ..lineTo(x + tall * 1.5, y - tall * .4);
            }
          } else {
            dots.addOval(Rect.fromCircle(
                center: Offset(x, y), radius: step * (.012 + g * .008)));
          }
        default: // blades of grass
          p
            ..moveTo(x, y)
            ..quadraticBezierTo(x, y - tall * .6, x + lean, y - tall);
      }
    }
    if (z == 4 && g == 2) {
      // The glow first, then the bright line in the crack.
      c.drawPath(
          p,
          _line(const Color(0x66FF5A1F), step * .09)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, step * .05));
    }
    c.drawPath(p, _line(land.blades[g], math.max(1, step * .022)));
    c.drawPath(dots, _fill(land.blades[g]));
  }
}

/// Leafy corners and edges.
void _bushes(Canvas c, BoardLayout l) {
  final w = l.size.width, h = l.size.height, s = l.step;
  final spots = [
    for (final corner in [
      Offset.zero,
      Offset(w, 0),
      Offset(0, h),
      Offset(w, h)
    ])
      for (var i = 0; i < 7; i++)
        corner +
            Offset((_hash(i + corner.dx) - .5) * s * 2.6,
                (_hash(i + 30 + corner.dy) - .5) * s * 2.2),
    for (var i = 0; i < 26; i++)
      Offset(_hash(i + 300) * w, i.isEven ? -s * .05 : h + s * .05),
  ];
  // Leaves on the coast, dunes' scrub in the desert, trees in blossom,
  // firs under snow and burnt rock: each edge in its land's colours.
  const tops = [
    Color(0xFF4E8C40),
    Color(0xFFB98F4A),
    Color(0xFFF2A9C0),
    Color(0xFFF4F8FA),
    Color(0xFF5A4640),
  ];
  final where = [
    for (final o in spots)
      _landAt(l, Offset(o.dx.clamp(0, w), o.dy.clamp(0, h)))
  ];
  for (var layer = 0; layer < 3; layer++) {
    for (var i = 0; i < spots.length; i++) {
      final land = _lands[where[i]];
      final col = [land.shade, land.deep, tops[where[i]]][layer];
      final at = spots[i] + Offset(-layer * s * .05, -layer * s * .07);
      _leafBall(c, at, s * (.44 - layer * .1), col, i);
    }
  }
}

void _leafBall(Canvas c, Offset at, double r, Color col, int seed) {
  final p = Path();
  for (var i = 0; i < 9; i++) {
    final a = i * math.pi * 2 / 9 + _hash(seed + i);
    p.addOval(Rect.fromCircle(
        center: at + Offset(math.cos(a), math.sin(a)) * r * .7,
        radius: r * .42));
  }
  p.addOval(Rect.fromCircle(center: at, radius: r * .8));
  c.drawPath(p, _fill(col));
}

/// Flowers, mushrooms, clover and rocks wherever there is room.
void _scatter(Canvas c, BoardLayout l) {
  final w = l.size.width, h = l.size.height, s = l.step;
  final taken = <Offset>[];
  for (var i = 0; i < 700 && taken.length < 64; i++) {
    final at = Offset(_hash(i + 2000) * w, _hash(i + 3000) * h);
    bool near(Offset o, double d) => (o - at).distance < d;
    if (l.stones.any((o) => near(o, s * .72)) ||
        near(l.stones.last, s * 1.1) ||
        (l.wheel > 24 && l.wheels.any((o) => near(o, l.wheel + s * .22))) ||
        taken.any((o) => near(o, s * .42))) {
      continue;
    }
    taken.add(at);
    final k = s * (.8 + _hash(i + 4000) * .4);
    final kind = taken.length % 8;
    switch (_landAt(l, at)) {
      case 1: // the desert
        switch (kind) {
          case 0 || 6:
            _rocks(c, at, k * .24, i,
                const Color(0xFFB98A52), const Color(0xFFE3BE84));
          case 1 || 3:
            _cactus(c, at, k * (kind == 1 ? .34 : .24), kind == 3);
          case 4:
            _palm(c, at, k * .42, i);
          default:
            _tuft(c, at, k * .24, i,
                const Color(0xFFD9C27A), const Color(0xFF9A8440));
        }
      case 2: // the land of blossom
        switch (kind) {
          case 0:
            _rocks(c, at, k * .24, i,
                const Color(0xFF7F9488), const Color(0xFFB7CDB4));
          case 1:
            _lantern(c, at, k * .3);
          case 3 || 6:
            _bamboo(c, at, k * .42, i);
          case 4:
            _clover(c, at, k * .1);
          case 2 || 5:
            _daisy(c, at, k * .11, const Color(0xFFF7A9C4));
            _daisy(c, at + Offset(k * .2, k * .1), k * .08, Meadow.cream);
          default:
            _tuft(c, at, k * .26, i,
                const Color(0xFFBFE0A0), const Color(0xFF3F7F66));
        }
      case 3: // the mountains
        switch (kind) {
          case 0 || 6:
            _rocks(c, at, k * .28, i,
                const Color(0xFF7C8791), const Color(0xFFF4F8FA));
          case 1 || 4:
            _pine(c, at, k * (kind == 1 ? .44 : .32));
          case 3:
            c.drawPath(_blob(at, k * .34, k * .16, i),
                _fill(const Color(0x55304050)));
            c.drawPath(_blob(at - Offset(0, k * .04), k * .32, k * .15, i),
                _fill(const Color(0xFFF7FAFC)));
          case 2 || 5:
            _daisy(c, at, k * .1, const Color(0xFF6F8FE0));
          default:
            _tuft(c, at, k * .24, i,
                const Color(0xFFC9D6C0), const Color(0xFF5F7468));
        }
      case 4: // the volcano
        switch (kind) {
          case 1 || 6:
            _lavaPool(c, at, k * (kind == 1 ? .3 : .2), i);
          case 3 || 7:
            _tuft(c, at, k * .26, i,
                const Color(0xFF3A2C28), const Color(0xFF1C1412));
          default:
            _rocks(c, at, k * .26, i,
                const Color(0xFF3A2E2C), const Color(0xFF6E5A54));
        }
      default: // the coast, a meadow
        switch (kind) {
          case 0:
            _rocks(c, at, k * .24, i);
          case 1:
            _mushroom(c, at, k * .2);
          case 2 || 5:
            _daisy(c, at, k * .11, Meadow.cream);
            _daisy(c, at + Offset(k * .2, k * .1), k * .08, Meadow.cream);
          case 3:
            _daisy(c, at, k * .11, const Color(0xFFE98BAA));
          case 4:
            _clover(c, at, k * .1);
          case 6:
            _daisy(c, at, k * .1, const Color(0xFF9C8AE0));
            _clover(c, at + Offset(-k * .2, k * .08), k * .07);
          default:
            _tuft(c, at, k * .26, i);
        }
    }
  }
}

/// A cactus with its arms, lit from the left; [flower] puts one on top.
void _cactus(Canvas c, Offset at, double r, bool flower) {
  c.drawOval(_oval(at + Offset(r * .2, r * 1.02), r * 1.6, r * .4),
      _fill(const Color(0x44402810)));
  void limb(Offset a, Offset b, double wide) {
    c.drawLine(a, b, _line(const Color(0xFF2F6B45), wide));
    c.drawLine(a + Offset(-wide * .18, 0), b + Offset(-wide * .18, 0),
        _line(const Color(0xFF5FA36A), wide * .45));
  }

  limb(at + Offset(-r * .55, -r * .1), at + Offset(-r * .55, -r * .6), r * .26);
  limb(at + Offset(-r * .55, -r * .1), at + Offset(0, r * .1), r * .26);
  limb(at + Offset(r * .5, r * .2), at + Offset(r * .5, -r * .3), r * .24);
  limb(at + Offset(r * .5, r * .2), at + Offset(0, r * .4), r * .24);
  limb(at + Offset(0, r), at + Offset(0, -r), r * .4);
  for (var i = 0; i < 5; i++) {
    c.drawCircle(at + Offset(r * .08, -r * .8 + i * r * .4), r * .03,
        _fill(const Color(0xCCFFF6D0)));
  }
  if (flower) _daisy(c, at + Offset(0, -r * 1.15), r * .22, const Color(0xFFF06A8A));
}

/// A palm leaning over its own shadow.
void _palm(Canvas c, Offset at, double r, int seed) {
  c.drawOval(_oval(at + Offset(r * .5, r), r * 1.8, r * .4),
      _fill(const Color(0x44402810)));
  final top = at + Offset(r * .3, -r);
  final trunk = Path()
    ..moveTo(at.dx, at.dy + r)
    ..quadraticBezierTo(at.dx - r * .1, at.dy, top.dx, top.dy);
  c.drawPath(trunk, _line(const Color(0xFF7A5230), r * .2));
  c.drawPath(trunk, _line(const Color(0x66C79A5E), r * .07));
  for (var i = 0; i < 7; i++) {
    final a = -math.pi * (.02 + i * .16) + _hash(seed + i) * .2;
    final tip = top + Offset(math.cos(a) * r, math.sin(a) * r * .6 + r * .34);
    final leaf = Path()
      ..moveTo(top.dx, top.dy)
      ..quadraticBezierTo(top.dx + math.cos(a) * r * .6,
          top.dy + math.sin(a) * r * .8, tip.dx, tip.dy);
    c.drawPath(
        leaf,
        _line(i.isEven ? const Color(0xFF3F8F4A) : const Color(0xFF2F6B3A),
            r * .16));
  }
  c.drawCircle(top + Offset(r * .06, r * .1), r * .1,
      _fill(const Color(0xFF6B4322)));
}

/// A few canes of bamboo with their leaves.
void _bamboo(Canvas c, Offset at, double r, int seed) {
  c.drawOval(_oval(at + Offset(r * .15, r), r * 1.3, r * .34),
      _fill(const Color(0x44142B14)));
  for (var i = 0; i < 3; i++) {
    final x = at.dx + (i - 1) * r * .3;
    final tall = r * (1.7 + _hash(seed + i) * .5);
    c.drawLine(Offset(x, at.dy + r), Offset(x, at.dy + r - tall),
        _line(const Color(0xFF4F8F4A), r * .14));
    c.drawLine(Offset(x - r * .03, at.dy + r), Offset(x - r * .03, at.dy + r - tall),
        _line(const Color(0xFF9CCB7A), r * .05));
    for (var y = r * .4; y < tall; y += r * .42) {
      c.drawLine(Offset(x - r * .08, at.dy + r - y),
          Offset(x + r * .08, at.dy + r - y), _line(const Color(0xFF2F5F34), r * .04));
    }
    final side = i.isEven ? 1.0 : -1.0;
    c.save();
    c.translate(x, at.dy + r - tall * .8);
    c.rotate(side * .5);
    c.drawOval(_oval(Offset(side * r * .3, 0), r * .56, r * .14),
        _fill(const Color(0xFF6FAE5A)));
    c.restore();
  }
}

/// A stone lantern with its light on.
void _lantern(Canvas c, Offset at, double r) {
  c.drawOval(_oval(at + Offset(r * .15, r), r * 1.6, r * .4),
      _fill(const Color(0x44142B14)));
  c.drawCircle(
      at,
      r * 1.3,
      Paint()
        ..shader = const RadialGradient(
                colors: [Color(0x88FFE08A), Color(0x00FFE08A)])
            .createShader(Rect.fromCircle(center: at, radius: r * 1.3)));
  const stone = Color(0xFF8E8A84), dark = Color(0xFF5E5A56);
  c.drawRect(_oval(at + Offset(0, r * .9), r * 1.1, r * .22), _fill(dark));
  c.drawRect(_oval(at + Offset(0, r * .55), r * .3, r * .6), _fill(stone));
  c.drawRect(_oval(at, r * .8, r * .6), _fill(dark));
  c.drawRect(_oval(at, r * .5, r * .36), _fill(const Color(0xFFFFE08A)));
  c.drawPath(
      Path()
        ..moveTo(at.dx - r * .75, at.dy - r * .28)
        ..quadraticBezierTo(at.dx, at.dy - r * 1.1, at.dx + r * .75, at.dy - r * .28)
        ..close(),
      _fill(stone));
  c.drawCircle(at + Offset(0, -r * .78), r * .1, _fill(dark));
}

/// A fir with snow on its branches.
void _pine(Canvas c, Offset at, double r) {
  c.drawOval(_oval(at + Offset(r * .2, r), r * 1.5, r * .36),
      _fill(const Color(0x44203040)));
  c.drawRect(Rect.fromLTWH(at.dx - r * .08, at.dy + r * .6, r * .16, r * .4),
      _fill(const Color(0xFF5B3A2A)));
  for (var f = 0; f < 3; f++) {
    final y = at.dy + r * .7 - f * r * .5, wd = r * (.7 - f * .16);
    final tier = Path()
      ..moveTo(at.dx - wd, y)
      ..lineTo(at.dx, y - r * .8)
      ..lineTo(at.dx + wd, y)
      ..close();
    c.drawPath(tier, _fill(const Color(0xFF2F5F48)));
    c.save();
    c.clipPath(tier);
    c.drawRect(Rect.fromLTWH(at.dx - wd, y - r * .8, wd, r * .8),
        _fill(const Color(0x333FA06A)));
    c.drawOval(_oval(Offset(at.dx, y - r * .7), wd * 1.1, r * .5),
        _fill(const Color(0xFFF7FAFC)));
    c.restore();
  }
}

/// Lava in a hollow of the rock, glowing.
void _lavaPool(Canvas c, Offset at, double r, int seed) {
  c.drawCircle(
      at,
      r * 1.9,
      Paint()
        ..shader = const RadialGradient(
                colors: [Color(0x77FF6A1F), Color(0x00FF6A1F)])
            .createShader(Rect.fromCircle(center: at, radius: r * 1.9)));
  c.drawPath(_blob(at, r * 1.2, r * .78, seed), _fill(const Color(0xFF1C1412)));
  c.drawPath(_blob(at, r, r * .62, seed), _fill(const Color(0xFFE5501C)));
  c.drawPath(_blob(at + Offset(-r * .1, -r * .04), r * .7, r * .4, seed + 3),
      _fill(const Color(0xFFFF9A2E)));
  c.drawPath(_blob(at + Offset(-r * .2, -r * .08), r * .34, r * .18, seed + 5),
      _fill(const Color(0xFFFFE08A)));
}

/// How big the volcano is, as a step of the path: smaller on a short
/// board, where the squares above it lie close.
double _cone(BoardLayout l) {
  var room = double.infinity;
  for (var i = 0; i < l.count - 4; i++) {
    final d = l.stones[i] - l.stones.last;
    if (d.dy < -l.step * .5 && d.dx.abs() < l.step * 1.6) {
      room = math.min(room, d.distance);
    }
  }
  return ((room - l.step * .35) / 1.7).clamp(l.step * .55, l.step);
}

Offset _crater(BoardLayout l) =>
    l.stones.last - Offset(0, _cone(l) * 1.7 * .95);

/// The volcano the journey ends on, behind the last square: rock lit
/// from one side, with lava coming down it.
void _volcano(Canvas c, BoardLayout l) {
  final k = _cone(l), at = l.stones.last, top = _crater(l);
  final w = k * 1.9, h = k * 1.7;
  final foot = at.dy + k * .55;
  final cone = Path()
    ..moveTo(at.dx - w, foot)
    ..quadraticBezierTo(at.dx - w * .42, at.dy - h * .25, top.dx - w * .2, top.dy)
    ..lineTo(top.dx + w * .2, top.dy)
    ..quadraticBezierTo(at.dx + w * .42, at.dy - h * .25, at.dx + w, foot)
    ..close();
  c.drawPath(
      cone.shift(Offset(k * .1, k * .08)),
      Paint()
        ..color = const Color(0x66100808)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, k * .12));
  final box = cone.getBounds();
  c.drawPath(
      cone,
      Paint()
        ..shader = const LinearGradient(colors: [
          Color(0xFF8A6A5C),
          Color(0xFF5A4038),
          Color(0xFF2A1C1A)
        ], stops: [
          0,
          .45,
          1
        ]).createShader(box));
  c.save();
  c.clipPath(cone);
  // Ridges running down the rock.
  for (var i = 0; i < 9; i++) {
    final f = (i + .5) / 9 - .5;
    c.drawPath(
        Path()
          ..moveTo(top.dx + f * w * .4, top.dy)
          ..quadraticBezierTo(top.dx + f * w * 1.3, top.dy + h * .6,
              top.dx + f * w * 2.1, foot),
        _line(i.isEven ? const Color(0x44100808) : const Color(0x33C9A090),
            k * .035));
  }
  // The lava: its glow, the stream, and the hot middle of it.
  for (final (dx, len) in const [(-.1, .95), (.04, 1.35), (.15, .75)]) {
    final stream = Path()
      ..moveTo(top.dx + w * dx, top.dy)
      ..quadraticBezierTo(top.dx + w * dx * 2.4, top.dy + h * len * .3,
          top.dx + w * dx * 3.3, top.dy + h * len * .58);
    c.drawPath(
        stream,
        _line(const Color(0x88FF5A1F), k * .26)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, k * .08));
    c.drawPath(stream, _line(const Color(0xFFE5501C), k * .12));
    c.drawPath(stream, _line(const Color(0xFFFFB03A), k * .06));
    c.drawPath(stream, _line(const Color(0xFFFFE9A0), k * .02));
  }
  c.restore();
  // The crater's rim, and the fire inside.
  c.drawOval(_oval(top, w * .46, k * .22), _fill(const Color(0xFF2A1C1A)));
  c.drawOval(_oval(top + Offset(0, k * .02), w * .36, k * .14),
      _fill(const Color(0xFFFF8A2E)));
  c.drawOval(_oval(top + Offset(0, k * .03), w * .22, k * .08),
      _fill(const Color(0xFFFFE08A)));
}

/// What moves on the volcano: the glow, the smoke and a spark now and
/// then.
void _volcanoAlive(Canvas c, BoardLayout l, double clock) {
  final k = _cone(l), top = _crater(l);
  final beat = .5 + .5 * math.sin(clock * 2.2);
  c.drawCircle(
      top,
      k * (.55 + beat * .12),
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFB02E).withAlpha((110 + 80 * beat).round()),
          const Color(0x00FF7A2F)
        ]).createShader(Rect.fromCircle(center: top, radius: k * .67)));
  for (var i = 0; i < 6; i++) {
    final f = (clock * .2 + i / 6) % 1.0;
    final at = top +
        Offset(math.sin(clock * .7 + i * 2.1) * k * .25 * f + k * .35 * f,
            -k * 1.6 * f);
    final r = k * (.16 + f * .34);
    c.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFF8A7E7A).withAlpha((170 * (1 - f)).round()),
            const Color(0x004A4240)
          ]).createShader(Rect.fromCircle(center: at, radius: r)));
  }
  final n = (clock / 2.6).floor();
  final t = clock / 2.6 - n;
  if (t < .5) {
    final u = t / .5;
    for (var i = 0; i < 3; i++) {
      final vx = (_hash(n * 3 + i) - .5) * k * 2.2, up = k * (2 + _hash(n + i));
      c.drawCircle(top + Offset(vx * u, -up * u + up * 1.2 * u * u), k * .06,
          _fill(const Color(0xFFFFD45A).withAlpha((255 * (1 - u)).round())));
    }
  }
}

void _daisy(Canvas c, Offset at, double r, Color petals) {
  c.drawOval(_oval(at + Offset(r * .2, r * .5), r * 2.2, r * 1.6),
      _fill(const Color(0x33142B14)));
  for (var i = 0; i < 7; i++) {
    final a = i * math.pi * 2 / 7;
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(a);
    c.drawOval(_oval(Offset(r * .72, 0), r * .95, r * .56), _fill(petals));
    c.restore();
  }
  c.drawCircle(at, r * .38, _fill(Meadow.gold));
  c.drawCircle(
      at + Offset(r * .08, r * .1), r * .22, _fill(const Color(0xFFD9932B)));
}

void _clover(Canvas c, Offset at, double r) {
  c.drawLine(at, at + Offset(r * .3, r * 1.9), _line(Meadow.deep, r * .28));
  for (var i = 0; i < 3; i++) {
    final a = -math.pi / 2 + i * math.pi * 2 / 3;
    final o = at + Offset(math.cos(a), math.sin(a)) * r * .75;
    c.drawCircle(o, r * .66, _fill(const Color(0xFF3F8A46)));
    c.drawCircle(o, r * .32, _fill(const Color(0xFF7DBB62)));
  }
}

void _mushroom(Canvas c, Offset at, double r) {
  c.drawOval(_oval(at + Offset(r * .15, r * .95), r * 2, r * .5),
      _fill(const Color(0x44142B14)));
  c.drawRRect(
      RRect.fromRectAndRadius(_oval(at + Offset(0, r * .45), r * .7, r * 1.1),
          Radius.circular(r * .3)),
      _fill(Meadow.cream));
  final cap = Path()
    ..moveTo(at.dx - r, at.dy + r * .15)
    ..quadraticBezierTo(at.dx - r * .8, at.dy - r, at.dx, at.dy - r)
    ..quadraticBezierTo(at.dx + r * .8, at.dy - r, at.dx + r, at.dy + r * .15)
    ..quadraticBezierTo(at.dx, at.dy + r * .45, at.dx - r, at.dy + r * .15)
    ..close();
  c.drawPath(cap, _fill(const Color(0xFFC9513F)));
  for (final (x, y, q) in const [
    (-.45, -.25, .17),
    (.1, -.6, .15),
    (.45, -.15, .19)
  ]) {
    c.drawCircle(at + Offset(x, y) * r, r * q, _fill(Meadow.cream));
  }
}

void _rocks(Canvas c, Offset at, double r, int seed,
    [Color base = const Color(0xFF8D949A),
    Color light = const Color(0xFFBCC3C6)]) {
  for (final (dx, dy, q) in const [
    (-.75, .1, .7),
    (.65, .2, .62),
    (0.0, -.1, 1.0)
  ]) {
    final o = at + Offset(dx, dy) * r;
    final p = _blob(o, r * q, r * q * .78, seed + (dx * 10).round());
    c.drawPath(p.shift(Offset(r * .1, r * .2)), _fill(const Color(0x55142B14)));
    c.drawPath(p, _fill(base));
    c.save();
    c.clipPath(p);
    c.drawOval(_oval(o + Offset(-r * .2, -r * q * .5), r * q * 1.5, r * q),
        _fill(light));
    c.restore();
  }
}

void _tuft(Canvas c, Offset at, double r, int seed,
    [Color a = const Color(0xFFA9D069), Color b = Meadow.deep]) {
  for (var i = 0; i < 6; i++) {
    final lean = (i - 2.5) * .3;
    c.drawPath(
        Path()
          ..moveTo(at.dx + i * r * .05, at.dy)
          ..quadraticBezierTo(
              at.dx + math.sin(lean) * r * .3,
              at.dy - r * .6,
              at.dx + math.sin(lean) * r,
              at.dy - r * (.7 + _hash(seed + i) * .3)),
        _line(i.isEven ? a : b, r * .1));
  }
}

/// A round shape that no compass made.
Path _blob(Offset at, double rx, double ry, int seed) {
  const n = 9;
  final pts = [
    for (var i = 0; i < n; i++)
      at +
          Offset(math.cos(i * 2 * math.pi / n) * rx,
                  math.sin(i * 2 * math.pi / n) * ry) *
              (.95 + _hash(seed * 17 + i) * .15)
  ];
  Offset mid(int i) => (pts[i % n] + pts[(i + 1) % n]) / 2;
  final p = Path()..moveTo(mid(0).dx, mid(0).dy);
  for (var i = 1; i <= n; i++) {
    final m = mid(i);
    p.quadraticBezierTo(pts[i % n].dx, pts[i % n].dy, m.dx, m.dy);
  }
  return p..close();
}

void _stone(
    Canvas c, BoardLayout l, int i, String start, String end, String game) {
  final last = i == l.count - 1, first = i == 0;
  final at = l.stones[i];
  final kind = squareKind(i);
  final land = _lands[sceneOf(i, l.count)];
  final r = l.step *
      (last
          ? .74
          : first
              ? .56
              // No two alike, but all with room for their icon.
              : .45 + _hash(i * 7 + 23) * .07);
  final p = _blob(at, r, r * .93, i + 1);
  final base = last
      ? Meadow.gold
      : kind == 1
          ? const Color(0xFFF0CF7A)
          : kind == 2
              ? const Color(0xFFB5D3D6)
              : Color.lerp(
                  land.stone,
                  Color.lerp(land.stone, const Color(0xFFA99C86), .4),
                  _hash(i + 70))!;

  c.drawPath(p.shift(Offset(r * .07, r * .17)), _fill(const Color(0x77142B14)));
  c.drawPath(
      p.shift(Offset(0, r * .08)), _fill(Color.lerp(base, Meadow.ink, .45)!));
  final box = Rect.fromCircle(center: at, radius: r * 1.1);
  c.drawPath(
      p,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          radius: .95,
          colors: [
            Color.lerp(base, Colors.white, .45)!,
            base,
            Color.lerp(base, Meadow.stoneDark, .55)!,
          ],
          stops: const [0, .55, 1],
        ).createShader(box));
  // Its grain and a fine crack.
  c.save();
  c.clipPath(p);
  for (var k = 0; k < 9; k++) {
    c.drawCircle(
        at + Offset(_hash(i * 31 + k) - .5, _hash(i * 37 + k) - .5) * (r * 1.9),
        r * (.02 + _hash(i + k) * .03),
        _fill(const Color(0x33503C28)));
  }
  final side = _hash(i + 11) > .5 ? 1.0 : -1.0;
  c.drawPath(
      Path()
        ..moveTo(at.dx + side * r, at.dy - r * .3)
        ..lineTo(at.dx + side * r * .78, at.dy - r * .36)
        ..lineTo(at.dx + side * r * .7, at.dy - r * .52),
      _line(const Color(0x55503C28), r * .03));
  c.restore();

  if (first || last) {
    if (last) {
      c.drawPath(_blob(at, r * .84, r * .78, i + 1),
          _line(const Color(0xAA9A6430), r * .04));
      for (final s in const [-1, 1]) {
        c.drawPath(starPath(at + Offset(s * r * .3, -r * .42), r * .13),
            _fill(Meadow.woodDark));
      }
      c.drawPath(
          starPath(at + Offset(0, -r * .5), r * .19), _fill(Meadow.woodDark));
    } else {
      // An arrow, the way to go.
      final y = at.dy + r * .38;
      c.drawPath(
          Path()
            ..moveTo(at.dx - r * .35, y)
            ..lineTo(at.dx + r * .35, y)
            ..moveTo(at.dx + r * .15, y - r * .17)
            ..lineTo(at.dx + r * .35, y)
            ..lineTo(at.dx + r * .15, y + r * .17),
          _line(Meadow.woodDark, r * .1));
    }
    label(c, last ? end : start, at + Offset(0, last ? r * .12 : -r * .1),
        r * (last ? .4 : .42), Meadow.ink,
        maxWidth: r * 1.9);
  } else if (kind == 1) {
    c.drawPath(starPath(at + Offset(0, -r * .06), r * .58),
        _fill(const Color(0xFFB9791F)));
    c.drawPath(starPath(at + Offset(0, -r * .1), r * .52), _fill(Meadow.cream));
    c.drawPath(starPath(at + Offset(0, -r * .1), r * .34), _fill(Meadow.gold));
  } else if (kind == 2) {
    final pool = _blob(at, r * .68, r * .5, i + 60);
    c.drawPath(pool.shift(Offset(0, -r * .05)), _fill(const Color(0xFF3B7C96)));
    c.drawPath(pool, _fill(Meadow.water));
    for (final q in const [.5, .26]) {
      c.drawOval(_oval(at + Offset(r * .06, r * .03), r * q * 1.7, r * q),
          _line(const Color(0x99E8FAFF), r * .035));
    }
    c.drawOval(_oval(at + Offset(-r * .3, -r * .16), r * .24, r * .1),
        _fill(const Color(0xCCFFFFFF)));
  } else {
    c.save();
    c.translate(at.dx, at.dy - r * .13);
    c.scale(r * (game.isEmpty ? .5 : .57));
    game.isEmpty ? _motif(c, i % 7) : drawMiniIcon(c, game);
    c.restore();
    label(c, '$i', at + Offset(0, r * .69), r * .32, const Color(0xCC4A3626));
  }

  // Grass that grows over its edge.
  for (var k = 0; k < 2; k++) {
    final a = .5 + k * 1.7 + _hash(i + k * 9) * .6;
    _tuft(c, at + Offset(math.cos(a) * r * .98, math.sin(a) * r * .98 + r * .1),
        r * .3, i + k, land.tuftA, land.tuftB);
  }
}

/// The small paintings on the stones, in a box from -1 to 1.
void _motif(Canvas c, int which) {
  const o = Offset.zero;
  switch (which) {
    case 0: // a leaf
      final leaf = Path()
        ..moveTo(-.85, .6)
        ..quadraticBezierTo(-.75, -.75, .85, -.75)
        ..quadraticBezierTo(.85, .7, -.85, .6)
        ..close();
      c.drawPath(leaf, _fill(const Color(0xFF6FA84B)));
      c.drawPath(
          Path()
            ..moveTo(-1, .8)
            ..quadraticBezierTo(-.1, .2, .6, -.5)
            ..moveTo(-.3, .28)
            ..lineTo(-.32, -.3)
            ..moveTo(.1, -.05)
            ..lineTo(.6, 0),
          _line(const Color(0xFF3D6B2E), .1));
    case 1: // a mushroom
      _mushroom(c, const Offset(0, -.05), .85);
    case 2: // a snail
      c.drawPath(
          Path()
            ..moveTo(-.95, .7)
            ..quadraticBezierTo(.5, .75, .72, .5)
            ..quadraticBezierTo(.8, .2, .82, -.2),
          _line(const Color(0xFFC79A6B), .3));
      c.drawLine(const Offset(.8, -.3), const Offset(.62, -.62),
          _line(const Color(0xFFC79A6B), .09));
      c.drawLine(const Offset(.86, -.3), const Offset(1.0, -.62),
          _line(const Color(0xFFC79A6B), .09));
      c.drawCircle(
          const Offset(-.15, .02), .62, _fill(const Color(0xFFB9643C)));
      final curl = Path();
      for (var k = 0; k <= 30; k++) {
        final a = k * .42, d = .5 * (1 - k / 32);
        final q =
            const Offset(-.15, .02) + Offset(math.cos(a), math.sin(a)) * d;
        k == 0 ? curl.moveTo(q.dx, q.dy) : curl.lineTo(q.dx, q.dy);
      }
      c.drawPath(curl, _line(const Color(0xFFF0C894), .1));
    case 3: // a ladybird
      c.drawCircle(const Offset(0, -.55), .34, _fill(Meadow.ink));
      c.drawOval(_oval(const Offset(0, .12), 1.45, 1.4),
          _fill(const Color(0xFFD14B3A)));
      c.drawLine(
          const Offset(0, -.56), const Offset(0, .8), _line(Meadow.ink, .09));
      for (final (x, y) in const [
        (-.38, -.12),
        (.38, -.12),
        (-.34, .4),
        (.34, .4)
      ]) {
        c.drawCircle(Offset(x, y), .14, _fill(Meadow.ink));
      }
    case 4: // a bird
      c.drawPath(
          Path()
            ..moveTo(-1.05, -.1)
            ..lineTo(-.4, .1)
            ..lineTo(-.95, .38)
            ..close(),
          _fill(const Color(0xFF2F6E93)));
      c.drawOval(_oval(const Offset(-.02, .15), 1.3, .95),
          _fill(const Color(0xFF4C93B8)));
      c.drawCircle(
          const Offset(.45, -.28), .38, _fill(const Color(0xFF4C93B8)));
      c.drawOval(
          _oval(const Offset(.2, .32), .8, .5), _fill(const Color(0xFFF1C9A0)));
      c.drawOval(_oval(const Offset(-.2, .05), .72, .42),
          _fill(const Color(0xFF2F6E93)));
      c.drawPath(
          Path()
            ..moveTo(.78, -.4)
            ..lineTo(1.1, -.24)
            ..lineTo(.78, -.14)
            ..close(),
          _fill(const Color(0xFFE59A2F)));
      c.drawCircle(const Offset(.54, -.34), .08, _fill(Meadow.ink));
      c.drawPath(
          Path()
            ..moveTo(-.05, .6)
            ..lineTo(-.05, .88)
            ..moveTo(.2, .6)
            ..lineTo(.2, .88),
          _line(const Color(0xFFB9791F), .08));
    case 5: // an acorn
      c.drawPath(
          Path()
            ..moveTo(-.55, -.1)
            ..quadraticBezierTo(-.5, .7, 0, .95)
            ..quadraticBezierTo(.5, .7, .55, -.1)
            ..close(),
          _fill(const Color(0xFFC98A45)));
      c.drawOval(_oval(const Offset(-.2, .22), .16, .5),
          _fill(const Color(0x99FFE2B0)));
      c.drawLine(const Offset(0, -.5), const Offset(.15, -.95),
          _line(const Color(0xFF7A4B25), .14));
      c.drawOval(_oval(const Offset(0, -.28), 1.4, .68),
          _fill(const Color(0xFF7A4B25)));
      for (var k = -2; k <= 2; k++) {
        c.drawCircle(Offset(k * .24, -.26 + k.abs() * .03), .06,
            _fill(const Color(0xFFB07A45)));
      }
    default: // a flower
      _daisy(c, o, .72, const Color(0xFFE07A9B));
  }
}

// -------------------------------------------------------------- what moves

const _teeth = 14;

/// A cogwheel of radius 1.
final Path _cog = () {
  final p = Path();
  const pitch = 2 * math.pi / _teeth;
  for (var i = 0; i < _teeth; i++) {
    for (final (k, d) in const [
      (-.36, .84),
      (-.2, 1.0),
      (.2, 1.0),
      (.36, .84)
    ]) {
      final a = (i + k) * pitch;
      final x = math.cos(a) * d, y = math.sin(a) * d;
      i == 0 && k == -.36 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
  }
  return p..close();
}();

/// Three wooden wheels that turn one another, very slowly.
void _paintWheels(Canvas c, BoardLayout l, double clock) {
  var turn = clock * .07;
  for (var i = 0; i < 3; i++) {
    if (i > 0) {
      // A tooth of one always meets a gap of the other.
      final d = l.wheels[i] - l.wheels[i - 1];
      turn = -turn + 2 * math.atan2(d.dy, d.dx) + math.pi / _teeth;
    }
    _wheel(c, l.wheels[i], l.wheel, turn, i);
  }
}

void _wheel(Canvas c, Offset at, double r, double turn, int which) {
  void cog(Offset o, Paint p) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(turn);
    c.scale(r);
    c.drawPath(_cog, p);
    c.restore();
  }

  cog(at + Offset(r * .03, r * .09), _fill(const Color(0x66142B14)));
  cog(at + Offset(0, r * .045), _fill(const Color(0xFF7A4B25)));
  cog(at, _fill(Meadow.wood));

  c.save();
  c.translate(at.dx, at.dy);
  c.scale(r);
  c.rotate(turn);
  // The grain, a carved ring and the plate in the middle.
  for (final d in const [.79, .75]) {
    c.drawCircle(Offset.zero, d, _line(const Color(0x669A6430), .012));
  }
  c.drawCircle(Offset.zero, .7, _fill(Meadow.woodDark));
  c.drawCircle(const Offset(0, 0), .67, _fill(const Color(0xFFE9C083)));
  for (var i = 0; i < 6; i++) {
    c.drawArc(Rect.fromCircle(center: Offset.zero, radius: .2 + i * .08),
        i * 1.3, 1.6, false, _line(const Color(0x449A6430), .014));
  }
  for (var i = 0; i < _teeth; i++) {
    final a = (i + .5) * 2 * math.pi / _teeth;
    c.drawCircle(
        Offset(math.cos(a), math.sin(a)) * .77, .018, _fill(Meadow.woodDark));
  }
  switch (which) {
    case 0: // the sun
      for (var i = 0; i < 12; i++) {
        c.save();
        c.rotate(i * math.pi / 6);
        c.drawPath(
            Path()
              ..moveTo(.3, -.07)
              ..lineTo(i.isEven ? .56 : .46, 0)
              ..lineTo(.3, .07)
              ..close(),
            _fill(i.isEven ? const Color(0xFFD98A2B) : Meadow.gold));
        c.restore();
      }
      c.drawCircle(Offset.zero, .29, _fill(const Color(0xFFD98A2B)));
      c.drawCircle(Offset.zero, .25, _fill(Meadow.gold));
    case 1: // a wreath of leaves around a flower
      for (var i = 0; i < 12; i++) {
        c.save();
        c.rotate(i * math.pi / 6);
        c.translate(.48, 0);
        c.rotate(i.isEven ? 1.1 : 1.9);
        c.drawOval(
            _oval(Offset.zero, .24, .11),
            _fill(
                i.isEven ? const Color(0xFF5E9E45) : const Color(0xFF3F7D45)));
        c.restore();
      }
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2 + .26;
        c.drawCircle(Offset(math.cos(a), math.sin(a)) * .48, .045,
            _fill(const Color(0xFFC9513F)));
      }
      _daisy(c, Offset.zero, .24, Meadow.cream);
    default: // the moon and its stars
      c.drawCircle(Offset.zero, .56, _fill(const Color(0xFF3E6E8E)));
      for (var i = 0; i < 9; i++) {
        final a = i * .7;
        c.drawPath(
            starPath(
                Offset(math.cos(a), math.sin(a)) * .44, i.isEven ? .07 : .045),
            _fill(Meadow.cream));
      }
      c.drawPath(
          Path.combine(
              PathOperation.difference,
              Path()
                ..addOval(Rect.fromCircle(center: Offset.zero, radius: .26)),
              Path()
                ..addOval(Rect.fromCircle(
                    center: const Offset(.12, -.05), radius: .21))),
          _fill(Meadow.gold));
  }
  c.restore();
}

void _butterfly(Canvas c, BoardLayout l, double clock, int i) {
  final w = l.size.width, h = l.size.height, t = clock * .11 + i * 2.1;
  final at = Offset(w * (.5 + .4 * math.sin(t * (1 + i * .17))),
      h * (.45 + .32 * math.sin(t * 1.7 + i)));
  final r = l.step * .17;
  final open = .35 + .65 * math.sin(clock * 5 + i * 2).abs();
  final col =
      const [Color(0xFFF2A33C), Color(0xFFF4F0FF), Color(0xFF8FB8F0)][i];
  c.drawOval(_oval(at + Offset(r * .4, r * 2.2), r * 1.6 * open, r * .5),
      _fill(const Color(0x33142B14)));
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(math.sin(t * 3) * .4);
  for (final s in const [-1.0, 1.0]) {
    c.save();
    c.scale(s * open, 1);
    c.drawOval(_oval(Offset(r * .7, -r * .35), r * 1.3, r * 1.1), _fill(col));
    c.drawOval(_oval(Offset(r * .55, r * .45), r * .9, r * .8),
        _fill(Color.lerp(col, Meadow.ink, .18)!));
    c.drawCircle(Offset(r * .85, -r * .4), r * .2, _fill(Meadow.cream));
    c.restore();
  }
  c.drawLine(Offset(0, -r * .6), Offset(0, r * .7), _line(Meadow.ink, r * .13));
  c.restore();
}
