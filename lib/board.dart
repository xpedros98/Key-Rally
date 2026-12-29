import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'board_scene.dart';
import 'board_space.dart';
import 'minigames.dart';
import 'painter.dart';
import 'party.dart';

/// The board is out in space. With false it is the meadow of
/// board_scene.dart again, with its stones and its wooden wheels.
const spaceBoard = true;

/// The piece each team moves: a key of [allLooks].
const teamPieces = ['hat', 'teapot'];

/// The board: a path of stones around a meadow, with three wooden wheels in
/// the middle, and a piece for each team. The meadow is in
/// board_scene.dart.
class BoardPainter extends CustomPainter {
  BoardPainter(this.state, this.move, this.clock,
      {this.start = '', this.end = '', this.die, this.marks = const {}});

  /// Little numbered flags on some squares: what each face of the die
  /// would take the team that is about to roll to.
  final Map<int, int> marks;

  final PartyState state;

  /// 0 to 1: how far the pawns have walked from where they were.
  final double move;
  final double clock;
  final String start, end;

  /// The die, on the wheel in the middle.
  final DiePainter? die;

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final board = spaceBoard
        ? paintSpaceBoard(c, size, clock, start, end)
        : paintMeadow(c, size, clock, start, end);
    final side = board.step;
    Offset centre(int i) => board.stones[i];
    if (die != null) {
      // On a narrow board there are no wheels: only the die.
      final big = math.max(board.wheel * 1.5, side * 1.6);
      c.save();
      c.translate(board.wheels[1].dx - big / 2, board.wheels[1].dy - big / 2);
      die!.paint(c, Size.square(big));
      c.restore();
    }

    for (final e in marks.entries) {
      if (e.key < 0 || e.key >= board.stones.length) continue;
      final at = centre(e.key) - Offset(0, side * .5);
      c.drawCircle(
          at + Offset(0, side * .04), side * .2, Paint()..color = Vint.ink);
      c.drawCircle(
          at, side * .2, Paint()..color = Vint.teams[state.first.clamp(0, 1)]);
      label(c, '${e.value}', at, side * .26, Vint.paperLight);
    }

    // The pawns walk square by square, then take the bonus in one hop.
    final t = Curves.easeInOut.transform(move.clamp(0.0, 1.0));
    for (var team = 1; team >= 0; team--) {
      final from = state.from[team].toDouble();
      final landed = (state.pos[team] - state.bonus[team]).toDouble();
      final to = state.pos[team].toDouble();
      // They move one at a time: the other one waits where it is.
      final still = state.mover >= 0 && state.mover != team;
      final walk = still
          ? to
          : t < .75 || state.bonus[team] == 0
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
      final left = board.looksLeft(i);
      _pawn(c, team, ground, hop, side / 172, walk * 6, left);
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
        style: CharStyle.naive);
    c.restore();
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}

/// The die. While [spin] is over 0 it tumbles in the air; then it lands on
/// [value]. With no value it shows a question mark.
class DiePainter extends CustomPainter {
  const DiePainter(this.value, this.spin, this.clock, this.dot,
      {this.calling = false});

  final int value;
  final double spin, clock;
  final Color dot;

  /// Someone has to roll it: it wobbles to be noticed.
  final bool calling;

  static const _dots = [
    <Offset>[],
    [Offset.zero],
    [Offset(-1, -1), Offset(1, 1)],
    [Offset(-1, -1), Offset.zero, Offset(1, 1)],
    [Offset(-1, -1), Offset(1, -1), Offset(-1, 1), Offset(1, 1)],
    [Offset(-1, -1), Offset(1, -1), Offset.zero, Offset(-1, 1), Offset(1, 1)],
    [
      Offset(-1, -1),
      Offset(1, -1),
      Offset(-1, 0),
      Offset(1, 0),
      Offset(-1, 1),
      Offset(1, 1)
    ],
  ];

  @override
  void paint(Canvas c, Size size) {
    final side = size.shortestSide * .68;
    final tumbling = spin > 0;
    final up = tumbling ? math.sin(spin * math.pi).abs() * side * .2 : 0.0;
    c.save();
    c.translate(size.width / 2, size.height / 2 - up);
    c.rotate(tumbling
        ? spin * 9
        : calling
            ? math.sin(clock * 7) * .12
            : 0);
    card(c, Rect.fromCenter(center: Offset.zero, width: side, height: side),
        Vint.paperLight,
        radius: side * .2, edge: 3, drop: tumbling ? 0 : side * .07);
    final face =
        tumbling ? 1 + (spin * 13).floor() % 6 : value.clamp(0, 6).toInt();
    if (face == 0) {
      label(c, '?', Offset.zero, side * .7, dot);
    }
    for (final d in _dots[face]) {
      c.drawCircle(d * side * .26, side * .1, Paint()..color = dot);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(DiePainter old) => true;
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
