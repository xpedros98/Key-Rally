import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart' show label;

/// The colours of the first screens: deep space.
class Space {
  static const night = Color(0xFF0B0A26);
  static const violet = Color(0xFF2A1458);
  static const star = Color(0xFFFFF6DC);
  static const gold = Color(0xFFFFD27A);
  static const aqua = Color(0xFF6FE7E0);
  static const pink = Color(0xFFFF8FC7);
  static const moon = Color(0xFFB9B4D6);
  static const moonDark = Color(0xFF8E88B4);
}

double _hash(num n) {
  final x = math.sin(n * 127.1 + 3) * 43758.5;
  return x - x.floorToDouble();
}

Path _spark(Offset at, double r) {
  final p = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    final d = i.isEven ? r : r * .28;
    final o = at + Offset(math.cos(a), math.sin(a)) * d;
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// The sky of the galaxy at [clock] seconds: glowing clouds, stars that
/// drift and twinkle, a few that float close by, and now and then a
/// shooting star.
void paintGalaxy(Canvas c, Size s, double clock) {
  final all = Offset.zero & s;
  c.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Space.night, Space.violet, Color(0xFF10163F)],
        ).createShader(all));

  // Clouds of colour that breathe and wander.
  const clouds = [Color(0xFF7B3FD0), Color(0xFF1F8FA8), Color(0xFFD0468F)];
  for (var i = 0; i < 3; i++) {
    final at = Offset(
        s.width * (.2 + .3 * i + .06 * math.sin(clock * .11 + i * 2)),
        s.height * (.3 + .2 * (i % 2) + .08 * math.cos(clock * .09 + i)));
    final r = s.shortestSide * (.55 + .08 * math.sin(clock * .2 + i));
    c.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            clouds[i].withAlpha(105),
            clouds[i].withAlpha(0),
          ]).createShader(Rect.fromCircle(center: at, radius: r)));
  }

  // Far stars: three layers, the nearer the faster and the brighter.
  final dot = Paint();
  for (var i = 0; i < 170; i++) {
    final depth = 1 + i % 3;
    final x = (_hash(i) * s.width - clock * depth * 5) % s.width;
    final y =
        (_hash(i + 500) * s.height + math.sin(clock * .4 + i) * depth * 2) %
            s.height;
    final twinkle = .45 + .55 * math.sin(clock * (1 + _hash(i + 90) * 2.5) + i);
    dot.color = Space.star.withAlpha((60 + 170 * twinkle * depth / 3).round());
    c.drawCircle(Offset(x, y), .5 + depth * .55, dot);
  }

  // Stars that float close by, slowly turning.
  const near = [Space.gold, Space.aqua, Space.pink, Space.star];
  for (var i = 0; i < 16; i++) {
    final speed = 9 + _hash(i + 40) * 16;
    final x = (_hash(i + 10) * (s.width + 80) - clock * speed) % (s.width + 80);
    final y = _hash(i + 20) * s.height +
        math.sin(clock * (.5 + _hash(i + 30)) + i) * 22;
    final r = 6 + _hash(i + 60) * 9;
    final at = Offset(x - 40, y);
    final glow = .6 + .4 * math.sin(clock * 2 + i * 1.7);
    final colour = near[i % near.length];
    c.drawCircle(
        at,
        r * 2.2,
        Paint()
          ..shader = RadialGradient(colors: [
            colour.withAlpha((90 * glow).round()),
            colour.withAlpha(0),
          ]).createShader(Rect.fromCircle(center: at, radius: r * 2.2)));
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(clock * (.3 + _hash(i + 70) * .5) * (i.isEven ? 1 : -1));
    c.drawPath(
        _spark(Offset.zero, r * (.8 + .2 * glow)), Paint()..color = colour);
    c.restore();
  }

  // A shooting star every few seconds, never from the same place.
  const every = 3.6;
  final n = (clock / every).floor();
  final f = clock / every - n;
  if (f < .28) {
    final t = f / .28;
    final from =
        Offset(s.width * (.15 + _hash(n) * .8), s.height * _hash(n + 7) * .45);
    final head = from + Offset(-s.width * .3, s.height * .22) * t;
    final tail = head + Offset(s.width * .09, -s.height * .066) * (1 - t * .5);
    c.drawLine(
        tail,
        head,
        Paint()
          ..shader = LinearGradient(colors: [
            Space.star.withAlpha(0),
            Space.star.withAlpha((255 * (1 - t)).round()),
          ]).createShader(Rect.fromPoints(tail, head))
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    c.drawCircle(head, 3.5,
        Paint()..color = Space.star.withAlpha((255 * (1 - t)).round()));
  }
}

/// The galaxy behind the first screens. [frame] makes it move; without it
/// the sky stands still.
class GalaxyPainter extends CustomPainter {
  GalaxyPainter([this.frame]) : super(repaint: frame);
  final ValueNotifier<int>? frame;

  @override
  void paint(Canvas c, Size size) =>
      paintGalaxy(c, size, (frame?.value ?? 0) / 60);

  @override
  bool shouldRepaint(GalaxyPainter old) => old.frame != frame;
}

/// Something in the dinosaur's way: a rock on the ground, or a comet that
/// flies over the head of whoever stays down.
class Hurdle {
  Hurdle(this.x, this.width, this.height, {this.fly = 0});
  double x;
  final double width, height;

  /// How high off the ground it flies; 0 for a rock.
  final double fly;
  bool passed = false;
}

/// Something to do in the waiting room: a little dinosaur in a space suit
/// runs across a moon and jumps the rocks. Space (or the up arrow) jumps,
/// and once more in the air for a second jump. Only for fun: no points go
/// to any team.
class DinoRun {
  DinoRun({math.Random? random}) : _rnd = random ?? math.Random();
  final math.Random _rnd;

  /// The drawing is laid out 300 high; the width follows the screen.
  static const high = 300.0, floor = 246.0, me = 120.0, tall = 62.0;

  double clock = 0;
  double y = 0, vy = 0; // height above the ground
  int jumps = 0; // jumps since the last landing
  double travelled = 0;
  double crashed = 0; // seconds since the crash; 0 while running
  double puff = 0; // the jet's flame after the second jump
  int best = 0;
  final hurdles = <Hurdle>[];
  double _gap = 520;

  bool get down => crashed > 0;
  int get score => (travelled / 12).floor();
  double get speed => math.min(560, 270 + travelled * .012);

  void tick(double dt) {
    clock += dt;
    puff = math.max(0, puff - dt);
    if (down) {
      crashed += dt;
      vy -= 900 * dt;
      y = math.max(0, y + vy * dt);
      return;
    }
    final v = speed;
    travelled += v * dt;
    vy -= 1150 * dt; // the moon pulls gently
    y = math.max(0, y + vy * dt);
    if (y == 0) {
      vy = 0;
      jumps = 0;
    }
    _gap -= v * dt;
    if (_gap <= 0) {
      final comet = score > 120 && _rnd.nextInt(5) == 0;
      // A comet flies faster than the ground rolls, so it starts further
      // away: it must not arrive while the jump over the last rock lasts.
      hurdles.add(comet
          ? Hurdle(1400 + v * .9, 46, 24,
              fly: tall + 22 + _rnd.nextDouble() * 14)
          : Hurdle(
              1400, 26 + _rnd.nextDouble() * 22, 26 + _rnd.nextDouble() * 26));
      _gap = v * (comet ? 1.9 : .95 + _rnd.nextDouble() * .9);
    }
    for (final h in hurdles) {
      h.x -= v * dt * (h.fly > 0 ? 1.25 : 1);
      final over = h.x < me + 20 && h.x + h.width > me - 18;
      final touch = h.fly > 0
          ? y + tall > h.fly + 4 && y < h.fly + h.height - 4
          : y < h.height - 7;
      if (over && touch) {
        crashed = .001;
        vy = 260;
        best = math.max(best, score);
        return;
      }
    }
    hurdles.removeWhere((h) => h.x < -80);
  }

  /// Space or the up arrow: a jump, a second one in the air, or, after a
  /// crash, a new run.
  void jump() {
    if (down) {
      if (crashed > .5) _again();
      return;
    }
    if (jumps >= 2) return;
    vy = jumps == 0 ? 520 : 430;
    if (jumps == 1) puff = .35;
    jumps++;
  }

  void _again() {
    hurdles.clear();
    y = vy = travelled = crashed = 0;
    jumps = 0;
    _gap = 520;
  }

  /// [hint] shows before the first jump, [again] after a crash and [record]
  /// names the best run.
  void paint(Canvas c, Size size,
      {String hint = '', String again = '', String record = ''}) {
    if (size.isEmpty) return;
    final k = size.height / high;
    final w = size.width / k;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);

    // A ringed planet far away.
    final planet = Offset(w * .78, 74);
    c.drawCircle(planet, 34, Paint()..color = const Color(0xFFE98A5B));
    c.drawCircle(planet + const Offset(-9, -9), 34 * .62,
        Paint()..color = const Color(0x33FFFFFF));
    c.save();
    c.translate(planet.dx, planet.dy);
    c.rotate(-.35);
    c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 116, height: 26),
        Paint()
          ..color = Space.gold.withAlpha(210)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);
    c.restore();

    // Hills of the moon on the horizon, then the ground and its craters.
    final hills = Path()..moveTo(0, floor);
    for (var x = 0.0; x <= w + 20; x += 20) {
      final u = (x + travelled * .2) * .011;
      hills.lineTo(x, floor - 26 - 16 * math.sin(u) - 9 * math.sin(u * 2.7));
    }
    hills
      ..lineTo(w + 20, floor)
      ..close();
    c.drawPath(hills, Paint()..color = const Color(0xFF4A4474));
    c.drawRect(
        Rect.fromLTWH(0, floor, w, high - floor), Paint()..color = Space.moon);
    c.drawRect(Rect.fromLTWH(0, floor, w, 5), Paint()..color = Space.star);
    for (var i = (travelled / 150).floor() - 1; i * 150 - travelled < w; i++) {
      final x = i * 150 - travelled + _hash(i) * 90;
      final r = 12 + _hash(i + 5) * 16;
      c.drawOval(
          Rect.fromCenter(
              center: Offset(x, floor + 20 + _hash(i + 9) * 18),
              width: r * 2,
              height: r * .7),
          Paint()..color = Space.moonDark);
    }

    for (final h in hurdles) {
      h.fly > 0 ? _comet(c, h) : _rock(c, h);
    }

    // The dinosaur's shadow shrinks as it jumps.
    c.drawOval(
        Rect.fromCenter(
            center: const Offset(me, floor + 5),
            width: math.max(20, 66 - y * .25),
            height: 8),
        Paint()..color = const Color(0x55201A44));
    c.save();
    c.translate(me, floor - y);
    if (down) c.rotate(-math.min(1.4, crashed * 4));
    _dino(c);
    c.restore();

    label(c, '$score', Offset(w - 60, 30), 34, Space.star);
    if (best > 0) {
      label(c, '$record $best', Offset(w - 60, 58), 15, Space.gold,
          font: 'Rubik', weight: FontWeight.w600);
    }
    if (down) {
      label(c, again, Offset(w / 2, 110), 26, Space.gold, maxWidth: w - 40);
    } else if (travelled < 500 && jumps == 0) {
      label(c, hint, Offset(w / 2, 110), 20, Space.star,
          font: 'Rubik', weight: FontWeight.w600, maxWidth: w - 40);
    }
    c.restore();
  }

  void _rock(Canvas c, Hurdle h) {
    final p = Path()
      ..moveTo(h.x - 3, floor)
      ..lineTo(h.x + h.width * .12, floor - h.height * .7)
      ..lineTo(h.x + h.width * .42, floor - h.height)
      ..lineTo(h.x + h.width * .78, floor - h.height * .82)
      ..lineTo(h.x + h.width + 3, floor)
      ..close();
    c.drawPath(p, Paint()..color = const Color(0xFF6B4FA8));
    c.drawPath(
        Path()
          ..moveTo(h.x + h.width * .42, floor - h.height)
          ..lineTo(h.x + h.width * .78, floor - h.height * .82)
          ..lineTo(h.x + h.width * .55, floor - h.height * .35)
          ..close(),
        Paint()..color = const Color(0xFF9C7FE0));
    // A crystal growing out of it.
    c.drawPath(
        Path()
          ..moveTo(h.x + h.width * .2, floor - h.height * .55)
          ..lineTo(h.x + h.width * .3, floor - h.height * 1.12)
          ..lineTo(h.x + h.width * .4, floor - h.height * .6)
          ..close(),
        Paint()..color = Space.aqua);
  }

  void _comet(Canvas c, Hurdle h) {
    final at = Offset(h.x + h.width * .35, floor - h.fly - h.height / 2);
    final tail = Path()
      ..moveTo(at.dx, at.dy - 11)
      ..quadraticBezierTo(at.dx + 60, at.dy - 6, at.dx + 96, at.dy)
      ..quadraticBezierTo(at.dx + 60, at.dy + 6, at.dx, at.dy + 11)
      ..close();
    c.drawPath(
        tail,
        Paint()
          ..shader = LinearGradient(colors: [
            Space.gold.withAlpha(230),
            Space.pink.withAlpha(0),
          ]).createShader(Rect.fromLTWH(at.dx, at.dy - 12, 96, 24)));
    c.drawCircle(at, 13, Paint()..color = Space.star);
    c.drawCircle(at, 8, Paint()..color = Space.gold);
  }

  /// The dinosaur, standing on (0, 0) and looking right.
  void _dino(Canvas c) {
    const green = Color(0xFF5BC98C), dark = Color(0xFF3A9A68);
    const belly = Color(0xFFD9F5C8), suit = Color(0xFFECE9FF);
    final air = y > 0 && !down;
    final step = air ? 0.0 : math.sin(clock * 16);

    // The jet on its back, with a flame after the second jump.
    if (puff > 0) {
      c.drawPath(
          Path()
            ..moveTo(-30, -22)
            ..lineTo(-24, -22 + 26 * (puff / .35) + 6)
            ..lineTo(-18, -22)
            ..close(),
          Paint()..color = Space.gold);
    }
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-33, -46, 14, 26), const Radius.circular(5)),
        Paint()..color = const Color(0xFF8E88B4));

    // Tail.
    c.drawPath(
        Path()
          ..moveTo(-12, -30)
          ..quadraticBezierTo(-44, -26, -50, -8 + step * 2)
          ..quadraticBezierTo(-30, -10, -10, -14)
          ..close(),
        Paint()..color = green);

    // Legs: they trot on the ground and tuck in the air.
    for (final (x, lift) in [(-10.0, step), (8.0, -step)]) {
      final up = air ? 7.0 : math.max(0.0, lift) * 7;
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 5, -16 - up, 11, 16), const Radius.circular(4)),
          Paint()..color = dark);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 5, -5 - up, 16, 6), const Radius.circular(3)),
          Paint()..color = suit);
    }

    // Body and belly.
    c.drawOval(const Rect.fromLTWH(-22, -46, 42, 36), Paint()..color = green);
    c.drawOval(const Rect.fromLTWH(-8, -38, 24, 26), Paint()..color = belly);
    // Spikes down the back.
    for (var i = 0; i < 3; i++) {
      c.drawPath(
          Path()
            ..moveTo(-16.0 + i * 2, -40.0 - i * 6)
            ..lineTo(-25.0 + i * 3, -46.0 - i * 6)
            ..lineTo(-13.0 + i * 3, -47.0 - i * 5)
            ..close(),
          Paint()..color = dark);
    }
    // A short arm.
    c.drawLine(
        const Offset(12, -32),
        Offset(22, -28 + step * 2),
        Paint()
          ..color = dark
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);

    // Head, snout, eye and smile.
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -70, 34, 28), const Radius.circular(12)),
        Paint()..color = green);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(12, -60, 22, 16), const Radius.circular(8)),
        Paint()..color = green);
    c.drawCircle(const Offset(12, -60), 6, Paint()..color = Colors.white);
    c.drawCircle(Offset(down ? 12 : 13.5, -60), 3,
        Paint()..color = const Color(0xFF201A44));
    c.drawArc(
        const Rect.fromLTWH(18, -56, 12, 8),
        .2,
        math.pi * .7,
        false,
        Paint()
          ..color = dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);

    // The helmet: a glass bubble with a glint.
    const head = Offset(12, -56);
    c.drawCircle(head, 26, Paint()..color = const Color(0x2ABFE9FF));
    c.drawCircle(
        head,
        26,
        Paint()
          ..color = suit
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    c.drawArc(
        Rect.fromCircle(center: head, radius: 20),
        -2.4,
        .8,
        false,
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-8, -36, 36, 7), const Radius.circular(3)),
        Paint()..color = suit);
  }
}

/// The waiting-room game, drawn again on every frame.
class DinoPainter extends CustomPainter {
  DinoPainter(this.run, Listenable frame,
      {this.hint = '', this.again = '', this.record = ''})
      : super(repaint: frame);
  final DinoRun run;
  final String hint, again, record;

  @override
  void paint(Canvas c, Size size) =>
      run.paint(c, size, hint: hint, again: again, record: record);

  @override
  bool shouldRepaint(DinoPainter old) =>
      old.run != run || old.hint != hint || old.again != again;
}
