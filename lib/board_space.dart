// The board out in space: the same path as the meadow of board_scene.dart,
// but every square is a little planet on an orbit of light, from the Earth
// to a golden sun, around three worlds that turn in the middle.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'board_scene.dart';
import 'minigames.dart';
import 'party.dart';
import 'space.dart';

double _hash(num n) {
  final x = math.sin(n * 91.7 + 13) * 43758.5;
  return x - x.floorToDouble();
}

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// What the little planets are made of.
const _worlds = [
  Color(0xFFB9B4D6), // moon rock
  Color(0xFFE08A5B), // rust
  Color(0xFF6FCFC0), // sea green
  Color(0xFFE7C36A), // sand
  Color(0xFFB48CE8), // violet
  Color(0xFF7FB3F0), // ice
  Color(0xFFF29BB5), // rose
];

ui.Image? _kept;
Object? _keptFor;
BoardLayout? _layout;

/// The whole board. What does not move is painted once and kept as an
/// image, see-through enough for the galaxy behind to drift past; the three
/// worlds, the comet and the twinkles are drawn on every frame.
BoardLayout paintSpaceBoard(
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
  if (l.wheel > 24) _paintWorlds(c, l, clock);
  _twinkles(c, l, clock);
  return l;
}

// ------------------------------------------------------------- what is still

void _paintStill(Canvas c, BoardLayout l, String start, String end) {
  final size = l.size, step = l.step;
  final all = (Offset.zero & size).deflate(3);
  final sheet = RRect.fromRectAndRadius(all, Radius.circular(step * .32));
  c.save();
  c.clipRRect(sheet);
  // A window onto deeper space: dark, but the galaxy shows through.
  c.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xD9080720), Color(0xCC1B0F3F), Color(0xD90A1233)],
        ).createShader(all));
  const clouds = [Color(0xFF7B3FD0), Color(0xFF1F8FA8), Color(0xFFD0468F)];
  for (var i = 0; i < 3; i++) {
    final at =
        Offset(size.width * (.2 + .3 * i), size.height * (.35 + .25 * (i % 2)));
    final r = size.shortestSide * .5;
    c.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
                  colors: [clouds[i].withAlpha(60), clouds[i].withAlpha(0)])
              .createShader(Rect.fromCircle(center: at, radius: r)));
  }
  for (var i = 0; i < 150; i++) {
    c.drawCircle(
        Offset(_hash(i) * size.width, _hash(i + 300) * size.height),
        .5 + _hash(i + 77) * 1.2,
        _fill(Space.star.withAlpha(60 + (_hash(i + 9) * 150).round())));
  }

  // The orbit the planets are strung along: a soft glow and a dotted line.
  final trail = Path()..addPolygon(l.stones, false);
  c.drawPath(trail, _line(Space.aqua.withAlpha(22), step * .62));
  c.drawPath(trail, _line(Space.aqua.withAlpha(40), step * .2));
  for (final m in trail.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += step * .16) {
      c.drawPath(m.extractPath(d, d + step * .05),
          _line(Space.star.withAlpha(170), step * .035));
    }
  }

  for (var i = 0; i < boardSquares; i++) {
    _planet(c, l, i, start, end);
  }
  c.restore();
  // The edge of the window: dark metal with a thread of light.
  c.drawRRect(sheet, _line(const Color(0xFF1A1540), 6));
  c.drawRRect(sheet.deflate(3.5), _line(Space.aqua.withAlpha(150), 1.6));
}

/// Text that reads on any planet: light, with a dark edge behind it.
void _mark(Canvas c, String s, Offset at, double size,
    {Color color = Colors.white, double? maxWidth}) {
  for (final d in const [Offset(0, 1.6), Offset(1.2, 0), Offset(-1.2, 0)]) {
    label(c, s, at + d * (size / 18), size, const Color(0xCC0B0A26),
        maxWidth: maxWidth);
  }
  label(c, s, at, size, color, maxWidth: maxWidth);
}

void _ball(Canvas c, Offset at, double r, Color base) {
  c.drawCircle(
      at,
      r * 1.45,
      Paint()
        ..shader = RadialGradient(
                colors: [base.withAlpha(90), base.withAlpha(0)],
                stops: const [.6, 1])
            .createShader(Rect.fromCircle(center: at, radius: r * 1.45)));
  c.drawCircle(
      at,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          radius: 1,
          colors: [
            Color.lerp(base, Colors.white, .55)!,
            base,
            Color.lerp(base, Space.night, .55)!,
          ],
          stops: const [0, .5, 1],
        ).createShader(Rect.fromCircle(center: at, radius: r)));
}

/// The night side, and a thin lit edge.
void _shade(Canvas c, Offset at, double r) {
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: r)));
  c.drawCircle(
      at + Offset(r * .55, r * .5), r * 1.05, _fill(const Color(0x55060518)));
  c.restore();
  c.drawCircle(at, r, _line(const Color(0xAA0B0A26), math.max(1, r * .06)));
}

void _planet(Canvas c, BoardLayout l, int i, String start, String end) {
  final last = i == boardSquares - 1, first = i == 0;
  final at = l.stones[i];
  final r = l.step *
      (last
          ? .7
          : first
              ? .54
              : .42);
  if (last) {
    // The sun at the end of the journey.
    final rays = Path();
    for (var k = 0; k < 24; k++) {
      final a = k * math.pi / 12;
      final d = k.isEven ? r * 1.28 : r * .98;
      final o = at + Offset(math.cos(a), math.sin(a)) * d;
      k == 0 ? rays.moveTo(o.dx, o.dy) : rays.lineTo(o.dx, o.dy);
    }
    c.drawCircle(
        at,
        r * 1.9,
        Paint()
          ..shader = RadialGradient(
                  colors: [Space.gold.withAlpha(120), Space.gold.withAlpha(0)])
              .createShader(Rect.fromCircle(center: at, radius: r * 1.9)));
    c.drawPath(rays..close(), _fill(const Color(0xFFF2A33C)));
    c.drawCircle(
        at,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.3, -.4),
            colors: [Color(0xFFFFF6DC), Space.gold, Color(0xFFF2A33C)],
            stops: [0, .6, 1],
          ).createShader(Rect.fromCircle(center: at, radius: r)));
    c.drawCircle(at, r, _line(const Color(0xFFB9791F), r * .05));
    c.drawPath(starPath(at + Offset(0, -r * .5), r * .2),
        _fill(const Color(0xFFB9791F)));
    label(c, end, at + Offset(0, r * .14), r * .4, Vint.ink, maxWidth: r * 1.8);
    return;
  }
  if (first) {
    // Home: seas, land and a wisp of cloud.
    _ball(c, at, r, const Color(0xFF3F8FD0));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: r)));
    for (var k = 0; k < 4; k++) {
      final o = at + Offset(_hash(k + 3) - .5, _hash(k + 8) - .5) * (r * 1.5);
      c.drawOval(
          Rect.fromCenter(
              center: o, width: r * (.6 + _hash(k) * .5), height: r * .45),
          _fill(const Color(0xCC5FB36A)));
    }
    for (var k = 0; k < 3; k++) {
      c.drawOval(
          Rect.fromCenter(
              center: at + Offset((_hash(k + 20) - .5) * r, (k - 1) * r * .55),
              width: r * .9,
              height: r * .13),
          _fill(const Color(0x99FFFFFF)));
    }
    c.restore();
    _shade(c, at, r);
    _mark(c, start, at - Offset(0, r * .08), r * .4, maxWidth: r * 1.9);
    final y = at.dy + r * .42;
    c.drawPath(
        Path()
          ..moveTo(at.dx - r * .32, y)
          ..lineTo(at.dx + r * .32, y)
          ..moveTo(at.dx + r * .14, y - r * .16)
          ..lineTo(at.dx + r * .32, y)
          ..lineTo(at.dx + r * .14, y + r * .16),
        _line(Space.gold, r * .1));
    return;
  }

  final base =
      _worlds[(_hash(i + 5) * _worlds.length).floor() % _worlds.length];
  final ringed = i % 6 == 4;
  final ring = Rect.fromCenter(center: at, width: r * 3, height: r * .8);
  if (ringed) {
    c.drawOval(ring,
        _line(Color.lerp(base, Colors.white, .5)!.withAlpha(200), r * .13));
  }
  _ball(c, at, r, base);
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: r)));
  final dark = Color.lerp(base, Space.night, .35)!.withAlpha(150);
  final light = Color.lerp(base, Colors.white, .45)!.withAlpha(140);
  switch (i % 3) {
    case 0: // craters
      for (var k = 0; k < 4; k++) {
        final o = at +
            Offset(_hash(i * 7 + k) - .5, _hash(i * 11 + k) - .5) * (r * 1.5);
        final q = r * (.12 + _hash(i + k) * .12);
        c.drawCircle(o + Offset(q * .15, q * .15), q, _fill(light));
        c.drawCircle(o, q, _fill(dark));
      }
    case 1: // bands of cloud
      for (var k = -2; k <= 2; k++) {
        c.drawOval(
            Rect.fromCenter(
                center:
                    at + Offset(0, k * r * .42 + (_hash(i + k) - .5) * r * .1),
                width: r * 2.4,
                height: r * .17),
            _fill(k.isEven ? light : dark));
      }
    default: // seas and land
      for (var k = 0; k < 3; k++) {
        final o = at +
            Offset(_hash(i * 5 + k) - .5, _hash(i * 13 + k) - .5) * (r * 1.4);
        c.drawOval(
            Rect.fromCenter(
                center: o,
                width: r * (.5 + _hash(i + k) * .6),
                height: r * .42),
            _fill(k == 0 ? light : dark));
      }
  }
  c.restore();
  _shade(c, at, r);
  if (ringed) {
    // The near half of the ring, in front of the planet.
    c.drawArc(ring, 0, math.pi, false,
        _line(Color.lerp(base, Colors.white, .6)!, r * .13));
  }
  _mark(c, '$i', at, r * .78);
}

// ---------------------------------------------------------------- what moves

void _paintWorlds(Canvas c, BoardLayout l, double clock) {
  final r = l.wheel * .78;

  // On the left, a giant with rings that sway, and a moon going round it.
  var at = l.wheels[0];
  final ring =
      Rect.fromCenter(center: Offset.zero, width: r * 3.1, height: r * .8);
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(-.35 + math.sin(clock * .35) * .06);
  c.drawOval(ring, _line(const Color(0xCCF1DDA8), r * .16));
  c.drawOval(ring.deflate(r * .13), _line(const Color(0x88C9A468), r * .06));
  c.restore();
  _ball(c, at, r, const Color(0xFFE7C36A));
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: r)));
  for (var k = -3; k <= 3; k++) {
    c.drawOval(
        Rect.fromCenter(
            center: at + Offset(math.sin(clock * .2 + k) * r * .1, k * r * .3),
            width: r * 2.6,
            height: r * .14),
        _fill(k.isEven ? const Color(0x88C98A45) : const Color(0x77FFF2C8)));
  }
  c.restore();
  _shade(c, at, r);
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(-.35 + math.sin(clock * .35) * .06);
  c.drawArc(ring, 0, math.pi, false, _line(const Color(0xFFF1DDA8), r * .16));
  c.restore();
  final a = clock * .7;
  final moon =
      at + Offset(math.cos(a) * r * 1.9, math.sin(a) * r * .55 - r * .2);
  _ball(c, moon, r * .17, Space.moon);

  // In the middle, the landing pad where the die comes down.
  at = l.wheels[1];
  final pad = l.wheel * .98;
  c.drawCircle(
      at,
      pad * 1.25,
      Paint()
        ..shader = RadialGradient(
                colors: [Space.aqua.withAlpha(70), Space.aqua.withAlpha(0)],
                stops: const [.6, 1])
            .createShader(Rect.fromCircle(center: at, radius: pad * 1.25)));
  c.drawCircle(at, pad, _fill(const Color(0xFF1D1A4A)));
  c.drawCircle(at, pad, _line(Space.aqua, pad * .05));
  c.drawCircle(at, pad * .78, _line(Space.aqua.withAlpha(110), pad * .02));
  for (var k = 0; k < 16; k++) {
    final b = k * math.pi / 8;
    final on = (k + (clock * 4).floor()) % 4 == 0;
    c.drawCircle(at + Offset(math.cos(b), math.sin(b)) * pad * .89, pad * .04,
        _fill(on ? Space.gold : Space.gold.withAlpha(70)));
  }
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(clock * .25);
  for (var k = 0; k < 4; k++) {
    c.rotate(math.pi / 2);
    c.drawLine(Offset(pad * .5, 0), Offset(pad * .74, 0),
        _line(Space.aqua.withAlpha(150), pad * .03));
  }
  c.restore();

  // On the right, a violet moon with its craters, a flag and a satellite.
  at = l.wheels[2];
  _ball(c, at, r, const Color(0xFFB48CE8));
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: r)));
  for (var k = 0; k < 7; k++) {
    final o = at +
        Offset(_hash(k + 40) - .5, _hash(k + 50) - .5) * (r * 1.6) +
        Offset(math.sin(clock * .15) * r * .05, 0);
    final q = r * (.08 + _hash(k + 60) * .14);
    c.drawCircle(
        o + Offset(q * .15, q * .15), q, _fill(const Color(0x88E6D6FF)));
    c.drawCircle(o, q, _fill(const Color(0x995B3F9A)));
  }
  c.restore();
  _shade(c, at, r);
  final pole = at + Offset(-r * .2, -r * .96);
  c.drawLine(pole, pole - Offset(0, r * .5), _line(Space.star, r * .035));
  final wave = math.sin(clock * 3) * r * .04;
  c.drawPath(
      Path()
        ..moveTo(pole.dx, pole.dy - r * .5)
        ..lineTo(pole.dx + r * .34, pole.dy - r * .42 + wave)
        ..lineTo(pole.dx, pole.dy - r * .3)
        ..close(),
      _fill(Space.pink));
  final b = -clock * .9;
  final sat = at + Offset(math.cos(b) * r * 1.6, math.sin(b) * r * .9);
  c.save();
  c.translate(sat.dx, sat.dy);
  c.rotate(b + math.pi / 2);
  final s = r * .1;
  for (final x in [-2.6, 1.2]) {
    c.drawRect(Rect.fromLTWH(x * s, -s * .5, s * 1.4, s), _fill(Space.aqua));
  }
  c.drawRect(
      Rect.fromCenter(center: Offset.zero, width: s * 1.5, height: s * 1.5),
      _fill(Space.star));
  c.restore();
}

/// Stars that glint here and there, and a comet that crosses now and then.
void _twinkles(Canvas c, BoardLayout l, double clock) {
  final size = l.size;
  for (var i = 0; i < 14; i++) {
    final glow = math.sin(clock * (1.2 + _hash(i + 1) * 2) + i * 2.1);
    if (glow < .2) continue;
    final at = Offset(size.width * (.06 + _hash(i + 200) * .88),
        size.height * (.08 + _hash(i + 230) * .84));
    final r = l.step * .09 * glow;
    final p = Path();
    for (var k = 0; k < 8; k++) {
      final a = k * math.pi / 4;
      final o =
          at + Offset(math.cos(a), math.sin(a)) * (k.isEven ? r : r * .25);
      k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    c.drawPath(p..close(), _fill(Space.star.withAlpha((230 * glow).round())));
  }
  const every = 7.0;
  final n = (clock / every).floor();
  final f = clock / every - n;
  if (f < .22 && l.wheel > 24) {
    final t = f / .22;
    final from = Offset(size.width * (.3 + _hash(n) * .6), size.height * .2);
    final head = from + Offset(-size.width * .22, size.height * .16) * t;
    final tail = head + Offset(size.width * .06, -size.height * .045);
    c.drawLine(
        tail,
        head,
        Paint()
          ..shader = LinearGradient(colors: [
            Space.aqua.withAlpha(0),
            Space.aqua.withAlpha((255 * (1 - t)).round())
          ]).createShader(Rect.fromPoints(tail, head))
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
  }
}
