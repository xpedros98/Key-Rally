// The balance: a weight on one pan with its kilos written on it, and
// pieces of different materials to put on the other until it is level.
// Every piece is drawn as big as it really is for what it weighs: two
// kilos of straw are a heap, four kilos of iron a small block. That is
// density, and the game is there to see it.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'minigames_extra.dart' show sceneHorizon;

const densityStrings = <String, Map<String, String>>{
  'ca': {
    'm_density': 'La balança',
    'h_density':
        "Equilibra la balança! Arrossega peces fins al plat buit: en queda una còpia i en pots posar tantes com vulguis. Per treure'n una, arrossega-la fora. Fixa't en la mida: el mateix pes de palla ocupa molt més que el de ferro. És la densitat.",
    'dkeys':
        'Arrossega les peces al plat · arrossega-les fora per treure-les',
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
        '¡Equilibra la balanza! Arrastra piezas hasta el plato vacío: queda una copia y puedes poner tantas como quieras. Para quitar una, arrástrala fuera. Fíjate en el tamaño: el mismo peso de paja ocupa mucho más que el de hierro. Es la densidad.',
    'dkeys':
        'Arrastra las piezas al plato · arrástralas fuera para quitarlas',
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
        'Level the balance! Drag pieces onto the empty pan: a copy stays there and you can put on as many as you like. To take one off, drag it away. Look at the size: the same weight of straw takes up far more room than iron. That is density.',
    'dkeys':
        'Drag the pieces onto the pan · drag them off to take them away',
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

/// A piece to put on the pan: so many kilos of a material.
typedef Piece = ({int m, int kg});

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

  /// The materials in play: four for the younger ones, all of them at 12.
  late final List<Material> stuff = ctx.older
      ? materials
      : [materials[0], materials[2], materials[3], materials[4]];

  /// The pieces on the table: two of each material, round kilos. The
  /// light materials come in small weights, or they would not fit.
  late final List<Piece> pieces = [
    for (var m = 0; m < stuff.length; m++)
      for (final kg in stuff[m].dens < 1
          ? const [1, 2]
          : stuff[m].dens < 10
              ? const [2, 4]
              : const [4, 8])
        (m: m, kg: kg)
  ];
  static const most = 6;

  int target = 0; // kilos on the left pan
  List<Piece> answer = []; // one way to do it
  final pan = <Piece>[]; // what the player has put on
  int pick = 0;
  int solved = 0;
  double _tilt = 0, _done = 0, _age = 0, _full = 0;
  String _lesson = '';

  String _t(String k) =>
      (densityStrings[ctx.lang] ?? densityStrings['ca']!)[k] ?? k;

  int get total => pan.fold(0, (a, b) => a + b.kg);

  String _num(double x) {
    final s = x >= 10 || x == x.roundToDouble()
        ? x.round().toString()
        : x.toStringAsFixed(1);
    return ctx.lang == 'en' ? s : s.replaceAll('.', ',');
  }

  void _next() {
    // The weight is made from pieces on the table, so it can always be
    // done: two of them to begin with, three later on.
    final n = solved < 2 ? 2 : 2 + rnd.nextInt(2);
    for (var tries = 0; tries < 30; tries++) {
      answer = [
        for (var i = 0; i < n; i++) pieces[rnd.nextInt(pieces.length)]
      ];
      final t = answer.fold(0, (a, b) => a + b.kg);
      if (t != target && t <= 16) {
        target = t;
        break;
      }
    }
    pan.clear();
    _age = 0;
    _done = 0;
  }

  @override
  void update(double dt) {
    _age += dt;
    _full = math.max(0, _full - dt);
    final want = ((total - target) / math.max(3, target) * .9).clamp(-.2, .2);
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

  /// The side of a piece on the screen, as a cube: true to scale, from the
  /// room those kilos of that material really take up. A litre of water
  /// would be 28 across.
  double _side(Piece p) =>
      28 * math.pow(p.kg / stuff[p.m].dens, 1 / 3).toDouble();

  void _cube(Canvas c, Offset foot, double s, Piece p, {bool text = false}) {
    final col = stuff[p.m].colour;
    final r = Rect.fromLTWH(foot.dx - s / 2, foot.dy - s, s, s);
    final d = s * .22;
    c.drawPath(
        Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.left + d, r.top - d)
          ..lineTo(r.right + d, r.top - d)
          ..lineTo(r.right + d, r.bottom - d)
          ..lineTo(r.right, r.bottom)
          ..close(),
        _p(Color.lerp(col, Colors.black, .22)!));
    c.drawPath(
        Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.left + d, r.top - d)
          ..lineTo(r.right + d, r.top - d)
          ..lineTo(r.right, r.top)
          ..close(),
        _p(Color.lerp(col, Colors.white, .35)!));
    c.drawRect(r, _p(col));
    final id = stuff[p.m].id;
    c.save();
    c.clipRect(r);
    if (id == 'straw') {
      // A bale: stalks every way, and the two cords that tie it.
      final stalk = _s(const Color(0x88A8842C), 1.4);
      for (var i = 0; i < s * .7; i++) {
        final x = r.left + (i * 37 % 97) / 97 * s, y = r.top + (i * 53 % 89) / 89 * s;
        c.drawLine(Offset(x, y), Offset(x + 7 - i % 3 * 5, y + 4 - i % 2 * 9), stalk);
      }
      for (final f in const [.3, .7]) {
        c.drawLine(Offset(r.left + s * f, r.top), Offset(r.left + s * f, r.bottom),
            _s(const Color(0xFF8A5A2B), 2));
      }
    } else if (id == 'wood') {
      for (var y = r.top + 5; y < r.bottom; y += 6) {
        c.drawLine(Offset(r.left, y), Offset(r.right, y + 2),
            _s(const Color(0x55603A18), 1.2));
      }
    } else if (id == 'cork' || id == 'stone') {
      for (var i = 0; i < s * .5; i++) {
        c.drawCircle(
            Offset(r.left + (i * 41 % 97) / 97 * s, r.top + (i * 67 % 89) / 89 * s),
            1.3, _p(const Color(0x55402A18)));
      }
    } else {
      // Metal: a shine across it.
      c.drawLine(r.topLeft + Offset(s * .2, 0), r.bottomLeft + Offset(0, -s * .2),
          _s(const Color(0x66FFFFFF), s * .12));
    }
    c.restore();
    c.drawRect(r, _s(Vint.ink, 2));
    if (text && s > 26) {
      label(c, '${p.kg}', r.center, math.min(18, s * .42),
          col.computeLuminance() > .5 ? Vint.ink : Colors.white,
          font: 'Rubik', weight: FontWeight.w800);
    }
  }

  @override
  void draw(Canvas c, double w) {
    const h = MiniGame.high;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(const Color(0xFFEFE6D2)));
    // The mountains this game belongs to, far behind the balance.
    sceneHorizon(c, w, 3, 404, 5, alpha: 70);
    c.drawRect(Rect.fromLTWH(0, 404, w, h - 404), _p(const Color(0xFFB98E5E)));
    c.drawRect(Rect.fromLTWH(0, 404, w, 6), _p(const Color(0xFF8F6A40)));

    // The pieces to choose from, on a shelf: each as big as it really is,
    // with its kilos under it, and the name of what it is made of.
    const gap = 12.0, between = 22.0;
    var wide = -between;
    for (var m = 0; m < stuff.length; m++) {
      wide += between - gap;
      for (final p in pieces.where((p) => p.m == m)) {
        wide += math.max(44.0, _side(p) * 1.22) + gap;
      }
    }
    final k = math.min(1.0, (w - 24) / wide);
    const footY = 100.0;
    final shelf = Rect.fromLTRB(
        math.max(4, w / 2 - wide * k / 2 - 14), footY, 
        math.min(w - 4, w / 2 + wide * k / 2 + 14), footY + 8);
    c.drawRect(shelf.translate(0, 3), _p(const Color(0x33000000)));
    c.drawRect(shelf, _p(const Color(0xFF8F6A40)));
    c.drawRect(shelf, _s(Vint.ink, 2));
    _samples.clear();
    var x = w / 2 - wide * k / 2;
    for (var m = 0; m < stuff.length; m++) {
      final from = x;
      for (var i = 0; i < pieces.length; i++) {
        final p = pieces[i];
        if (p.m != m) continue;
        // Room for its label even when the piece itself is tiny.
        final sd = _side(p) * k, slot = math.max(44.0, _side(p) * 1.22) * k;
        final foot = Offset(x + slot / 2 - sd * .1, footY);
        final box = Rect.fromLTWH(foot.dx - sd / 2, footY - sd, sd, sd);
        _samples.add((r: box, i: i));
        if (i == pick) {
          c.drawRRect(
              RRect.fromRectAndRadius(box.inflate(6), const Radius.circular(6)),
              _p(Vint.mustard.withAlpha(150)));
        }
        _cube(c, foot, sd, p);
        label(c, '${p.kg} kg', Offset(x + slot / 2, footY + 22), 16, Vint.ink,
            font: 'Rubik', weight: FontWeight.w800, maxWidth: slot + gap * k - 2);
        x += slot + gap * k;
      }
      final mid = (from + x - gap * k) / 2;
      label(c, _t(stuff[m].id), Offset(mid, footY + 42), 15, Vint.ink,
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
    c.drawPath(
        Path()
          ..moveTo(pivot.dx - 46, 404)
          ..lineTo(pivot.dx, pivot.dy)
          ..lineTo(pivot.dx + 46, 404)
          ..close(),
        _p(const Color(0xFF7A5233)));
    final dir = Offset(math.cos(_tilt), math.sin(_tilt));
    final l = pivot - dir * arm, r = pivot + dir * arm;
    c.drawLine(l, r, _s(Vint.ink, 10));
    c.drawLine(l, r, _s(const Color(0xFFD9A441), 6));
    c.drawCircle(pivot, 9, _p(Vint.ink));
    // A needle that points straight up only when it is level.
    c.drawLine(pivot, pivot + Offset(math.sin(_tilt), -math.cos(_tilt)) * 30,
        _s(Vint.red, 3));
    Offset plate(Offset end) {
      final at = end + const Offset(0, 96);
      for (final dx in [-70.0, 70.0]) {
        c.drawLine(end, at + Offset(dx, 0), _s(Vint.ink, 2));
      }
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: at + const Offset(0, 4), width: 160, height: 10),
              const Radius.circular(5)),
          _p(Vint.ink));
      return at;
    }

    final lp = plate(l), rp = plate(r);
    // On the left, the weight to match, with its kilos on it.
    final ws = (40 + target * 3.0).clamp(46.0, 84.0);
    final weight = Path()
      ..moveTo(lp.dx - ws * .5, lp.dy)
      ..lineTo(lp.dx - ws * .36, lp.dy - ws * .8)
      ..lineTo(lp.dx + ws * .36, lp.dy - ws * .8)
      ..lineTo(lp.dx + ws * .5, lp.dy)
      ..close();
    c.drawPath(weight, _p(const Color(0xFF3A3F47)));
    c.drawPath(weight, _s(Vint.ink, 2.5));
    c.drawCircle(lp - Offset(0, ws * .8 + 7), 8, _s(Vint.ink, 4));
    label(c, '$target kg', lp - Offset(0, ws * .38), math.min(24, ws * .32),
        Colors.white);
    // On the right, the pieces put on: side by side, then a second row.
    _onPan.clear();
    _panArea = Rect.fromLTRB(rp.dx - 110, rp.dy - 150, rp.dx + 110, rp.dy + 40);
    if (_drag != null && _panArea.contains(_dragAt)) {
      c.drawRRect(
          RRect.fromRectAndRadius(_panArea, const Radius.circular(14)),
          _p(const Color(0x333FAE5A)));
    }
    var px = rp.dx - 76, py = rp.dy, rowH = 0.0;
    for (final b in pan) {
      final s = _side(b) * .8;
      if (px + s > rp.dx + 80 && px > rp.dx - 76) {
        px = rp.dx - 76;
        py -= rowH + 2;
        rowH = 0;
      }
      _onPan.add(Rect.fromLTWH(px, py - s, s, s));
      _cube(c, Offset(px + s / 2, py), s, b, text: true);
      px += s * 1.22 + 3;
      rowH = math.max(rowH, s);
    }
    label(c, '$total kg', rp + const Offset(0, 26), 22,
        total == target ? const Color(0xFF2F7D3B) : Vint.ink);

    // The piece in the hand follows the mouse.
    final d = _drag;
    if (d != null) {
      final sd = _side(d);
      _cube(c, _dragAt + Offset(0, sd / 2), sd, d, text: true);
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
                    : diff > 0
                        ? _t('dmore').replaceFirst('{}', '$diff')
                        : _t('dless').replaceFirst('{}', '${-diff}');
    final tag = Rect.fromCenter(
        center: Offset(w / 2, 428), width: math.min(w - 16, 720), height: 36);
    card(c, tag, _done > 0 ? const Color(0xFF3FAE5A) : const Color(0xFFFBF1DA),
        radius: 18, edge: 2, drop: 3);
    label(c, say, tag.center, 17, _done > 0 ? Colors.white : Vint.ink,
        font: 'Rubik', weight: FontWeight.w800, maxWidth: tag.width - 20);
  }
}
