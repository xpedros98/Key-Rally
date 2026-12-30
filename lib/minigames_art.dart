part of 'minigames_extra.dart';

// The art of the first eight minigames (their rules are in minigames.dart):
//   rally    a Gaudí frame around the word, over the usual road
//   maths    an Egyptian papyrus
//   rain     a Japanese print
//   jump     naive countryside
//   dodge    a haunted farm by night, all embers and pumpkins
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
  'dodge': _hauntedFarm,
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
  // The night of the haunted farm is dark enough as it is.
  if (id == 'dodge') {
    c.drawPicture(_art!);
  } else {
    calmLayer(c, w, () => c.drawPicture(_art!));
  }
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
  c.saveLayer(
      Rect.fromLTWH(0, 0, w, MiniGame.high), Paint()..colorFilter = calmFilter);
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
      c.drawCircle(
          Offset(w * (.2 + h(1) * .6), ground - 120), 40, f(0xF0B45A, .8));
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
            100 + h(i + 9) * 90, i.isEven ? 0x7F8FA0 : 0x94A3B1,
            cap: 0xFFFFFF);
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
        c.drawCircle(Offset(x + 12 + i * 16, ground - 186 - i * 20),
            16 + i * 6.0, f(0x6E625E, .5));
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

/// The background of the fire fighter: a farm on the edge of hell, by
/// night. Spooky, but soft: round shapes, and everything has a smile.
void _hauntedFarm(Canvas c, double w) {
  const h = MiniGame.high;
  final all = Rect.fromLTWH(0, 0, w, h);
  c.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF231536),
              Color(0xFF4B2150),
              Color(0xFF9C3B45),
              Color(0xFFE8793C),
            ],
            stops: [
              0,
              .4,
              .68,
              .86
            ]).createShader(all));
  for (var i = 0; i < 50; i++) {
    c.drawCircle(Offset(_hash(i) * w, _hash(i + 300) * 190),
        .8 + _hash(i + 600) * 1.3, _fill(const Color(0x99FFE9C9)));
  }
  final road = math.min(600.0, w - 40);
  final side = (w - road) / 2;
  // Two rows of hills against the glow.
  for (final (y, tall, colour) in const [
    (350.0, 26.0, Color(0xFF6B2A45)),
    (385.0, 18.0, Color(0xFF3A1B38)),
  ]) {
    final hill = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w + 10; x += 10) {
      hill.lineTo(x, y + math.sin(x / 47 + y) * tall * .5 - tall * .5);
    }
    c.drawPath(
        hill
          ..lineTo(w, h)
          ..close(),
        _fill(colour));
  }
  if (side < 60) return;
  final k = (side / 200).clamp(.45, 1.15);

  // The moon, asleep, at the top right.
  final moon = Offset(w - side * .5, 58);
  for (final (r, a) in const [(66.0, 26), (52.0, 40)]) {
    c.drawCircle(moon, r * k, _fill(const Color(0xFFFFE2A8).withAlpha(a)));
  }
  c.drawCircle(moon, 38 * k, _fill(const Color(0xFFFFE2A8)));
  c.drawCircle(moon + Offset(16, 14) * k, 7 * k, _fill(const Color(0x33B5703A)));
  c.drawCircle(moon + Offset(-20, 16) * k, 5 * k, _fill(const Color(0x33B5703A)));
  final sleepy = _line(const Color(0xFF7A4630), 2.6 * k);
  for (final dx in const [-12.0, 12.0]) {
    c.drawArc(
        Rect.fromCenter(
            center: moon + Offset(dx, -4) * k, width: 13 * k, height: 9 * k),
        .2,
        math.pi - .4,
        false,
        sleepy);
  }
  c.drawArc(
      Rect.fromCenter(
          center: moon + Offset(0, 9) * k, width: 16 * k, height: 11 * k),
      .3,
      math.pi - .6,
      false,
      sleepy);

  const dark = Color(0xFF1D1026);
  // A bare, twisted tree on the left, with an owl.
  final foot = Offset(side * .74, h);
  Offset t(double x, double y) => foot + Offset(x, y) * k;
  void branch(List<Offset> p, double wide) {
    c.drawPath(
        Path()
          ..moveTo(p[0].dx, p[0].dy)
          ..cubicTo(p[1].dx, p[1].dy, p[2].dx, p[2].dy, p[3].dx, p[3].dy),
        _line(dark, wide * k));
  }

  branch([t(0, 6), t(14, -110), t(-22, -190), t(4, -290)], 24);
  branch([t(-4, -170), t(-10, -230), t(-60, -220), t(-66, -330)], 13);
  branch([t(2, -240), t(4, -320), t(34, -320), t(30, -385)], 11);
  branch([t(3, -285), t(0, -340), t(-26, -345), t(-24, -400)], 9);
  branch([t(-52, -262), t(-70, -270), t(-92, -285), t(-104, -330)], 7);
  final owl = t(-6, -196);
  c.drawOval(Rect.fromCenter(center: owl, width: 34 * k, height: 44 * k),
      _fill(const Color(0xFF8A5A78)));
  for (final d in const [-1.0, 1.0]) {
    c.drawPath(
        Path()
          ..moveTo(owl.dx + d * 15 * k, owl.dy - 12 * k)
          ..lineTo(owl.dx + d * 14 * k, owl.dy - 30 * k)
          ..lineTo(owl.dx + d * 3 * k, owl.dy - 20 * k)
          ..close(),
        _fill(const Color(0xFF8A5A78)));
    c.drawCircle(owl + Offset(d * 8, -8) * k, 8 * k, _fill(const Color(0xFFFFE27A)));
    c.drawCircle(owl + Offset(d * 7, -8) * k, 3.6 * k, _fill(dark));
  }
  c.drawPath(
      Path()
        ..moveTo(owl.dx - 4 * k, owl.dy - 1 * k)
        ..lineTo(owl.dx + 4 * k, owl.dy - 1 * k)
        ..lineTo(owl.dx, owl.dy + 7 * k)
        ..close(),
      _fill(const Color(0xFFF2A03A)));

  // The barn on the right: two windows for eyes and a door with teeth.
  final b = Offset(w - side * .5, h);
  Offset q(double x, double y) => b + Offset(x, y) * k;
  Path poly(List<Offset> p) => Path()..addPolygon(p, true);
  c.drawPath(
      poly([q(-66, 4), q(-62, -78), q(-44, -112), q(3, -132), q(47, -110), //
        q(62, -76), q(66, 4)]),
      _fill(const Color(0xFF7E2B3A)));
  for (final x in const [-44.0, -22.0, 0.0, 22.0, 44.0]) {
    c.drawLine(q(x, 0), q(x, -100), _line(const Color(0x44200A18), 2 * k));
  }
  c.drawPath(
      Path()
        ..addPolygon([q(-74, -72), q(-48, -118), q(3, -140), q(52, -116), //
          q(74, -70)], false),
      _line(dark, 10 * k));
  for (final d in const [-1.0, 1.0]) {
    c.drawPath(
        poly([q(d * 42, -68), q(d * 40, -92), q(d * 12, -78), q(d * 14, -62)]),
        _fill(const Color(0xFFFFC04A)));
    c.drawCircle(q(d * 26, -73), 4.5 * k, _fill(dark));
  }
  final door = Path()
    ..moveTo(q(-34, 4).dx, q(-34, 4).dy)
    ..lineTo(q(-34, -26).dx, q(-34, -26).dy)
    ..quadraticBezierTo(
        q(0, -60).dx, q(0, -60).dy, q(34, -26).dx, q(34, -26).dy)
    ..lineTo(q(34, 4).dx, q(34, 4).dy)
    ..close();
  c.drawPath(door, _fill(const Color(0xFFFF9A3C)));
  c.save();
  c.clipPath(door);
  for (var i = -2; i <= 2; i++) {
    c.drawPath(
        poly([q(i * 16 - 7, -52), q(i * 16 + 7, -52), q(i * 16, -26)]),
        _fill(const Color(0xFFFFF1D0)));
  }
  c.restore();
  c.drawPath(door, _line(dark, 4 * k));

  // Pumpkins in the bottom left corner.
  void pumpkin(Offset o, double r) {
    c.drawOval(
        Rect.fromCenter(center: o, width: r * 2.5, height: r * 1.9),
        _fill(const Color(0xFFD9652A)));
    for (final x in const [1.5, .7]) {
      c.drawOval(
          Rect.fromCenter(center: o, width: r * x, height: r * 1.9),
          _line(const Color(0x66A03A18), r * .09));
    }
    c.drawLine(o - Offset(0, r * .9), o - Offset(-r * .25, r * 1.35),
        _line(const Color(0xFF55703A), r * .24));
    for (final d in const [-1.0, 1.0]) {
      c.drawCircle(o + Offset(d * r * .45, -r * .15), r * .2,
          _fill(const Color(0xFFFFE27A)));
    }
    final grin = Path()
      ..moveTo(o.dx - r * .62, o.dy + r * .2)
      ..quadraticBezierTo(
          o.dx, o.dy + r * .95, o.dx + r * .62, o.dy + r * .2)
      ..quadraticBezierTo(
          o.dx, o.dy + r * .5, o.dx - r * .62, o.dy + r * .2);
    c.drawPath(grin, _fill(const Color(0xFFFFE27A)));
  }

  pumpkin(Offset(side * .2, h - 22 * k), 25 * k);
  pumpkin(Offset(side * .47, h - 13 * k), 16 * k);
}

/// What moves in the haunted farm, at both sides of the road at [x0]:
/// bats, sparks going up and eyes that blink in the dark.
void farmNight(Canvas c, double w, double x0, double clock) {
  if (x0 < 60) return;
  for (var i = 0; i < 16; i++) {
    final f = (clock * (.07 + _hash(i) * .06) + _hash(i + 40)) % 1;
    final x = _hash(i + 80) * (x0 - 12) + math.sin(clock * 1.5 + i) * 6;
    c.drawCircle(
        Offset(i.isEven ? x : w - x, MiniGame.high * (1 - f)),
        1.4 + _hash(i + 20) * 1.8,
        _fill(const Color(0xFFFFB347).withAlpha((210 * (1 - f)).round())));
  }
  for (var i = 0; i < 3; i++) {
    // Each goes to and fro in its own corner of the sky.
    final mid = i == 1 ? w - x0 * .55 : x0 * (i == 0 ? .35 : .7);
    final at = Offset(mid + math.sin(clock * .7 + i * 2) * x0 * .24,
        36 + i * 13 + math.sin(clock * 1.9 + i) * 9);
    final flap = math.sin(clock * 11 + i * 2) * 7;
    final wings = Path()..moveTo(at.dx, at.dy + 5);
    for (final d in const [-1.0, 1.0]) {
      wings
        ..moveTo(at.dx, at.dy - 3)
        ..quadraticBezierTo(
            at.dx + d * 10, at.dy - 9 - flap, at.dx + d * 23, at.dy - flap)
        ..quadraticBezierTo(
            at.dx + d * 14, at.dy - flap * .3, at.dx, at.dy + 6)
        ..close();
    }
    final body = _fill(const Color(0xFF140A1C));
    c.drawPath(wings, body);
    c.drawCircle(at, 6, body);
    for (final d in const [-1.0, 1.0]) {
      c.drawCircle(
          at + Offset(d * 2.4, -1), 1.5, _fill(const Color(0xFFFFE27A)));
    }
  }
  for (var i = 0; i < 4; i++) {
    if ((clock * .45 + _hash(i + 7)) % 1 > .72) continue; // shut
    final x = 14 + _hash(i + 11) * (x0 - 50);
    final at = Offset(x, 384 + _hash(i + 15) * 14);
    for (final d in const [-6.0, 6.0]) {
      c.drawOval(
          Rect.fromCenter(center: at + Offset(d, 0), width: 7, height: 9),
          _fill(const Color(0xFFFFE27A)));
      c.drawCircle(
          at + Offset(d, 1), 1.8, _fill(const Color(0xFF1D1026)));
    }
  }
}

/// The burnt field of the fire fighter: a furrow for each lane, between
/// two fences, which slides under the rider.
void farmLanes(Canvas c, double x0, double lw, int lanes, double slide) {
  const h = MiniGame.high;
  const post = Color(0xFF8A5A3C), edge = Color(0xFF1D1026);
  for (var l = 0; l < lanes; l++) {
    final r = Rect.fromLTWH(x0 + l * lw, 0, lw, h);
    c.drawRect(
        r, _fill(l.isEven ? const Color(0xFF4A2B3E) : const Color(0xFF573347)));
    for (final f in const [.22, .5, .78]) {
      c.drawLine(Offset(r.left + lw * f, 0), Offset(r.left + lw * f, h),
          _line(const Color(0x33200F20), 9));
    }
    // Cracks with the embers showing, and a few things in the soil.
    for (var n = 0; n < 4; n++) {
      final y = (slide + n * 150 + l * 67) % 600 - 60;
      final x = r.left + lw * (.25 + .5 * _hash(l * 7 + n));
      final crack = Path()
        ..moveTo(x - 14, y - 7)
        ..lineTo(x - 4, y + 2)
        ..lineTo(x + 4, y - 4)
        ..lineTo(x + 15, y + 6);
      if ((n + l) % 2 == 0) {
        c.drawPath(crack, _line(const Color(0x44FF7A2E), 8));
        c.drawPath(crack, _line(const Color(0xAAE8743A), 2.4));
      } else {
        // A small skull, more funny than frightening.
        final bone = _fill(const Color(0x77F3E3D0));
        c.drawCircle(Offset(x, y), 10, bone);
        c.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x - 6, y + 8, 12, 7),
                const Radius.circular(3)),
            bone);
        for (final d in const [-4.0, 4.0]) {
          c.drawCircle(Offset(x + d, y), 2.8, _fill(const Color(0xCC2A1526)));
        }
      }
    }
    if (l > 0) {
      c.drawLine(r.topLeft, r.bottomLeft, _line(const Color(0xAA2A1526), 4));
    }
  }
  for (final x in [x0 - 4, x0 + lw * lanes + 4]) {
    c.drawLine(Offset(x, 0), Offset(x, h), _line(edge, 9));
    c.drawLine(Offset(x, 0), Offset(x, h), _line(post, 4));
    for (var y = slide % 60 - 60; y < h + 20; y += 60) {
      final plank = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 13, height: 24),
          const Radius.circular(5));
      c.drawRRect(plank, _fill(post));
      c.drawRRect(plank, _line(edge, 2.5));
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
