import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'lessons.dart';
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
    final keys = <String, Offset>{};

    for (var row = 0; row < 3; row++) {
      final letters = _rows[row].split('');
      for (var i = 0; i < letters.length; i++) {
        final key = letters[i];
        if (key == 'ñ' && !spanish) continue;
        final at = centre(row, i);
        keys[key] = at;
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

    // The hands: a palm below the keyboard and a finger to each home key.
    // See-through, so the keys under the fingers still show.
    final skin = Paint()..color = const Color(0xB3FFC9A8);
    final home = spanish ? homeRow : 'asdfjkl;';
    for (final right in [false, true]) {
      final palm = Offset(left + (right ? 7.4 : 2.9) * k, 5.15 * k);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: palm, width: 3.2 * k, height: 1.6 * k),
              Radius.circular(.7 * k)),
          skin);
      for (var f = 0; f < 4; f++) {
        final key = home[right ? 4 + f : f];
        // The fingertip rests on the lower edge, leaving the letter visible.
        final tip = (keys[key] ??
                Offset(keys['l']!.dx + k, keys['l']!.dy)) + // the ; key
            Offset(0, k * .3);
        final base = palm + Offset((f - 1.5) * .75 * k, -.5 * k);
        c.drawLine(
            base,
            tip,
            Paint()
              ..color = skin.color
              ..strokeWidth = k * .42
              ..strokeCap = StrokeCap.round);
        final colour = fingerColors[right ? 4 + f : f];
        c.drawCircle(tip, k * .13, Paint()..color = colour);
        c.drawCircle(
            tip,
            k * .13,
            Paint()
              ..color = Palette.ink
              ..style = PaintingStyle.stroke
              ..strokeWidth = k * .04);
      }
      // Thumb to the space bar.
      final thumb = Offset(left + (right ? 5.9 : 4.7) * k, 3.5 * k);
      c.drawLine(
          palm + Offset((right ? -1.2 : 1.2) * k, -.2 * k),
          thumb,
          Paint()
            ..color = skin.color
            ..strokeWidth = k * .46
            ..strokeCap = StrokeCap.round);
      c.drawCircle(thumb, k * .2, Paint()..color = thumbColor);
    }
  }

  @override
  bool shouldRepaint(HandGuide old) =>
      old.spanish != spanish || old.fresh != fresh || old.active != active;
}
