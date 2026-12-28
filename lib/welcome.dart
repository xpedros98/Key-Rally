import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

/// A corner of the keyboard with the Enter key lit up and an arrow hopping
/// over it, so everyone finds it. Once [pressed], the key is down and green.
class EnterKeyPainter extends CustomPainter {
  const EnterKeyPainter(this.clock,
      {this.pressed = false, this.word = 'Enter'});

  final double clock;
  final bool pressed;
  final String word;

  static const _rows = ['OP`+', 'LÑ´Ç', ',.-'];

  @override
  void paint(Canvas c, Size size) {
    // Drawn on a sheet of 330 by 210.
    final k = math.min(size.width / 330, size.height / 210);
    c.save();
    c.translate((size.width - 330 * k) / 2, (size.height - 210 * k) / 2);
    c.scale(k);

    const u = 46.0; // a key and its gap
    const top = 58.0;
    card(c, const Rect.fromLTWH(4, top - 10, 322, 154), Vint.inkSoft,
        radius: 14, edge: 3, drop: 5);
    for (var r = 0; r < 3; r++) {
      final x0 = 14.0 + r * 14;
      for (var i = 0; i < _rows[r].length; i++) {
        final key = Rect.fromLTWH(x0 + i * u, top + r * u, u - 5, u - 8);
        card(c, key, Vint.paperDark, radius: 7, edge: 2, drop: 3);
        label(c, _rows[r][i], key.center, 18, Vint.inkSoft);
      }
    }
    final shift = Rect.fromLTWH(14 + 28 + 3 * u, top + 2 * u, 135, u - 8);
    card(c, shift, Vint.paperDark, radius: 7, edge: 2, drop: 3);
    _shape(c, shift.center, false);

    // The key itself, with the shape it has on our keyboards.
    final beat = pressed ? 0.0 : (math.sin(clock * 4) + 1) / 2;
    final down = pressed ? 5.0 : 0.0;
    const l = 14 + 4 * u, right = 317.0;
    final enter = Path()
      ..addRRect(RRect.fromLTRBR(
          l, top, right, top + u - 8, const Radius.circular(8)));
    final leg = Path()
      ..addRRect(RRect.fromLTRBR(
          l + 14, top, right, top + 2 * u - 8, const Radius.circular(8)));
    final key = Path.combine(PathOperation.union, enter, leg);
    if (!pressed) {
      c.drawPath(
          key,
          Paint()
            ..color = Vint.mustard.withAlpha((120 + 120 * beat).round())
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10 + 10 * beat);
      c.drawPath(key.shift(const Offset(0, 6)), Paint()..color = Vint.ink);
    }
    final face = key.shift(Offset(0, down));
    c.drawPath(face, Paint()..color = pressed ? Vint.green : Vint.mustard);
    c.drawPath(
        face,
        Paint()
          ..color = Vint.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    final mid = Offset((l + 14 + right) / 2, top + 24 + down);
    label(c, word, mid, 25, pressed ? Vint.paperLight : Vint.ink);
    if (pressed) {
      _line(c, Vint.paperLight, [
        mid + const Offset(-14, 34),
        mid + const Offset(-4, 44),
        mid + const Offset(16, 22),
      ]);
    } else {
      _shape(c, mid + const Offset(0, 32), true);
      // Here!
      final y = 40 - 14 * beat;
      final arrow = Path()
        ..moveTo(mid.dx - 9, y - 32)
        ..lineTo(mid.dx + 9, y - 32)
        ..lineTo(mid.dx + 9, y - 10)
        ..lineTo(mid.dx + 21, y - 10)
        ..lineTo(mid.dx, y + 12)
        ..lineTo(mid.dx - 21, y - 10)
        ..lineTo(mid.dx - 9, y - 10)
        ..close();
      c.drawPath(arrow, Paint()..color = Vint.red);
      c.drawPath(
          arrow,
          Paint()
            ..color = Vint.ink
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 3);
    }
    c.restore();
  }

  void _line(Canvas c, Color color, List<Offset> points) {
    final p = Path()..moveTo(points[0].dx, points[0].dy);
    for (final o in points.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    c.drawPath(
        p,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 5);
  }

  /// The sign on the key: the bent arrow of Enter, or the one of Shift.
  void _shape(Canvas c, Offset at, bool enter) {
    if (enter) {
      _line(c, Vint.ink, [
        at + const Offset(18, -10),
        at + const Offset(18, 4),
        at + const Offset(-16, 4),
      ]);
      _line(c, Vint.ink, [
        at + const Offset(-7, -5),
        at + const Offset(-16, 4),
        at + const Offset(-7, 13),
      ]);
    } else {
      _line(c, Vint.inkSoft, [
        at + const Offset(-9, 1),
        at + const Offset(0, -9),
        at + const Offset(9, 1),
      ]);
    }
  }

  @override
  bool shouldRepaint(EnterKeyPainter old) => true;
}
