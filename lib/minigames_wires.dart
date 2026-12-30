// A game about electricity: batteries and bulbs that stay where they are,
// and pieces of cable in between that turn a quarter each click. When a
// cable goes all the way from a battery to a bulb, the bulb lights up.
// Later on there are switches to close, cables that split in three and
// pieces of wood and plastic, which the current cannot get through.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const wiresStrings = <String, Map<String, String>>{
  'ca': {
    'm_wires': 'Encén les bombetes',
    'h_wires':
        'Clica els cables per girar-los i porta el corrent de les piles fins a totes les bombetes.',
    'wiresdemo': 'Mira com es fa',
    'wiresturn':
        "Clica un cable per girar-lo: la pila ha d'arribar a la bombeta",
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
        'Haz clic en los cables para girarlos y lleva la corriente de las pilas hasta todas las bombillas.',
    'wiresdemo': 'Mira cómo se hace',
    'wiresturn':
        'Haz clic en un cable para girarlo: la pila tiene que llegar a la bombilla',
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
        'Click the cables to turn them and take the current from the batteries to every bulb.',
    'wiresdemo': 'Watch how it is done',
    'wiresturn': 'Click a cable to turn it: the battery has to reach the bulb',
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
  Cell(this.part, this.base, {this.goal, this.stuff = Stuff.copper});
  final Part part;
  final int base;
  final Stuff stuff;

  /// The ways out it has in the answer; null for the ones nobody needs.
  final int? goal;

  /// Quarter turns so far, and how far the drawing has got.
  int turn = 0;
  double shown = 0;

  /// For a switch.
  bool closed = false;

  /// How much of it the current has gone through, the side it came in by
  /// (-1 in a battery) and whether it goes on to a bulb that is lit.
  double fill = 0;
  int from = -1;
  bool route = false;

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

/// [paths] batteries, each with its bulb and [least] to [most] cables in
/// between; [splits] more bulbs hanging from those cables; [toggles]
/// switches; [spare] cables nobody needs and [stops] of wood or plastic.
typedef WireLevel = ({
  int cols,
  int rows,
  int paths,
  int least,
  int most,
  int splits,
  int toggles,
  int spare,
  int stops,
  String hint,
});

const wireLevels = <WireLevel>[
  (
    cols: 4, rows: 2, paths: 1, least: 2, most: 2, //
    splits: 0, toggles: 0, spare: 0, stops: 0, hint: 'wiresturn'
  ),
  (
    cols: 4, rows: 3, paths: 1, least: 3, most: 4, //
    splits: 0, toggles: 0, spare: 0, stops: 0, hint: 'wiresturn'
  ),
  (
    cols: 4, rows: 3, paths: 2, least: 1, most: 3, //
    splits: 0, toggles: 0, spare: 1, stops: 0, hint: 'wiresall'
  ),
  (
    cols: 5, rows: 3, paths: 2, least: 2, most: 4, //
    splits: 0, toggles: 1, spare: 1, stops: 0, hint: 'wiresswitch'
  ),
  (
    cols: 5, rows: 3, paths: 2, least: 2, most: 4, //
    splits: 0, toggles: 0, spare: 1, stops: 3, hint: 'wiresstop'
  ),
  (
    cols: 5, rows: 4, paths: 1, least: 3, most: 5, //
    splits: 1, toggles: 0, spare: 2, stops: 2, hint: 'wiressplit'
  ),
  (
    cols: 5, rows: 4, paths: 2, least: 2, most: 4, //
    splits: 1, toggles: 1, spare: 2, stops: 2, hint: 'wiresall'
  ),
  (
    cols: 6, rows: 4, paths: 3, least: 2, most: 4, //
    splits: 0, toggles: 1, spare: 3, stops: 2, hint: 'wiresall'
  ),
  (
    cols: 6, rows: 4, paths: 3, least: 2, most: 4, //
    splits: 1, toggles: 2, spare: 2, stops: 2, hint: 'wiresall'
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
  static const _demoAt = [(1.1, 1), (2.0, 2), (2.6, 2)];
  static const _demoEnd = 5.2;

  static const _look = 2.2; // seconds to look at the lights of a done board
  double _end = 0;
  int _hover = -1;
  Stuff? _blocked; // what is stopping the current right now

  void _layDemo() {
    cols = 3;
    rows = 2;
    cells = [
      Cell(Part.battery, 2),
      Cell(Part.wire, 5, goal: 10),
      Cell(Part.wire, 3, goal: 12),
      Cell(Part.none, 0),
      Cell(Part.none, 0),
      Cell(Part.bulb, 1),
    ];
  }

  /// The square next to [i] on side [d], or -1 off the board.
  int beside(int i, int d) {
    final x = i % cols + _way[d].dx.toInt(), y = i ~/ cols + _way[d].dy.toInt();
    return x < 0 || y < 0 || x >= cols || y >= rows ? -1 : y * cols + x;
  }

  /// Every square the current gets to and the side it comes in by, nearest
  /// first. With [anySwitch], as if every switch were closed.
  Map<int, int> reach({bool anySwitch = false}) {
    bool ok(Cell c) => c.conducts || (anySwitch && c.part == Part.toggle);
    final seen = <int, int>{
      for (var i = 0; i < cells.length; i++)
        if (cells[i].part == Part.battery) i: -1
    };
    final queue = [...seen.keys];
    for (var n = 0; n < queue.length; n++) {
      final i = queue[n];
      if (cells[i].part == Part.bulb) continue; // it ends there
      for (var d = 0; d < 4; d++) {
        if (cells[i].mask & (1 << d) == 0) continue;
        final j = beside(i, d);
        if (j < 0 || seen.containsKey(j) || !ok(cells[j])) continue;
        final back = (d + 2) % 4;
        if (cells[j].mask & (1 << back) == 0) continue;
        seen[j] = back;
        queue.add(j);
      }
    }
    return seen;
  }

  /// A new board: first the answer is laid, then its pieces are turned, so
  /// it can always be done.
  void _lay() {
    final p = plan;
    cols = p.cols;
    rows = p.rows;
    final toggles = <int>{}, batteries = <int>{}, bulbs = <int>{};
    Map<int, int>? laid;
    while (laid == null) {
      toggles.clear();
      batteries.clear();
      bulbs.clear();
      laid = _answer(p, batteries, bulbs, toggles);
    }
    final ways = laid;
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
        if (batteries.contains(i))
          Cell(Part.battery, ways[i]!)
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
    // Nothing is lit to begin with, not even with the switches closed. A
    // battery with only switches up to its bulb always would be: then it
    // is all laid again.
    var tries = 0;
    do {
      if (++tries > 200) return _lay();
      for (final c in cells) {
        if (c.part != Part.wire) continue;
        c.turn = rnd.nextInt(4);
        c.shown = c.turn.toDouble();
      }
    } while (reach(anySwitch: true)
        .keys
        .any((i) => cells[i].part == Part.bulb));
  }

  /// The piece a way through is cut from: straight, bent or in three.
  static int _shape(int mask) {
    if (mask == 5 || mask == 10) return 5;
    return const [7, 11, 13, 14].contains(mask) ? 7 : 3;
  }

  /// Lays the cables of [p] at random; null if they did not fit.
  Map<int, int>? _answer(
      WireLevel p, Set<int> batteries, Set<int> bulbs, Set<int> toggles) {
    final ways = <int, int>{};
    // Goes on from [at] for [steps] squares: the last one, or -1.
    int walk(int at, int steps) {
      for (var n = 0; n < steps; n++) {
        final open = [
          for (var d = 0; d < 4; d++)
            if (beside(at, d) >= 0 && !ways.containsKey(beside(at, d))) d
        ];
        if (open.isEmpty) return -1;
        final d = open[rnd.nextInt(open.length)];
        ways[at] = ways[at]! | (1 << d);
        at = beside(at, d);
        ways[at] = 1 << ((d + 2) % 4);
      }
      return at;
    }

    for (var n = 0; n < p.paths; n++) {
      final from = rnd.nextInt(cols * rows);
      if (ways.containsKey(from)) return null;
      ways[from] = 0;
      final to = walk(from, p.least + rnd.nextInt(p.most - p.least + 1) + 1);
      if (to < 0) return null;
      batteries.add(from);
      bulbs.add(to);
    }
    // The cables in between that are of the kinds [shapes].
    List<int> between(List<int> shapes) => [
          for (final i in ways.keys)
            if (!batteries.contains(i) &&
                !bulbs.contains(i) &&
                shapes.contains(_shape(ways[i]!)))
              i
        ];
    for (var n = 0; n < p.splits; n++) {
      final two = between([5, 3]);
      if (two.isEmpty) return null;
      final to = walk(two[rnd.nextInt(two.length)], 1 + rnd.nextInt(3));
      if (to < 0) return null;
      bulbs.add(to);
    }
    final straight = between([5])..shuffle(rnd);
    if (straight.length < p.toggles) return null;
    toggles.addAll(straight.take(p.toggles));
    if (cols * rows - ways.length < p.spare + p.stops) return null;
    return ways;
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
      c.route = false;
    }
    final to = reach();
    for (var i = 0; i < cells.length; i++) {
      if (!to.containsKey(i)) cells[i].fill = 0;
    }
    // Nearest first, so it goes on from one piece to the next.
    for (final MapEntry(key: i, value: from) in to.entries) {
      final c = cells[i];
      if (c.from != from) c.fill = 0;
      c.from = from;
      if (from < 0) {
        c.fill = 1;
      } else if (cells[beside(i, from)].fill >= 1) {
        c.fill = math.min(1, c.fill + dt * 6);
      } else {
        c.fill = 0;
      }
    }
    // Back from every bulb that is lit to its battery.
    for (var i = 0; i < cells.length; i++) {
      if (!cells[i].lit) continue;
      for (var j = i; !cells[j].route; j = beside(j, cells[j].from)) {
        cells[j].route = true;
        if (cells[j].from < 0) break;
      }
    }
    // Is a piece of wood or plastic what it has run into?
    _blocked = null;
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      if (c.stuff == Stuff.copper || !c.still) continue;
      for (final d in _sides(c.mask)) {
        final j = beside(i, d);
        if (j < 0) continue;
        final o = cells[j];
        if (o.part != Part.bulb &&
            o.fill >= 1 &&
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

  static const _cold = Color(0xFF1F4E79);
  static const _hot = Color(0xFFFFC21A);

  void _drawWire(Canvas c, Cell cell, double s) {
    final cable = _cable(cell.base, s);
    final wide = cell.stuff == Stuff.copper ? .11 : .2;
    final colour = switch (cell.stuff) {
      Stuff.copper => _cold,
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
      c.drawCircle(Offset.zero, s * .085, _p(_cold));
    }
    c.restore();
  }

  /// The current in a piece: it fills up from the side it came in by, and
  /// once it gets to a bulb, sparks run along that way all the time.
  void _drawCurrent(Canvas c, int i, double s) {
    final cell = cells[i];
    if (cell.fill <= 0) return;
    if (cell.part == Part.bulb) {
      final from = _way[cell.from] * (s / 2);
      final to = from * (1 - cell.fill);
      c.drawLine(from, to, _s(_hot.withAlpha(100), s * .24, StrokeCap.butt));
      c.drawLine(from, to, _s(_hot, s * .1, StrokeCap.butt));
      return;
    }
    final sides = _sides(cell.mask);
    final ways = [
      for (final d in sides)
        if (d != cell.from)
          (
            path: _run(cell.from, d, s, corner: sides.length == 3),
            // Whether a bulb that is lit gets its current this way.
            on: cell.route &&
                beside(i, d) >= 0 &&
                cells[beside(i, d)].route &&
                cells[beside(i, d)].from == (d + 2) % 4
          )
    ]..sort((a, b) => (a.on ? 1 : 0) - (b.on ? 1 : 0));
    for (final way in ways) {
      for (final m in way.path.computeMetrics()) {
        final part = m.extractPath(0, m.length * cell.fill);
        final beat = (25 + 25 * math.sin(clock * 9)).round();
        c.drawPath(
            part,
            _s(_hot.withAlpha(way.on ? 90 + beat : 60), s * .24,
                StrokeCap.butt));
        c.drawPath(
            part,
            _s(way.on ? _hot : const Color(0xFFE39A2D), s * .1,
                StrokeCap.butt));
        if (!way.on) continue;
        // The same share of every piece each second, so that they go on
        // smoothly from one to the next.
        for (var n = 0; n < 3; n++) {
          final f = (n / 3 + clock * 1.1) % 1;
          final at = m.getTangentForOffset(m.length * f)!.position;
          c.drawCircle(at, s * .065, _p(const Color(0x88FFFFFF)));
          c.drawCircle(at, s * .04, _p(Colors.white));
        }
      }
    }
  }

  void _drawBattery(Canvas c, Cell cell, double s) {
    c.save();
    // Lying on its side, with the tip towards the cable.
    c.rotate((_sides(cell.base).single - 1) * math.pi / 2);
    final tip = Rect.fromLTRB(s * .27, -s * .07, s * .34, s * .07);
    final body = RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * .36, -s * .2, s * .27, s * .2),
        Radius.circular(s * .05));
    c.drawRect(tip, _p(const Color(0xFFD8D3C5)));
    c.drawRect(tip, _s(Vint.ink, 2.5));
    c.drawRRect(body, _p(const Color(0xFF4F9E57)));
    c.save();
    c.clipRRect(body);
    c.drawRect(Rect.fromLTRB(s * .06, -s * .2, s * .27, s * .2),
        _p(const Color(0xFFF0A52A)));
    c.drawRect(Rect.fromLTRB(-s * .36, -s * .15, s * .27, -s * .08),
        _p(const Color(0x55FFFFFF)));
    c.restore();
    c.drawRRect(body, _s(Vint.ink, 2.5));
    c.drawPath(
        Path()
          ..moveTo(-s * .11, -s * .13)
          ..lineTo(-s * .23, s * .02)
          ..lineTo(-s * .155, s * .02)
          ..lineTo(-s * .19, s * .13)
          ..lineTo(-s * .07, -s * .03)
          ..lineTo(-s * .145, -s * .03)
          ..close(),
        _p(const Color(0xFFFFF3C4)));
    c.restore();
  }

  void _drawBulb(Canvas c, Cell cell, double s) {
    final lit = cell.lit;
    // When the board is done they run through the colours.
    final n = cell.colour + (_end > 0 ? ((_look - _end) * 4).floor() : 0);
    final light = _lights[n % _lights.length];
    final o = Offset(0, -s * .1);
    if (lit) {
      final r = s * (.72 + .04 * math.sin(clock * 6));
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
    final glass = Path()
      ..moveTo(-s * .09, s * .16)
      ..cubicTo(-s * .1, s * .05, -s * .24, s * .02, -s * .24, -s * .13)
      ..arcToPoint(Offset(s * .24, -s * .13), radius: Radius.circular(s * .24))
      ..cubicTo(s * .24, s * .02, s * .1, s * .05, s * .09, s * .16)
      ..close();
    c.drawPath(glass, _p(lit ? light : const Color(0xFFE4E6E6)));
    if (lit) c.drawCircle(o, s * .12, _p(const Color(0xBBFFFFFF)));
    c.drawPath(
        Path()
          ..moveTo(-s * .05, s * .14)
          ..lineTo(-s * .09, -s * .08)
          ..lineTo(-s * .03, -s * .02)
          ..lineTo(0, -s * .09)
          ..lineTo(s * .03, -s * .02)
          ..lineTo(s * .09, -s * .08)
          ..lineTo(s * .05, s * .14),
        _s(lit ? Vint.red : const Color(0xFF9A9A96), 2));
    c.drawPath(glass, _s(Vint.ink, 2.5));
    c.drawArc(Rect.fromCircle(center: Offset(0, -s * .13), radius: s * .17),
        math.pi * 1.05, .9, false, _s(const Color(0xCCFFFFFF), 3));
    final cap = RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * .1, s * .16, s * .1, s * .32),
        Radius.circular(s * .03));
    c.drawRRect(cap, _p(const Color(0xFF7D94A8)));
    c.drawRRect(cap, _s(Vint.ink, 2.5));
    for (final y in const [.21, .265]) {
      c.drawLine(Offset(-s * .1, s * y), Offset(s * .1, s * (y - .015)),
          _s(Vint.ink, 1.6));
    }
  }

  /// The two ends of cable of a switch.
  void _drawToggle(Canvas c, Cell cell, double s) {
    c.save();
    if (cell.base == 5) c.rotate(math.pi / 2);
    for (final k in const [-1.0, 1.0]) {
      final a = Offset(k * s * .5, 0), b = Offset(k * s * .22, 0);
      c.drawLine(a, b, _s(Vint.ink, s * .155, StrokeCap.butt));
      c.drawLine(a, b, _s(_cold, s * .11, StrokeCap.butt));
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
              colors: [Color(0xFF1B2440), Color(0xFF37466B)]).createShader(all));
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
    } else {
      final stub = _run(-1, _sides(cell.mask).single, s);
      c.drawPath(stub, _s(Vint.ink, s * .155, StrokeCap.butt));
      c.drawPath(stub, _s(_cold, s * .11, StrokeCap.butt));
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
    each((i) => _drawCurrent(c, i, s));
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
        ? ('wiresdemo', Vint.mustard)
        : _end > 0
            ? ('wiresdone', const Color(0xFF3FAE5A))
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
