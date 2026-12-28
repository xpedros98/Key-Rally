import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'painter.dart';
import 'party.dart';

/// The piece each team moves: a key of [allLooks].
const teamPieces = ['hat', 'teapot'];

/// The board, like an old printed game: a path of numbered squares that
/// winds up the sheet, and a pawn for each team.
class BoardPainter extends CustomPainter {
  BoardPainter(this.state, this.move, this.clock,
      {this.start = '', this.end = ''});

  final PartyState state;

  /// 0 to 1: how far the pawns have walked from where they were.
  final double move;
  final double clock;
  final String start, end;

  static const _cols = 10;

  @override
  void paint(Canvas c, Size size) {
    paintPaper(c, size);
    final rows = (boardSquares / _cols).ceil();
    final frame = Offset.zero & size;
    final inner = frame.deflate(math.min(size.width, size.height) * .035);
    // A double printed border.
    final line = Paint()
      ..color = Vint.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    c.drawRRect(
        RRect.fromRectAndRadius(inner, const Radius.circular(10)), line);
    c.drawRRect(
        RRect.fromRectAndRadius(inner.deflate(7), const Radius.circular(6)),
        line..strokeWidth = 1.2);

    final area = inner.deflate(22);
    final cw = area.width / _cols, ch = area.height / rows;
    final side = math.min(cw, ch) * .84;

    Offset centre(int i) {
      final row = i ~/ _cols;
      var col = i % _cols;
      if (row.isOdd) col = _cols - 1 - col;
      return Offset(area.left + (col + .5) * cw, area.bottom - (row + .5) * ch);
    }

    // The path under the squares.
    final path = Path()..moveTo(centre(0).dx, centre(0).dy);
    for (var i = 1; i < boardSquares; i++) {
      path.lineTo(centre(i).dx, centre(i).dy);
    }
    c.drawPath(
        path,
        Paint()
          ..color = Vint.ink
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = side * .5);
    c.drawPath(
        path,
        Paint()
          ..color = Vint.paperDark
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = side * .5 - 5);

    for (var i = 0; i < boardSquares; i++) {
      final at = centre(i);
      final kind = squareKind(i);
      final ends = i == 0 || i == boardSquares - 1;
      final fill = ends
          ? Vint.ink
          : kind == 1
              ? Vint.mustard
              : kind == 2
                  ? const Color(0xFF8FB3B8)
                  : (i.isEven ? Vint.paperLight : const Color(0xFFEAD3A6));
      card(c, Rect.fromCenter(center: at, width: side, height: side), fill,
          radius: side * .2, edge: 2.2, drop: side * .07);
      if (ends) {
        label(c, i == 0 ? start : end, at, side * .2, Vint.paperLight,
            maxWidth: side * .95);
      } else if (kind == 1) {
        c.drawPath(starPath(at, side * .3), Paint()..color = Vint.ink);
        c.drawPath(starPath(at, side * .2), Paint()..color = Vint.paperLight);
      } else if (kind == 2) {
        // A puddle.
        c.drawOval(
            Rect.fromCenter(center: at, width: side * .66, height: side * .34),
            Paint()..color = Vint.blue);
        c.drawOval(
            Rect.fromCenter(
                center: at + Offset(-side * .1, -side * .04),
                width: side * .2,
                height: side * .08),
            Paint()..color = Vint.paperLight.withAlpha(170));
      } else {
        label(c, '$i', at, side * .34, Vint.ink.withAlpha(150));
      }
    }

    // The pawns walk square by square, then take the bonus in one hop.
    final t = Curves.easeInOut.transform(move.clamp(0.0, 1.0));
    for (var team = 1; team >= 0; team--) {
      final from = state.from[team].toDouble();
      final landed = (state.pos[team] - state.bonus[team]).toDouble();
      final to = state.pos[team].toDouble();
      final walk = t < .75 || state.bonus[team] == 0
          ? from +
              (landed - from) *
                  math.min(1.0, t / (state.bonus[team] == 0 ? 1 : .75))
          : landed + (to - landed) * ((t - .75) / .25);
      final i = walk.floor().clamp(0, boardSquares - 1);
      final j = math.min(boardSquares - 1, i + 1);
      final at = Offset.lerp(centre(i), centre(j), walk - i)! +
          Offset((team == 0 ? -1 : 1) * side * .25, 0);
      final hop =
          move < 1 ? (math.sin(walk * math.pi).abs()) * side * .18 : 0.0;
      // The first team stands in front, so both can be seen on one square.
      final ground = at + Offset(0, side * (team == 0 ? .44 : .2));
      final left = (i ~/ _cols).isOdd; // the path winds: every other row back
      _pawn(c, team, ground, hop, side / 185, walk * 6, left);
    }
  }

  /// A team's piece, riding on a base of the team's colour. [ground] is
  /// where the wheels rest and [hop] how high it is above it.
  void _pawn(Canvas c, int team, Offset ground, double hop, double scale,
      double roll, bool left) {
    final base =
        Rect.fromCenter(center: ground, width: 128 * scale, height: 34 * scale);
    c.drawOval(base.shift(Offset(0, 7 * scale)), Paint()..color = Vint.ink);
    c.drawOval(base, Paint()..color = Vint.teams[team]);
    c.drawOval(
        base,
        Paint()
          ..color = Vint.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * scale);
    c.save();
    c.translate(ground.dx, ground.dy - hop);
    if (left) c.scale(-1, 1);
    drawRider(
        c,
        lookOf(teamPieces[team], Vint.teams[team].toARGB32(), 'scooter'),
        5 * scale,
        0,
        scale,
        roll,
        clock,
        RideMood.normal,
        style: CharStyle.vintage);
    c.restore();
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}

/// A sheet of old paper behind everything.
class PaperPainter extends CustomPainter {
  const PaperPainter();
  @override
  void paint(Canvas c, Size size) => paintPaper(c, size);
  @override
  bool shouldRepaint(PaperPainter old) => false;
}

/// A minigame, drawn again on every frame.
class MiniPainter extends CustomPainter {
  MiniPainter(this.mini, Listenable frame) : super(repaint: frame);
  final MiniGame mini;
  @override
  void paint(Canvas c, Size size) => mini.paint(c, size);
  @override
  bool shouldRepaint(MiniPainter old) => old.mini != mini;
}
