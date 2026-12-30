// A game about electricity: batteries and bulbs that stay where they are,
// and pieces of cable in between that turn a quarter each click. A bulb
// lights up only in a closed circuit: the current leaves the + of the
// battery, goes through the bulb and comes back to the -. Later on there are
// switches to close, cables that split in three and pieces of wood and
// plastic, which the current cannot get through.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const wiresStrings = <String, Map<String, String>>{
  'ca': {
    'm_wires': 'Encén les bombetes',
    'h_wires':
        'Clica els cables per girar-los i tanca el circuit: el corrent surt del + de la pila, passa per la bombeta i ha de tornar al −.',
    'wiresdemo': 'Mira com es fa',
    'wiresturn':
        'Clica els cables i tanca la volta: del + a la bombeta i fins al −',
    'wiresclosed': 'Circuit tancat! El corrent surt del + i torna al −',
    'wiresseries': 'Un sol circuit pot passar per dues bombetes',
    'wiresshort':
        'Curtcircuit! El corrent torna a la pila sense passar per la bombeta',
    'wiresall': "Totes les bombetes s'han d'encendre",
    'wiresswitch':
        "L'interruptor obert talla el corrent: clica'l per tancar-lo",
    'wiresstop':
        'El corrent passa pel coure, però no per la fusta ni pel plàstic',
    'wiressplit': 'Un cable que es divideix pot encendre dues bombetes',
    'wireswood': 'La fusta no deixa passar el corrent!',
    'wiresplastic': 'El plàstic no deixa passar el corrent!',
    'wiresdone': 'Llum!',
  },
  'es': {
    'm_wires': 'Enciende las bombillas',
    'h_wires':
        'Haz clic en los cables para girarlos y cierra el circuito: la corriente sale del + de la pila, pasa por la bombilla y tiene que volver al −.',
    'wiresdemo': 'Mira cómo se hace',
    'wiresturn':
        'Gira los cables y cierra la vuelta: del + a la bombilla y hasta el −',
    'wiresclosed': '¡Circuito cerrado! La corriente sale del + y vuelve al −',
    'wiresseries': 'Un solo circuito puede pasar por dos bombillas',
    'wiresshort':
        '¡Cortocircuito! La corriente vuelve a la pila sin pasar por la bombilla',
    'wiresall': 'Todas las bombillas se tienen que encender',
    'wiresswitch':
        'El interruptor abierto corta la corriente: haz clic para cerrarlo',
    'wiresstop':
        'La corriente pasa por el cobre, pero no por la madera ni el plástico',
    'wiressplit': 'Un cable que se divide puede encender dos bombillas',
    'wireswood': '¡La madera no deja pasar la corriente!',
    'wiresplastic': '¡El plástico no deja pasar la corriente!',
    'wiresdone': '¡Luz!',
  },
  'en': {
    'm_wires': 'Light the bulbs',
    'h_wires':
        'Click the cables to turn them and close the circuit: the current leaves the + of the battery, goes through the bulb and has to get back to the −.',
    'wiresdemo': 'Watch how it is done',
    'wiresturn':
        'Turn the cables and close the loop: from + to the bulb and back to −',
    'wiresclosed':
        'Closed circuit! The current leaves the + and comes back to the −',
    'wiresseries': 'One circuit can go through two bulbs',
    'wiresshort':
        'Short circuit! The current gets back without going through the bulb',
    'wiresall': 'Every bulb has to light up',
    'wiresswitch': 'An open switch cuts the current: click it to close it',
    'wiresstop': 'Current goes through copper, but not through wood or plastic',
    'wiressplit': 'A cable that splits can light two bulbs',
    'wireswood': 'Wood does not let the current through!',
    'wiresplastic': 'Plastic does not let the current through!',
    'wiresdone': 'Light!',
  },
};

String _say(MiniCtx ctx, String key) =>
    (wiresStrings[ctx.lang] ?? wiresStrings['ca']!)[key] ?? key;

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w, [StrokeCap cap = StrokeCap.round]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = cap
  ..strokeJoin = StrokeJoin.round;

enum Part { none, battery, bulb, wire, toggle }

enum Stuff { copper, wood, plastic }

/// The four sides of a square are 0 up, 1 right, 2 down and 3 left; the
/// ways out of a piece are a bit for each.
int turned(int mask, int quarters) {
  final q = quarters % 4;
  return ((mask << q) | (mask >> (4 - q))) & 15;
}

const _way = [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)];

/// One square of the board.
class Cell {
  Cell(this.part, this.base,
      {this.goal, this.stuff = Stuff.copper, this.plus = 1});
  final Part part;
  final int base;
  final Stuff stuff;

  /// The ways out it has in the answer; null for the ones nobody needs.
  final int? goal;

  /// For a battery: the side its + is on. The - is on the opposite one.
  final int plus;

  /// Quarter turns so far, and how far the drawing has got.
  int turn = 0;
  double shown = 0;

  /// For a switch.
  bool closed = false;

  /// The current that leaves it by each side (below zero, that comes in),
  /// and how much of its glow is on, from 0 to 1.
  List<double> flow = const [0, 0, 0, 0];
  double fill = 0;

  /// Which end of a battery it is joined to, current or not: 1 for the +,
  /// -1 for the -, 0 for neither.
  int live = 0;

  double get current => flow.fold(0, (a, b) => math.max(a, b.abs()));

  /// For a bulb: its colour, and whether it has given its points.
  int colour = 0;
  bool paid = false;

  int get mask => turned(base, turn);
  bool get still => (turn - shown).abs() < .02;
  bool get conducts => switch (part) {
        Part.none => false,
        Part.toggle => closed,
        _ => stuff == Stuff.copper && still,
      };
  bool get lit => part == Part.bulb && fill >= 1;
}

/// [loops] circuits, each a closed loop of [least] to [most] squares with a
/// battery and a bulb; [more] bulbs in those same loops; [splits] shortcuts
/// across a loop, with a bulb of their own; [toggles] switches; [spare]
/// cables nobody needs and [stops] of wood or plastic.
typedef WireLevel = ({
  int cols,
  int rows,
  int loops,
  int least,
  int most,
  int more,
  int splits,
  int toggles,
  int spare,
  int stops,
  String hint,
});

const wireLevels = <WireLevel>[
  (
    cols: 3, rows: 2, loops: 1, least: 6, most: 6, more: 0, //
    splits: 0, toggles: 0, spare: 0, stops: 0, hint: 'wiresturn'
  ),
  (
    cols: 4, rows: 3, loops: 1, least: 8, most: 10, more: 0, //
    splits: 0, toggles: 0, spare: 0, stops: 0, hint: 'wiresturn'
  ),
  (
    cols: 4, rows: 3, loops: 1, least: 8, most: 10, more: 1, //
    splits: 0, toggles: 0, spare: 1, stops: 0, hint: 'wiresseries'
  ),
  (
    cols: 5, rows: 3, loops: 1, least: 8, most: 10, more: 0, //
    splits: 0, toggles: 1, spare: 2, stops: 0, hint: 'wiresswitch'
  ),
  (
    cols: 5, rows: 3, loops: 1, least: 8, most: 10, more: 1, //
    splits: 0, toggles: 0, spare: 1, stops: 3, hint: 'wiresstop'
  ),
  (
    cols: 5, rows: 4, loops: 1, least: 8, most: 12, more: 0, //
    splits: 1, toggles: 0, spare: 2, stops: 1, hint: 'wiressplit'
  ),
  (
    cols: 5, rows: 4, loops: 2, least: 6, most: 8, more: 0, //
    splits: 0, toggles: 1, spare: 1, stops: 2, hint: 'wiresall'
  ),
  (
    cols: 6, rows: 4, loops: 2, least: 6, most: 10, more: 1, //
    splits: 0, toggles: 1, spare: 2, stops: 2, hint: 'wiresall'
  ),
  (
    cols: 6, rows: 4, loops: 2, least: 6, most: 8, more: 0, //
    splits: 1, toggles: 2, spare: 1, stops: 2, hint: 'wiresall'
  ),
];

const _lights = [
  Color(0xFFFFD43B),
  Color(0xFFFF5D5D),
  Color(0xFF4DB5FF),
  Color(0xFF5BD66B),
  Color(0xFFC77DFF),
  Color(0xFFFF9A3C),
];

/// A board as it is once done: the ways out of each square, and what goes
/// where. Of the batteries, the side of the + too.
class _Plan {
  final ways = <int, int>{}, batteries = <int, int>{};
  final bulbs = <int>{}, toggles = <int>{};
}

class WiresMini extends MiniGame {
  WiresMini(super.seed, super.ctx) {
    _layDemo();
  }

  double _w = 900;

  /// Boards done. The older ones skip the first two kinds.
  int level = 0;
  WireLevel get plan =>
      wireLevels[math.min(level + (ctx.older ? 2 : 0), wireLevels.length - 1)];

  int cols = 0, rows = 0;
  List<Cell> cells = [];

  /// The example at the start plays itself; a click goes past it.
  bool demo = true;
  double _demoTime = 0;
  int _demoClicks = 0;
  static const _demoAt = [(1.1, 5), (2.0, 2), (2.6, 2)];
  static const _demoEnd = 5.2;

  static const _look = 2.2; // seconds to look at the lights of a done board
  double _end = 0;
  int _hover = -1;
  Stuff? _blocked; // what is stopping the current right now
  bool _short = false; // a battery whose current meets no bulb

  void _layDemo() {
    cols = 3;
    rows = 2;
    cells = [
      Cell(Part.wire, 6, goal: 6),
      Cell(Part.battery, 10),
      Cell(Part.wire, 3, goal: 12),
      Cell(Part.wire, 3, goal: 3),
      Cell(Part.bulb, 10),
      Cell(Part.wire, 12, goal: 9),
    ];
  }

  /// The square next to [i] on side [d], or -1 off the board.
  int beside(int i, int d) {
    final x = i % cols + _way[d].dx.toInt(), y = i ~/ cols + _way[d].dy.toInt();
    return x < 0 || y < 0 || x >= cols || y >= rows ? -1 : y * cols + x;
  }

  bool _on(int i, bool anySwitch) =>
      cells[i].conducts || (anySwitch && cells[i].part == Part.toggle);

  /// The square that [i] is joined to by its side [d], or -1.
  int _joined(int i, int d, bool anySwitch) {
    if (cells[i].mask & (1 << d) == 0) return -1;
    final j = beside(i, d);
    if (j < 0 || !_on(i, anySwitch) || !_on(j, anySwitch)) return -1;
    return cells[j].mask & (1 << ((d + 2) % 4)) != 0 ? j : -1;
  }

  /// Bulbs resist 1, a battery pushes 1; cables hardly resist.
  static const _cableG = 1000.0, _innerG = 10.0;

  /// The least current that lights a bulb, that counts as any, and the one
  /// that only a short circuit gives.
  static const _lights1 = .15, _some = .02, _tooMuch = 4.0;

  /// The current leaving each square by each side, worked out as in a real
  /// circuit: what goes into any point comes out of it. So nothing moves
  /// until there is a way all round, from the + back to the -. With
  /// [anySwitch], as if every switch were closed.
  List<List<double>> currents({bool anySwitch = false}) {
    // A point for each square; two for batteries and bulbs, one each end.
    final first = <int>[];
    var n = 0;
    for (final c in cells) {
      first.add(n);
      n += c.part == Part.battery || c.part == Part.bulb ? 2 : 1;
    }
    int point(int i, int d) {
      final c = cells[i];
      return switch (c.part) {
        Part.battery => first[i] + (d == c.plus ? 0 : 1),
        Part.bulb => first[i] + (d == _sides(c.mask).first ? 0 : 1),
        _ => first[i],
      };
    }

    final m = [for (var i = 0; i < n; i++) List.filled(n + 1, 0.0)];
    void join(int a, int b, double g) {
      m[a][a] += g;
      m[b][b] += g;
      m[a][b] -= g;
      m[b][a] -= g;
    }

    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      if (c.part == Part.battery) {
        join(first[i], first[i] + 1, _innerG);
        m[first[i]][n] += _innerG;
        m[first[i] + 1][n] -= _innerG;
      } else if (c.part == Part.bulb) {
        join(first[i], first[i] + 1, 1);
      }
      for (final d in const [1, 2]) {
        final j = _joined(i, d, anySwitch);
        if (j >= 0) join(point(i, d), point(j, d + 2 & 3), _cableG);
      }
    }
    // A trace of a leak everywhere, so that loose pieces have an answer too.
    for (var i = 0; i < n; i++) {
      m[i][i] += 1e-7;
    }
    for (var i = 0; i < n; i++) {
      for (var k = i + 1; k < n; k++) {
        final f = m[k][i] / m[i][i];
        if (f == 0) continue;
        for (var j = i; j <= n; j++) {
          m[k][j] -= f * m[i][j];
        }
      }
    }
    final v = List.filled(n, 0.0);
    for (var i = n - 1; i >= 0; i--) {
      var sum = m[i][n];
      for (var j = i + 1; j < n; j++) {
        sum -= m[i][j] * v[j];
      }
      v[i] = sum / m[i][i];
    }
    return [
      for (var i = 0; i < cells.length; i++)
        [
          for (var d = 0; d < 4; d++)
            if (_joined(i, d, anySwitch) case final j when j >= 0)
              (v[point(i, d)] - v[point(j, (d + 2) % 4)]) * _cableG
            else
              0.0
        ]
    ];
  }

  /// A new board: first the answer is laid, then its pieces are turned, so
  /// it can always be done.
  void _lay() {
    final p = plan;
    cols = p.cols;
    rows = p.rows;
    _Plan? laid;
    while (laid == null) {
      laid = _answer(p);
    }
    final _Plan(:ways, :batteries, :bulbs, :toggles) = laid;
    // Wood and plastic go where they are most in the way: beside the most
    // squares of the answer.
    int near(int i) => [
          for (var d = 0; d < 4; d++)
            if (ways.containsKey(beside(i, d))) d
        ].length;
    final free = [
      for (var i = 0; i < cols * rows; i++)
        if (!ways.containsKey(i)) i
    ]
      ..shuffle(rnd)
      ..sort((a, b) => near(b) - near(a));
    final stops = free.take(p.stops).toSet();
    final spare = free.skip(p.stops).take(p.spare).toSet();
    final colours = [for (var i = 0; i < _lights.length; i++) i]..shuffle(rnd);
    cells = [
      for (var i = 0; i < cols * rows; i++)
        if (batteries.containsKey(i))
          Cell(Part.battery, ways[i]!, plus: batteries[i]!)
        else if (bulbs.contains(i))
          Cell(Part.bulb, ways[i]!)..colour = colours.removeLast()
        else if (toggles.contains(i))
          Cell(Part.toggle, ways[i]!, goal: ways[i])
        else if (ways.containsKey(i))
          Cell(Part.wire, _shape(ways[i]!), goal: ways[i])
        else if (stops.contains(i))
          Cell(Part.wire, rnd.nextBool() ? 5 : 3,
              stuff: rnd.nextBool() ? Stuff.wood : Stuff.plastic)
        else if (spare.contains(i))
          Cell(Part.wire, rnd.nextInt(3) == 0 ? 5 : 3)
        else
          Cell(Part.none, 0)
    ];
    // No current to begin with, not even with the switches closed.
    var tries = 0;
    do {
      if (++tries > 200) return _lay();
      for (final c in cells) {
        if (c.part != Part.wire) continue;
        c.turn = rnd.nextInt(4);
        c.shown = c.turn.toDouble();
      }
    } while (currents(anySwitch: true).any((f) => f.any((x) => x > _some)));
  }

  /// The piece a way through is cut from: straight, bent or in three.
  static int _shape(int mask) {
    if (mask == 5 || mask == 10) return 5;
    return const [7, 11, 13, 14].contains(mask) ? 7 : 3;
  }

  /// Lays the circuits of [p] at random; null if they did not fit.
  _Plan? _answer(WireLevel p) {
    final plan = _Plan();
    final ways = plan.ways;
    int side(int a, int b) => [0, 1, 2, 3].firstWhere((d) => beside(a, d) == b);
    void join(int a, int b) {
      ways[a] = (ways[a] ?? 0) | (1 << side(a, b));
      ways[b] = (ways[b] ?? 0) | (1 << side(b, a));
    }

    bool straight(int i) => ways[i] == 5 || ways[i] == 10;
    int any(List<int> from) => from[rnd.nextInt(from.length)];
    final cables = <int>[]; // squares that may still become something else

    for (var n = 0; n < p.loops; n++) {
      // The smallest loop, four squares, that grows by pushing out a bit of
      // its side at a time: it is always a loop.
      final x = rnd.nextInt(cols - 1), y = rnd.nextInt(rows - 1);
      final at = y * cols + x;
      final loop = [at, at + 1, at + 1 + cols, at + cols];
      if (loop.any(ways.containsKey)) return null;
      final long = p.least + 2 * rnd.nextInt((p.most - p.least) ~/ 2 + 1);
      while (loop.length < long) {
        final out = <(int, int, int)>[];
        for (var i = 0; i < loop.length; i++) {
          final a = loop[i], b = loop[(i + 1) % loop.length];
          for (final d in [(side(a, b) + 1) % 4, (side(a, b) + 3) % 4]) {
            final a2 = beside(a, d), b2 = beside(b, d);
            if (a2 < 0 || b2 < 0) continue;
            if ([a2, b2].any((q) => ways.containsKey(q) || loop.contains(q))) {
              continue;
            }
            out.add((i, a2, b2));
          }
        }
        if (out.isEmpty) return null;
        final (i, a2, b2) = out[rnd.nextInt(out.length)];
        loop.insertAll(i + 1, [a2, b2]);
      }
      for (var i = 0; i < loop.length; i++) {
        join(loop[i], loop[(i + 1) % loop.length]);
      }

      // The branches: one all round or, with a way across, three.
      var arms = [loop];
      if (n < p.splits) {
        final from = rnd.nextInt(loop.length);
        final across = <int>[];
        var here = loop[from], to = -1;
        for (var steps = 0; steps < 4 && to < 0; steps++) {
          final open = [
            for (var d = 0; d < 4; d++)
              if (beside(here, d) case final j
                  when j >= 0 && !ways.containsKey(j) && !across.contains(j))
                j
          ];
          if (open.isEmpty) return null;
          across.add(here = any(open));
          final ends = [
            for (var d = 0; d < 4; d++)
              if (loop.indexOf(beside(here, d)) case final k
                  when k >= 0 && k != from)
                k
          ];
          if (ends.isNotEmpty) to = any(ends);
        }
        if (to < 0) return null;
        final all = [loop[from], ...across, loop[to]];
        for (var i = 0; i + 1 < all.length; i++) {
          join(all[i], all[i + 1]);
        }
        final a = math.min(from, to), b = math.max(from, to);
        arms = [
          loop.sublist(a + 1, b),
          [...loop.sublist(b + 1), ...loop.sublist(0, a)],
          across,
        ];
        if (arms.any((e) => e.isEmpty)) return null;
      }
      // The battery in one of the branches; a bulb in each of the others,
      // or the current would take the way without one.
      final homes = [
        for (final arm in arms)
          if (arm.any(straight)) arm
      ];
      if (homes.isEmpty) return null;
      final home = homes[rnd.nextInt(homes.length)];
      final battery = any(home.where(straight).toList());
      final ends = _sides(ways[battery]!);
      plan.batteries[battery] = ends[rnd.nextInt(2)];
      final near = [for (final d in ends) beside(battery, d)];
      for (final arm in arms) {
        if (arms.length > 1 && arm == home) continue;
        final room = [
          for (final i in arm)
            if (i != battery && !near.contains(i)) i
        ];
        plan.bulbs.add(any(room.isEmpty ? arm : room));
      }
      for (final arm in arms) {
        cables.addAll(arm.where(
            (i) => !plan.batteries.containsKey(i) && !plan.bulbs.contains(i)));
      }
    }
    cables.shuffle(rnd);
    final lines = cables.where(straight).take(p.toggles).toList();
    if (lines.length < p.toggles) return null;
    plan.toggles.addAll(lines);
    cables.removeWhere(lines.contains);
    // There have to be some cables left to turn.
    if (cables.length < p.more + 2) return null;
    plan.bulbs.addAll(cables.take(p.more));
    if (cols * rows - ways.length < p.spare + p.stops) return null;
    return plan;
  }

  void _begin() {
    demo = false;
    _lay();
  }

  /// Turns the piece on square [i], or works its switch.
  void press(int i) {
    final c = cells[i];
    if (c.part == Part.wire) {
      c.turn++;
      c.fill = 0;
    } else if (c.part == Part.toggle) {
      c.closed = !c.closed;
      c.fill = 0;
    } else if (c.lit) {
      c.colour = (c.colour + 1) % _lights.length; // just for fun
    }
  }

  void _flow(double dt) {
    for (final c in cells) {
      // Never past the quarter it is going to.
      c.shown = math.min(c.turn.toDouble(), c.shown + dt * 7);
    }
    // All the current moves at once, or none of it.
    final flows = currents();
    _short = false;
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i]..flow = flows[i];
      c.live = 0;
      final on = c.current > (c.part == Part.bulb ? _lights1 : _some);
      c.fill = on ? math.min(1, c.fill + dt * 3) : 0;
      if (c.part == Part.battery && c.current > _tooMuch) _short = true;
    }
    // What is joined to each end of a battery, to see where the gap is.
    for (var b = 0; b < cells.length; b++) {
      if (cells[b].part != Part.battery) continue;
      for (final end in const [1, -1]) {
        final d = end > 0 ? cells[b].plus : (cells[b].plus + 2) % 4;
        final queue = [_joined(b, d, false)];
        while (queue.isNotEmpty) {
          final i = queue.removeLast();
          if (i < 0 || cells[i].live != 0) continue;
          if (cells[i].part == Part.battery) continue;
          cells[i].live = end;
          queue.addAll([for (var e = 0; e < 4; e++) _joined(i, e, false)]);
        }
      }
    }
    // Is a piece of wood or plastic what is in the gap?
    _blocked = null;
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      if (c.stuff == Stuff.copper || !c.still) continue;
      for (final d in _sides(c.mask)) {
        final j = beside(i, d);
        if (j < 0) continue;
        final o = cells[j];
        if ((o.live != 0 || o.part == Part.battery) &&
            o.mask & (1 << ((d + 2) % 4)) != 0) {
          _blocked = c.stuff;
        }
      }
    }
  }

  @override
  void update(double dt) {
    dt = math.min(dt, .1);
    if (demo) {
      _demoTime += dt;
      while (_demoClicks < _demoAt.length &&
          _demoTime >= _demoAt[_demoClicks].$1) {
        press(_demoAt[_demoClicks++].$2);
      }
      if (_demoTime >= _demoEnd) _begin();
    }
    _flow(dt);
    if (demo) return;
    if (_end > 0) {
      _end -= dt;
      if (_end <= 0) {
        level++;
        _lay();
      }
      return;
    }
    final bulbs = cells.where((c) => c.part == Part.bulb).toList();
    var points = 0;
    for (final b in bulbs) {
      if (b.lit && !b.paid) {
        b.paid = true;
        points += 15;
      }
    }
    if (bulbs.every((b) => b.lit)) {
      _end = _look;
      points += 20 + 5 * math.min(level, 8);
    }
    if (points > 0) add(points);
  }

  @override
  void key(String k) {
    if (demo) _begin();
  }

  double get _side =>
      math.min(104, math.min(346 / rows, (_w - 30) / cols)).toDouble();
  Offset get _corner =>
      Offset((_w - _side * cols) / 2, 54 + (346 - _side * rows) / 2);

  /// The middle of square [i] on the sheet.
  Offset centre(int i) =>
      _corner + Offset(i % cols + .5, i ~/ cols + .5) * _side;

  int _at(Offset p) {
    final q = (p - _corner) / _side;
    final x = q.dx.floor(), y = q.dy.floor();
    return x < 0 || y < 0 || x >= cols || y >= rows ? -1 : y * cols + x;
  }

  @override
  void pointer(String kind, Offset at) {
    if (demo) {
      if (kind == 'down') _begin();
      return;
    }
    _hover = _at(at);
    if (kind != 'down' || _hover < 0) return;
    // While the lights are being looked at, only their colours change.
    if (_end > 0 && cells[_hover].part != Part.bulb) return;
    press(_hover);
  }

  /// The way from side [a] to side [b] of a square [s] wide around (0, 0),
  /// or from the middle if [a] is -1. A cable in three goes by the middle.
  static Path _run(int a, int b, double s, {bool corner = false}) {
    final to = _way[b] * (s / 2);
    if (a < 0) {
      return Path()
        ..moveTo(0, 0)
        ..lineTo(to.dx, to.dy);
    }
    final from = _way[a] * (s / 2);
    final path = Path()..moveTo(from.dx, from.dy);
    if ((a - b).abs() == 2) return path..lineTo(to.dx, to.dy);
    if (corner) {
      return path
        ..lineTo(0, 0)
        ..lineTo(to.dx, to.dy);
    }
    const k = .45;
    return path
      ..cubicTo(from.dx * k, from.dy * k, to.dx * k, to.dy * k, to.dx, to.dy);
  }

  static List<int> _sides(int mask) => [
        for (var d = 0; d < 4; d++)
          if (mask & (1 << d) != 0) d
      ];

  /// The cable of a piece with ways out [mask], as it lies.
  static List<Path> _cable(int mask, double s) {
    final d = _sides(mask);
    if (d.length == 2) return [_run(d[0], d[1], s)];
    return [for (final e in d) _run(-1, e, s)];
  }

  /// Which side of its cap (-1 left, 1 right) the cable of a bulb that comes
  /// by side [d] belongs to, the other one coming by [other].
  static int _hand(int d, int other) => switch (d) {
        1 => 1,
        3 => -1,
        0 => other == 3 ? 1 : -1,
        _ => -_hand(other, d),
      };

  /// The cable from side [d] of a square to the cap of the bulb in it: as in
  /// a real one, it touches the cap by one side or by the tip underneath. A
  /// start and then curves, three points each. From above it goes round the
  /// glass.
  static List<Offset> _lead(int d, int other, double s) {
    final k = _hand(d, other).toDouble();
    return [
      for (final (x, y) in switch (d) {
        0 => [
            (0.0, -.5), (0.0, -.36), (.35, -.42), (.35, -.1), //
            (.35, .1), (.33, .22), (.085, .22)
          ],
        2 => [(0.0, .5), (0.0, .43), (0.0, .37), (0.0, .3)],
        _ => [(.5, 0.0), (.3, 0.0), (.34, .22), (.085, .22)],
      })
        Offset(x * k * s, y * s)
    ];
  }

  static void _curves(Path path, List<Offset> q) {
    for (var i = 1; i + 2 < q.length; i += 3) {
      path.cubicTo(q[i].dx, q[i].dy, q[i + 1].dx, q[i + 1].dy, q[i + 2].dx,
          q[i + 2].dy);
    }
  }

  /// The whole way through a bulb, from side [a] to side [b]: into the cap,
  /// up one post, along the filament, down the other post and out again.
  static Path _throughBulb(int a, int b, double s) {
    final into = _lead(a, b, s), out = _lead(b, a, s);
    final k = _hand(a, b) * s;
    final path = Path()..moveTo(into.first.dx, into.first.dy);
    _curves(path, into);
    for (final (x, y) in const [
      (.035, .2), (.035, .1), (.1, -.06), (.066, -.13), (.033, -.05), //
      (0.0, -.13),
      (-.033, -.05), (-.066, -.13), (-.1, -.06), (-.035, .1), (-.035, .2),
    ]) {
      path.lineTo(x * k, y * s);
    }
    path.lineTo(out.last.dx, out.last.dy);
    _curves(path, out.reversed.toList());
    return path;
  }

  static const _cold = Color(0xFF1F4E79);
  static const _hot = Color(0xFFFFC21A);
  static const _plusRed = Color(0xFFE0523A), _minusBlue = Color(0xFF4FA3F0);

  /// The colour of a copper cable: red if it is joined to a +, blue if to a
  /// -, dark if to neither.
  static Color _copper(Cell c) => switch (c.live) {
        1 => _plusRed,
        -1 => _minusBlue,
        _ => _cold,
      };

  void _drawWire(Canvas c, Cell cell, double s) {
    final cable = _cable(cell.base, s);
    final wide = cell.stuff == Stuff.copper ? .11 : .2;
    final colour = switch (cell.stuff) {
      Stuff.copper => _copper(cell),
      Stuff.wood => const Color(0xFFB9803F),
      Stuff.plastic => const Color(0xFFF08DB4),
    };
    c.save();
    c.rotate(cell.shown * math.pi / 2);
    for (final path in cable) {
      c.drawPath(path, _s(Vint.ink, s * (wide + .045), StrokeCap.butt));
    }
    for (final path in cable) {
      c.drawPath(path, _s(colour, s * wide, StrokeCap.butt));
    }
    if (cell.stuff == Stuff.wood) {
      c.drawPath(cable.single, _s(const Color(0xFF8A5A28), 1.6));
      c.drawPath(cable.single.shift(Offset(s * .045, s * .045)),
          _s(const Color(0x888A5A28), 1.2));
    } else if (cell.stuff == Stuff.plastic) {
      // A drinking straw, with its stripes.
      for (final m in cable.single.computeMetrics()) {
        for (var f = .08; f < 1; f += .17) {
          final t = m.getTangentForOffset(m.length * f)!;
          final n = Offset(-t.vector.dy, t.vector.dx) * s * .1;
          c.drawLine(t.position - n, t.position + n + t.vector * 4,
              _s(const Color(0xFFFFF3F8), s * .045, StrokeCap.butt));
        }
      }
    }
    if (cable.length == 3) {
      c.drawCircle(Offset.zero, s * .11, _p(Vint.ink));
      c.drawCircle(Offset.zero, s * .085, _p(_copper(cell)));
    }
    c.restore();
  }

  /// The current in a piece, that comes in by one side and leaves by
  /// another: sparks and arrows run along it, from the + round to the -.
  void _drawCurrent(Canvas c, int i, double s) {
    final cell = cells[i];
    if (cell.fill <= 0) return;
    final sides = _sides(cell.mask);
    final hot = cell.current > _tooMuch ? const Color(0xFFFF5A36) : _hot;
    final beat = (25 + 25 * math.sin(clock * 9)).round();
    final runs = [
      for (final a in sides)
        if (cell.flow[a] < -_some)
          for (final b in sides)
            if (cell.flow[b] > _some)
              cell.part == Part.bulb
                  ? _throughBulb(a, b, s)
                  : _run(a, b, s, corner: sides.length == 3)
    ];
    for (final path in runs) {
      c.drawPath(
          path,
          _s(hot.withAlpha(((90 + beat) * cell.fill).round()), s * .26,
              StrokeCap.butt));
    }
    for (final path in runs) {
      c.drawPath(
          path,
          _s(hot.withAlpha((255 * cell.fill).round()), s * .11,
              StrokeCap.butt));
    }
    for (final path in runs) {
      for (final m in path.computeMetrics()) {
        // The same share of every piece each second, so that they go on
        // smoothly from one to the next.
        for (var n = 0; n < 3; n++) {
          final f = (n / 3 + clock * 1.1) % 1;
          final t = m.getTangentForOffset(m.length * f)!;
          if (n > 0) {
            c.drawCircle(t.position, s * .045, _p(Colors.white));
            continue;
          }
          final go = t.vector * s * .1, out = Offset(-go.dy, go.dx);
          final arrow = Path()
            ..addPolygon([
              t.position + go * 1.2,
              t.position - go * .6 + out,
              t.position - go * .6 - out
            ], true);
          c.drawPath(arrow, _p(Colors.white));
          c.drawPath(arrow, _s(Vint.ink, 1.8));
        }
      }
    }
  }

  /// Where a cable joined to a battery ends with nothing after it: the
  /// circuit is open there.
  void _drawGaps(Canvas c, int i, double s) {
    final cell = cells[i];
    if (cell.fill > 0) return;
    for (final d in _sides(cell.mask)) {
      final end =
          cell.part == Part.battery ? (d == cell.plus ? 1 : -1) : cell.live;
      if (end == 0 || _joined(i, d, false) >= 0) continue;
      final at = _way[d] * (s * .47);
      final beat = .5 + .5 * math.sin(clock * 5);
      final colour = end > 0 ? _plusRed : _minusBlue;
      c.drawCircle(at, s * (.1 + .05 * beat),
          _p(colour.withAlpha((110 - 60 * beat).round())));
      c.drawCircle(at, s * .075, _p(Colors.white));
      c.drawCircle(at, s * .075, _s(colour, 3));
    }
  }

  void _drawBattery(Canvas c, Cell cell, double s) {
    c.save();
    // Lying on its side, with the tip, the +, towards where it pushes.
    c.rotate((cell.plus - 1) * math.pi / 2);
    final tip = Rect.fromLTRB(s * .27, -s * .08, s * .33, s * .08);
    final body = RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * .33, -s * .21, s * .27, s * .21),
        Radius.circular(s * .05));
    c.drawRect(tip, _p(const Color(0xFFD8D3C5)));
    c.drawRect(tip, _s(Vint.ink, 2.5));
    // The - in blue and the + in red, like the cables joined to them.
    c.drawRRect(body, _p(const Color(0xFF2F6FB5)));
    c.save();
    c.clipRRect(body);
    c.drawRect(
        Rect.fromLTRB(-s * .03, -s * .21, s * .27, s * .21), _p(_plusRed));
    c.drawRect(Rect.fromLTRB(-s * .33, -s * .17, s * .27, -s * .11),
        _p(const Color(0x44FFFFFF)));
    c.restore();
    c.drawRRect(body, _s(Vint.ink, 2.5));
    c.restore();
    // The signs, always the right way up.
    final sign = _s(Colors.white, s * .045), way = _way[cell.plus];
    final plus = way * (s * .12), minus = way * (-s * .18);
    final across = Offset(s * .075, 0), up = Offset(0, s * .075);
    c.drawLine(plus - across, plus + across, sign);
    c.drawLine(plus - up, plus + up, sign);
    c.drawLine(minus - across, minus + across, sign);
  }

  /// The colour of the light of a bulb. When the board is done they run
  /// through all of them.
  Color _lightOf(Cell cell) =>
      _lights[(cell.colour + (_end > 0 ? ((_look - _end) * 4).floor() : 0)) %
          _lights.length];

  /// The light a bulb gives, under the cables so that they stay clear.
  void _drawHalo(Canvas c, Cell cell, double s) {
    if (!cell.lit) return;
    final light = _lightOf(cell);
    final o = Offset(0, -s * .08);
    final r = s * (.66 + .04 * math.sin(clock * 6));
    c.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            light.withAlpha(210),
            light.withAlpha(90),
            light.withAlpha(0)
          ], stops: const [
            .25,
            .6,
            1
          ]).createShader(Rect.fromCircle(center: o, radius: r)));
  }

  /// A bulb, with the two cables joined to its cap and the filament that
  /// joins them inside: one more piece of the circuit.
  void _drawBulb(Canvas c, Cell cell, double s) {
    final lit = cell.lit;
    final sides = _sides(cell.mask);
    // From where the current comes in to where it goes out.
    final back = cell.flow[sides.first] > 0;
    final a = back ? sides.last : sides.first;
    final b = back ? sides.first : sides.last;
    final way = _throughBulb(a, b, s);
    final glass = Path()
      ..moveTo(-s * .075, s * .14)
      ..cubicTo(-s * .08, s * .06, -s * .2, s * .03, -s * .2, -s * .08)
      ..arcToPoint(Offset(s * .2, -s * .08), radius: Radius.circular(s * .2))
      ..cubicTo(s * .2, s * .03, s * .08, s * .06, s * .075, s * .14)
      ..close();
    c.drawPath(glass, _p(lit ? _lightOf(cell) : const Color(0xFFE4E6E6)));
    c.save();
    c.clipPath(glass);
    if (lit) {
      c.drawCircle(Offset(0, -s * .09), s * .14, _p(const Color(0x99FFFFFF)));
    }
    c.drawPath(way, _s(Vint.ink, s * .045));
    c.drawPath(
        way,
        _s(Color.lerp(const Color(0xFFB4B4AE), const Color(0xFFFF7A1F),
            cell.fill)!, s * .024));
    if (cell.fill > 0) {
      // The same sparks as in the cables, on their way through.
      for (final m in way.computeMetrics()) {
        for (var n = 0; n < 3; n++) {
          final f = (n / 3 + clock * 1.1) % 1;
          final at = m.getTangentForOffset(m.length * f)!.position;
          c.drawCircle(at, s * .04, _p(Colors.white));
          c.drawCircle(at, s * .04, _s(Vint.ink, 1.5));
        }
      }
    }
    c.restore();
    c.drawPath(glass, _s(Vint.ink, 2.5));
    c.drawArc(Rect.fromCircle(center: Offset(0, -s * .08), radius: s * .15),
        math.pi * 1.05, .9, false, _s(const Color(0xCCFFFFFF), 3));
    final cap = RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * .085, s * .13, s * .085, s * .3),
        Radius.circular(s * .03));
    c.drawRRect(cap, _p(const Color(0xFF7D94A8)));
    c.drawRRect(cap, _s(Vint.ink, 2.5));
    for (final y in const [.19, .25]) {
      c.drawLine(Offset(-s * .085, s * y), Offset(s * .085, s * (y - .015)),
          _s(Vint.ink, 1.6));
    }
    // The brass contacts, where each cable is joined to the cap.
    for (final q in [_lead(a, b, s).last, _lead(b, a, s).last]) {
      c.drawCircle(q, s * .05, _p(const Color(0xFFF0C552)));
      c.drawCircle(q, s * .05, _s(Vint.ink, 2));
    }
  }

  /// The two ends of cable of a switch.
  void _drawToggle(Canvas c, Cell cell, double s) {
    c.save();
    if (cell.base == 5) c.rotate(math.pi / 2);
    for (final k in const [-1.0, 1.0]) {
      final a = Offset(k * s * .5, 0), b = Offset(k * s * .22, 0);
      c.drawLine(a, b, _s(Vint.ink, s * .155, StrokeCap.butt));
      c.drawLine(a, b, _s(_copper(cell), s * .11, StrokeCap.butt));
    }
    c.restore();
  }

  /// Its lever, which goes over the current.
  void _drawLever(Canvas c, Cell cell, double s) {
    c.save();
    if (cell.base == 5) c.rotate(math.pi / 2);
    final a = Offset(-s * .22, 0);
    final b = cell.closed ? Offset(s * .22, 0) : Offset(s * .1, -s * .3);
    c.drawLine(a, b, _s(Vint.ink, s * .13));
    c.drawLine(
        a,
        b,
        _s(cell.closed ? const Color(0xFF4CB963) : const Color(0xFFE0523A),
            s * .08));
    for (final q in [a, Offset(s * .22, 0)]) {
      c.drawCircle(q, s * .075, _p(Vint.ink));
      c.drawCircle(q, s * .045, _p(const Color(0xFFE9D9A8)));
    }
    c.restore();
  }

  /// The mouse of the example, going from one piece to the next.
  void _drawHand(Canvas c) {
    var at = Offset(_w / 2, 390), start = 0.0;
    for (final (t, i) in _demoAt) {
      final to = centre(i) + Offset(_side * .08, _side * .12);
      if (_demoTime < t) {
        final f = ((_demoTime - start) / (t - start) * 1.3).clamp(0.0, 1.0);
        at = Offset.lerp(at, to, Curves.easeInOut.transform(f))!;
        break;
      }
      at = to;
      start = t;
      final since = _demoTime - t;
      if (since < .35) {
        c.drawCircle(to, 10 + since * 90,
            _s(Vint.red.withAlpha((255 * (1 - since / .35)).round()), 4));
      }
    }
    final arrow = Path()
      ..lineTo(0, 34)
      ..lineTo(8, 27)
      ..lineTo(14, 40)
      ..lineTo(20, 37)
      ..lineTo(14, 25)
      ..lineTo(25, 24)
      ..close();
    c.drawPath(
        arrow.shift(at + const Offset(3, 4)), _p(const Color(0x55000000)));
    c.drawPath(arrow.shift(at), _p(Colors.white));
    c.drawPath(arrow.shift(at), _s(Vint.ink, 2.5));
  }

  void _drawRoom(Canvas c, double w) {
    final all = Rect.fromLTWH(0, 0, w, MiniGame.high);
    c.drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1B2440), Color(0xFF37466B)])
              .createShader(all));
    // A string of lights along the top: one more goes on with each board.
    final n = math.max(6, (w / 70).floor());
    Offset hang(double f) =>
        Offset(f * w, 8 + 16 * math.sin((f * 4 % 1) * math.pi));
    final string = Path()..moveTo(0, 8);
    for (var i = 1; i <= 80; i++) {
      final q = hang(i / 80);
      string.lineTo(q.dx, q.dy);
    }
    c.drawPath(string, _s(const Color(0xFF0E1428), 3));
    for (var i = 0; i < n; i++) {
      final at = hang((i + .5) / n) + const Offset(0, 9);
      final on = i < level + (_end > 0 ? 1 : 0);
      final light = _lights[i % _lights.length];
      if (on) c.drawCircle(at, 16, _p(light.withAlpha(70)));
      c.drawCircle(at, 7, _p(on ? light : const Color(0xFF55607F)));
      c.drawCircle(at, 7, _s(const Color(0xFF0E1428), 2));
    }
  }

  void _drawTile(Canvas c, int i, double s) {
    final cell = cells[i];
    final tile = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: s - 3, height: s - 3),
        Radius.circular(s * .16));
    if (cell.part == Part.none) {
      c.drawRRect(tile, _p(const Color(0x22FFFFFF)));
      return;
    }
    // The ones that can be clicked are lighter.
    final turns = cell.part == Part.wire || cell.part == Part.toggle;
    c.drawRRect(tile, _p(turns ? Vint.paperLight : const Color(0xFFE6D6B4)));
    c.save();
    c.clipRRect(tile);
    if (cell.part == Part.wire) {
      _drawWire(c, cell, s);
    } else if (cell.part == Part.toggle) {
      _drawToggle(c, cell, s);
    } else if (cell.part == Part.bulb) {
      // Two cables, not one that goes by behind it.
      final [a, b] = _sides(cell.mask);
      for (final q in [_lead(a, b, s), _lead(b, a, s)]) {
        final path = Path()..moveTo(q.first.dx, q.first.dy);
        _curves(path, q);
        c.drawPath(path, _s(Vint.ink, s * .155, StrokeCap.butt));
        c.drawPath(path, _s(_copper(cell), s * .11, StrokeCap.butt));
      }
    } else {
      final cable = _cable(cell.mask, s).single;
      c.drawPath(cable, _s(Vint.ink, s * .155, StrokeCap.butt));
      c.drawPath(cable, _s(_copper(cell), s * .11, StrokeCap.butt));
    }
    c.restore();
    c.drawRRect(tile,
        turns && i == _hover && _end <= 0 ? _s(_hot, 4) : _s(Vint.ink, 2.5));
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    _drawRoom(c, w);
    final s = _side;
    void each(void Function(int i) f) {
      for (var i = 0; i < cells.length; i++) {
        final o = centre(i);
        c.save();
        c.translate(o.dx, o.dy);
        f(i);
        c.restore();
      }
    }

    each((i) => _drawTile(c, i, s));
    each((i) {
      if (cells[i].part == Part.bulb) _drawHalo(c, cells[i], s);
    });
    each((i) => _drawCurrent(c, i, s));
    if (_end <= 0) each((i) => _drawGaps(c, i, s));
    each((i) {
      if (cells[i].part == Part.battery) _drawBattery(c, cells[i], s);
      if (cells[i].part == Part.toggle) _drawLever(c, cells[i], s);
    });
    each((i) {
      if (cells[i].part == Part.bulb) _drawBulb(c, cells[i], s);
    });
    if (demo) _drawHand(c);

    // One line at the bottom: what to do, or what is in the way.
    final (text, colour) = demo
        ? (cells.any((c) => c.lit) ? 'wiresclosed' : 'wiresdemo', Vint.mustard)
        : _end > 0
            ? (level < 3 ? 'wiresclosed' : 'wiresdone', const Color(0xFF3FAE5A))
            : _short
                ? ('wiresshort', const Color(0xFFF0B7A6))
                : switch (_blocked) {
                    Stuff.wood => ('wireswood', const Color(0xFFF0B7A6)),
                    Stuff.plastic => ('wiresplastic', const Color(0xFFF0B7A6)),
                    _ => (plan.hint, Vint.paperLight),
                  };
    final strip = Rect.fromCenter(
        center: Offset(w / 2, 426), width: math.min(w - 24, 640), height: 34);
    card(c, strip, colour, radius: 17, edge: 2, drop: 3);
    label(c, _say(ctx, text), strip.center, 17,
        _end > 0 ? Colors.white : Vint.ink,
        font: 'Rubik', weight: FontWeight.w800, maxWidth: strip.width - 24);
  }
}
