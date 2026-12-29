import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'minigames_extra.dart' show calmLayer;

/// The backgrounds of the minigames that are played together, and of the
/// two that share their file. Each has its own place: a fairground field, a
/// treasure cave, a sea chart... All of them stay pale where the game
/// writes, so its ink can always be read. All of them toned down.
void paintGroupArt(String id, Canvas c, double w) =>
    calmLayer(c, w, () => _paintGroupArt(id, c, w));

void _paintGroupArt(String id, Canvas c, double w) {
  const h = MiniGame.high;
  switch (id) {
    case 'bomb':
      _bomb(c, w, h);
    case 'tug':
      _tug(c, w, h);
    case 'alike':
      _alike(c, w, h);
    case 'thieves':
      _thieves(c, w, h);
    case 'sea':
      _sea(c, w, h);
    case 'draw':
      _draw(c, w, h);
    case 'friend':
      _friend(c, w, h);
    case 'stop':
      _stop(c, w, h);
    default:
      paintPaper(c, Size(w, h));
  }
}

double _hash(num n) {
  final x = math.sin(n * 127.1 + 3) * 43758.5;
  return x - x.floorToDouble();
}

Paint _fill(Color color) => Paint()..color = color;
Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _sky(Canvas c, double w, double h, List<Color> colors) {
  final r = Rect.fromLTWH(0, 0, w, h);
  c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(r));
}

void _cloud(Canvas c, Offset at, double s, Color color) {
  for (final (dx, dy, r) in const [
    (-26.0, 4.0, 16.0), (-6.0, -6.0, 22.0), (18.0, 0.0, 18.0),
    (36.0, 6.0, 12.0) //
  ]) {
    c.drawCircle(at + Offset(dx, dy) * s, r * s, _fill(color));
  }
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(at.dx - 40 * s, at.dy + 2 * s, 88 * s, 16 * s),
          Radius.circular(8 * s)),
      _fill(color));
}

void _starAt(Canvas c, Offset at, double r, Color color) =>
    c.drawPath(starPath(at, r), _fill(color));

// The hot bomb: a workshop wall, sparks in the air and a warning stripe.
void _bomb(Canvas c, double w, double h) {
  _sky(c, w, h, const [Color(0xFFFBEFD3), Color(0xFFF6DDB0)]);
  // Faint bricks.
  final line = _stroke(const Color(0x1F8A4B2A), 2);
  for (var row = 0; row * 30 < h; row++) {
    c.drawLine(Offset(0, row * 30.0), Offset(w, row * 30.0), line);
    for (var x = row.isEven ? 0.0 : 32.0; x < w; x += 64) {
      c.drawLine(Offset(x, row * 30.0), Offset(x, row * 30.0 + 30), line);
    }
  }
  // Sparks, more of them towards the edges.
  for (var i = 0; i < 26; i++) {
    final side = i.isEven ? _hash(i) * .16 : 1 - _hash(i) * .16;
    final at = Offset(side * w, 210 + _hash(i + 40) * 190);
    _starAt(c, at, 4 + _hash(i + 80) * 7,
        (i % 3 == 0 ? Vint.red : Vint.mustard).withAlpha(150));
  }
  // The stripe that says "careful".
  final top = h - 26;
  c.drawRect(Rect.fromLTWH(0, top, w, 26), _fill(Vint.mustard));
  for (var x = -30.0; x < w; x += 36) {
    c.drawPath(
        Path()
          ..moveTo(x, h)
          ..lineTo(x + 18, h)
          ..lineTo(x + 44, top)
          ..lineTo(x + 26, top)
          ..close(),
        _fill(Vint.ink));
  }
  c.drawLine(Offset(0, top), Offset(w, top), _stroke(Vint.ink, 3));
}

// Tug of war: a village green on a sunny day.
void _tug(Canvas c, double w, double h) {
  const ground = 238.0;
  _sky(c, w, ground, const [Color(0xFFBFE6F7), Color(0xFFEFF8E6)]);
  c.drawCircle(Offset(w * .9, 52), 30, _fill(const Color(0xFFFFE08A)));
  c.drawCircle(Offset(w * .9, 52), 40, _fill(const Color(0x44FFE08A)));
  _cloud(c, Offset(w * .14, 64), 1, Colors.white);
  _cloud(c, Offset(w * .7, 40), .8, Colors.white);
  // Hills, and the woods on them.
  final hills = Path()..moveTo(0, ground);
  for (var x = 0.0; x <= w + 20; x += 20) {
    hills.lineTo(
        x, ground - 46 - 22 * math.sin(x * .009) - 10 * math.sin(x * .023));
  }
  hills
    ..lineTo(w + 20, ground)
    ..close();
  c.drawPath(hills, _fill(const Color(0xFFA9D48A)));
  for (var i = 0; i < 16; i++) {
    final x = _hash(i) * w;
    final y = ground - 40 - 22 * math.sin(x * .009) - 10 * math.sin(x * .023);
    c.drawRect(
        Rect.fromLTWH(x - 2, y - 4, 4, 14), _fill(const Color(0xFF8A5A3A)));
    c.drawCircle(Offset(x, y - 10), 9 + _hash(i + 9) * 5,
        _fill(const Color(0xFF5FA860)));
  }
  // The mown grass, in stripes, and daisies.
  c.drawRect(
      Rect.fromLTWH(0, ground, w, h - ground), _fill(const Color(0xFF6BA85A)));
  for (var x = 0.0; x < w; x += 120) {
    c.drawRect(Rect.fromLTWH(x, ground, 60, h - ground),
        _fill(const Color(0x1AFFFFFF)));
  }
  for (var i = 0; i < 40; i++) {
    final at = Offset(
        _hash(i + 300) * w, ground + 18 + _hash(i + 340) * (h - ground - 26));
    // Not where the beat and its two arrows are.
    if ((at.dy - 328).abs() < 52 && (at.dx - w / 2).abs() < 250) continue;
    c.drawCircle(at, 4, _fill(Colors.white));
    c.drawCircle(at, 1.6, _fill(Vint.mustard));
  }
  c.drawLine(const Offset(0, ground), Offset(w, ground), _stroke(Vint.ink, 3));
}

// Think alike: two soft halves and big question marks.
void _alike(Canvas c, double w, double h) {
  _sky(c, w, h, const [Color(0xFFFFF1DE), Color(0xFFF9E3C6)]);
  c.drawPath(
      Path()
        ..moveTo(w / 2 + 60, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h)
        ..lineTo(w / 2 - 60, h)
        ..close(),
      _fill(const Color(0x33A6D3C4)));
  for (var i = 0; i < 14; i++) {
    final at = Offset(_hash(i) * w, 250 + _hash(i + 20) * 170);
    final size = 34 + _hash(i + 60) * 50;
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate((_hash(i + 90) - .5) * .8);
    label(c, '?', Offset.zero, size,
        (i.isEven ? Vint.mustard : Vint.blue).withAlpha(34));
    c.restore();
  }
  // Thought bubbles in the corners.
  for (final (x, flip) in [(34.0, 1.0), (w - 34, -1.0)]) {
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(x + flip * i * 16, h - 30 - i * 20), 5.0 + i * 4,
          _fill(const Color(0x55FFFFFF)));
      c.drawCircle(Offset(x + flip * i * 16, h - 30 - i * 20), 5.0 + i * 4,
          _stroke(Vint.inkSoft.withAlpha(90), 1.5));
    }
  }
}

// Treasure thieves: a cave of stone, torches and gold on the floor.
void _thieves(Canvas c, double w, double h) {
  _sky(c, w, h, const [Color(0xFFF4E3C2), Color(0xFFE9D0A2)]);
  // Stones of the wall.
  final joint = _stroke(const Color(0x2A6B4A2A), 2.5);
  for (var row = 0; row * 44 < h; row++) {
    for (var x = (row.isEven ? -20.0 : -64.0); x < w; x += 88) {
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x + 3, row * 44.0 + 3, 82, 38),
              const Radius.circular(9)),
          joint);
    }
  }
  // The floor, and what the thieves left on it.
  c.drawRect(Rect.fromLTWH(0, h - 30, w, 30), _fill(const Color(0xFFCBA873)));
  c.drawLine(Offset(0, h - 30), Offset(w, h - 30), _stroke(Vint.ink, 3));
  for (final (from, to) in [(0.0, .2), (.8, 1.0)]) {
    for (var i = 0; i < 16; i++) {
      final x = (from + (to - from) * _hash(i + from * 50)) * w;
      final y = h -
          30 -
          _hash(i + 70) * 16 * (1 - (2 * _hash(i + from * 50) - 1).abs());
      c.drawOval(
          Rect.fromCenter(center: Offset(x, y + 2), width: 20, height: 9),
          _fill(Vint.ink));
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 20, height: 9),
          _fill(Vint.mustard));
      c.drawOval(
          Rect.fromCenter(center: Offset(x - 3, y - 1), width: 7, height: 3),
          _fill(const Color(0x99FFFFFF)));
    }
  }
  // Torches on the wall.
  for (final x in [26.0, w - 26]) {
    c.drawRect(
        Rect.fromLTWH(x - 4, 362, 8, 46), _fill(const Color(0xFF8A5A3A)));
    c.drawRect(Rect.fromLTWH(x - 4, 362, 8, 46), _stroke(Vint.ink, 2));
    c.drawCircle(Offset(x, 346), 30, _fill(const Color(0x33FFB347)));
    c.drawPath(
        Path()
          ..moveTo(x - 11, 362)
          ..quadraticBezierTo(x - 14, 342, x, 324)
          ..quadraticBezierTo(x + 14, 342, x + 11, 362)
          ..close(),
        _fill(Vint.red));
    c.drawPath(
        Path()
          ..moveTo(x - 6, 362)
          ..quadraticBezierTo(x - 7, 350, x, 338)
          ..quadraticBezierTo(x + 7, 350, x + 6, 362)
          ..close(),
        _fill(Vint.mustard));
  }
}

// Hit and sunk: a sea chart, with its rope, its waves and its compass.
void _sea(Canvas c, double w, double h) {
  _sky(c, w, h, const [Color(0xFFF7EBCF), Color(0xFFEAD9B0)]);
  // The lines of a chart.
  final grid = _stroke(const Color(0x1A2F5F7F), 1.5);
  for (var x = 0.0; x < w; x += 48) {
    c.drawLine(Offset(x, 0), Offset(x, h), grid);
  }
  for (var y = 0.0; y < h; y += 48) {
    c.drawLine(Offset(0, y), Offset(w, y), grid);
  }
  // Waves along the bottom.
  for (var row = 0; row < 2; row++) {
    final wave = Path()..moveTo(-20, h - 14 - row * 12);
    for (var x = -20.0; x < w + 30; x += 30) {
      wave.quadraticBezierTo(
          x + 7.5, h - 22 - row * 12, x + 15, h - 14 - row * 12);
      wave.quadraticBezierTo(
          x + 22.5, h - 6 - row * 12, x + 30, h - 14 - row * 12);
    }
    c.drawPath(wave, _stroke(Vint.blue.withAlpha(row == 0 ? 120 : 60), 3));
  }
  // A rope all round.
  final rope = Rect.fromLTWH(5, 5, w - 10, h - 10);
  c.drawRRect(RRect.fromRectAndRadius(rope, const Radius.circular(14)),
      _stroke(const Color(0xFFB98B4E), 6));
  final twist = _stroke(const Color(0xFF8A6231), 1.6);
  for (var x = 14.0; x < w - 10; x += 12) {
    c.drawLine(Offset(x, 2.5), Offset(x + 5, 7.5), twist);
    c.drawLine(Offset(x, h - 7.5), Offset(x + 5, h - 2.5), twist);
  }
  for (var y = 14.0; y < h - 10; y += 12) {
    c.drawLine(Offset(2.5, y + 5), Offset(7.5, y), twist);
    c.drawLine(Offset(w - 7.5, y + 5), Offset(w - 2.5, y), twist);
  }
}

// Draw it! An artist's table: wood, splashes of paint and pencils.
void _draw(Canvas c, double w, double h) {
  _sky(c, w, h, const [Color(0xFFF6E6C8), Color(0xFFEFD9B2)]);
  // Planks.
  final gap = _stroke(const Color(0x226B4A2A), 2);
  for (var y = 0.0; y < h; y += 56) {
    c.drawLine(Offset(0, y), Offset(w, y), gap);
    for (var i = 0; i < 5; i++) {
      final x = _hash(y + i) * w;
      c.drawLine(
          Offset(x, y + 14 + _hash(i + y) * 30),
          Offset(x + 30 + _hash(i) * 50, y + 14 + _hash(i + y) * 30),
          _stroke(const Color(0x146B4A2A), 2));
    }
  }
  // Splashes of paint in the corners.
  const paints = [Vint.red, Vint.blue, Vint.mustard, Vint.green];
  for (var i = 0; i < 4; i++) {
    final at = Offset(i.isEven ? 30.0 : w - 30, i < 2 ? 34.0 : h - 34);
    for (var k = 0; k < 7; k++) {
      final a = k * 0.9 + i;
      c.drawCircle(
          at + Offset(math.cos(a), math.sin(a)) * (14 + _hash(k + i * 9) * 22),
          4 + _hash(k * 3 + i) * 9,
          _fill(paints[i].withAlpha(120)));
    }
    c.drawCircle(at, 17, _fill(paints[i].withAlpha(150)));
  }
}

// Find your friend: a park, with its sky, its trees and its flowers.
void _friend(Canvas c, double w, double h) {
  const ground = 122.0;
  _sky(c, w, ground, const [Color(0xFFBFE6F7), Color(0xFFF2F8E4)]);
  _cloud(c, Offset(w * .08, 40), .8, Colors.white);
  _cloud(c, Offset(w * .93, 54), .9, Colors.white);
  // Trees behind the fence.
  for (var i = 0; i < 12; i++) {
    final x = (i + .5 + (_hash(i) - .5) * .5) / 12 * w;
    final s = .8 + _hash(i + 30) * .5;
    c.drawRect(Rect.fromLTWH(x - 3 * s, ground - 26 * s, 6 * s, 26 * s),
        _fill(const Color(0xFF8A5A3A)));
    c.drawCircle(
        Offset(x, ground - 40 * s), 20 * s, _fill(const Color(0xFF6FAE62)));
    c.drawCircle(Offset(x - 6 * s, ground - 46 * s), 8 * s,
        _fill(const Color(0x33FFFFFF)));
  }
  c.drawRect(
      Rect.fromLTWH(0, ground, w, h - ground), _fill(const Color(0xFFBFCB93)));
  // Paths of lighter grass, flowers and a fence along the back.
  for (var i = 0; i < 5; i++) {
    c.drawOval(
        Rect.fromCenter(
            center: Offset(_hash(i + 5) * w, ground + 60 + _hash(i + 11) * 220),
            width: 220 + _hash(i) * 160,
            height: 46),
        _fill(const Color(0x22FFFFFF)));
  }
  for (var i = 0; i < 46; i++) {
    final at = Offset(
        _hash(i + 100) * w, ground + 16 + _hash(i + 140) * (h - ground - 22));
    c.drawCircle(
        at,
        3.4,
        _fill(
            const [Colors.white, Color(0xFFF3A6B8), Color(0xFFFFE08A)][i % 3]));
    c.drawCircle(at, 1.3, _fill(const Color(0xFFD98C2B)));
  }
  for (var x = 6.0; x < w; x += 26) {
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, ground - 16, 8, 20), const Radius.circular(3)),
        _fill(const Color(0xFFFFF8E7)));
  }
  c.drawRect(
      Rect.fromLTWH(0, ground - 10, w, 4), _fill(const Color(0xFFFFF8E7)));
  c.drawLine(const Offset(0, ground), Offset(w, ground), _stroke(Vint.ink, 3));
}

// Stop the clock: a clockmaker's wall, rays behind the watch and gears.
void _stop(Canvas c, double w, double h) {
  _sky(c, w, h, const [Color(0xFFFBF0D6), Color(0xFFF3DFB6)]);
  final mid = Offset(w / 2, 232);
  for (var i = 0; i < 24; i += 2) {
    final a = i * math.pi / 12, b = (i + 1) * math.pi / 12;
    c.drawPath(
        Path()
          ..moveTo(mid.dx, mid.dy)
          ..lineTo(mid.dx + math.cos(a) * 900, mid.dy + math.sin(a) * 900)
          ..lineTo(mid.dx + math.cos(b) * 900, mid.dy + math.sin(b) * 900)
          ..close(),
        _fill(const Color(0x18D9A441)));
  }
  void gear(Offset at, double r, int teeth, Color color) {
    final p = Path();
    for (var i = 0; i < teeth * 2; i++) {
      final a = i * math.pi / teeth;
      final d = i.isEven ? r : r * .8;
      for (final da in [-.12, .12]) {
        final q = at + Offset(math.cos(a + da), math.sin(a + da)) * d;
        i == 0 && da < 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
    }
    p.close();
    c.drawPath(p, _fill(color));
    c.drawCircle(at, r * .34, _fill(const Color(0xFFF7E8C6)));
  }

  gear(const Offset(46, 404), 54, 10, const Color(0x55B98B4E));
  gear(const Offset(118, 432), 30, 8, const Color(0x558A6F58));
  gear(Offset(w - 50, 60), 48, 10, const Color(0x55B98B4E));
  gear(Offset(w - 112, 28), 26, 8, const Color(0x558A6F58));
  gear(Offset(w - 34, 420), 34, 8, const Color(0x44B5442E));
  gear(const Offset(30, 46), 30, 8, const Color(0x44B5442E));
}
