import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'painter.dart';
import 'strings.dart';

/// One colour per finger, the same on both hands: little, ring, middle,
/// index. Index fingers cover two columns each.
const fingerColors = [
  Color(0xFFE2457D), // left little
  Color(0xFFF0B429), // left ring
  Color(0xFF2E9E5B), // left middle
  Color(0xFF3565C9), // left index
  Color(0xFF26A6E0), // right index
  Color(0xFF2E9E5B), // right middle
  Color(0xFFF0B429), // right ring
  Color(0xFFE2457D), // right little
];
const thumbColor = Color(0xFF7B4FD6);

/// The colour of the finger that presses [key], or null for none.
Color? fingerColor(String key) {
  final f = fingerFor(key);
  return f == null ? null : fingerColors[int.parse(f.substring(1))];
}

/// A soft tint of the finger's colour, for keys.
Color keyTint(String key) {
  final c = fingerColor(key);
  return c == null ? Palette.button : Color.lerp(c, Colors.white, .62)!;
}

/// A keyboard coloured by finger, with two hands resting on the home row.
/// Keys in [active] are bright; [fresh] keys are ringed in yellow.
class HandGuide extends CustomPainter {
  HandGuide({required this.spanish, this.active, this.fresh = ''});
  final bool spanish;
  final Set<String>? active;
  final String fresh;

  static const _rows = ['qwertyuiop', 'asdfghjklñ', 'zxcvbnm'];
  static const _shift = [0.0, .3, .8];

  @override
  void paint(Canvas c, Size size) {
    const cols = 10.6;
    final k = math.min(size.width / cols, size.height / 6.3);
    final left = (size.width - cols * k) / 2;
    Offset centre(int row, int i) =>
        Offset(left + (_shift[row] + i + .5) * k, (row + .5) * k);

    for (var row = 0; row < 3; row++) {
      final letters = _rows[row].split('');
      for (var i = 0; i < letters.length; i++) {
        final key = letters[i];
        if (key == 'ñ' && !spanish) continue;
        final at = centre(row, i);
        final on = active == null || active!.contains(key);
        final rect = RRect.fromRectAndRadius(
            Rect.fromCenter(center: at, width: k * .9, height: k * .9),
            Radius.circular(k * .16));
        c.drawRRect(
            rect.shift(Offset(0, k * .06)), Paint()..color = Palette.shadow);
        c.drawRRect(
            rect, Paint()..color = on ? keyTint(key) : const Color(0xFFF3E8E1));
        if (fresh.contains(key)) {
          c.drawRRect(
              rect,
              Paint()
                ..color = Palette.sun
                ..style = PaintingStyle.stroke
                ..strokeWidth = k * .09);
        }
        if (key == 'f' || key == 'j') {
          // The little bumps you can feel.
          c.drawLine(
              at + Offset(-k * .12, k * .28),
              at + Offset(k * .12, k * .28),
              Paint()
                ..color = Palette.ink
                ..strokeWidth = k * .05
                ..strokeCap = StrokeCap.round);
        }
        final text = TextPainter(
          text: TextSpan(
              text: key.toUpperCase(),
              style: TextStyle(
                  fontFamily: 'Rubik',
                  fontSize: k * .38,
                  fontWeight: FontWeight.w600,
                  color: on ? Palette.ink : const Color(0xFFC9B3B0))),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(c, at - Offset(text.width / 2, text.height / 2));
      }
    }

    // Space bar, for the thumbs.
    final space = Rect.fromLTWH(left + 3 * k, 3.1 * k, 4.6 * k, k * .8);
    c.drawRRect(RRect.fromRectAndRadius(space, Radius.circular(k * .16)),
        Paint()..color = Color.lerp(thumbColor, Colors.white, .7)!);

    // The hands, seen from above: the back of each hand comes up from the
    // bottom edge and a finger rests on each home key. The nails wear the
    // finger's colour. Slightly see-through, so the keys still show.
    c.save();
    c.clipRect(Offset.zero & size);
    c.saveLayer(Offset.zero & size,
        Paint()..color = const Color.fromRGBO(255, 255, 255, .86));
    for (final right in [false, true]) {
      c.save();
      if (right) {
        // The right hand is the left one in a mirror.
        c.translate(2 * left + cols * k, 0);
        c.scale(-1, 1);
      }
      Offset at(double x, double y) => Offset(left + x * k, y * k);

      // Little, ring, middle, index: knuckle, half width, then the fingertip
      // on the lower part of its home key, leaving the letter visible.
      const knuckles = [
        Offset(1.45, 4.22),
        Offset(2.2, 4.02),
        Offset(2.95, 3.95),
        Offset(3.65, 4.05),
      ];
      const widths = [.22, .245, .26, .25];
      final limbs = <(Offset, Offset, double, double)>[
        for (var f = 0; f < 4; f++)
          (
            at(knuckles[f].dx, knuckles[f].dy),
            centre(1, f) + Offset(0, k * .38),
            widths[f] * k,
            widths[f] * k * .84,
          ),
        // The thumb, in two bones, reaching the space bar.
        (at(3.75, 5.05), at(4.5, 4.35), .33 * k, .29 * k),
        (at(4.5, 4.35), at(4.82, 3.66), .29 * k, .24 * k),
      ];

      final back = Path()
        ..moveTo(left + 1.8 * k, 6.6 * k)
        ..cubicTo(left + 1.6 * k, 5.9 * k, left + 1.1 * k, 5.1 * k,
            left + 1.22 * k, 4.3 * k)
        ..lineTo(left + 1.45 * k, 4.05 * k)
        ..lineTo(left + 2.2 * k, 3.82 * k)
        ..lineTo(left + 2.95 * k, 3.74 * k)
        ..lineTo(left + 3.65 * k, 3.84 * k)
        ..lineTo(left + 3.9 * k, 4.1 * k)
        ..cubicTo(left + 4.05 * k, 4.6 * k, left + 4.1 * k, 5.3 * k,
            left + 3.85 * k, 5.75 * k)
        ..cubicTo(left + 3.7 * k, 6.05 * k, left + 3.6 * k, 6.3 * k,
            left + 3.6 * k, 6.6 * k)
        ..close();

      final shapes = [
        back,
        for (final (a, b, ra, rb) in limbs) ..._limb(a, b, ra, rb),
      ];
      // Outline first, skin on top: only the outer edge of the hand is left.
      final edge = Paint()
        ..color = _skinEdge
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = k * .09;
      for (final shape in shapes) {
        c.drawPath(shape, edge);
      }
      final bounds = Rect.fromLTRB(left, 1.5 * k, left + 5.2 * k, 6.6 * k);
      final skin = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFDCC2), Color(0xFFF2B892)],
        ).createShader(bounds);
      for (final shape in shapes) {
        c.drawPath(shape, skin);
      }

      final crease = Paint()
        ..color = _skinEdge.withAlpha(170)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = k * .035;
      for (var i = 0; i < limbs.length; i++) {
        final (a, b, ra, rb) = limbs[i];
        final along = (b - a) / (b - a).distance;
        final across = Offset(-along.dy, along.dx);
        // The joints: two on each finger, one on each thumb bone.
        for (final t in i < 4 ? const [.4, .68] : const [.12]) {
          final p = Offset.lerp(a, b, t)!;
          final half = (ra + (rb - ra) * t) * .62;
          c.drawPath(
              Path()
                ..moveTo((p - across * half).dx, (p - across * half).dy)
                ..quadraticBezierTo(
                    (p + along * half * .35).dx,
                    (p + along * half * .35).dy,
                    (p + across * half).dx,
                    (p + across * half).dy),
              crease);
        }
        if (i == 4) continue; // the thumb's nail is on its last bone
        // The nail, in the finger's colour.
        final colour = i < 4 ? fingerColors[right ? 7 - i : i] : thumbColor;
        c.save();
        c.translate(b.dx, b.dy);
        c.rotate(math.atan2(along.dy, along.dx) + math.pi / 2);
        final nail = RRect.fromRectAndCorners(
          Rect.fromLTRB(-rb * .64, -rb * .72, rb * .64, rb * .62),
          topLeft: Radius.circular(rb * .6),
          topRight: Radius.circular(rb * .6),
          bottomLeft: Radius.circular(rb * .3),
          bottomRight: Radius.circular(rb * .3),
        );
        c.drawRRect(nail, Paint()..color = colour);
        c.drawRRect(
            nail,
            Paint()
              ..color = Color.lerp(colour, Palette.ink, .45)!
              ..style = PaintingStyle.stroke
              ..strokeWidth = k * .03);
        c.drawLine(
            Offset(-rb * .3, -rb * .38),
            Offset(-rb * .3, rb * .2),
            Paint()
              ..color = const Color(0x99FFFFFF)
              ..strokeCap = StrokeCap.round
              ..strokeWidth = k * .045);
        c.restore();
      }
      // The knuckles on the back of the hand.
      for (var f = 0; f < 4; f++) {
        c.drawArc(
            Rect.fromCenter(
                center: at(knuckles[f].dx, knuckles[f].dy + .2),
                width: widths[f] * 1.5 * k,
                height: .26 * k),
            math.pi * 1.15,
            math.pi * .7,
            false,
            crease);
      }
      c.restore();
    }
    c.restore();
    c.restore();
  }

  static const _skinEdge = Color(0xFFB87A58);

  /// A finger bone from [a] to [b], round at both ends and a little thinner
  /// at the tip. Three pieces, drawn one by one.
  static List<Path> _limb(Offset a, Offset b, double ra, double rb) {
    final d = b - a;
    final n = Offset(-d.dy, d.dx) / d.distance;
    return [
      Path()..addOval(Rect.fromCircle(center: a, radius: ra)),
      Path()..addOval(Rect.fromCircle(center: b, radius: rb)),
      Path()
        ..addPolygon([a + n * ra, b + n * rb, b - n * rb, a - n * ra], true),
    ];
  }

  @override
  bool shouldRepaint(HandGuide old) =>
      old.spanish != spanish || old.fresh != fresh || old.active != active;
}
