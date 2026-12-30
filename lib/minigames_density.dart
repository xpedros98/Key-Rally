// The balance: a weight on one pan with its kilos written on it, and
// pieces of different materials to put on the other until it is level.
// Every piece is drawn as big as it really is for what it weighs: two
// kilos of straw are a heap, four kilos of iron a small block. That is
// density, and the game is there to see it. Each round there is one more
// material to choose from, and later on the kilos come with decimals.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'minigames_density_art.dart';
import 'minigames_extra.dart' show sceneHorizon;

const densityStrings = <String, Map<String, String>>{
  'ca': {
    'm_density': 'La balança',
    'h_density':
        "Equilibra la balança! Arrossega peces fins al plat buit: en queda una còpia i en pots posar tantes com vulguis. Per treure'n una, arrossega-la fora. Fixa't en la mida: el mateix pes de palla ocupa molt més que el de ferro. És la densitat. A cada ronda hi ha més materials!",
    'dkeys':
        'Arrossega les peces al plat · arrossega-les fora per treure-les',
    'dnew': 'Material nou: {}!',
    'dhalf': 'Atenció: ara hi ha pesos amb decimals!',
    'dlevel': 'Equilibrada!',
    'dmore':
        'Falten {} kg',
    'dless':
        'Sobren {} kg',
    'dfull': 'No hi cap res més: treu-ne algun',
    'drule': 'massa = densitat × volum',
    'dsame':
        'El mateix pes de {a} ocupa {n} vegades més que de {b}: és menys dens.',
    'dhint':
        'Pista: hi va una peça de {}',
    'wood': 'fusta',
    'ice': 'gel',
    'water': 'aigua',
    'glass': 'vidre',
    'alu': 'alumini',
    'iron': 'ferro',
    'lead': 'plom',
    'gold': 'or',
    'straw': 'palla',
    'cork': 'suro',
    'stone': 'pedra',
  },
  'es': {
    'm_density': 'La balanza',
    'h_density':
        '¡Equilibra la balanza! Arrastra piezas hasta el plato vacío: queda una copia y puedes poner tantas como quieras. Para quitar una, arrástrala fuera. Fíjate en el tamaño: el mismo peso de paja ocupa mucho más que el de hierro. Es la densidad. ¡En cada ronda hay más materiales!',
    'dkeys':
        'Arrastra las piezas al plato · arrástralas fuera para quitarlas',
    'dnew': '¡Material nuevo: {}!',
    'dhalf': '¡Atención: ahora hay pesos con decimales!',
    'dlevel': '¡Equilibrada!',
    'dmore':
        'Faltan {} kg',
    'dless':
        'Sobran {} kg',
    'dfull': 'No cabe nada más: quita alguno',
    'drule': 'masa = densidad × volumen',
    'dsame':
        'El mismo peso de {a} ocupa {n} veces más que de {b}: es menos denso.',
    'dhint':
        'Pista: va una pieza de {}',
    'wood': 'madera',
    'ice': 'hielo',
    'water': 'agua',
    'glass': 'vidrio',
    'alu': 'aluminio',
    'iron': 'hierro',
    'lead': 'plomo',
    'gold': 'oro',
    'straw': 'paja',
    'cork': 'corcho',
    'stone': 'piedra',
  },
  'en': {
    'm_density': 'The balance',
    'h_density':
        'Level the balance! Drag pieces onto the empty pan: a copy stays there and you can put on as many as you like. To take one off, drag it away. Look at the size: the same weight of straw takes up far more room than iron. That is density. Every round brings more materials!',
    'dkeys':
        'Drag the pieces onto the pan · drag them off to take them away',
    'dnew': 'New material: {}!',
    'dhalf': 'Careful: some weights have decimals now!',
    'dlevel': 'Level!',
    'dmore':
        '{} kg to go',
    'dless':
        '{} kg too much',
    'dfull': 'No room for more: take one off',
    'drule': 'mass = density × volume',
    'dsame':
        'The same weight of {a} takes up {n} times the room of {b}: it is less dense.',
    'dhint':
        'Hint: a piece of {} goes on',
    'wood': 'wood',
    'ice': 'ice',
    'water': 'water',
    'glass': 'glass',
    'alu': 'aluminium',
    'iron': 'iron',
    'lead': 'lead',
    'gold': 'gold',
    'straw': 'straw',
    'cork': 'cork',
    'stone': 'stone',
  },
};

/// A material: its name in the texts, its density in kilos per cubic
/// decimetre (rounded, as in a school table) and its colour.
typedef Material = ({String id, double dens, Color colour});

const materials = <Material>[
  (id: 'straw', dens: .1, colour: Color(0xFFE9CC6A)),
  (id: 'cork', dens: .2, colour: Color(0xFFC9A27A)),
  (id: 'wood', dens: .6, colour: Color(0xFFB07A45)),
  (id: 'stone', dens: 2.6, colour: Color(0xFF9AA0A6)),
  (id: 'iron', dens: 7.9, colour: Color(0xFF5E6772)),
  (id: 'lead', dens: 11.3, colour: Color(0xFF4A4F63)),
  (id: 'gold', dens: 19.3, colour: Color(0xFFF2B632)),
];

/// A piece to put on the pan: so much of a material, in tenths of a kilo,
/// so that the sums with decimals are exact.
typedef Piece = ({int m, int hg});

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class DensityMini extends MiniGame {
  DensityMini(super.seed, super.ctx) {
    _next();
  }

  /// Every material, from the lightest to the densest. Pieces point here.
  static const stuff = materials;

  /// The order they come into the game: some to begin with, and one more
  /// each round until they are all there.
  late final List<String> _order = ctx.older
      ? const ['straw', 'wood', 'stone', 'iron', 'cork', 'gold', 'lead']
      : const ['straw', 'wood', 'iron', 'stone', 'cork', 'gold', 'lead'];
  int get _open =>
      math.min(_order.length, (ctx.older ? 4 : 3) + solved);

  /// The kilos of this round: 0 whole ones, 1 with halves, 2 with tenths.
  /// The younger ones get to the halves late, and never to the tenths.
  int get level => ctx.older
      ? (solved >= 3 ? 2 : solved >= 1 ? 1 : 0)
      : (solved >= 3 ? 1 : 0);

  /// The pieces on the table: two of each material, the second one with
  /// the decimals. The light materials come in small weights, or they
  /// would not fit.
  List<Piece> pieces = [];

  void _deal() {
    pieces = [];
    for (var m = 0; m < stuff.length; m++) {
      if (_order.indexOf(stuff[m].id) >= _open) continue;
      final d = stuff[m].dens;
      final (a, b) = d < 1 ? (10, 20) : d < 10 ? (20, 40) : (40, 80);
      final second = switch (level) {
        0 => b,
        1 => a + 5 + 10 * rnd.nextInt((b - a) ~/ 10),
        // Any tenths but none and a half.
        _ => a +
            10 * rnd.nextInt((b - a) ~/ 10) +
            const [1, 2, 3, 4, 6, 7, 8, 9][rnd.nextInt(8)],
      };
      pieces
        ..add((m: m, hg: a))
        ..add((m: m, hg: second));
    }
  }

  static const most = 6;

  int target = 0; // on the left pan, in tenths of a kilo
  List<Piece> answer = []; // one way to do it
  final pan = <Piece>[]; // what the player has put on
  int pick = 0;

  /// The piece picked is marked only for whoever plays with the arrows:
  /// with the mouse, the mark would mean nothing.
  bool _byKeys = false;
  int solved = 0;
  double _tilt = 0, _done = 0, _age = 0, _full = 0;
  String _lesson = '', _news = '', _fresh = '';

  String _t(String k) =>
      (densityStrings[ctx.lang] ?? densityStrings['ca']!)[k] ?? k;

  int get total => pan.fold(0, (a, b) => a + b.hg);

  /// Tenths of a kilo, written as kilos.
  String _kg(int hg) {
    final s = hg % 10 == 0 ? '${hg ~/ 10}' : '${hg ~/ 10}.${hg % 10}';
    return ctx.lang == 'en' ? s : s.replaceAll('.', ',');
  }

  String _num(double x) {
    final s = x >= 10 || x == x.roundToDouble()
        ? x.round().toString()
        : x.toStringAsFixed(1);
    return ctx.lang == 'en' ? s : s.replaceAll('.', ',');
  }

  void _next() {
    _news = '';
    if (solved > 0) {
      _deal();
      // Say what is new on the shelf.
      final fresh = (ctx.older ? 4 : 3) + solved <= _order.length;
      if (level > 0 && solved == (ctx.older ? 1 : 3)) {
        _news = _t('dhalf');
      } else if (fresh) {
        _news = _t('dnew').replaceFirst('{}', _t(_order[_open - 1]));
      }
      _fresh = fresh ? _order[_open - 1] : '';
    } else {
      _deal();
    }
    pick = math.min(pick, pieces.length - 1);
    _drag = null;
    // The weight is made from pieces on the table, so it can always be
    // done: two of them to begin with, three later on. What is new on the
    // shelf is always in it.
    final n = solved < 2 ? 2 : 2 + rnd.nextInt(2);
    final must = pieces.where((p) => stuff[p.m].id == _fresh).toList();
    for (var tries = 0; tries < 60; tries++) {
      final some = [
        if (must.isNotEmpty) must[rnd.nextInt(must.length)],
        for (var i = must.isEmpty ? 0 : 1; i < n; i++)
          pieces[rnd.nextInt(pieces.length)]
      ];
      final t = some.fold(0, (a, b) => a + b.hg);
      if (tries == 0 || (t != target && t <= 160)) {
        answer = some;
        if (t != target && t <= 160) break;
      }
    }
    target = answer.fold(0, (a, b) => a + b.hg);
    pan.clear();
    _age = 0;
    _done = 0;
  }

  @override
  void update(double dt) {
    _age += dt;
    _full = math.max(0, _full - dt);
    final want = ((total - target) / math.max(30, target) * .9).clamp(-.17, .17);
    _tilt += (want - _tilt) * math.min(1.0, dt * 5);
    if (_done > 0) {
      _done -= dt;
      if (_done <= 0) _next();
    }
  }

  void put([Piece? piece]) {
    if (_done > 0) return;
    if (pan.length >= most) {
      _full = 1.6;
      return;
    }
    pan.add(piece ?? pieces[pick]);
    if (total != target) return;
    solved++;
    add(60 + math.max(0, 40 - _age).round());
    // What this one shows: the lightest and the densest thing on the pan.
    final by = [...pan]
      ..sort((a, b) => stuff[a.m].dens.compareTo(stuff[b.m].dens));
    final light = stuff[by.first.m], heavy = stuff[by.last.m];
    _lesson = heavy.dens > light.dens
        ? _t('dsame')
            .replaceFirst('{a}', _t(light.id))
            .replaceFirst('{b}', _t(heavy.id))
            .replaceFirst('{n}', _num(heavy.dens / light.dens))
        : _t('drule');
    _done = 3.6;
  }

  @override
  void key(String k) {
    if (_done > 0) return;
    if (const ['left', 'right', ' ', 'enter'].contains(k)) _byKeys = true;
    switch (k) {
      case 'left':
        pick = (pick - 1 + pieces.length) % pieces.length;
      case 'right':
        pick = (pick + 1) % pieces.length;
      case ' ' || 'enter':
        put();
      case 'back':
        if (pan.isNotEmpty) pan.removeLast();
    }
  }

  // Where the pieces on the table and on the pan are, for the mouse, and
  // the one being dragged.
  final _samples = <({Rect r, int i})>[];
  final _onPan = <Rect>[];
  Rect _panArea = Rect.zero;
  Piece? _drag;
  Offset _dragAt = Offset.zero;

  @override
  void pointer(String kind, Offset at) {
    _dragAt = at;
    if (_done > 0) {
      _drag = null;
      return;
    }
    if (kind == 'down') {
      _byKeys = false;
      // A piece on the pan comes off in the hand; one on the table gives
      // a copy.
      for (var i = _onPan.length - 1; i >= 0; i--) {
        if (i < pan.length && _onPan[i].inflate(4).contains(at)) {
          _drag = pan.removeAt(i);
          return;
        }
      }
      for (final e in _samples) {
        if (e.r.inflate(8).contains(at)) {
          _drag = pieces[e.i];
          pick = e.i;
          return;
        }
      }
    } else if (kind == 'up') {
      final d = _drag;
      _drag = null;
      // Let go over the pan, it stays; anywhere else, it is gone.
      if (d != null && _panArea.contains(at)) put(d);
    }
  }

  /// The size of a piece on the screen, as the side of a cube of the same
  /// volume: true to scale, from the room those kilos of that material
  /// really take up. A litre of water would be 28 across.
  double _side(Piece p) =>
      28 * math.pow(p.hg / 10 / stuff[p.m].dens, 1 / 3).toDouble();

  Size _box(Piece p) => shapeSize[stuff[p.m].id]! * _side(p);

  /// A piece standing on [foot]; [k] shrinks it, [text] sticks its kilos on
  /// it where they fit.
  void _piece(Canvas c, Offset foot, Piece p, double k, {bool text = false}) {
    final id = stuff[p.m].id, s = _side(p) * k;
    paintMaterial(c, id, foot, s);
    if (!text || s < 24) return;
    final at = foot + shapeTag[id]! * s;
    final high = (s * .36).clamp(14.0, 22.0), say = _kg(p.hg);
    final tag = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: at, width: high * (.75 + say.length * .42), height: high),
        Radius.circular(high / 2));
    c.drawRRect(tag, _p(const Color(0xF2FFF8E6)));
    c.drawRRect(tag, _s(Vint.ink, 1.5));
    label(c, say, at, high * .74, Vint.ink,
        font: 'Rubik', weight: FontWeight.w800);
  }

  Paint _grad(Rect r, List<Color> cols, {bool across = false}) => Paint()
    ..shader = LinearGradient(
            begin: across ? Alignment.centerLeft : Alignment.topCenter,
            end: across ? Alignment.centerRight : Alignment.bottomCenter,
            colors: cols)
        .createShader(r);

  static const _brass = [
    Color(0xFFFFE9A6),
    Color(0xFFE0AC45),
    Color(0xFF96651B)
  ];

  /// A plank with its grain.
  void _plank(Canvas c, Rect r) {
    c.drawRect(
        r, _grad(r, const [Color(0xFFC08D55), Color(0xFF8A5F35)]));
    c.save();
    c.clipRect(r);
    for (var i = 0; i < r.width / 26; i++) {
      final x = r.left + i * 26 + i * 37 % 17, y = r.top + (i * 53 % 97) / 97 * r.height;
      c.drawLine(Offset(x, y), Offset(x + 22 + i * 29 % 40, y + 1),
          _s(const Color(0x44502E12), 1.3));
    }
    c.restore();
  }

  @override
  void draw(Canvas c, double w) {
    const h = MiniGame.high;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(const Color(0xFFEFE6D2)));
    // The mountains this game belongs to, far behind the balance.
    sceneHorizon(c, w, 3, 404, 5, alpha: 70);
    _plank(c, Rect.fromLTWH(0, 404, w, h - 404));
    c.drawRect(Rect.fromLTWH(0, 404, w, 3), _p(const Color(0x88FFE3B4)));

    // The pieces to choose from, on a shelf: each as big as it really is,
    // with its kilos under it, and the name of what it is made of.
    const gap = 12.0, between = 22.0;
    var wide = -between;
    final ms = {for (final p in pieces) p.m};
    for (final m in ms) {
      wide += between - gap;
      for (final p in pieces.where((p) => p.m == m)) {
        wide += math.max(44.0, _box(p).width) + gap;
      }
    }
    final k = math.min(1.0, (w - 24) / wide);
    const footY = 100.0;
    final shelf = Rect.fromLTRB(
        math.max(4, w / 2 - wide * k / 2 - 14), footY, 
        math.min(w - 4, w / 2 + wide * k / 2 + 14), footY + 9);
    c.drawRect(shelf.translate(0, 4), _p(const Color(0x33000000)));
    _plank(c, shelf);
    c.drawRect(shelf, _s(Vint.ink, 2));
    _samples.clear();
    var x = w / 2 - wide * k / 2;
    for (final m in ms) {
      final from = x;
      for (var i = 0; i < pieces.length; i++) {
        final p = pieces[i];
        if (p.m != m) continue;
        // Room for its label even when the piece itself is tiny.
        final b = _box(p) * k, slot = math.max(44.0, _box(p).width) * k;
        final foot = Offset(x + slot / 2, footY);
        final box = Rect.fromLTWH(
            foot.dx - b.width / 2, footY - b.height, b.width, b.height);
        _samples.add((r: box, i: i));
        if (_byKeys && i == pick) {
          c.drawRRect(
              RRect.fromRectAndRadius(box.inflate(6), const Radius.circular(6)),
              _p(Vint.mustard.withAlpha(150)));
        }
        _piece(c, foot, p, k);
        label(c, '${_kg(p.hg)} kg', Offset(x + slot / 2, footY + 22), 16, Vint.ink,
            font: 'Rubik', weight: FontWeight.w800, maxWidth: slot + gap * k - 2);
        x += slot + gap * k;
      }
      final mid = (from + x - gap * k) / 2;
      label(c, _t(stuff[m].id), Offset(mid, footY + 42), 15,
          stuff[m].id == _fresh ? Vint.red : Vint.ink,
          font: 'Rubik', weight: FontWeight.w800, maxWidth: x - from + 10);
      if (ctx.older) {
        label(c, '${_num(stuff[m].dens)} kg/dm³', Offset(mid, footY + 58), 11,
            Vint.inkSoft,
            font: 'Rubik', weight: FontWeight.w700, maxWidth: x - from + 16);
      }
      x += (between - gap) * k;
    }

    // The balance: a post, a beam that tips, and a pan hanging at each end.
    final pivot = Offset(w / 2, 236);
    final arm = math.min(w * .5 - 80, 250.0);
    // The post is turned wood, on a round foot.
    final post = Path()
      ..moveTo(pivot.dx - 7, pivot.dy)
      ..lineTo(pivot.dx - 9, 290)
      ..quadraticBezierTo(pivot.dx - 22, 312, pivot.dx - 10, 334)
      ..lineTo(pivot.dx - 13, 382)
      ..quadraticBezierTo(pivot.dx - 58, 386, pivot.dx - 62, 404)
      ..lineTo(pivot.dx + 62, 404)
      ..quadraticBezierTo(pivot.dx + 58, 386, pivot.dx + 13, 382)
      ..lineTo(pivot.dx + 10, 334)
      ..quadraticBezierTo(pivot.dx + 22, 312, pivot.dx + 9, 290)
      ..lineTo(pivot.dx + 7, pivot.dy)
      ..close();
    c.drawPath(
        post,
        _grad(
            Rect.fromLTRB(pivot.dx - 34, pivot.dy, pivot.dx + 34, 404),
            const [Color(0xFF6E4526), Color(0xFFB9814E), Color(0xFF55331A)],
            across: true));
    c.drawPath(post, _s(Vint.ink, 2));
    for (final y in const [288.0, 336.0]) {
      final ring = Rect.fromCenter(
          center: Offset(pivot.dx, y), width: 26, height: 7);
      c.drawRRect(RRect.fromRectAndRadius(ring, const Radius.circular(3)),
          _grad(ring, _brass));
      c.drawRRect(RRect.fromRectAndRadius(ring, const Radius.circular(3)),
          _s(Vint.ink, 1.5));
    }
    final dir = Offset(math.cos(_tilt), math.sin(_tilt));
    final l = pivot - dir * arm, r = pivot + dir * arm;
    // The beam, thick in the middle, with a knob at each end.
    c.save();
    c.translate(pivot.dx, pivot.dy);
    c.rotate(_tilt);
    final beam = Path()
      ..moveTo(-arm, -3)
      ..quadraticBezierTo(-arm * .3, -5, 0, -12)
      ..quadraticBezierTo(arm * .3, -5, arm, -3)
      ..lineTo(arm, 3)
      ..quadraticBezierTo(arm * .3, 4, 0, 9)
      ..quadraticBezierTo(-arm * .3, 4, -arm, 3)
      ..close();
    c.drawPath(beam, _grad(Rect.fromLTRB(-arm, -12, arm, 9), _brass));
    c.drawPath(beam, _s(Vint.ink, 2));
    c.restore();
    void knob(Offset at, double r) {
      final box = Rect.fromCircle(center: at, radius: r);
      c.drawCircle(
          at,
          r,
          Paint()
            ..shader = const RadialGradient(
                    center: Alignment(-.4, -.5), radius: .9, colors: _brass)
                .createShader(box));
      c.drawCircle(at, r, _s(Vint.ink, 2));
    }

    knob(l, 7);
    knob(r, 7);
    knob(pivot, 12);
    // A needle that points straight up only when it is level.
    c.drawLine(pivot, pivot + Offset(math.sin(_tilt), -math.cos(_tilt)) * 30,
        _s(Vint.red, 3));
    Offset plate(Offset end) {
      final at = end + const Offset(0, 96);
      // Chains, link by link, and a brass dish.
      for (final dx in [-76.0, 76.0]) {
        final to = at + Offset(dx, 0) - end;
        c.drawLine(end, end + to, _s(const Color(0xFF6E4A17), 1.2));
        for (var i = 1; i < 16; i++) {
          c.drawCircle(end + to * (i / 16), 2.4, _s(const Color(0xFF8F6420), 1.4));
        }
      }
      final dish = Path()
        ..moveTo(at.dx - 84, at.dy)
        ..lineTo(at.dx + 84, at.dy)
        ..quadraticBezierTo(at.dx + 66, at.dy + 16, at.dx, at.dy + 16)
        ..quadraticBezierTo(at.dx - 66, at.dy + 16, at.dx - 84, at.dy)
        ..close();
      c.drawPath(dish, _grad(Rect.fromLTWH(at.dx - 84, at.dy, 168, 16), _brass));
      c.drawPath(dish, _s(Vint.ink, 2));
      return at;
    }

    final lp = plate(l), rp = plate(r);
    // On the left, the weight to match, with its kilos on it.
    final ws = (40 + target * .3).clamp(46.0, 84.0);
    final weight = Path()
      ..moveTo(lp.dx - ws * .5, lp.dy)
      ..lineTo(lp.dx - ws * .36, lp.dy - ws * .8)
      ..lineTo(lp.dx + ws * .36, lp.dy - ws * .8)
      ..lineTo(lp.dx + ws * .5, lp.dy)
      ..close();
    final ring = lp - Offset(0, ws * .8 + 7);
    c.drawCircle(ring, 8, _s(Vint.ink, 7));
    c.drawCircle(ring, 8, _s(const Color(0xFF8D97A5), 3));
    c.drawPath(
        weight,
        _grad(
            Rect.fromLTWH(lp.dx - ws / 2, lp.dy - ws, ws, ws),
            const [
              Color(0xFF4A515C),
              Color(0xFF7D8794),
              Color(0xFF3C424C),
              Color(0xFF22262D)
            ],
            across: true));
    c.drawLine(lp + Offset(-ws * .33, -ws * .74),
        lp + Offset(ws * .33, -ws * .74), _s(const Color(0x88DDE6F0), 2));
    c.drawPath(weight, _s(Vint.ink, 2.5));
    label(c, '${_kg(target)} kg', lp - Offset(0, ws * .38), math.min(24, ws * .32),
        Colors.white, maxWidth: ws);
    // On the right, the pieces put on: each where it rests the lowest, on
    // the pan or on top of the others.
    _onPan.clear();
    _panArea = Rect.fromLTRB(rp.dx - 110, rp.dy - 150, rp.dx + 110, rp.dy + 40);
    if (_drag != null && _panArea.contains(_dragAt)) {
      c.drawRRect(
          RRect.fromRectAndRadius(_panArea, const Radius.circular(14)),
          _p(const Color(0x333FAE5A)));
    }
    for (final b in pan) {
      final size = _box(b) * .8;
      var best = Offset(rp.dx - 80, double.negativeInfinity);
      for (var x = -80.0; x == -80 || x + size.width <= 81; x += 3) {
        final left = rp.dx + x;
        var y = rp.dy;
        for (final o in _onPan) {
          if (o.left < left + size.width && o.right > left) {
            y = math.min(y, o.top + 1);
          }
        }
        if (y > best.dy) best = Offset(left, y);
      }
      _onPan.add(Rect.fromLTWH(
          best.dx, best.dy - size.height, size.width, size.height));
      _piece(c, best + Offset(size.width / 2, 0), b, .8, text: true);
    }
    label(c, '${_kg(total)} kg', rp + const Offset(0, 30), 22,
        total == target ? const Color(0xFF2F7D3B) : Vint.ink);

    // The piece in the hand follows the mouse.
    final d = _drag;
    if (d != null) {
      _piece(c, _dragAt + Offset(0, _box(d).height / 2), d, 1, text: true);
    }

    // What is going on, in words.
    final diff = target - total;
    final hint = _age > 28 && _done <= 0 && pan.isEmpty;
    final say = _done > 0
        ? '${_t('dlevel')}  $_lesson'
        : _full > 0
            ? _t('dfull')
            : hint
                ? _t('dhint').replaceFirst('{}', _t(stuff[answer.first.m].id))
                : _age < 7 && solved == 0
                    ? _t('dkeys')
                    : _news.isNotEmpty && _age < 4 && pan.isEmpty
                        ? _news
                        : diff > 0
                        ? _t('dmore').replaceFirst('{}', _kg(diff))
                        : _t('dless').replaceFirst('{}', _kg(-diff));
    final tag = Rect.fromCenter(
        center: Offset(w / 2, 428), width: math.min(w - 16, 720), height: 36);
    card(c, tag, _done > 0 ? const Color(0xFF3FAE5A) : const Color(0xFFFBF1DA),
        radius: 18, edge: 2, drop: 3);
    label(c, say, tag.center, say.length > 60 ? 14 : 17, _done > 0 ? Colors.white : Vint.ink,
        font: 'Rubik', weight: FontWeight.w800, maxWidth: tag.width - 20);
  }
}
