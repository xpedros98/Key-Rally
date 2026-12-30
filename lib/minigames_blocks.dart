import 'package:flutter/material.dart';

import 'minigames.dart';

/// The wooden toy bricks of the team blocks: their shapes and colours.
abstract final class Bricks {
  /// The bricks: threes, fours and, for the older class, a few fives.
  static const shapes = <List<(int, int)>>[
    [(0, 0), (1, 0), (2, 0)], // a bar of three
    [(0, 0), (1, 0), (0, 1)], // a corner
    [(0, 0), (1, 0), (0, 1), (1, 1)], // a square
    [(0, 0), (1, 0), (2, 0), (1, 1)], // a T
    [(0, 0), (0, 1), (0, 2), (1, 2)], // an L
    [(1, 0), (1, 1), (1, 2), (0, 2)], // the other L
    [(0, 0), (1, 0), (1, 1), (2, 1)], // a step
    [(1, 0), (2, 0), (0, 1), (1, 1)], // the other step
    [(0, 0), (1, 0), (2, 0), (3, 0)], // a bar of four
    [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)], // a cross
    [(0, 0), (2, 0), (0, 1), (1, 1), (2, 1)], // a U
  ];
  static const colours = [
    Color(0xFFE0483A), Color(0xFFF0B429), Color(0xFF2E9E5B), //
    Color(0xFF3565C9), Color(0xFF7B4FD6), Color(0xFFE2457D),
    Color(0xFF0FA99A), Color(0xFFFF8F3F), Color(0xFF26A6E0),
    Color(0xFF9C6B3F), Color(0xFF5B6CD6),
  ];
}

/// A wooden toy brick.
void paintBrick(Canvas c, Rect r, Color colour, {double alpha = 1}) {
  Color a(Color x) => x.withAlpha((255 * alpha).round());
  final rr =
      RRect.fromRectAndRadius(r.deflate(1), Radius.circular(r.width * .16));
  c.drawRRect(rr, Paint()..color = a(Color.lerp(colour, Vint.ink, .35)!));
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTRB(
              r.left + 1, r.top + 1, r.right - 1, r.bottom - r.height * .14),
          Radius.circular(r.width * .16)),
      Paint()..color = a(colour));
  // The grain of the wood and a shine on the corner.
  c.drawLine(
      Offset(r.left + r.width * .25, r.top + r.height * .62),
      Offset(r.right - r.width * .25, r.top + r.height * .62),
      Paint()
        ..color = a(Color.lerp(colour, Vint.ink, .18)!)
        ..strokeWidth = r.width * .05
        ..strokeCap = StrokeCap.round);
  c.drawCircle(Offset(r.left + r.width * .3, r.top + r.height * .28),
      r.width * .1, Paint()..color = a(const Color(0x88FFFFFF)));
}
