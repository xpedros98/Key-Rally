// The board as a journey: the path leaves a green coast, crosses a desert,
// a land of pagodas and the high mountains, and ends on a volcano. It has
// as many squares as the game has rounds for (see squaresFor), and every
// square holds a minigame painted in the style of its scene.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'board_scene.dart';
import 'minigames.dart';
import 'party.dart';

double _hash(num n) {
  final x = math.sin(n * 57.3 + 7) * 43758.5;
  return x - x.floorToDouble();
}

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The ground of each scene, and the colour of its squares.
const _ground = [
  Color(0xFF86C766), // coast: grass
  Color(0xFFE9C876), // desert: sand
  Color(0xFF9CCFB4), // Asia: jade hills
  Color(0xFFB4BEC8), // Andes: rock and snow
  Color(0xFF4A3836), // volcano: burnt rock
];
const _stones = [
  Color(0xFFF4F1DE),
  Color(0xFFFFE9B0),
  Color(0xFFFFF4F0),
  Color(0xFFE3ECF2),
  Color(0xFFFFB86B),
];
const _ink = Color(0xFF2B2420);

ui.Image? _kept;
Object? _keptFor;
BoardLayout? _layout;

/// The whole board. What does not move is painted once and kept as an
/// image; the volcano's smoke and glow, the little boat and the clouds are
/// drawn on every frame.
BoardLayout paintWorldBoard(Canvas c, Size size, double clock, String start,
    String end, int squares) {
  final ratio =
      ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1.0;
  final key = (size, ratio, start, end, squares);
  if (_kept == null || _keptFor != key) {
    _kept?.dispose();
    _layout = BoardLayout(size, squares);
    final rec = ui.PictureRecorder();
    _paintStill(Canvas(rec)..scale(ratio), _layout!, start, end);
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
  _moving(c, l, clock);
  return l;
}

int _scene(BoardLayout l, int i) => sceneOf(i, l.count);

void _paintStill(Canvas c, BoardLayout l, String start, String end) {
  final size = l.size, step = l.step, n = l.count;
  final all = (Offset.zero & size).deflate(3);
  final sheet = RRect.fromRectAndRadius(all, Radius.circular(step * .32));
  c.save();
  c.clipRRect(sheet);

  // The sea all the lands lie in: deep at the edges, clear in the middle.
  c.drawRect(
      all,
      Paint()
        ..shader = const RadialGradient(
                radius: .9,
                colors: [Color(0xFF7FCDE0), Color(0xFF4FA6CB), Color(0xFF2E7BAA)],
                stops: [0, .55, 1])
            .createShader(all));
  for (var i = 0; i < 90; i++) {
    final at = Offset(all.left + all.width * _hash(i + 700),
        all.top + all.height * _hash(i + 800));
    c.drawArc(Rect.fromCenter(center: at, width: step * .3, height: step * .13),
        math.pi, math.pi, false, _line(const Color(0x77FFFFFF), step * .028));
  }

  // Each land is the stretch of the path that crosses it, grown wide: one
  // after another they make a ring of countries round the sea.
  final lands = <Path>[];
  for (var z = 0; z < scenes.length; z++) {
    final mine = [
      for (var i = 0; i < n; i++)
        if (_scene(l, i) == z) l.stones[i]
    ];
    final p = Path();
    if (mine.length == 1) {
      p.addPolygon([mine.first, mine.first + const Offset(.1, 0)], false);
    } else if (mine.isNotEmpty) {
      p.addPolygon(mine, false);
    }
    lands.add(p);
  }
  final wide = step * 2.0;
  // Capes and bays: every square pushes the shore out a little, each its
  // own way, so that no coast runs straight.
  final capes = [
    for (var i = 0; i < n; i++)
      (
        l.stones[i] +
            Offset(math.cos(_hash(i + 300) * 6.283),
                    math.sin(_hash(i + 300) * 6.283)) *
                step *
                .5,
        step * (.72 + _hash(i + 330) * .5),
        _scene(l, i)
      )
  ];
  // Foam where the sea breaks, then the wet sand, then a dark shoreline.
  for (final (extra, colour) in [
    (step * .5, const Color(0x44FFFFFF)),
    (step * .3, const Color(0x88FFFFFF)),
    (step * .16, const Color(0xFFF3E2B3)),
    (step * .05, const Color(0xFF5B4630)),
  ]) {
    for (final p in lands) {
      c.drawPath(p, _line(colour, wide + extra));
    }
    for (final (at, r, _) in capes) {
      c.drawCircle(at, r + extra / 2, _fill(colour));
    }
  }
  for (var z = 0; z < lands.length; z++) {
    c.drawPath(lands[z], _line(_ground[z], wide));
    for (final (at, r, of) in capes) {
      if (of == z) c.drawCircle(at, r, _fill(_ground[z]));
    }
    // Lighter towards the middle of the land, as if it rose a little.
    c.drawPath(
        lands[z],
        _line(Color.lerp(_ground[z], Colors.white, z == 4 ? .08 : .2)!,
            wide * .62));
  }
  // The borders between one land and the next: a dotted line.
  for (var i = 1; i < n; i++) {
    if (_scene(l, i) == _scene(l, i - 1)) continue;
    final a = l.stones[i - 1], b = l.stones[i];
    final mid = (a + b) / 2, d = (b - a) / (b - a).distance;
    final across = Offset(-d.dy, d.dx);
    for (var k = -5; k <= 5; k++) {
      c.drawCircle(mid + across * (k * step * .19), step * .035,
          _fill(const Color(0xAA5B4630)));
    }
  }

  // The ground itself: tufts of grass, ripples of sand, fallen petals,
  // patches of snow and embers, on each land.
  for (var k = 0; k < n * 8; k++) {
    final i = k % n;
    final a = _hash(k + 501) * math.pi * 2;
    final at = l.stones[i] +
        Offset(math.cos(a), math.sin(a)) * step * (.45 + _hash(k + 617) * .27);
    if (!all.contains(at)) continue;
    _speck(c, _scene(l, i), at, step * .1, k);
  }

  if (l.wheel > 24) {
    _compass(c, l.wheels[0] + Offset(-l.wheel * .2, l.wheel * .1), l.wheel * .42);
  }

  // The path: a road of pale earth, with its edges marked.
  final trail = Path()..addPolygon(l.stones, false);
  c.drawPath(trail, _line(const Color(0x66201810), step * .5));
  c.drawPath(trail, _line(const Color(0xFFF1E3BF), step * .4));
  for (var i = 1; i < n; i++) {
    final a = l.stones[i - 1], b = l.stones[i];
    for (final f in const [.38, .5, .62]) {
      c.drawCircle(Offset.lerp(a, b, f)!, step * .03,
          _fill(const Color(0x885B4630)));
    }
  }

  // What stands in each land, on both sides of the path: the furthest
  // back first, so that the nearer ones stand in front.
  final things = <(Offset, int, double, int)>[];
  for (var i = 1; i < n - 1; i++) {
    final d = l.stones[i + 1] - l.stones[i - 1];
    final across = Offset(-d.dy, d.dx) / d.distance;
    for (final side in const [-1.0, 1.0]) {
      final k = i * 2 + (side > 0 ? 1 : 0);
      final at = l.stones[i] +
          across * side * step * (.8 + _hash(k + 5) * .12) +
          Offset(d.dx, d.dy) / d.distance * step * (_hash(k + 9) - .5) * .5;
      if (!all.deflate(step * .25).contains(at)) continue;
      if (l.stones.any((o) => (o - at).distance < step * .66)) continue;
      if ((l.stones.last - at).distance < step * 1.6) continue;
      if (things.any((t) => (t.$1 - at).distance < step * .5)) continue;
      // It belongs to the land painted under it: the last one to reach
      // this far.
      var z = _scene(l, i);
      for (var j = 0; j < n; j++) {
        if ((l.stones[j] - at).distance < step * .98 && _scene(l, j) > z) {
          z = _scene(l, j);
        }
      }
      for (final (o, r, of) in capes) {
        if ((o - at).distance < r && of > z) z = of;
      }
      things.add((at, z, step * (.4 + _hash(k + 3) * .12), k));
    }
  }
  things.sort((a, b) => a.$1.dy.compareTo(b.$1.dy));
  for (final (at, z, s, k) in things) {
    c.drawOval(
        Rect.fromCenter(
            center: at + Offset(0, s * .5), width: s * 1.3, height: s * .3),
        _fill(const Color(0x33000000)));
    if (_hash(k + 77) < .45) {
      _landmark(c, z, at, s, k);
    } else {
      _thing(c, z, at, s, k);
    }
  }

  // The volcano the journey ends on, behind its square.
  _volcano(c, l.stones.last, _cone(l));

  for (var i = 0; i < n; i++) {
    _square(c, l, i, start, end);
  }
  // The corners a little darker, like an old chart.
  c.drawRect(
      all,
      Paint()
        ..shader = const RadialGradient(
                radius: .95,
                colors: [Color(0x00000000), Color(0x00000000), Color(0x55102030)],
                stops: [0, .7, 1])
            .createShader(all));
  c.restore();
  c.drawRRect(sheet, _line(const Color(0xFF6B4322), 6));
  c.drawRRect(sheet.deflate(3.5), _line(const Color(0xFFE9D3A3), 1.6));
}

void _compass(Canvas c, Offset at, double r) {
  c.drawCircle(at, r, _line(const Color(0x885B4630), r * .06));
  for (var k = 0; k < 8; k++) {
    final a = k * math.pi / 4;
    final len = k.isEven ? r * 1.15 : r * .7;
    final tip = at + Offset(math.cos(a), math.sin(a)) * len;
    final l1 = at + Offset(math.cos(a + 1.57), math.sin(a + 1.57)) * r * .14;
    final l2 = at - Offset(math.cos(a + 1.57), math.sin(a + 1.57)) * r * .14;
    c.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(l1.dx, l1.dy)
          ..lineTo(l2.dx, l2.dy)
          ..close(),
        _fill(k == 6 ? const Color(0xCCB5442E) : const Color(0x995B4630)));
  }
}

/// A speck of the ground of scene [z].
void _speck(Canvas c, int z, Offset at, double s, int k) {
  switch (z) {
    case 0: // a tuft of grass
      final p = _line(const Color(0x993F8A3C), math.max(1, s * .22));
      for (final d in const [-.5, 0.0, .5]) {
        c.drawLine(at, at + Offset(d * s, -s * (1 - d.abs() * .5)), p);
      }
    case 1: // a ripple in the sand
      c.drawArc(Rect.fromCenter(center: at, width: s * 3, height: s),
          math.pi, math.pi, false, _line(const Color(0x66B98A3A), s * .2));
    case 2: // petals
      c.drawCircle(at, s * .34,
          _fill(k.isEven ? const Color(0xCCFFFFFF) : const Color(0xCCEF7FA2)));
    case 3: // snow on the rock
      c.drawOval(Rect.fromCenter(center: at, width: s * 2.2, height: s * .8),
          _fill(const Color(0x99FFFFFF)));
    default: // an ember
      c.drawCircle(at, s * .7,
          Paint()
            ..color = const Color(0x55FF7A2F)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .5));
      c.drawCircle(at, s * .22, _fill(const Color(0xFFFFC04A)));
  }
}

/// Something to remember scene [z] by, at [at] and about [s] across: a
/// lighthouse or a cottage, a tent or an oasis, a gate or a lantern, a
/// llama or a pine, a dead tree or a pool of lava.
void _landmark(Canvas c, int z, Offset at, double s, int k) {
  final ink = _line(_ink.withAlpha(170), math.max(1, s * .06));
  final odd = _hash(k + 31) < .5;
  switch (z) {
    case 0:
      if (odd) {
        // A lighthouse, striped.
        for (var f = 0; f < 4; f++) {
          final y = at.dy + s * .5 - (f + 1) * s * .3, wd = s * (.5 - f * .05);
          c.drawRect(Rect.fromLTWH(at.dx - wd / 2, y, wd, s * .3),
              _fill(f.isEven ? const Color(0xFFD9412F) : Colors.white));
        }
        c.drawRect(
            Rect.fromLTRB(at.dx - s * .25, at.dy - s * .7, at.dx + s * .25,
                at.dy + s * .5),
            ink);
        c.drawRect(
            Rect.fromCenter(
                center: at - Offset(0, s * .82), width: s * .34, height: s * .24),
            _fill(const Color(0xFFFFD45A)));
        c.drawPath(
            Path()
              ..moveTo(at.dx - s * .26, at.dy - s * .94)
              ..lineTo(at.dx, at.dy - s * 1.2)
              ..lineTo(at.dx + s * .26, at.dy - s * .94)
              ..close(),
            _fill(const Color(0xFF26365E)));
      } else {
        // A cottage with a red roof.
        final wall =
            Rect.fromCenter(center: at + Offset(0, s * .2), width: s, height: s * .6);
        c.drawRect(wall, _fill(const Color(0xFFFFF4D6)));
        c.drawRect(wall, ink);
        final roof = Path()
          ..moveTo(wall.left - s * .12, wall.top)
          ..lineTo(at.dx, wall.top - s * .5)
          ..lineTo(wall.right + s * .12, wall.top)
          ..close();
        c.drawPath(roof, _fill(const Color(0xFFC7452F)));
        c.drawPath(roof, ink);
        c.drawRect(
            Rect.fromLTWH(at.dx - s * .1, wall.bottom - s * .34, s * .2, s * .34),
            _fill(const Color(0xFF7A4A22)));
      }
    case 1:
      if (odd) {
        // An oasis: a pond and a palm.
        c.drawOval(
            Rect.fromCenter(
                center: at + Offset(s * .2, s * .4), width: s * 1.3, height: s * .44),
            _fill(const Color(0xFF6FC3D8)));
        final trunk = Path()
          ..moveTo(at.dx - s * .3, at.dy + s * .45)
          ..quadraticBezierTo(
              at.dx - s * .34, at.dy - s * .1, at.dx - s * .12, at.dy - s * .5);
        c.drawPath(trunk, _line(const Color(0xFF8B5A2B), s * .13));
        final top = at + Offset(-s * .12, -s * .5);
        for (var f = 0; f < 5; f++) {
          final a = -math.pi * (.08 + f * .21);
          c.drawPath(
              Path()
                ..moveTo(top.dx, top.dy)
                ..quadraticBezierTo(
                    top.dx + math.cos(a) * s * .4,
                    top.dy + math.sin(a) * s * .5,
                    top.dx + math.cos(a) * s * .62,
                    top.dy + math.sin(a) * s * .2 + s * .12),
              _line(const Color(0xFF3F8F4A), s * .12));
        }
      } else {
        // A tent of the caravan, striped.
        final p = Path()
          ..moveTo(at.dx - s * .7, at.dy + s * .5)
          ..lineTo(at.dx, at.dy - s * .45)
          ..lineTo(at.dx + s * .7, at.dy + s * .5)
          ..close();
        c.drawPath(p, _fill(const Color(0xFFF4E6C4)));
        c.save();
        c.clipPath(p);
        for (var f = -2; f <= 2; f += 2) {
          c.drawLine(Offset(at.dx, at.dy - s * .45),
              Offset(at.dx + f * s * .3, at.dy + s * .5),
              _line(const Color(0xFFB5442E), s * .12));
        }
        c.restore();
        c.drawPath(p, ink);
        c.drawPath(
            Path()
              ..moveTo(at.dx - s * .14, at.dy + s * .5)
              ..lineTo(at.dx, at.dy + s * .05)
              ..lineTo(at.dx + s * .14, at.dy + s * .5)
              ..close(),
            _fill(const Color(0xFF4A3220)));
      }
    case 2:
      if (odd) {
        // A red gate.
        final red = _line(const Color(0xFFD9412F), s * .14);
        c.drawLine(at + Offset(-s * .4, s * .5), at + Offset(-s * .36, -s * .4), red);
        c.drawLine(at + Offset(s * .4, s * .5), at + Offset(s * .36, -s * .4), red);
        c.drawLine(at + Offset(-s * .5, -s * .12), at + Offset(s * .5, -s * .12), red);
        c.drawPath(
            Path()
              ..moveTo(at.dx - s * .72, at.dy - s * .5)
              ..quadraticBezierTo(
                  at.dx, at.dy - s * .34, at.dx + s * .72, at.dy - s * .5),
            _line(const Color(0xFF26365E), s * .16));
      } else {
        // A stone lantern, lit.
        c.drawRect(
            Rect.fromCenter(
                center: at + Offset(0, s * .28), width: s * .18, height: s * .44),
            _fill(const Color(0xFF8E8A84)));
        c.drawRect(
            Rect.fromCenter(
                center: at + Offset(0, s * .48), width: s * .5, height: s * .1),
            _fill(const Color(0xFF6F6B66)));
        final box = Rect.fromCenter(
            center: at - Offset(0, s * .1), width: s * .44, height: s * .34);
        c.drawCircle(box.center, s * .5,
            Paint()
              ..color = const Color(0x55FFD45A)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .2));
        c.drawRect(box, _fill(const Color(0xFFFFD45A)));
        c.drawRect(box, ink);
        c.drawPath(
            Path()
              ..moveTo(box.left - s * .14, box.top)
              ..quadraticBezierTo(
                  at.dx, box.top - s * .42, box.right + s * .14, box.top)
              ..close(),
            _fill(const Color(0xFF4A4642)));
      }
    case 3:
      if (odd) {
        // A llama looking on.
        final wool = _fill(const Color(0xFFF7EFE2));
        final body = Rect.fromCenter(
            center: at + Offset(0, s * .12), width: s * .8, height: s * .4);
        for (final dx in const [-.28, -.12, .14, .3]) {
          c.drawLine(at + Offset(dx * s, s * .2), at + Offset(dx * s, s * .52),
              _line(const Color(0xFFE2D5C0), s * .09));
        }
        c.drawRRect(RRect.fromRectAndRadius(body, Radius.circular(s * .18)), wool);
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(body.right - s * .2, at.dy - s * .55, s * .18, s * .6),
                Radius.circular(s * .08)),
            wool);
        c.drawOval(
            Rect.fromCenter(
                center: Offset(body.right - s * .04, at.dy - s * .55),
                width: s * .34,
                height: s * .22),
            wool);
        c.drawLine(Offset(body.right - s * .16, at.dy - s * .64),
            Offset(body.right - s * .18, at.dy - s * .8), _line(const Color(0xFFF7EFE2), s * .07));
        c.drawCircle(Offset(body.right - s * .0, at.dy - s * .58), s * .03, _fill(_ink));
        // Its blanket.
        c.drawRect(
            Rect.fromCenter(
                center: at + Offset(-s * .04, s * .06), width: s * .34, height: s * .3),
            _fill(const Color(0xFFD9412F)));
        c.drawRect(
            Rect.fromCenter(
                center: at + Offset(-s * .04, s * .06), width: s * .34, height: s * .08),
            _fill(const Color(0xFFF2B632)));
      } else {
        // A pine with snow.
        c.drawRect(Rect.fromLTWH(at.dx - s * .06, at.dy + s * .25, s * .12, s * .28),
            _fill(const Color(0xFF5B3A2A)));
        for (var f = 0; f < 3; f++) {
          final y = at.dy + s * .3 - f * s * .32, wd = s * (.56 - f * .13);
          c.drawPath(
              Path()
                ..moveTo(at.dx - wd, y)
                ..lineTo(at.dx, y - s * .5)
                ..lineTo(at.dx + wd, y)
                ..close(),
              _fill(const Color(0xFF2F6B4F)));
          c.drawPath(
              Path()
                ..moveTo(at.dx - wd * .4, y - s * .3)
                ..lineTo(at.dx, y - s * .5)
                ..lineTo(at.dx + wd * .4, y - s * .3)
                ..close(),
              _fill(Colors.white));
        }
      }
    default:
      if (odd) {
        // A pool of lava.
        final pool = Rect.fromCenter(center: at + Offset(0, s * .2), width: s * 1.3, height: s * .6);
        c.drawOval(pool.inflate(s * .12), _fill(const Color(0xFF2E2422)));
        c.drawOval(pool, _fill(const Color(0xFFFF7A2F)));
        c.drawOval(pool.deflate(s * .14), _fill(const Color(0xFFFFD45A)));
      } else {
        // A burnt tree.
        final wood = _line(const Color(0xFF1F1816), s * .12);
        c.drawLine(at + Offset(0, s * .5), at - Offset(0, s * .3), wood);
        c.drawLine(at - Offset(0, s * .05), at + Offset(-s * .36, -s * .42),
            _line(const Color(0xFF1F1816), s * .08));
        c.drawLine(at - Offset(0, s * .2), at + Offset(s * .32, -s * .56),
            _line(const Color(0xFF1F1816), s * .08));
        c.drawLine(at + Offset(s * .16, -s * .38), at + Offset(s * .4, -s * .34),
            _line(const Color(0xFF1F1816), s * .05));
      }
  }
}

/// One thing of scene [z] at [at], about [s] across.
void _thing(Canvas c, int z, Offset at, double s, int k) {
  final ink = _line(_ink.withAlpha(150), math.max(1, s * .06));
  switch (z) {
    case 0: // a tree, or a few flowers
      if (k % 3 == 0) {
        for (var f = 0; f < 3; f++) {
          c.drawCircle(at + Offset((f - 1) * s * .4, _hash(k + f) * s * .3),
              s * .13, _fill(const [Color(0xFFFFF4D6), Color(0xFFE2457D)][f % 2]));
        }
      } else {
        c.drawRect(Rect.fromLTWH(at.dx - s * .08, at.dy, s * .16, s * .5),
            _fill(const Color(0xFF8B5A2B)));
        c.drawCircle(at - Offset(0, s * .15), s * .45,
            _fill(const Color(0xFF4F9E4A)));
        c.drawCircle(at - Offset(s * .12, s * .28), s * .2,
            _fill(const Color(0xFF79BD62)));
      }
    case 1: // a pyramid, a cactus or a dune
      if (k % 3 == 0) {
        final p = Path()
          ..moveTo(at.dx - s * .8, at.dy + s * .5)
          ..lineTo(at.dx, at.dy - s * .6)
          ..lineTo(at.dx + s * .8, at.dy + s * .5)
          ..close();
        c.drawPath(p, _fill(const Color(0xFFD9A441)));
        c.drawPath(
            Path()
              ..moveTo(at.dx, at.dy - s * .6)
              ..lineTo(at.dx + s * .8, at.dy + s * .5)
              ..lineTo(at.dx + s * .15, at.dy + s * .5)
              ..close(),
            _fill(const Color(0xFFB98228)));
        c.drawPath(p, ink);
      } else if (k % 3 == 1) {
        final green = _line(const Color(0xFF4E8F5A), s * .24);
        c.drawLine(at + Offset(0, s * .5), at - Offset(0, s * .5), green);
        c.drawLine(at + Offset(-s * .32, 0), at + Offset(0, s * .1),
            _line(const Color(0xFF4E8F5A), s * .16));
        c.drawLine(at + Offset(-s * .32, 0), at + Offset(-s * .32, -s * .25),
            _line(const Color(0xFF4E8F5A), s * .16));
        c.drawLine(at + Offset(s * .3, -s * .1), at + Offset(s * .3, -s * .35),
            _line(const Color(0xFF4E8F5A), s * .16));
        c.drawLine(at + Offset(s * .3, -s * .1), at, _line(const Color(0xFF4E8F5A), s * .16));
      } else {
        c.drawArc(Rect.fromCenter(center: at, width: s * 2, height: s * .8),
            math.pi, math.pi, false, _line(const Color(0xAAC79A45), s * .1));
      }
    case 2: // bamboo, a little pagoda or a tree in blossom
      if (k % 3 == 0) {
        for (var f = 0; f < 3; f++) {
          final x = at.dx + (f - 1) * s * .26;
          c.drawLine(Offset(x, at.dy + s * .5), Offset(x, at.dy - s * .6),
              _line(const Color(0xFF5FA05A), s * .12));
          c.drawLine(Offset(x - s * .08, at.dy - f * s * .2),
              Offset(x + s * .08, at.dy - f * s * .2), _line(_ink.withAlpha(90), 1));
        }
      } else if (k % 3 == 1) {
        for (var f = 0; f < 3; f++) {
          final y = at.dy + s * .35 - f * s * .36, wd = s * (.9 - f * .2);
          c.drawRect(Rect.fromCenter(center: Offset(at.dx, y), width: wd * .6, height: s * .26),
              _fill(const Color(0xFFD9412F)));
          c.drawPath(
              Path()
                ..moveTo(at.dx - wd * .62, y - s * .1)
                ..quadraticBezierTo(at.dx, y - s * .34, at.dx + wd * .62, y - s * .1)
                ..close(),
              _fill(const Color(0xFF26365E)));
        }
      } else {
        c.drawRect(Rect.fromLTWH(at.dx - s * .06, at.dy, s * .12, s * .5),
            _fill(const Color(0xFF5B3A2A)));
        for (var f = 0; f < 4; f++) {
          c.drawCircle(
              at + Offset((_hash(k + f) - .5) * s * .7, -s * .15 - _hash(k + f + 9) * s * .3),
              s * .26, _fill(const Color(0xFFF59AB5)));
        }
      }
    case 3: // a peak with snow, or a stepped temple
      if (k % 2 == 0) {
        final p = Path()
          ..moveTo(at.dx - s * .9, at.dy + s * .5)
          ..lineTo(at.dx, at.dy - s * .8)
          ..lineTo(at.dx + s * .9, at.dy + s * .5)
          ..close();
        c.drawPath(p, _fill(const Color(0xFF6E7F92)));
        c.drawPath(
            Path()
              ..moveTo(at.dx, at.dy - s * .8)
              ..lineTo(at.dx + s * .3, at.dy - s * .36)
              ..lineTo(at.dx + s * .08, at.dy - s * .46)
              ..lineTo(at.dx - s * .1, at.dy - s * .32)
              ..lineTo(at.dx - s * .3, at.dy - s * .36)
              ..close(),
            _fill(Colors.white));
        c.drawPath(p, ink);
      } else {
        for (var f = 0; f < 3; f++) {
          c.drawRect(
              Rect.fromCenter(
                  center: Offset(at.dx, at.dy + s * .35 - f * s * .3),
                  width: s * (1.5 - f * .42),
                  height: s * .3),
              _fill(Color.lerp(const Color(0xFFC9A468), const Color(0xFF8F6E3C), f / 3)!));
        }
        c.drawCircle(at - Offset(0, s * .62), s * .14, _fill(const Color(0xFFF2B632)));
      }
    default: // burnt rocks, and cracks that glow
      if (k.isEven) {
        c.drawOval(Rect.fromCenter(center: at, width: s * 1.1, height: s * .7),
            _fill(const Color(0xFF2E2422)));
        c.drawOval(
            Rect.fromCenter(center: at - Offset(s * .12, s * .1), width: s * .5, height: s * .25),
            _fill(const Color(0xFF5E4A46)));
      } else {
        c.drawPath(
            Path()
              ..moveTo(at.dx - s * .7, at.dy)
              ..lineTo(at.dx - s * .2, at.dy - s * .25)
              ..lineTo(at.dx + s * .1, at.dy + s * .15)
              ..lineTo(at.dx + s * .7, at.dy - s * .1),
            _line(const Color(0xFFFF8F3F), s * .12));
      }
  }
}

/// The size the volcano is drawn at, as a step of the path: smaller on a
/// short board, where the rows of squares lie close together.
double _cone(BoardLayout l) {
  var room = double.infinity;
  // Only the squares above it are in its way: it rises from its own.
  for (var i = 0; i < l.count - 4; i++) {
    final d = l.stones[i] - l.stones.last;
    if (d.dy < -l.step * .5 && d.dx.abs() < l.step * 1.6) {
      room = math.min(room, d.distance);
    }
  }
  return ((room - l.step * .35) / 1.7).clamp(l.step * .55, l.step);
}

void _volcano(Canvas c, Offset at, double step) {
  final w = step * 1.9, h = step * 1.7;
  final top = at - Offset(0, h * .95);
  final cone = Path()
    ..moveTo(at.dx - w, at.dy + step * .5)
    ..quadraticBezierTo(at.dx - w * .4, at.dy - h * .2, top.dx - w * .22, top.dy)
    ..lineTo(top.dx + w * .22, top.dy)
    ..quadraticBezierTo(at.dx + w * .4, at.dy - h * .2, at.dx + w, at.dy + step * .5)
    ..close();
  c.drawPath(cone, _fill(const Color(0xFF5A4038)));
  c.save();
  c.clipPath(cone);
  c.drawRect(Rect.fromLTWH(at.dx, top.dy, w, h * 2), _fill(const Color(0x33000000)));
  // Lava running down from the crater.
  for (final (dx, len) in const [(-.12, .9), (.05, 1.3), (.16, .7)]) {
    c.drawLine(
        top + Offset(w * dx, 0),
        top + Offset(w * dx * 3.2, h * len * .55),
        _line(const Color(0xFFFF7A2F), step * .11));
    c.drawLine(
        top + Offset(w * dx, 0),
        top + Offset(w * dx * 3.2, h * len * .55),
        _line(const Color(0xFFFFD45A), step * .04));
  }
  c.restore();
  c.drawPath(cone, _line(_ink, step * .05));
  c.drawOval(Rect.fromCenter(center: top, width: w * .5, height: step * .2),
      _fill(const Color(0xFFFF8F3F)));
}

void _square(Canvas c, BoardLayout l, int i, String start, String end) {
  final first = i == 0, last = i == l.count - 1;
  final at = l.stones[i], z = _scene(l, i);
  final r = l.step * (last ? .6 : first ? .52 : .4);
  c.drawCircle(at + Offset(0, r * .12), r, _fill(const Color(0x66201810)));
  if (last) {
    c.drawCircle(at, r, _fill(const Color(0xFFF2B632)));
    c.drawCircle(at, r, _line(_ink, r * .08));
    c.drawCircle(at, r * .82, _line(const Color(0xFFB9791F), r * .05));
    c.drawPath(starPath(at - Offset(0, r * .42), r * .22), _fill(_ink));
    label(c, end, at + Offset(0, r * .2), r * .42, _ink, maxWidth: r * 1.7);
    return;
  }
  if (first) {
    c.drawCircle(at, r, _fill(const Color(0xFF3F9E5A)));
    c.drawCircle(at, r, _line(_ink, r * .08));
    label(c, start, at - Offset(0, r * .12), r * .42, Colors.white,
        maxWidth: r * 1.7);
    final y = at.dy + r * .42;
    c.drawPath(
        Path()
          ..moveTo(at.dx - r * .32, y)
          ..lineTo(at.dx + r * .32, y)
          ..moveTo(at.dx + r * .14, y - r * .16)
          ..lineTo(at.dx + r * .32, y)
          ..lineTo(at.dx + r * .14, y + r * .16),
        _line(const Color(0xFFFFE27A), r * .1));
    return;
  }
  c.drawCircle(at, r, _fill(_stones[z]));
  c.drawCircle(at, r * .8,
      _line(Color.lerp(_ground[z], _ink, .25)!.withAlpha(170), r * .09));
  c.drawCircle(at, r, _line(_ink, r * .09));
  label(c, '$i', at, r * .82, _ink);
}

// ---------------------------------------------------------------- what moves

void _moving(Canvas c, BoardLayout l, double clock) {
  final step = l.step, size = l.size;
  // The volcano breathes: a glow in the crater and smoke going up.
  final top = l.stones.last - Offset(0, _cone(l) * 1.7 * .95);
  final beat = .5 + .5 * math.sin(clock * 2.2);
  c.drawCircle(
      top,
      step * (.5 + beat * .12),
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFB02E).withAlpha((120 + 80 * beat).round()),
          const Color(0x00FF7A2F)
        ]).createShader(Rect.fromCircle(center: top, radius: step * .62)));
  for (var k = 0; k < 5; k++) {
    final f = (clock * .22 + k / 5) % 1.0;
    final at = top +
        Offset(math.sin(clock * .7 + k * 2.1) * step * .25 * f + step * .3 * f,
            -step * 1.5 * f);
    c.drawCircle(at, step * (.16 + f * .3),
        _fill(const Color(0xFF6E6260).withAlpha((150 * (1 - f)).round())));
  }
  // Now and then, a spark thrown out of it.
  final n = (clock / 2.6).floor();
  final t = clock / 2.6 - n;
  if (t < .5) {
    for (var k = 0; k < 3; k++) {
      final vx = (_hash(n * 3 + k) - .5) * step * 2.2, up = step * (2 + _hash(n + k));
      final u = t / .5;
      c.drawCircle(top + Offset(vx * u, -up * u + up * 1.2 * u * u),
          step * .06, _fill(const Color(0xFFFFD45A).withAlpha((255 * (1 - u)).round())));
    }
  }
  if (l.wheel > 24) {
    // A little boat on the sea in the middle, back and forth.
    final sea = l.wheels[1] + Offset(0, l.wheel * .35);
    final bx = math.sin(clock * .11) * l.wheel * 1.5;
    final at =
        sea + Offset(bx, -l.wheel * .5 + math.sin(clock * 1.6) * step * .03);
    final s = step * .22, way = math.cos(clock * .11) >= 0 ? 1.0 : -1.0;
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(way, 1);
    c.rotate(math.sin(clock * 1.6) * .06);
    c.drawPath(
        Path()
          ..moveTo(-s, 0)
          ..lineTo(s * 1.1, 0)
          ..lineTo(s * .7, s * .5)
          ..lineTo(-s * .7, s * .5)
          ..close(),
        _fill(const Color(0xFF8B5A2B)));
    c.drawLine(Offset.zero, Offset(0, -s * 1.5), _line(_ink, s * .1));
    c.drawPath(
        Path()
          ..moveTo(s * .08, -s * 1.45)
          ..lineTo(s * .9, -s * .3)
          ..lineTo(s * .08, -s * .2)
          ..close(),
        _fill(const Color(0xFFFFF8E7)));
    c.restore();
  }
  // Clouds drifting over the whole map, with their shadow of nothing.
  for (var k = 0; k < 3; k++) {
    final x = ((clock * (6 + k * 2.5) + _hash(k) * size.width * 1.4) %
            (size.width + step * 4)) -
        step * 2;
    final y = size.height * (.18 + k * .27);
    for (final (dx, r) in const [(-.5, .3), (0.0, .42), (.5, .3)]) {
      c.drawCircle(Offset(x + dx * step, y), step * r,
          _fill(const Color(0x55FFFFFF)));
    }
  }
}
