// Team blocks: the falling bricks of minigames_blocks.dart, but a whole
// team fills one box together. Everyone has a brick of their own falling
// at the same time, and a full row is everybody's.
//
// Each page moves its own brick, so the keys answer at once, and tells the
// teacher's page where the brick is now and then and where it came to
// rest. The teacher's page keeps the box: it is what settles two bricks
// that wanted the same place.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'group.dart';
import 'minigames.dart';
import 'minigames_blocks.dart';
import 'minigames_extra.dart' show sceneHorizon;
import 'minigames_group.dart';
import 'party.dart';

/// A label that gets smaller to fit in [max].
void _fit(Canvas c, String s, Offset at, double size, Color color, double max,
    {String font = 'Lilita'}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontFamily: font, fontSize: size)),
    textDirection: TextDirection.ltr,
  )..layout();
  final k = tp.width > max && max > 0 ? max / tp.width : 1.0;
  tp.dispose();
  label(c, s, at, size * k, color, font: font);
}

/// Brick number [kind], turned [rot] quarters and pushed against the top
/// left.
List<(int, int)> brickCells(int kind, int rot) {
  var p = BlocksMini.shapes[kind % BlocksMini.shapes.length];
  for (var i = 0; i < rot % 4; i++) {
    final t = [for (final (x, y) in p) (-y, x)];
    final minX = t.fold<int>(99, (m, c) => math.min(m, c.$1));
    final minY = t.fold<int>(99, (m, c) => math.min(m, c.$2));
    p = [for (final (x, y) in t) (x - minX, y - minY)];
  }
  return p;
}

/// A box of bricks: 0 for empty, or the number of who put it there, from 1.
class BrickBox {
  BrickBox(this.wide, this.tall) : cells = List.filled(wide * tall, 0);
  final int wide, tall;
  final List<int> cells;

  bool fits(List<(int, int)> p, int x, int y) {
    for (final (dx, dy) in p) {
      final cx = x + dx, cy = y + dy;
      if (cx < 0 || cx >= wide || cy >= tall) return false;
      if (cy >= 0 && cells[cy * wide + cx] != 0) return false;
    }
    return true;
  }

  /// Where a brick at ([x], [y]) comes to rest: up out of whatever is in
  /// its way, then down as far as it goes.
  int rest(List<(int, int)> p, int x, int y) {
    while (!fits(p, x, y) && y > -6) {
      y--;
    }
    while (fits(p, x, y + 1)) {
      y++;
    }
    return y;
  }

  /// Takes the full rows out and says how many there were.
  int sweep() {
    var n = 0;
    for (var y = 0; y < tall; y++) {
      var full = true;
      for (var x = 0; x < wide; x++) {
        if (cells[y * wide + x] == 0) full = false;
      }
      if (!full) continue;
      n++;
      for (var row = y; row > 0; row--) {
        for (var x = 0; x < wide; x++) {
          cells[row * wide + x] = cells[(row - 1) * wide + x];
        }
      }
      cells.fillRange(0, wide, 0);
    }
    return n;
  }

  String pack() => String.fromCharCodes(
      [for (final v in cells) v == 0 ? 46 : 96 + v.clamp(1, 26)]);

  void unpack(String s) {
    for (var i = 0; i < cells.length; i++) {
      final ch = i < s.length ? s.codeUnitAt(i) : 46;
      cells[i] = ch == 46 ? 0 : (ch - 96).clamp(0, 26);
    }
  }
}

class WallRules extends GroupRules {
  WallRules(super.seed, super.party) {
    boxes = [
      for (var t = 0; t < 2; t++) BrickBox(widthFor(team(t).length), tall)
    ];
  }

  static const tall = 14;

  /// The more players, the wider the box, so there is room for everyone.
  /// Three columns each, so nobody is in anybody's way: up to 36 across
  /// for a team of eleven or more.
  static int widthFor(int players) => (3 + players * 3).clamp(8, 36);

  /// What a row is worth (two at once are worth more than two apart), and
  /// a brick put down.
  static const rowPrize = [0, 120, 300, 540, 840, 1200];
  static const brickPoints = 4;

  late final List<BrickBox> boxes;
  final rows = [0, 0], spills = [0, 0];

  /// Where each player's brick is: kind, turn, x and y.
  final falling = <String, List<int>>{};
  final _done = <String, int>{}; // the last brick each one put down

  List<int>? _brick(Object? x) {
    if (x is! List || x.length != 4) return null;
    final out = [for (final v in x) intOf(v)];
    if (out.contains(null)) return null;
    final b = out.cast<int>();
    if (b[0] < 0 || b[0] >= BlocksMini.shapes.length) return null;
    return [b[0], b[1] % 4, b[2].clamp(-2, 40), b[3].clamp(-6, tall)];
  }

  @override
  void tick(double dt) {}

  @override
  void move(Member who, Map<String, dynamic> m) {
    final box = boxes[who.team.clamp(0, 1)];
    final at = _brick(m['p']);
    if (at != null) {
      falling[who.id] = at;
      dirty = true;
    }
    final put = _brick(m['l']);
    final k = intOf(m['k']);
    if (put == null || k == null || k <= (_done[who.id] ?? 0)) return;
    // Nobody puts bricks down faster than they fall.
    if (allow(who, 2.5, 8) == 0) return;
    _done[who.id] = k;
    falling.remove(who.id);
    dirty = true;
    final t = who.team.clamp(0, 1);
    final mates = team(t);
    final cells = brickCells(put[0], put[1]);
    final w = cells.fold<int>(0, (a, c) => math.max(a, c.$1)) + 1;
    final x = put[2].clamp(0, box.wide - w);
    final y = box.rest(cells, x, put[3]);
    if (cells.any((c) => y + c.$2 < 0)) {
      // Up to the top: the box is tipped out and the team starts again.
      box.cells.fillRange(0, box.cells.length, 0);
      spills[t]++;
      // Losing everything in it is cost enough: no points are taken.
      return;
    }
    final mark = 1 + math.max(0, mates.indexWhere((x) => x.id == who.id)) % 26;
    for (final (dx, dy) in cells) {
      box.cells[(y + dy) * box.wide + x + dx] = mark;
    }
    add(who, brickPoints);
    final n = box.sweep();
    if (n == 0) return;
    rows[t] += n;
    // A row is everybody's. A wider box takes more bricks for each row, so
    // a row in it is worth more to each: big and small teams come out even.
    final each = rowPrize[math.min(n, rowPrize.length - 1)] *
        box.wide /
        (8 * math.max(1, mates.length));
    for (final mate in mates) {
      add(mate, each.round());
    }
  }

  @override
  Map<String, dynamic> view() => {
        'w': [boxes[0].wide, boxes[1].wide],
        'h': tall,
        'g': [boxes[0].pack(), boxes[1].pack()],
        'p': falling,
        'r': rows,
        'e': spills,
        'a': _done,
      };
}

class _Pending {
  _Pending(this.k, this.brick, this.cells, this.sent);
  final int k;
  final List<int> brick; // kind, turn, x, y
  final List<int> cells; // where it sits in the box
  double sent;
}

/// The page of someone filling the team's box.
class WallMini extends GroupMini {
  WallMini(super.seed, super.ctx);

  BrickBox box = BrickBox(8, WallRules.tall);
  List<(int, int)> piece = [];
  int kind = 0, rot = 0, px = 0, py = 0;
  int? _next;
  int _n = 0; // bricks put down so far
  double _fall = 0, _since = 0;
  String _told = '';
  int _spills = -1;
  double _spilt = 0, _rowFlash = 0;
  int _rows = 0;
  final _waiting = <_Pending>[]; // put down, not yet seen in the box
  math.Random? _own;

  int get _mark {
    final i = mates(team).indexWhere((m) => m.id == me);
    return 1 + math.max(0, i) % 26;
  }

  double get _pace => ctx.older ? .5 : .75;

  int _draw() => (_own ??= math.Random(me.hashCode ^ 77))
      .nextInt(ctx.older ? BlocksMini.shapes.length : 9);

  bool _free(List<(int, int)> p, int x, int y) {
    if (!box.fits(p, x, y)) return false;
    for (final w in _waiting) {
      for (final (dx, dy) in p) {
        if (w.cells.contains((y + dy) * box.wide + x + dx)) return false;
      }
    }
    return true;
  }

  /// Where the brick would land in column [x] (its own, if none is given).
  int landingAt([int? x]) {
    var y = py;
    while (_free(piece, x ?? px, y + 1)) {
      y++;
    }
    return y;
  }

  void _spawn() {
    kind = _next ?? _draw();
    _next = _draw();
    rot = 0;
    piece = brickCells(kind, 0);
    final w = piece.fold<int>(0, (m, c) => math.max(m, c.$1)) + 1;
    // Everyone's bricks come in at their own place along the top.
    final all = mates(team);
    final i = math.max(0, all.indexWhere((m) => m.id == me));
    final at = (i + .5) / math.max(1, all.length) * box.wide - w / 2;
    px = at.round().clamp(0, box.wide - w);
    py = 0;
    _fall = 0;
    // No room even at the top: down it goes all the same, and the
    // teacher's page tips the box out.
    if (!_free(piece, px, py)) _lock();
  }

  void _lock() {
    _n++;
    final brick = [kind, rot, px, py];
    _waiting.add(_Pending(
        _n,
        brick,
        [
          for (final (dx, dy) in piece)
            if (py + dy >= 0) (py + dy) * box.wide + px + dx
        ],
        clock));
    send({'l': brick, 'k': _n}, now: true);
    piece = [];
    if (_waiting.length < 4) _spawn();
  }

  @override
  void heard() {
    final wide = v['w'], grids = v['g'];
    if (wide is! List || grids is! List || wide.length != 2) return;
    final w = intOf(wide[team]) ?? 8;
    if (w != box.wide) box = BrickBox(w, intOf(v['h']) ?? WallRules.tall);
    box.unpack('${grids[team]}');
    final done = intOf((v['a'] as Map?)?[me]) ?? 0;
    _waiting.removeWhere((p) => p.k <= done);
    final e = v['e'], r = v['r'];
    final spills = e is List ? intOf(e[team]) ?? 0 : 0;
    if (spills != _spills) {
      if (_spills >= 0) _spilt = 1;
      _spills = spills;
    }
    final rows = r is List ? intOf(r[team]) ?? 0 : 0;
    if (rows > _rows) _rowFlash = .5;
    _rows = rows;
    if (piece.isEmpty) {
      if (_waiting.length < 4) _spawn();
    } else {
      // A teammate's brick has landed where this one was: up and out.
      while (!_free(piece, px, py) && py > -4) {
        py--;
      }
    }
  }

  @override
  void step(double dt) {
    _spilt = math.max(0, _spilt - dt * 2);
    _rowFlash = math.max(0, _rowFlash - dt);
    // A brick put down that the box still does not show got lost: again.
    for (final p in _waiting) {
      if (clock - p.sent >= GroupMini.again) {
        p.sent = clock;
        send({'l': p.brick, 'k': p.k}, now: true);
      }
    }
    if (v.isEmpty || piece.isEmpty) return;
    _fall += dt;
    while (_fall >= _pace && piece.isNotEmpty) {
      _fall -= _pace;
      if (_free(piece, px, py + 1)) {
        py++;
      } else {
        _lock();
      }
    }
    // Where the brick is, for the others to see it fall.
    _since += dt;
    final now = '$kind/$rot/$px/$py';
    if (_since >= .5 && now != _told && piece.isNotEmpty) {
      _since = 0;
      _told = now;
      send({
        'p': [kind, rot, px, py]
      });
    }
  }

  @override
  void key(String k) {
    if (v.isEmpty || piece.isEmpty) return;
    switch (k) {
      case 'left':
        if (_free(piece, px - 1, py)) px--;
      case 'right':
        if (_free(piece, px + 1, py)) px++;
      case 'down':
        if (_free(piece, px, py + 1)) {
          py++;
          _fall = 0;
        }
      case 'up':
        final t = brickCells(kind, rot + 1);
        for (final shift in const [0, -1, 1, -2, 2]) {
          if (_free(t, px + shift, py)) {
            piece = t;
            rot = (rot + 1) % 4;
            px += shift;
            break;
          }
        }
      case ' ':
        py = landingAt();
        _lock();
    }
  }

  // ---- the picture

  Color _colour(int mark) =>
      BlocksMini.colours[(mark - 1) % BlocksMini.colours.length];

  @override
  void backdrop(Canvas c, double w) {
    const h = MiniGame.high;
    c.drawRect(
        Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFE6D9BF));
    final stripe = Vint.teams[team].withAlpha(22);
    for (var x = 0.0; x < w; x += 44) {
      c.drawRect(Rect.fromLTWH(x, 0, 22, 372), Paint()..color = stripe);
    }
    // Built at the foot of the volcano.
    sceneHorizon(c, w, 4, 372, 3, alpha: 80);
    c.drawRect(
        Rect.fromLTWH(0, 372, w, 12), Paint()..color = const Color(0xFFEFE6D2));
    c.drawRect(Rect.fromLTWH(0, 384, w, h - 384),
        Paint()..color = const Color(0xFFC79A6B));
  }

  @override
  void scene(Canvas c, double w) {
    const h = MiniGame.high;
    final wide = box.wide, tall = box.tall;
    final side = math.min((h - 64) / tall, (w - 210) / wide).clamp(10.0, 30.0);
    final r = Rect.fromLTWH((w - side * wide) / 2 - 80, h - 22 - side * tall,
        side * wide, side * tall);
    _fit(c, ctx.t('t$team'), Offset(r.center.dx, 16), 22, Vint.teams[team],
        r.width);
    final tip = _spilt > 0 ? math.sin(_spilt * math.pi) * .04 : 0.0;
    c.save();
    c.translate(r.center.dx, r.bottom);
    c.rotate(tip);
    c.translate(-r.center.dx, -r.bottom);
    card(c, r.inflate(8), Vint.teams[team], radius: 10, edge: 3, drop: 6);
    c.drawRect(r, Paint()..color = const Color(0xFF3A2C4A));
    for (var x = 1; x < wide; x++) {
      c.drawLine(
          Offset(r.left + x * side, r.top),
          Offset(r.left + x * side, r.bottom),
          Paint()..color = const Color(0x18FFFFFF));
    }
    Rect at(int x, int y) =>
        Rect.fromLTWH(r.left + x * side, r.top + y * side, side, side);
    for (var i = 0; i < box.cells.length; i++) {
      final m = box.cells[i];
      if (m != 0) paintBrick(c, at(i % wide, i ~/ wide), _colour(m));
    }
    for (final p in _waiting) {
      for (final i in p.cells) {
        paintBrick(c, at(i % wide, i ~/ wide), _colour(_mark));
      }
    }
    c.save();
    c.clipRect(r);
    // The teammates' bricks, a little see-through, each under its name.
    final all = mates(team);
    final others = v['p'];
    if (others is Map) {
      for (var i = 0; i < all.length; i++) {
        final m = all[i];
        final b = others[m.id];
        if (m.id == me || b is! List || b.length != 4) continue;
        final cells = brickCells(intOf(b[0]) ?? 0, intOf(b[1]) ?? 0);
        final x = intOf(b[2]) ?? 0, y = intOf(b[3]) ?? 0;
        for (final (dx, dy) in cells) {
          paintBrick(c, at(x + dx, y + dy), _colour(1 + i % 26), alpha: .5);
        }
        final name = m.name.length > 8 ? m.name.substring(0, 8) : m.name;
        label(c, name, at(x, y).topLeft + Offset(side, -9), 12, Vint.paperLight,
            font: 'Rubik', weight: FontWeight.w800);
      }
    }
    if (piece.isNotEmpty) {
      final land = landingAt();
      for (final (dx, dy) in piece) {
        if (land + dy < 0) continue;
        c.drawRRect(
            RRect.fromRectAndRadius(
                at(px + dx, land + dy).deflate(3), Radius.circular(side * .16)),
            Paint()
              ..color = Colors.white.withAlpha(150)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5);
      }
      final slide = _free(piece, px, py + 1)
          ? (_fall / _pace).clamp(0.0, 1.0) * side
          : 0.0;
      for (final (dx, dy) in piece) {
        final q = at(px + dx, py + dy).shift(Offset(0, slide));
        paintBrick(c, q, _colour(_mark));
        c.drawRRect(
            RRect.fromRectAndRadius(q.deflate(1), Radius.circular(side * .16)),
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
    }
    if (_rowFlash > 0) {
      c.drawRect(r,
          Paint()..color = Colors.white.withAlpha((200 * _rowFlash).round()));
    }
    c.restore();
    c.restore();

    // Beside the box: the next brick, the rows of both teams and the keys.
    final x = r.right + 26;
    final panel = Rect.fromLTWH(x, r.top + 4, 138, 112);
    card(c, panel, Vint.paperLight, radius: 14, edge: 2.5, drop: 4);
    label(c, ctx.t('nextbrick'), panel.topCenter + const Offset(0, 16), 15,
        Vint.inkSoft,
        font: 'Rubik', weight: FontWeight.w800);
    final next = brickCells(_next ?? 0, 0);
    final nw = next.fold<int>(0, (m, e) => math.max(m, e.$1)) + 1;
    final nh = next.fold<int>(0, (m, e) => math.max(m, e.$2)) + 1;
    const ns = 20.0;
    for (final (dx, dy) in next) {
      paintBrick(
          c,
          Rect.fromLTWH(panel.center.dx - nw * ns / 2 + dx * ns,
              panel.center.dy + 12 - nh * ns / 2 + dy * ns, ns, ns),
          _colour(_mark));
    }
    final rows = v['r'];
    for (var t = 0; t < 2; t++) {
      final card0 = Rect.fromLTWH(x, panel.bottom + 14 + t * 62, 138, 52);
      card(c, card0, Vint.teams[t], radius: 12, edge: 2.5, drop: 3);
      label(c, '${rows is List ? intOf(rows[t]) ?? 0 : 0}',
          card0.centerLeft + const Offset(30, 0), 30, Vint.paperLight);
      _fit(c, ctx.t('rows'), card0.center + const Offset(22, 0), 16,
          Vint.paperLight, 70,
          font: 'Rubik');
    }
    if (clock < 12) {
      label(c, ctx.t('wallkeys'), Offset(panel.center.dx, panel.bottom + 164),
          14, Vint.ink,
          font: 'Rubik', weight: FontWeight.w800, maxWidth: 150);
    }
  }
}
