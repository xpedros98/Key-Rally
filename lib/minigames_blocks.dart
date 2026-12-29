import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

/// Falling blocks: wooden toy bricks drop into a box, and every full row
/// is cleared away. Everyone plays at once, each in their own box, and
/// everyone gets the same bricks in the same order.
///
/// ← → move, ↑ turns the brick, ↓ lets it fall faster, space drops it.
class BlocksMini extends MiniGame {
  BlocksMini(super.seed, super.ctx) {
    _next = _draw();
    _spawn();
  }

  static const wide = 8, tall = 13;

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

  /// The box: 0 for empty, or a colour number plus one.
  final cells = List.filled(wide * tall, 0);
  List<(int, int)> piece = [];
  int kind = 0, px = 0, py = 0;
  late int _next;
  double _fall = 0;
  int lines = 0, placed = 0;

  /// Rows on their way out, and the seconds left of their flash.
  List<int> clearing = [];
  double _flash = 0, _spilt = 0;

  double get _pace {
    final quick = ctx.older ? .5 : .75;
    return math.max(ctx.older ? .12 : .2, quick - clock * .004);
  }

  int _draw() => rnd.nextInt(ctx.older ? shapes.length : 9);

  bool _fits(List<(int, int)> p, int x, int y) {
    for (final (dx, dy) in p) {
      final cx = x + dx, cy = y + dy;
      if (cx < 0 || cx >= wide || cy >= tall) return false;
      if (cy >= 0 && cells[cy * wide + cx] != 0) return false;
    }
    return true;
  }

  void _spawn() {
    kind = _next;
    _next = _draw();
    piece = List.of(shapes[kind]);
    final w = piece.fold<int>(0, (m, c) => math.max(m, c.$1)) + 1;
    px = (wide - w) ~/ 2;
    py = 0;
    _fall = 0;
    if (!_fits(piece, px, py)) {
      // The box is full to the top: it is tipped out, and on we go.
      cells.fillRange(0, cells.length, 0);
      _spilt = 1;
      add(-40);
    }
  }

  /// The brick turned a quarter, pushed back against the top left.
  List<(int, int)> _turned() {
    final t = [for (final (x, y) in piece) (-y, x)];
    final minX = t.fold<int>(99, (m, c) => math.min(m, c.$1));
    final minY = t.fold<int>(99, (m, c) => math.min(m, c.$2));
    return [for (final (x, y) in t) (x - minX, y - minY)];
  }

  /// Where the brick would land if it fell from where it is.
  int get landing {
    var y = py;
    while (_fits(piece, px, y + 1)) {
      y++;
    }
    return y;
  }

  void _lock() {
    for (final (dx, dy) in piece) {
      final cy = py + dy;
      if (cy >= 0) cells[cy * wide + px + dx] = kind + 1;
    }
    placed++;
    add(2);
    clearing = [
      for (var y = 0; y < tall; y++)
        if (List.generate(wide, (x) => cells[y * wide + x])
            .every((c) => c != 0))
          y
    ];
    if (clearing.isEmpty) {
      _spawn();
    } else {
      _flash = .28;
      piece = [];
    }
  }

  void _clear() {
    final n = clearing.length;
    for (final y in clearing) {
      for (var row = y; row > 0; row--) {
        for (var x = 0; x < wide; x++) {
          cells[row * wide + x] = cells[(row - 1) * wide + x];
        }
      }
      cells.fillRange(0, wide, 0);
    }
    lines += n;
    // Two rows at once are worth more than two rows apart.
    add(const [0, 60, 150, 280, 450, 650][math.min(n, 5)]);
    clearing = [];
    _spawn();
  }

  @override
  void update(double dt) {
    _spilt = math.max(0, _spilt - dt * 2);
    if (clearing.isNotEmpty) {
      _flash -= dt;
      if (_flash <= 0) _clear();
      return;
    }
    _fall += dt;
    while (_fall >= _pace && clearing.isEmpty) {
      _fall -= _pace;
      if (_fits(piece, px, py + 1)) {
        py++;
      } else {
        _lock();
      }
    }
  }

  @override
  void key(String k) {
    if (clearing.isNotEmpty || piece.isEmpty) return;
    switch (k) {
      case 'left':
        if (_fits(piece, px - 1, py)) px--;
      case 'right':
        if (_fits(piece, px + 1, py)) px++;
      case 'down':
        if (_fits(piece, px, py + 1)) {
          py++;
          _fall = 0;
        }
      case 'up':
        final t = _turned();
        // Against a wall or another brick, it shuffles aside to turn.
        for (final shift in const [0, -1, 1, -2, 2]) {
          if (_fits(t, px + shift, py)) {
            piece = t;
            px += shift;
            break;
          }
        }
      case ' ':
        py = landing;
        _lock();
    }
  }

  // ---- drawing: a toy box on a playroom floor

  @override
  void draw(Canvas c, double w) {
    const h = MiniGame.high;
    // The playroom: a wall with stripes, a skirting board, a wooden floor.
    c.drawRect(
        Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFCEBCB));
    for (var x = 0.0; x < w; x += 44) {
      c.drawRect(Rect.fromLTWH(x, 0, 22, 350),
          Paint()..color = const Color(0x14E0483A));
    }
    c.drawRect(
        Rect.fromLTWH(0, 350, w, 14), Paint()..color = const Color(0xFFFFF8E7));
    c.drawRect(Rect.fromLTWH(0, 364, w, h - 364),
        Paint()..color = const Color(0xFFC79A6B));
    for (var x = -20.0; x < w; x += 90) {
      c.drawLine(
          Offset(x, 364),
          Offset(x - 40, h),
          Paint()
            ..color = const Color(0x33603A1E)
            ..strokeWidth = 2);
    }
    // A few bricks left about on the floor.
    for (final (fx, fy, n) in const [
      (.08, 392.0, 4),
      (.9, 404.0, 1),
      (.82, 380.0, 6)
    ]) {
      paintBrick(c, Rect.fromLTWH(fx * w, fy, 34, 34), colours[n]);
    }

    final side = math.min((h - 40) / tall, (w - 230) / wide).clamp(14.0, 32.0);
    final box = Rect.fromLTWH((w - side * wide) / 2 - 60,
        (h - side * tall) / 2 + 4, side * wide, side * tall);
    final tip = _spilt > 0 ? math.sin(_spilt * math.pi) * .05 : 0.0;
    c.save();
    c.translate(box.center.dx, box.bottom);
    c.rotate(tip);
    c.translate(-box.center.dx, -box.bottom);
    // The box, of plywood.
    card(c, box.inflate(9), const Color(0xFFB98B4E),
        radius: 10, edge: 3, drop: 6);
    c.drawRect(box, Paint()..color = const Color(0xFF3A2C4A));
    for (var x = 1; x < wide; x++) {
      c.drawLine(
          Offset(box.left + x * side, box.top),
          Offset(box.left + x * side, box.bottom),
          Paint()..color = const Color(0x18FFFFFF));
    }
    Rect at(int x, int y) =>
        Rect.fromLTWH(box.left + x * side, box.top + y * side, side, side);
    for (var y = 0; y < tall; y++) {
      final going = clearing.contains(y);
      for (var x = 0; x < wide; x++) {
        final v = cells[y * wide + x];
        if (v == 0) continue;
        paintBrick(
            c,
            at(x, y),
            going
                ? Color.lerp(colours[v - 1], Colors.white, .7)!
                : colours[v - 1]);
      }
      if (going) {
        c.drawRect(
            Rect.fromLTWH(box.left, box.top + y * side, box.width, side),
            Paint()
              ..color = Colors.white
                  .withAlpha((200 * (_flash / .28)).round().clamp(0, 255)));
      }
    }
    if (piece.isNotEmpty) {
      // Where it would land, as a shadow; then the brick itself, sliding
      // down between one step and the next.
      final land = landing;
      for (final (dx, dy) in piece) {
        if (land + dy >= 0) {
          c.drawRRect(
              RRect.fromRectAndRadius(at(px + dx, land + dy).deflate(3),
                  Radius.circular(side * .16)),
              Paint()
                ..color = colours[kind].withAlpha(90)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5);
        }
      }
      final slide = _fits(piece, px, py + 1)
          ? (_fall / _pace).clamp(0.0, 1.0) * side
          : 0.0;
      c.save();
      c.clipRect(box);
      for (final (dx, dy) in piece) {
        paintBrick(
            c, at(px + dx, py + dy).shift(Offset(0, slide)), colours[kind]);
      }
      c.restore();
    }
    c.restore();

    // The next brick, the rows so far, and the keys.
    final panel = Rect.fromLTWH(box.right + 26, box.top + 6, 132, 132);
    card(c, panel, Vint.paperLight, radius: 14, edge: 2.5, drop: 4);
    label(c, ctx.t('nextbrick'), panel.topCenter + const Offset(0, 18), 16,
        Vint.inkSoft,
        font: 'Rubik', weight: FontWeight.w800);
    final next = shapes[_next];
    final nw = next.fold<int>(0, (m, e) => math.max(m, e.$1)) + 1;
    final nh = next.fold<int>(0, (m, e) => math.max(m, e.$2)) + 1;
    const ns = 24.0;
    for (final (dx, dy) in next) {
      paintBrick(
          c,
          Rect.fromLTWH(panel.center.dx - nw * ns / 2 + dx * ns,
              panel.center.dy + 10 - nh * ns / 2 + dy * ns, ns, ns),
          colours[_next]);
    }
    final rows = Rect.fromLTWH(panel.left, panel.bottom + 16, 132, 62);
    card(c, rows, Vint.paperLight, radius: 14, edge: 2.5, drop: 4);
    label(c, '$lines', rows.center - const Offset(0, 8), 30, Vint.ink);
    label(c, ctx.t('rows'), rows.center + const Offset(0, 18), 14, Vint.inkSoft,
        font: 'Rubik', weight: FontWeight.w800);
    if (clock < 10) {
      label(c, ctx.t('blockkeys'), Offset(panel.center.dx, rows.bottom + 44),
          15, Vint.ink,
          font: 'Rubik', weight: FontWeight.w800, maxWidth: 150);
    }
  }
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
