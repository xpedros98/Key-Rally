import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'painter.dart';

/// A character seen from behind, running into the screen: the same fox,
/// rabbit, teapot or robot the player chose, told apart by its ears, its
/// tail and what it wears on its head.
///
/// [feet] is where it stands and [scale] how many pixels a metre is. [run]
/// is where it is in its stride (it goes round with time), [air] how high
/// off the ground it is in metres, [duck] whether it slides under a bar,
/// [lean] how hard it turns (-1 left, 1 right), [hurt] whether it has just
/// tripped, and [alpha] makes a ghost of it.
void paintRunner(Canvas c, Offset feet, double scale, Look look,
    {double run = 0,
    double air = 0,
    bool duck = false,
    double lean = 0,
    bool hurt = false,
    double alpha = 1}) {
  if (scale < 2) return;
  Paint fill(Color color) => Paint()
    ..color = (hurt ? Color.lerp(color, const Color(0xFFE0483A), .45)! : color)
        .withAlpha((255 * alpha).round().clamp(0, 255));
  Paint line(Color color, double width) => fill(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Color shade(Color color, [double by = .28]) =>
      Color.lerp(color, const Color(0xFF201A44), by)!;
  Color tint(Color color, [double by = .35]) =>
      Color.lerp(color, Colors.white, by)!;

  const ink = Color(0xFF2B2440);
  final id = look.id;
  final panda = id == 'panda';
  final fur = look.fur, shirt = look.scooter;
  final limb = panda ? ink : fur;
  final flying = air > .02;
  final stride = flying ? 0.0 : math.sin(run);
  final bob = flying ? 0.0 : math.sin(run * 2).abs() * .035;

  c.save();
  c.translate(feet.dx, feet.dy);
  c.scale(scale);
  c.rotate(lean.clamp(-1.0, 1.0) * .16);
  // From here on a unit is a metre, and up is negative.

  // Sliding under a bar: low, leaning back, legs out in front.
  final low = duck ? .5 : 1.0;
  final hip = -.52 * low - bob, neck = hip - .6 * low;

  // The tail goes first: it is behind everything, which from here is in
  // front of everything.
  final sway = math.sin(run * .5) * .1;
  switch (id) {
    case 'fox':
      final tail = Path()
        ..moveTo(.02, hip + .02)
        ..quadraticBezierTo(.46 + sway, hip + .02, .4 + sway, hip - .44)
        ..quadraticBezierTo(.2 + sway, hip - .26, -.02, hip - .1)
        ..close();
      c.drawPath(tail, fill(shade(fur, .12)));
      c.drawCircle(Offset(.39 + sway, hip - .4), .1, fill(Colors.white));
    case 'cat':
      c.drawPath(
          Path()
            ..moveTo(0, hip)
            ..quadraticBezierTo(.5 + sway, hip - .05, .34 + sway, hip - .55),
          line(shade(fur, .15), .1));
    case 'mouse':
      c.drawPath(
          Path()
            ..moveTo(0, hip)
            ..quadraticBezierTo(.55 + sway, hip + .1, .5 + sway, hip - .4),
          line(const Color(0xFFF2A0A8), .05));
    case 'rabbit':
      c.drawCircle(Offset(0, hip + .02), .13, fill(Colors.white));
    case 'bear' || 'panda':
      c.drawCircle(Offset(0, hip + .02), .1, fill(panda ? ink : shade(fur)));
    case 'owl':
      for (final dx in [-.12, 0.0, .12]) {
        c.drawOval(
            Rect.fromCenter(
                center: Offset(dx, hip + .1), width: .12, height: .28),
            fill(shade(fur)));
      }
    case 'teapot':
      // The spout, off to one side.
      c.drawPath(
          Path()
            ..moveTo(.26, neck + .34)
            ..quadraticBezierTo(.56, neck + .3, .56, neck + .04),
          line(fur, .13));
  }

  // Legs: one comes up behind as the other goes down. Seen from here, a
  // foot coming up shows its sole.
  for (final side in [-1.0, 1.0]) {
    final up = flying
        ? (side < 0 ? .22 : .08)
        : duck
            ? 0.0
            : math.max(0.0, stride * side) * .26;
    final x = side * .15;
    c.drawLine(Offset(x, hip + .04), Offset(x, -.09 - up), line(limb, .19));
    final shoe = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, -.06 - up), width: .25, height: .13),
        const Radius.circular(.06));
    c.drawRRect(shoe, fill(ink));
    if (up > .05) {
      c.drawOval(
          Rect.fromCenter(
              center: Offset(x, -.05 - up), width: .17, height: .08 + up * .3),
          fill(const Color(0xFFFFF3E4)));
    } else {
      c.drawRect(Rect.fromLTWH(x - .12, -.03, .24, .03),
          fill(const Color(0xFFFFF3E4)));
    }
  }

  // The body: a jersey in the colour they chose, with a lighter band and
  // a number on the back like a real racer.
  final torso = RRect.fromRectAndRadius(
      Rect.fromLTRB(-.31, neck, .31, hip + .1), const Radius.circular(.2));
  c.drawRRect(torso.shift(const Offset(0, .03)), fill(shade(shirt, .45)));
  c.drawRRect(torso, fill(shirt));
  c.save();
  c.clipRRect(torso);
  c.drawRect(Rect.fromLTRB(-.4, hip - .08, .4, hip + .02), fill(tint(shirt)));
  c.drawCircle(Offset(-.14, neck + .16), .16, fill(tint(shirt, .18)));
  c.restore();
  if (!duck) {
    c.drawCircle(Offset(0, neck + .3), .13, fill(const Color(0xFFFFF3E4)));
    c.drawCircle(Offset(0, neck + .3), .13, line(shade(shirt, .35), .025));
  }

  // Arms pump the other way from the legs; up in the air, they fly up.
  for (final side in [-1.0, 1.0]) {
    final swing = flying ? -1.0 : -stride * side;
    final shoulder = Offset(side * .3, neck + .12);
    final hand = flying
        ? shoulder + Offset(side * .22, -.3)
        : duck
            ? shoulder + Offset(side * .3, .1)
            : shoulder +
                Offset(side * (.12 + swing.abs() * .04), .3 - swing * .16);
    c.drawLine(shoulder, hand, line(id == 'owl' ? shade(fur) : shirt, .16));
    c.drawCircle(hand, .09, fill(limb));
  }

  // The scarf, with its end flapping in the wind of the run.
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(-.3, neck - .04, .3, neck + .1),
          const Radius.circular(.07)),
      fill(const Color(0xFFE0483A)));
  final flap = math.sin(run * 1.3) * .08;
  c.drawPath(
      Path()
        ..moveTo(-.22, neck + .04)
        ..quadraticBezierTo(-.44, neck + .12 + flap, -.5, neck + .3 + flap)
        ..lineTo(-.38, neck + .34 + flap)
        ..quadraticBezierTo(-.34, neck + .16 + flap, -.16, neck + .1)
        ..close(),
      fill(const Color(0xFFC43A2F)));

  // The head, and what makes each one who they are.
  final head = Offset(0, neck - .25);
  const r = .3;
  void ears(void Function(double side) draw) {
    for (final side in [-1.0, 1.0]) {
      draw(side);
    }
  }

  switch (id) {
    case 'fox' || 'cat':
      ears((side) {
        final tip = head + Offset(side * .27, -.5);
        final ear = Path()
          ..moveTo(head.dx + side * .08, head.dy - .22)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(head.dx + side * .32, head.dy - .06)
          ..close();
        c.drawPath(ear, fill(fur));
        c.drawPath(
            Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(tip.dx - side * .09, tip.dy + .15)
              ..lineTo(tip.dx + side * .025, tip.dy + .17)
              ..close(),
            fill(id == 'fox' ? ink : shade(fur)));
      });
    case 'rabbit':
      ears((side) {
        final flop = math.sin(run * 2 + side) * .03;
        c.save();
        c.translate(head.dx + side * .13, head.dy - .2);
        c.rotate(side * .14 + flop);
        c.drawOval(const Rect.fromLTWH(-.09, -.5, .18, .56), fill(fur));
        c.drawOval(const Rect.fromLTWH(-.04, -.42, .08, .36),
            fill(const Color(0xFFF2A0A8)));
        c.restore();
      });
    case 'bear' || 'panda':
      ears((side) => c.drawCircle(head + Offset(side * .24, -.24), .12,
          fill(panda ? ink : shade(fur))));
    case 'mouse':
      ears((side) {
        c.drawCircle(head + Offset(side * .3, -.22), .2, fill(fur));
        c.drawCircle(
            head + Offset(side * .3, -.22), .12, fill(const Color(0xFFF2A0A8)));
      });
    case 'frog':
      ears((side) {
        c.drawCircle(head + Offset(side * .17, -.26), .13, fill(fur));
        c.drawCircle(head + Offset(side * .17, -.3), .07, fill(tint(fur, .4)));
      });
    case 'owl':
      ears((side) => c.drawPath(
          Path()
            ..moveTo(head.dx + side * .12, head.dy - .24)
            ..lineTo(head.dx + side * .3, head.dy - .44)
            ..lineTo(head.dx + side * .28, head.dy - .12)
            ..close(),
          fill(shade(fur))));
  }

  if (id == 'robot') {
    // A square head with bolts, and an aerial with a light on it.
    final box = RRect.fromRectAndRadius(
        Rect.fromCenter(center: head, width: .58, height: .5),
        const Radius.circular(.08));
    c.drawRRect(box, fill(fur));
    c.drawRRect(box, line(shade(fur), .03));
    ears((side) => c.drawCircle(head + Offset(side * .2, .14), .03, fill(ink)));
    c.drawLine(head + const Offset(0, -.25), head + const Offset(0, -.46),
        line(shade(fur), .04));
    c.drawCircle(
        head + const Offset(0, -.5),
        .07,
        fill(math.sin(run) > 0
            ? const Color(0xFFE0483A)
            : const Color(0xFFFFD27A)));
  } else {
    c.drawCircle(head, r, fill(id == 'hat' ? const Color(0xFFE8C9A8) : fur));
    // The fur at the nape, a little darker, and the strap of the goggles.
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: head, radius: r)));
    c.drawOval(
        Rect.fromCenter(
            center: head + const Offset(0, .3), width: .5, height: .34),
        fill(shade(id == 'hat' ? const Color(0xFFE8C9A8) : fur, .14)));
    c.drawRect(Rect.fromLTRB(-.4, head.dy - .08, .4, head.dy + .02), fill(ink));
    c.restore();
    c.drawCircle(
        head + const Offset(0, -.03), .04, fill(const Color(0xFFFFD27A)));
  }

  switch (id) {
    case 'hat':
      c.drawOval(
          Rect.fromCenter(
              center: head + const Offset(0, -.2), width: .82, height: .16),
          fill(fur));
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(-.25, head.dy - .7, .25, head.dy - .2),
              const Radius.circular(.05)),
          fill(fur));
      c.drawRect(Rect.fromLTRB(-.25, head.dy - .34, .25, head.dy - .25),
          fill(const Color(0xFFE0483A)));
    case 'teapot':
      // The lid and its knob, and the handle on the other side.
      c.drawOval(
          Rect.fromCenter(
              center: head + const Offset(0, -.26), width: .4, height: .12),
          fill(shade(fur, .18)));
      c.drawCircle(
          head + const Offset(0, -.36), .07, fill(const Color(0xFFFFD27A)));
      c.drawArc(
          Rect.fromCenter(
              center: Offset(-.36, neck + .26), width: .3, height: .36),
          math.pi * .5,
          math.pi,
          false,
          line(fur, .08));
    case 'cactus':
      for (final (dx, dy) in const [
        (-.16, -.1),
        (.14, -.16),
        (.02, .08),
        (-.08, -.22),
        (.18, .06)
      ]) {
        c.drawLine(head + Offset(dx, dy), head + Offset(dx * 1.5, dy - .06),
            line(tint(fur, .6), .02));
      }
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * .4;
        c.drawCircle(
            head + Offset(.1 + math.cos(a) * .07, -.32 + math.sin(a) * .07),
            .06,
            fill(const Color(0xFFFF8FB1)));
      }
      c.drawCircle(
          head + const Offset(.1, -.32), .04, fill(const Color(0xFFFFD27A)));
    case 'train':
      // A chimney with a puff of smoke, and the roof of the cab.
      c.drawRect(
          Rect.fromLTRB(-.1, head.dy - .5, .1, head.dy - .24), fill(ink));
      c.drawRect(Rect.fromLTRB(-.15, head.dy - .56, .15, head.dy - .48),
          fill(const Color(0xFFFFD27A)));
      final puff = (run * .2) % 1;
      c.drawCircle(
          head + Offset(-.1 * puff, -.66 - puff * .3),
          .07 + puff * .08,
          fill(Colors.white.withAlpha((200 * (1 - puff)).round())));
    case 'boot':
      // The cuff of the boot, turned over, and its loop.
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(-.3, head.dy - .34, .3, head.dy - .18),
              const Radius.circular(.07)),
          fill(tint(fur, .3)));
      c.drawArc(
          Rect.fromCenter(
              center: head + const Offset(0, -.36), width: .16, height: .2),
          math.pi,
          math.pi,
          false,
          line(shade(fur), .04));
  }

  // Seeing stars after a trip.
  if (hurt) {
    for (var i = 0; i < 3; i++) {
      final a = run * .6 + i * math.pi * 2 / 3;
      final at = head + Offset(math.cos(a) * .42, -.42 + math.sin(a) * .1);
      final star = Path();
      for (var k = 0; k < 10; k++) {
        final b = -math.pi / 2 + k * math.pi / 5;
        final d = k.isEven ? .09 : .04;
        final p = at + Offset(math.cos(b), math.sin(b)) * d;
        k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      c.drawPath(
          star..close(),
          Paint()
            ..color = const Color(0xFFFFD27A).withAlpha((255 * alpha).round()));
    }
  }
  c.restore();
}
