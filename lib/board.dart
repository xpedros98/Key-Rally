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

/// The board is a journey through five scenes, as long as the game has
/// rounds for: the meadow of board_scene.dart, with a land for each
/// scene. With false, the one above.
const worldBoard = true;

/// How many of a team's players are drawn on the board; the rest are a
/// number beside them.
const groupShown = 8;

/// The piece each team moves: a key of [allLooks].
const teamPieces = ['hat', 'teapot'];

/// The board: a path of stones around a meadow, with three wooden wheels in
/// the middle, and a piece for each team. The meadow is in
/// board_scene.dart.
class BoardPainter extends CustomPainter {
  BoardPainter(this.state, this.move, this.clock,
      {this.start = '',
      this.end = '',
      this.die,
      this.marks = const {},
      this.tease = '',
      this.camera,
      this.lit = -1});

  /// What part of the board is in sight; null for all of it.
  final BoardCamera? camera;

  /// The square pointed at, with a ring round it; -1 for none.
  final int lit;

  /// What the astronaut says when someone clicks on it.
  final String tease;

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
    final camera = this.camera;
    c.save();
    if (camera != null) {
      // With the same round corners as the board.
      c.clipRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(18)));
      c.translate(camera.shift.dx, camera.shift.dy);
      c.scale(camera.zoom);
    }
    _paintAll(c, size);
    c.restore();
  }

  void _paintAll(Canvas c, Size size) {
    final board = worldBoard
        ? paintMeadow(c, size, clock, start, end,
            count: state.squares, games: state.picked, camera: camera)
        : spaceBoard
            ? paintSpaceBoard(c, size, clock, start, end, tease: tease)
            : paintMeadow(c, size, clock, start, end);
    final lastSquare = board.stones.length - 1;
    final side = board.step;
    camera?.layout = board;
    if (lit >= 0 && lit <= lastSquare) {
      final beat = 1 + .05 * math.sin(clock * 6);
      for (final (colour, w) in const [
        (Vint.ink, .12),
        (Color(0xFFFFE27A), .07)
      ]) {
        c.drawCircle(
            board.stones[lit],
            side * (lit == lastSquare ? .76 : .54) * beat,
            Paint()
              ..color = colour
              ..style = PaintingStyle.stroke
              ..strokeWidth = side * w);
      }
    }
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

    // Each team walks as a group: everyone in it, small, one behind the
    // other, hopping from square to square and now and then turning a
    // trick in the air.
    for (var team = 1; team >= 0; team--) {
      final from = state.from[team].toDouble();
      final landed = (state.pos[team] - state.bonus[team]).toDouble();
      final to = state.pos[team].toDouble();
      // They move one at a time: the other team waits where it is.
      final still = state.mover >= 0 && state.mover != team;
      double walkAt(double t) => still
          ? to
          : t < .75 || state.bonus[team] == 0
              ? from +
                  (landed - from) *
                      math.min(1.0, t / (state.bonus[team] == 0 ? 1 : .75))
              : landed + (to - landed) * ((t - .75) / .25);
      Offset placeAt(double walk) {
        final i = walk.floor().clamp(0, lastSquare);
        final j = math.min(lastSquare, i + 1);
        return Offset.lerp(centre(i), centre(j), walk - i)! +
            Offset((team == 0 ? -1 : 1) * side * .25, 0);
      }

      if (state.mover == team) {
        camera?.pawn =
            placeAt(walkAt(Curves.easeInOut.transform(move.clamp(0.0, 1.0))));
      }
      final here = state.team(team).where((m) => m.on).toList();
      final all = here.isEmpty ? state.team(team) : here;
      if (all.isEmpty) {
        // Nobody in the team yet: its piece stands in for it.
        final walk = walkAt(Curves.easeInOut.transform(move.clamp(0.0, 1.0)));
        final hop =
            move < 1 ? (math.sin(walk * math.pi).abs()) * side * .18 : 0.0;
        final i = walk.floor().clamp(0, lastSquare);
        _pawn(c, team, placeAt(walk) + Offset(0, side * (team == 0 ? .44 : .2)),
            hop, side / 172, walk * 6, board.looksLeft(i));
        continue;
      }
      final shown = all.take(groupShown).toList();
      final n = shown.length;
      const lag = .07;
      // The back row first, so the front one is drawn over it.
      for (var k = n - 1; k >= 0; k--) {
        final m = shown[k];
        final late = (move.clamp(0.0, 1.0) * (1 + lag * (n - 1)) - lag * k)
            .clamp(0.0, 1.0);
        final walk = walkAt(Curves.easeInOut.transform(late));
        final i = walk.floor().clamp(0, lastSquare);
        final moving = move < 1 && !still && late > 0 && late < 1;
        final row = k ~/ 4, inRow = math.min(4, n - row * 4);
        final spot = Offset((k % 4 - (inRow - 1) / 2) * side * .21,
            side * (team == 0 ? .44 : .2) - row * side * .15);
        final ground = placeAt(walk) + spot;
        final step = walk - walk.floorToDouble();
        final hop = moving
            ? math.sin(step * math.pi).abs() * side * .26
            : math.max(0, math.sin(clock * 2.2 + k * 1.3 + team)) * side * .015;
        // On some hops, a trick: once right round in the air.
        final trick = moving && (i * 7 + k * 3 + team) % 3 == 0;
        final turn = trick
            ? step * math.pi * 2 * ((k + i).isEven ? 1 : -1)
            : moving
                ? math.sin(step * math.pi) * -.18
                : 0.0;
        _member(c, m, team, ground, hop, side / 172 * .54, walk * 6 + k,
            board.looksLeft(i), turn);
      }
      if (all.length > n) {
        final at =
            placeAt(walkAt(Curves.easeInOut.transform(move.clamp(0.0, 1.0)))) +
                Offset(side * .5, side * (team == 0 ? .5 : .26));
        c.drawCircle(at, side * .13, Paint()..color = Vint.teams[team]);
        label(c, '+${all.length - n}', at, side * .14, Vint.paperLight);
      }
    }
  }

  /// One of a team's players on the board: small, on a spot of the team's
  /// colour, [hop] above the ground and turned [turn] in the air.
  void _member(Canvas c, Member m, int team, Offset ground, double hop,
      double scale, double roll, bool left, double turn) {
    final base =
        Rect.fromCenter(center: ground, width: 118 * scale, height: 30 * scale);
    final shrink = 1 - (hop / (160 * scale)).clamp(0.0, .45);
    final spot = Rect.fromCenter(
        center: ground,
        width: base.width * shrink,
        height: base.height * shrink);
    c.drawOval(spot.shift(Offset(0, 5 * scale)), Paint()..color = Vint.ink);
    c.drawOval(spot, Paint()..color = Vint.teams[team]);
    const mid = 62.0; // the middle of rider and wheels, to turn about
    c.save();
    c.translate(ground.dx, ground.dy - hop - mid * scale);
    c.rotate(turn);
    c.translate(0, mid * scale);
    if (left) c.scale(-1, 1);
    drawRider(c, lookOf(m.look, m.color, m.ride), 5 * scale, 0, scale, roll,
        clock, RideMood.normal,
        style: CharStyle.naive);
    c.restore();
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
