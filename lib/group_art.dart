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
