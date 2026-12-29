import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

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
    for (var i = 0; i < 12; i++) {
      way = _way(w, h, step).computeMetrics().first;
      step = (step + way.length / (count - 1)) / 2;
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
    wheels = [
      area.center + Offset(-dx, dy * .8),
      area.center + Offset(0, -dy * .8),
      area.center + Offset(dx, dy * .8),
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

/// The whole meadow. What does not move is painted once and kept as an
/// image; only the wheels and the butterflies are drawn on every frame.
BoardLayout paintMeadow(
    Canvas c, Size size, double clock, String start, String end) {
  final ratio =
      ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1.0;
  final key = (size, ratio, start, end);
  if (_kept == null || _keptFor != key) {
    _kept?.dispose();
    _layout = BoardLayout(size);
    final rec = ui.PictureRecorder();
    final still = Canvas(rec)..scale(ratio);
    _paintStill(still, _layout!, start, end);
    final picture = rec.endRecording();
    _kept = picture.toImageSync(
        (size.width * ratio).ceil(), (size.height * ratio).ceil());
    picture.dispose();
    _keptFor = key;
  }
  final l = _layout!;
  c.drawImageRect(
      _kept!,
      Rect.fromLTWH(0, 0, size.width * ratio, size.height * ratio),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium);
  if (l.wheel > 24) _paintWheels(c, l, clock);
  for (var i = 0; i < 3; i++) {
    _butterfly(c, l, clock, i);
  }
  return l;
}

ui.Image? _kept;
Object? _keptFor;
BoardLayout? _layout;

// ------------------------------------------------------------- what is still

void _paintStill(Canvas c, BoardLayout l, String start, String end) {
  final size = l.size, step = l.step;
  final sheet = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(3), Radius.circular(step * .32));
  c.save();
  c.clipRRect(sheet);
  _grass(c, l);
  _bushes(c, l);

  // The path: trodden earth under the stones.
  final trail = Path()..addPolygon(l.stones, false);
  c.drawPath(trail, _line(const Color(0x33203A1C), step * .8));
  c.drawPath(trail, _line(const Color(0x55C9A468), step * .56));

  _scatter(c, l);
  for (var i = 0; i < boardSquares; i++) {
    _stone(c, l, i, start, end);
  }
  c.restore();
  // The board's edge: dark wood with a light thread.
  c.drawRRect(sheet, _line(const Color(0xFF6B4322), 6));
  c.drawRRect(sheet.deflate(4), _line(const Color(0x99F2D9A0), 1.4));
}

void _grass(Canvas c, BoardLayout l) {
  final w = l.size.width, h = l.size.height;
  final all = Offset.zero & l.size;
  c.drawRect(
      all,
      Paint()
        ..shader = const RadialGradient(radius: .8, colors: [
          Meadow.light,
          Meadow.grass,
          Meadow.deep,
        ], stops: [
          0,
          .55,
          1
        ]).createShader(all));
  // Soft patches of light and shade.
  for (var i = 0; i < 26; i++) {
    final at = Offset(_hash(i) * w, _hash(i + 50) * h);
    final r = l.step * (1 + _hash(i + 90) * 1.8);
    final col = i.isEven ? const Color(0xFFB4D86E) : Meadow.deep;
    c.drawCircle(
        at,
        r,
        Paint()
          ..shader =
              RadialGradient(colors: [col.withAlpha(70), col.withAlpha(0)])
                  .createShader(Rect.fromCircle(center: at, radius: r)));
  }
  // Blades, gathered in one path for each green.
  const greens = [Color(0x66284F26), Color(0x7742803A), Color(0x88B9DD78)];
  final n = (w * h / 520).clamp(200, 2600).round();
  for (var g = 0; g < greens.length; g++) {
    final p = Path();
    for (var i = 0; i < n ~/ 3; i++) {
      final k = i * 3 + g + 1000;
      final x = _hash(k) * w, y = _hash(k + 5000) * h;
      final tall = l.step * (.09 + _hash(k + 9000) * .13);
      final lean = (_hash(k + 13000) - .5) * tall * 1.1;
      p
        ..moveTo(x, y)
        ..quadraticBezierTo(x, y - tall * .6, x + lean, y - tall);
    }
    c.drawPath(p, _line(greens[g], math.max(1, l.step * .022)));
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
  for (var layer = 0; layer < 3; layer++) {
    final col = const [Meadow.shade, Meadow.deep, Color(0xFF4E8C40)][layer];
    for (var i = 0; i < spots.length; i++) {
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
    switch (taken.length % 8) {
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

void _rocks(Canvas c, Offset at, double r, int seed) {
  for (final (dx, dy, q) in const [
    (-.75, .1, .7),
    (.65, .2, .62),
    (0.0, -.1, 1.0)
  ]) {
    final o = at + Offset(dx, dy) * r;
    final p = _blob(o, r * q, r * q * .78, seed + (dx * 10).round());
    c.drawPath(p.shift(Offset(r * .1, r * .2)), _fill(const Color(0x55142B14)));
    c.drawPath(p, _fill(const Color(0xFF8D949A)));
    c.save();
    c.clipPath(p);
    c.drawOval(_oval(o + Offset(-r * .2, -r * q * .5), r * q * 1.5, r * q),
        _fill(const Color(0xFFBCC3C6)));
    c.restore();
  }
}

void _tuft(Canvas c, Offset at, double r, int seed) {
  for (var i = 0; i < 6; i++) {
    final a = (i - 2.5) * .3;
    c.drawPath(
        Path()
          ..moveTo(at.dx + i * r * .05, at.dy)
          ..quadraticBezierTo(at.dx + math.sin(a) * r * .3, at.dy - r * .6,
              at.dx + math.sin(a) * r, at.dy - r * (.7 + _hash(seed + i) * .3)),
        _line(i.isEven ? const Color(0xFFA9D069) : Meadow.deep, r * .1));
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

void _stone(Canvas c, BoardLayout l, int i, String start, String end) {
  final last = i == boardSquares - 1, first = i == 0;
  final at = l.stones[i];
  final kind = squareKind(i);
  final r = l.step *
      (last
          ? .74
          : first
              ? .56
              : .47);
  final p = _blob(at, r, r * .93, i + 1);
  final base = last
      ? Meadow.gold
      : kind == 1
          ? const Color(0xFFF0CF7A)
          : kind == 2
              ? const Color(0xFFB5D3D6)
              : Color.lerp(
                  Meadow.stone, const Color(0xFFD3C4A6), _hash(i + 70))!;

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
    c.translate(at.dx, at.dy - r * .14);
    c.scale(r * .5);
    _motif(c, i % 7);
    c.restore();
    label(c, '$i', at + Offset(0, r * .62), r * .36, const Color(0xCC4A3626));
  }

  // Grass that grows over its edge.
  for (var k = 0; k < 2; k++) {
    final a = .5 + k * 1.7 + _hash(i + k * 9) * .6;
    _tuft(c, at + Offset(math.cos(a) * r * .98, math.sin(a) * r * .98 + r * .1),
        r * .3, i + k);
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
