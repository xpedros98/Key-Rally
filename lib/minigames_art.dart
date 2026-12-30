part of 'minigames_extra.dart';

// The art of the first eight minigames (their rules are in minigames.dart):
//   rally    a Gaudí frame around the word, over the usual road
//   maths    an Egyptian papyrus
//   rain     a Japanese print
//   jump     naive countryside
//   memory   Gaudí's broken tiles
//   dodge    the Andean desert, with its giant drawings
//   anagram  a Greek vase
//   quiz     a naive village fair

/// The colours those games use on top of their backgrounds.
class Art {
  // Egypt
  static const papyrus = Color(0xFFF3DFA8);
  static const reed = Color(0xFFB98A3E);
  static const lapis = Color(0xFF1E4C8F);
  static const nile = Color(0xFF1F8A83);
  static const brick = Color(0xFFB23A22);
  static const kohl = Color(0xFF2B1B12);
  // Japan
  static const ink = _Asia.ink;
  static const washi = _Asia.paper;
  static const indigo = _Asia.indigo;
  static const vermilion = _Asia.red;
  // Barcelona
  static const plaster = Color(0xFFFDF7EA);
  static const tiles = [
    Color(0xFF1668B0),
    Color(0xFF17A2A0),
    Color(0xFFF2B01E),
    Color(0xFFE4572E),
    Color(0xFF5CA83D),
    Color(0xFF7C4DA0),
  ];
  static const navy = Color(0xFF17304F);
  // The Andes
  static const night = _Inca.dark;
  static const gold = _Inca.gold;
  static const wool = _Inca.wool;
  static const clay = _Inca.clay;
  // Greece
  static const terracotta = Color(0xFFD9793F);
  static const black = Color(0xFF1C1512);
  static const cream = Color(0xFFF8E6C4);
  // The village
  static const sky = _Naive.sky;
  static const cloud = _Naive.cloud;
  static const leaf = _Naive.leaf;
  static const red = _Naive.red;
  static const sun = _Naive.sun;
  static const pink = _Naive.pink;
  static const dusk = _Naive.ink;
}

final Map<String, void Function(Canvas c, double w)> _paintings = {
  'maths': _egypt,
  'rain': _rainyPrint,
  'jump': _countryside,
  'memory': _brokenTiles,
  'dodge': _desert,
  'anagram': _vase,
  'quiz': _fair,
};

String _artOf = '';
double _artWidth = -1;
ui.Picture? _art;

/// The background of a game on a sheet [w] wide. The last one is kept, so
/// while a game is played it is painted only once.
void paintArt(String id, Canvas c, double w) {
  if (_art == null || _artOf != id || _artWidth != w) {
    _art?.dispose();
    final rec = ui.PictureRecorder();
    _paintings[id]!(Canvas(rec), w);
    _art = rec.endRecording();
    _artOf = id;
    _artWidth = w;
  }
  calmLayer(c, w, () => c.drawPicture(_art!));
}

/// The backgrounds of the minigames, toned down: less colour, a touch less
/// light, so whatever is played on them stands out.
const calmFilter = ColorFilter.matrix([
  .2126 * .45 + .55, .7152 * .45, .0722 * .45, 0, 0, //
  .2126 * .45, .7152 * .45 + .55, .0722 * .45, 0, 0, //
  .2126 * .45, .7152 * .45, .0722 * .45 + .55, 0, 0, //
  0, 0, 0, 1, 0,
]);

/// Paints [paint] through [calmFilter].
void calmLayer(Canvas c, double w, void Function() paint) {
  c.saveLayer(Rect.fromLTWH(0, 0, w, MiniGame.high),
      Paint()..colorFilter = calmFilter);
  paint();
  // A thin dark veil over it, for less glare.
  c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high),
      Paint()..color = const Color(0x1A101820));
  c.restore();
}

/// The land a minigame belongs to on the board, far away on the horizon
/// at [ground]: 0 the coast, 1 the desert, 2 the pagodas, 3 the mountains,
/// 4 the volcano. Faint, so that it stays behind the game, and laid out
/// by [seed], so that two games of the same land do not look alike.
void sceneHorizon(Canvas c, double w, int scene, double ground, int seed,
    {int alpha = 120}) {
  double h(int i) {
    final x = math.sin((seed * 31 + i) * 12.9898) * 43758.5453;
    return x - x.floorToDouble();
  }

  Paint f(int rgb, [double k = 1]) =>
      Paint()..color = Color(0xFF000000 | rgb).withAlpha((alpha * k).round());
  void peak(double x, double wide, double tall, int rgb, {int? cap}) {
    c.drawPath(
        Path()
          ..moveTo(x - wide, ground)
          ..lineTo(x, ground - tall)
          ..lineTo(x + wide, ground)
          ..close(),
        f(rgb));
    if (cap != null) {
      c.drawPath(
          Path()
            ..moveTo(x, ground - tall)
            ..lineTo(x + wide * .3, ground - tall * .7)
            ..lineTo(x + wide * .1, ground - tall * .78)
            ..lineTo(x - wide * .08, ground - tall * .66)
            ..lineTo(x - wide * .3, ground - tall * .7)
            ..close(),
          f(cap));
    }
  }

  c.save();
  c.clipRect(Rect.fromLTWH(0, 0, w, ground));
  switch (scene) {
    case 0: // green hills, a lighthouse and the sea's line
      for (var i = 0; i < 4; i++) {
        final x = w * (h(i) * .9 + i * .1);
        c.drawOval(
            Rect.fromCenter(
                center: Offset(x, ground),
                width: 260 + h(i + 9) * 200,
                height: 90 + h(i + 5) * 70),
            f(i.isEven ? 0x6FAE62 : 0x8CC27A));
      }
      final x = w * (.15 + h(20) * .7);
      c.drawRect(Rect.fromLTWH(x - 7, ground - 96, 14, 96), f(0xF4EEDD));
      c.drawRect(Rect.fromLTWH(x - 7, ground - 70, 14, 16), f(0xC7452F));
      c.drawRect(Rect.fromLTWH(x - 10, ground - 108, 20, 12), f(0xE9B949));
    case 1: // dunes, pyramids and a low sun
      c.drawCircle(Offset(w * (.2 + h(1) * .6), ground - 120), 40, f(0xF0B45A, .8));
      for (var i = 0; i < 3; i++) {
        peak(w * (.12 + i * .33 + h(i + 3) * .14), 70 + h(i + 6) * 60,
            70 + h(i + 8) * 60, i.isEven ? 0xCFA050 : 0xBD8C40);
      }
      for (var i = 0; i < 4; i++) {
        c.drawOval(
            Rect.fromCenter(
                center: Offset(w * (h(i + 12) + i * .2 - .1), ground + 6),
                width: 300 + h(i + 14) * 160,
                height: 56),
            f(0xE3C27E));
      }
    case 2: // misty hills and a pagoda
      for (var i = 0; i < 3; i++) {
        c.drawOval(
            Rect.fromCenter(
                center: Offset(w * (h(i) + i * .25), ground),
                width: 380,
                height: 130 + h(i + 4) * 60),
            f(0x9FB0B4, .8));
      }
      final x = w * (.2 + h(7) * .6);
      for (var i = 0; i < 4; i++) {
        final y = ground - 20 - i * 24.0, wd = 60 - i * 9.0;
        c.drawRect(Rect.fromLTWH(x - wd * .32, y, wd * .64, 20), f(0xC4503C));
        c.drawPath(
            Path()
              ..moveTo(x - wd * .62, y + 2)
              ..quadraticBezierTo(x, y - 14, x + wd * .62, y + 2)
              ..close(),
            f(0x34446A));
      }
    case 3: // snowy peaks and a stepped temple
      for (var i = 0; i < 5; i++) {
        peak(w * (i * .24 + h(i) * .14 - .04), 90 + h(i + 5) * 70,
            100 + h(i + 9) * 90, i.isEven ? 0x7F8FA0 : 0x94A3B1, cap: 0xFFFFFF);
      }
      final x = w * (.18 + h(17) * .64);
      for (var i = 0; i < 4; i++) {
        final wd = 120 - i * 26.0;
        c.drawRect(Rect.fromLTWH(x - wd / 2, ground - (i + 1) * 16.0, wd, 16),
            f(i.isEven ? 0xB99866 : 0xA58250));
      }
    default: // dark cones, one of them glowing, and smoke
      for (var i = 0; i < 4; i++) {
        peak(w * (i * .3 + h(i) * .16 - .02), 110 + h(i + 5) * 70,
            90 + h(i + 9) * 70, i.isEven ? 0x4A3836 : 0x5C4844);
      }
      final x = w * (.25 + h(21) * .5);
      peak(x, 150, 170, 0x3A2A28);
      c.drawPath(
          Path()
            ..moveTo(x - 22, ground - 146)
            ..lineTo(x, ground - 170)
            ..lineTo(x + 22, ground - 146)
            ..lineTo(x + 8, ground - 100)
            ..lineTo(x - 4, ground - 124)
            ..close(),
          f(0xFF7A2F));
      for (var i = 0; i < 4; i++) {
        c.drawCircle(Offset(x + 12 + i * 16, ground - 186 - i * 20), 16 + i * 6.0,
            f(0x6E625E, .5));
      }
  }
  c.restore();
}

void _wash(Canvas c, double w, List<Color> colors) {
  final r = Rect.fromLTWH(0, 0, w, MiniGame.high);
  c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors)
            .createShader(r));
}

// ---------------------------------------------------------------------- Egypt

void _egypt(Canvas c, double w) {
  _wash(c, w, const [Color(0xFFF6C76B), Color(0xFFF9E3AE), Color(0xFFEBC27A)]);
  c.drawCircle(Offset(w / 2, 90), 74, _fill(const Color(0xFFE4572E)));
  // The pyramids: one side in the sun, the other in shadow.
  for (final p in [
    (.2, 150.0, 330.0),
    (.84, 120.0, 390.0),
    (.62, 230.0, 220.0)
  ]) {
    final top = Offset(w * p.$1, p.$2);
    c.drawPath(
        Path()
          ..addPolygon([
            top,
            Offset(top.dx - p.$3 * .6, 420),
            Offset(top.dx + p.$3 * .15, 420)
          ], true),
        _fill(const Color(0xFFDFA450)));
    c.drawPath(
        Path()
          ..addPolygon([
            top,
            Offset(top.dx + p.$3 * .15, 420),
            Offset(top.dx + p.$3 * .6, 420)
          ], true),
        _fill(const Color(0xFFB5762F)));
  }
  c.drawRect(Rect.fromLTWH(0, 378, w, 80), _fill(const Color(0xFFF0D08C)));
  // Painted columns that open like a papyrus flower.
  for (final s in [-1, 1]) {
    final x = s < 0 ? 38.0 : w - 38;
    c.drawRect(Rect.fromLTWH(x - 20, 110, 40, 320), _fill(Art.papyrus));
    for (var i = 0; i < 8; i++) {
      c.drawRect(Rect.fromLTWH(x - 20, 126.0 + i * 38, 40, 13),
          _fill([Art.lapis, Art.brick, Art.nile][i % 3]));
    }
    c.drawPath(
        Path()
          ..moveTo(x - 20, 112)
          ..quadraticBezierTo(x - 24, 66, x - 46, 44)
          ..lineTo(x + 46, 44)
          ..quadraticBezierTo(x + 24, 66, x + 20, 112)
          ..close(),
        _fill(Art.nile));
    for (var i = -2; i <= 2; i++) {
      c.drawLine(Offset(x + i * 7, 110), Offset(x + i * 17, 48),
          _line(Art.papyrus, 3));
    }
  }
  // A frieze above and below.
  for (final y in [0.0, MiniGame.high - 34]) {
    c.drawRect(Rect.fromLTWH(0, y, w, 34), _fill(Art.lapis));
    var i = 0;
    for (var x = 4.0; x < w; x += 22, i++) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y + 6, 14, 22), const Radius.circular(7)),
          _fill([Art.papyrus, Art.brick, Art.nile][i % 3]));
    }
    c.drawRect(Rect.fromLTWH(0, y == 0 ? 34 : y - 5, w, 5), _fill(Art.reed));
  }
}

/// A sheet of papyrus, woven of strips and frayed at the sides.
void papyrusSheet(Canvas c, Rect r) {
  final p = Path()..moveTo(r.left, r.top);
  p.lineTo(r.right, r.top);
  for (var i = 1; i <= 18; i++) {
    p.lineTo(
        r.right - (i.isOdd ? 0 : 4 + _hash(i) * 7), r.top + r.height * i / 18);
  }
  p.lineTo(r.left, r.bottom);
  for (var i = 17; i >= 0; i--) {
    p.lineTo(r.left + (i.isOdd ? 0 : 4 + _hash(i + 40) * 7),
        r.top + r.height * i / 18);
  }
  p.close();
  c.drawPath(p.shift(const Offset(4, 7)), _fill(const Color(0x55000000)));
  c.drawPath(p, _fill(Art.papyrus));
  c.save();
  c.clipPath(p);
  for (var x = r.left; x < r.right; x += 17) {
    c.drawRect(
        Rect.fromLTWH(x, r.top, 8, r.height), _fill(Art.reed.withAlpha(26)));
  }
  for (var y = r.top; y < r.bottom; y += 15) {
    c.drawRect(
        Rect.fromLTWH(r.left, y, r.width, 2), _fill(Art.reed.withAlpha(50)));
  }
  c.restore();
  c.drawPath(p, _line(Art.reed, 3));
}

// ---------------------------------------------------------------------- Japan

void _rainyPrint(Canvas c, double w) {
  _wash(c, w, const [Color(0xFF26436B), Color(0xFF6E93A8), Color(0xFFC9D3C4)]);
  // Mountains that fade in the mist.
  for (var l = 0; l < 3; l++) {
    final p = Path()..moveTo(0, MiniGame.high);
    for (var x = 0.0; x <= w + 12; x += 12) {
      p.lineTo(
          x,
          300.0 +
              l * 36 -
              64 * math.pow(math.sin(x * .0065 + l * 1.3).abs(), 1.4) -
              7 * math.sin(x * .05 + l));
    }
    p
      ..lineTo(w, MiniGame.high)
      ..close();
    c.drawPath(
        p,
        _fill(const [
          Color(0xFF7F9FAC),
          Color(0xFF55798C),
          Color(0xFF35566F)
        ][l]));
  }
  // The rain: long straight lines, all at one slant.
  for (var i = 0; i < w / 7; i++) {
    final x = _hash(i) * (w + 80), y = _hash(i + 900) * 380 - 40;
    final len = 50 + _hash(i + 500) * 70;
    c.drawLine(Offset(x, y), Offset(x - len * .22, y + len),
        _line(_Asia.ink.withAlpha(48), 1.4));
  }
  // Clouds with curled edges along the top.
  for (var x = -20.0; x < w + 60; x += 76) {
    final y = 2 + _hash(x) * 14;
    for (final r in [44.0, 33.0, 22.0, 11.0]) {
      c.drawCircle(
          Offset(x, y),
          r,
          _fill(r == 44 || r == 22
              ? const Color(0xFF16294A)
              : const Color(0xFFDDE3DA)));
    }
  }
  // The river the drops fall into.
  c.drawRect(Rect.fromLTWH(0, 423, w, 40), _fill(_Asia.indigo));
  for (var x = 0.0; x < w + 20; x += 40) {
    for (final r in [20.0, 14.0, 8.0]) {
      c.drawCircle(Offset(x, 446), r,
          _fill(r == 14 ? const Color(0xFFDCE8E4) : _Asia.sea));
    }
  }
  c.drawLine(const Offset(0, 423), Offset(w, 423), _line(_Asia.ink, 3));
}

// ----------------------------------------------------------------- the country

void _countryside(Canvas c, double w) {
  _wash(c, w, const [Color(0xFF6FBDE8), Color(0xFFBFE6F2), Color(0xFFFFF0C9)]);
  final sun = Offset(w * .82, 92);
  for (var i = 0; i < 14; i++) {
    final a = i * math.pi / 7;
    c.drawLine(sun + Offset(math.cos(a), math.sin(a)) * 56,
        sun + Offset(math.cos(a), math.sin(a)) * 74, _line(_Naive.red, 6));
  }
  c.drawCircle(sun, 46, _fill(_Naive.sun));
  c.drawCircle(sun + const Offset(-14, -6), 5, _fill(_Naive.ink));
  c.drawCircle(sun + const Offset(14, -6), 5, _fill(_Naive.ink));
  c.drawArc(
      Rect.fromCenter(center: sun + const Offset(0, 6), width: 30, height: 22),
      .3,
      2.5,
      false,
      _line(_Naive.ink, 3.5));
  for (final p in [(.14, 80.0), (.42, 116.0), (.6, 58.0)]) {
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(w * p.$1 + i * 24, p.$2 + (i.isOdd ? -9 : 0)), 20,
          _fill(_Naive.cloud));
    }
  }
}

/// The hills and the road of the jump, which move as you ride.
void movingFields(Canvas c, double w, double floor, double travelled) {
  const greens = [Color(0xFF9CCB62), Color(0xFF5BA84F)];
  for (var l = 0; l < 2; l++) {
    final off = travelled * (l == 0 ? .1 : .25);
    double top(double x) =>
        floor -
        (l == 0 ? 92 : 44) -
        24 * math.sin((x + off) * (l == 0 ? .008 : .012));
    final p = Path()..moveTo(0, floor);
    for (var x = 0.0; x <= w + 16; x += 16) {
      p.lineTo(x, top(x));
    }
    p
      ..lineTo(w + 16, floor)
      ..close();
    c.drawPath(p, _fill(greens[l]));
    // Little round trees with their fruit, always in the same places.
    const gap = 170.0;
    final first = (off / gap).floor();
    for (var i = first; i * gap - off < w + 40; i++) {
      final x = i * gap - off + _hash(i + l * 77) * 70;
      final y = top(x) + 8;
      final r = l == 0 ? 13.0 : 20.0;
      c.drawLine(Offset(x, y), Offset(x, y - r * 1.2),
          _line(const Color(0xFF7A4B2A), r * .3));
      c.drawCircle(Offset(x, y - r * 1.9), r, _fill(_Naive.leaf));
      for (var k = 0; k < 5; k++) {
        c.drawCircle(
            Offset(x + math.cos(k * 1.26) * r * .55,
                y - r * 1.9 + math.sin(k * 1.26) * r * .55),
            r * .14,
            _fill(i.isEven ? _Naive.red : _Naive.sun));
      }
    }
  }
  c.drawRect(Rect.fromLTWH(0, floor, w, 90), _fill(const Color(0xFFE79A4B)));
  c.drawRect(Rect.fromLTWH(0, floor, w, 7), _fill(_Naive.leaf));
  for (var i = (travelled / 64).floor(); i * 64 - travelled < w + 20; i++) {
    _flower(
        c,
        Offset(
            i * 64 - travelled + _hash(i) * 30, floor + 34 + _hash(i + 9) * 28),
        8,
        [_Naive.pink, _Naive.cloud, _Naive.red][i % 3]);
  }
}

/// A log standing on the road, with its rings on top.
void naiveLog(Canvas c, Rect r, bool hit) {
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)),
      _fill(hit ? _Naive.red : const Color(0xFF7A4B2A)));
  for (var y = r.top + 14; y < r.bottom - 4; y += 11) {
    c.drawLine(Offset(r.left + 7, y), Offset(r.left + 16, y),
        _line(const Color(0x66FFFFFF), 2));
  }
  final top =
      Rect.fromCenter(center: r.topCenter, width: r.width + 4, height: 13);
  c.drawOval(top, _fill(const Color(0xFFF3CE93)));
  c.drawOval(top.deflate(3.5), _line(const Color(0xFFB97B45), 1.6));
}

// ------------------------------------------------------------------ Barcelona

/// Broken tiles over [area], in groups of colour, with white joints.
void _shards(Canvas c, Rect area, double size, int seed) {
  c.drawRect(area, _fill(Art.plaster));
  final nx = (area.width / size).ceil(), ny = (area.height / size).ceil();
  Offset knot(int x, int y) => Offset(
      area.left + (x + (_hash(x * 31 + y * 17 + seed) - .5) * .7) * size,
      area.top + (y + (_hash(x * 13 + y * 41 + seed + 5) - .5) * .7) * size);
  for (var y = -1; y <= ny; y++) {
    for (var x = -1; x <= nx; x++) {
      final q = [
        knot(x, y),
        knot(x + 1, y),
        knot(x + 1, y + 1),
        knot(x, y + 1)
      ];
      final mid = (q[0] + q[1] + q[2] + q[3]) / 4;
      // Wide waves of colour, with a few pieces out of place.
      final wave =
          math.sin(mid.dx * .011 + seed) * 1.7 + math.sin(mid.dy * .02) * 1.4;
      final odd = _hash(x * 7 + y * 91 + seed);
      final n = Art.tiles.length;
      final col = Art.tiles[(wave + 3 + (odd > .86 ? 2 : 0)).floor() % n];
      final tone = Color.lerp(
          col, odd > .5 ? Colors.white : _Naive.ink, _hash(x + y * 53) * .25)!;
      void piece(List<Offset> pts) {
        final m = pts.reduce((a, b) => a + b) / pts.length.toDouble();
        c.drawPath(
            Path()..addPolygon([for (final p in pts) m + (p - m) * .9], true),
            _fill(tone));
      }

      // Some tiles are broken in two.
      if (odd < .45) {
        piece([q[0], q[1], q[2]]);
        piece([q[0], q[2], q[3]]);
      } else {
        piece(q);
      }
    }
  }
}

void _brokenTiles(Canvas c, double w) {
  _shards(c, Rect.fromLTWH(0, 0, w, MiniGame.high), 34, 3);
  // A plaster panel in the middle, with soft corners, for the game.
  final panel = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(w / 2, 225),
          width: math.min(w - 24, 500),
          height: 424),
      const Radius.circular(70));
  c.drawRRect(panel.inflate(7), _fill(Art.navy));
  c.drawRRect(panel, _fill(Art.plaster));
}

/// A plaster sign framed with broken tiles.
void tileSign(Canvas c, Rect r) {
  final out = RRect.fromRectAndRadius(r.inflate(16), const Radius.circular(30));
  c.drawRRect(out.shift(const Offset(0, 6)), _fill(const Color(0x66000000)));
  c.save();
  c.clipRRect(out);
  _shards(c, out.outerRect, 19, 8);
  c.restore();
  c.drawRRect(out, _line(Art.navy, 3));
  final inner = RRect.fromRectAndRadius(r, const Radius.circular(18));
  c.drawRRect(inner, _fill(Art.plaster));
  c.drawRRect(inner, _line(Art.navy, 3));
}

// ------------------------------------------------------------------ the desert

void _desert(Canvas c, double w) {
  c.drawRect(
      Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(const Color(0xFFB4552F)));
  for (var i = 0; i < 160; i++) {
    c.drawCircle(Offset(_hash(i) * w, _hash(i + 300) * MiniGame.high),
        1 + _hash(i + 600) * 2.4, _fill(const Color(0x40601F10)));
  }
  final p = _line(_Inca.wool.withAlpha(215), 3.4);
  // A hummingbird and a spiral, drawn on the ground with one line, to be
  // seen from the sky.
  void bird(Offset o, double s, int flip) {
    Offset at(double x, double y) => o + Offset(x * s * flip, y * s);
    c.drawPath(
        Path()
          ..addPolygon([
            at(0, -95), at(2, -40), at(10, -30), at(8, -14), //
            at(70, -34), at(12, -4), at(66, -10), at(12, 6),
            at(56, 14), at(8, 18), at(16, 60), at(4, 34), at(0, 70),
            at(-4, 34), at(-16, 60), at(-8, 18), at(-56, 14), at(-12, 6),
            at(-66, -10), at(-12, -4), at(-70, -34), at(-8, -14),
            at(-10, -30), at(-2, -40),
          ], true),
        p);
  }

  void spiral(Offset o, double r) {
    final path = Path();
    for (var i = 0; i <= 90; i++) {
      final a = i * .22, d = r * i / 90;
      final q = o + Offset(math.cos(a), math.sin(a)) * d;
      i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
    }
    c.drawPath(path, p);
  }

  final side = (w - math.min(600.0, w - 40)) / 2;
  final s = (side / 190).clamp(.0, 1.25);
  if (s > .25) {
    bird(Offset(side / 2, 145), s, 1);
    spiral(Offset(side / 2, 325), 62 * s);
    spiral(Offset(w - side / 2, 125), 62 * s);
    bird(Offset(w - side / 2, 310), s, -1);
  }
}

/// The woven road of the dodge, which slides under the rider.
void wovenLanes(Canvas c, double x0, double lw, int lanes, double slide) {
  final road = Rect.fromLTWH(x0, 0, lw * lanes, MiniGame.high);
  c.drawRect(road.inflate(8), _fill(_Inca.gold));
  for (var l = 0; l < lanes; l++) {
    final r = Rect.fromLTWH(x0 + l * lw, 0, lw, MiniGame.high);
    c.drawRect(
        r, _fill(l.isEven ? const Color(0xFFEBCF9B) : const Color(0xFFF6E3BC)));
    for (var y = slide % 90 - 90; y < MiniGame.high + 20; y += 90) {
      c.drawPath(_chakana(Offset(r.center.dx, y + (l.isEven ? 0 : 45)), 15),
          _fill(_Inca.all[l % 4].withAlpha(46)));
    }
    if (l > 0) {
      c.drawLine(r.topLeft, r.bottomLeft, _line(_Inca.clay.withAlpha(150), 3));
    }
  }
}

/// A small golden sun to catch, or a dark thorny stone to avoid.
void sunCoin(Canvas c, Offset at, double turn) {
  c.drawCircle(at, 27, _fill(_Inca.dark.withAlpha(60)));
  _goldSun(c, at, 30, turn);
}

void thornStone(Canvas c, Offset at) {
  final p = Path();
  for (var i = 0; i < 18; i++) {
    final a = i * math.pi / 9;
    final o = at + Offset(math.cos(a), math.sin(a)) * (i.isEven ? 28 : 18);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  p.close();
  c.drawPath(p, _fill(_Inca.dark));
  c.drawCircle(at, 15, _fill(_Inca.plum));
  // Cross eyes, so it does not look like something to catch.
  for (final s in [-6.0, 6.0]) {
    c.drawLine(
        at + Offset(s - 3, -5), at + Offset(s + 3, 1), _line(_Inca.wool, 2.2));
    c.drawLine(
        at + Offset(s + 3, -5), at + Offset(s - 3, 1), _line(_Inca.wool, 2.2));
  }
}

// --------------------------------------------------------------------- Greece

/// A band of the Greek key.
void _greekKey(Canvas c, double w, double y, double h) {
  c.drawRect(Rect.fromLTWH(0, y, w, h), _fill(Art.black));
  final u = h / 8;
  final p = Path();
  for (var x = 0.0; x < w + h; x += u * 8) {
    Offset at(double a, double b) => Offset(x + a * u, y + b * u);
    final pts = [
      at(0, 6.4), at(0, 1.6), at(6, 1.6), at(6, 5), //
      at(3, 5), at(3, 3.4),
    ];
    p.addPolygon(pts, false);
    p.moveTo(at(0, 6.4).dx, at(0, 6.4).dy);
    p.lineTo(at(8, 6.4).dx, at(8, 6.4).dy);
  }
  c.drawPath(p, _line(Art.terracotta, u * .95)..strokeCap = StrokeCap.square);
}

void _vase(Canvas c, double w) {
  c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(Art.terracotta));
  c.drawRect(
      Rect.fromLTWH(0, 0, w, MiniGame.high),
      Paint()
        ..shader = RadialGradient(radius: .9, colors: [
          const Color(0x33FFE0B0),
          Art.black.withAlpha(60),
        ]).createShader(Rect.fromLTWH(0, 0, w, MiniGame.high)));
  _greekKey(c, w, 0, 44);
  _greekKey(c, w, MiniGame.high - 24, 24);
  c.drawRect(Rect.fromLTWH(0, 50, w, 4), _fill(Art.black));
  if (w <= 640) return; // no room for more
  // An amphora on each side, with an olive branch.
  for (final s in [-1, 1]) {
    final x = s < 0 ? 58.0 : w - 58;
    Path body(double k) => Path()
      ..moveTo(x - 15 * k, 150)
      ..quadraticBezierTo(x - 14 * k, 188, x - 40 * k, 214)
      ..quadraticBezierTo(x - 48 * k, 282, x - 12 * k, 344)
      ..lineTo(x + 12 * k, 344)
      ..quadraticBezierTo(x + 48 * k, 282, x + 40 * k, 214)
      ..quadraticBezierTo(x + 14 * k, 188, x + 15 * k, 150)
      ..close();
    for (final h in [-1, 1]) {
      c.drawPath(
          Path()
            ..moveTo(x + h * 13, 158)
            ..cubicTo(x + h * 50, 146, x + h * 48, 190, x + h * 34, 212),
          _line(Art.black, 6));
    }
    c.drawPath(body(1), _fill(Art.black));
    c.drawRect(Rect.fromLTWH(x - 21, 142, 42, 10), _fill(Art.black));
    c.drawRect(Rect.fromLTWH(x - 20, 342, 40, 10), _fill(Art.black));
    for (final y in [222.0, 300.0]) {
      c.drawLine(
          Offset(x - 34, y), Offset(x + 34, y), _line(Art.terracotta, 3));
    }
    c.drawLine(
        Offset(x - 28, 262), Offset(x + 28, 262), _line(Art.terracotta, 2.5));
    for (var i = -2; i <= 2; i++) {
      for (final h in [-1, 1]) {
        c.save();
        c.translate(x + i * 12, 262);
        c.rotate(h * .9);
        c.drawOval(const Rect.fromLTWH(1, -3.5, 16, 7), _fill(Art.terracotta));
        c.restore();
      }
    }
    for (var i = 0; i < 5; i++) {
      final a = Offset(x - 12 + i * 6.0, 336);
      c.drawLine(a, Offset(x - 22 + i * 11.0, 310), _line(Art.terracotta, 2));
    }
  }
}

// ------------------------------------------------------------------- the fair

void _fair(Canvas c, double w) {
  _wash(c, w, const [Color(0xFF7FC6EA), Color(0xFFCDEBF0)]);
  c.drawOval(Rect.fromLTWH(-w * .1, 372, w * 1.2, 220), _fill(_Naive.grass));
  // The big wheel.
  final hub = Offset(w * .1, 262);
  c.drawPath(
      Path()
        ..moveTo(hub.dx - 52, 424)
        ..lineTo(hub.dx, hub.dy)
        ..lineTo(hub.dx + 52, 424),
      _line(_Naive.ink, 7));
  c.drawCircle(hub, 108, _line(_Naive.red, 7));
  for (var i = 0; i < 10; i++) {
    final a = i * math.pi / 5 + .2;
    final o = hub + Offset(math.cos(a), math.sin(a)) * 108;
    c.drawLine(hub, o, _line(_Naive.cloud, 3));
    c.drawCircle(o, 15,
        _fill([_Naive.sun, _Naive.pink, const Color(0xFF2F55A4)][i % 3]));
    c.drawCircle(o, 5, _fill(_Naive.cloud));
  }
  c.drawCircle(hub, 13, _fill(_Naive.sun));
  // The circus tent.
  final x = w * .9;
  for (var i = 0; i < 8; i++) {
    final a = x - 112 + i * 28.0, b = a + 28;
    double up(double v) => x + (v - x) * .86;
    final col = i.isEven ? _Naive.red : _Naive.cloud;
    c.drawPath(
        Path()
          ..addPolygon([
            Offset(a, 270), Offset(b, 270), //
            Offset(up(b), 420), Offset(up(a), 420)
          ], true),
        _fill(col));
    c.drawPath(
        Path()
          ..addPolygon([Offset(x, 172), Offset(a, 270), Offset(b, 270)], true),
        _fill(i.isEven ? _Naive.cloud : _Naive.red));
    c.drawCircle(
        Offset(a + 14, 271), 14, _fill(i.isEven ? _Naive.sun : _Naive.pink));
  }
  c.drawLine(Offset(x, 172), Offset(x, 140), _line(_Naive.ink, 4));
  c.drawPath(
      Path()
        ..addPolygon(
            [Offset(x, 140), Offset(x + 34, 150), Offset(x, 162)], true),
      _fill(const Color(0xFF2F55A4)));
  // Strings of little flags.
  const flags = [
    _Naive.red,
    _Naive.sun,
    Color(0xFF2F55A4),
    _Naive.pink,
    _Naive.leaf
  ];
  double rope(double v) => 10 + 26 * math.sin((v % 260) / 260 * math.pi);
  final line = Path()..moveTo(0, rope(0));
  for (var v = 0.0; v <= w + 8; v += 8) {
    line.lineTo(v, rope(v));
  }
  var i = 0;
  for (var v = 14.0; v < w; v += 32, i++) {
    c.drawPath(
        Path()
          ..addPolygon([
            Offset(v - 11, rope(v - 11)),
            Offset(v + 11, rope(v + 11)),
            Offset(v, rope(v) + 24)
          ], true),
        _fill(flags[i % 5]));
  }
  c.drawPath(line, _line(_Naive.ink, 2.5));
  for (var i = 0; i < 24; i++) {
    _flower(c, Offset(_hash(i) * w, 428 + _hash(i + 50) * 18), 7,
        [_Naive.pink, _Naive.cloud, _Naive.sun][i % 3]);
  }
}
