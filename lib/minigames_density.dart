// The balance: a weight on one pan with its grams written on it, and
// blocks of different materials and sizes to put on the other until it is
// level. Two blocks of the same size do not weigh the same: that is
// density, and the game is there to see it and to work with it.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'minigames_extra.dart' show sceneHorizon;

const densityStrings = <String, Map<String, String>>{
  'ca': {
    'm_density': 'La balança',
    'h_density':
        "Equilibra la balança! Arrossega mostres dels materials fins al plat buit: en queda una còpia i en pots posar tantes com vulguis. Per treure'n una, arrossega-la fora. Cada material pesa diferent encara que tingui la mateixa mida: és la densitat.",
    'dkeys': 'Arrossega les mostres al plat · arrossega-les fora per treure-les',
    'dlevel': 'Equilibrada!',
    'dmore': 'Falten {} g',
    'dless': 'Sobren {} g',
    'dfull': 'No hi cap res més: treu-ne algun',
    'drule': 'massa = densitat × volum',
    'dsame': 'Mateixa mida, pes diferent: {a} pesa {n} vegades més que {b}.',
    'dhint': 'Pista: hi va un bloc de {}',
    'wood': 'fusta',
    'ice': 'gel',
    'water': 'aigua',
    'glass': 'vidre',
    'alu': 'alumini',
    'iron': 'ferro',
    'lead': 'plom',
    'gold': 'or',
  },
  'es': {
    'm_density': 'La balanza',
    'h_density':
        '¡Equilibra la balanza! Arrastra muestras de los materiales hasta el plato vacío: queda una copia y puedes poner tantas como quieras. Para quitar una, arrástrala fuera. Cada material pesa distinto aunque tenga el mismo tamaño: es la densidad.',
    'dkeys': 'Arrastra las muestras al plato · arrástralas fuera para quitarlas',
    'dlevel': '¡Equilibrada!',
    'dmore': 'Faltan {} g',
    'dless': 'Sobran {} g',
    'dfull': 'No cabe nada más: quita alguno',
    'drule': 'masa = densidad × volumen',
    'dsame': 'Mismo tamaño, distinto peso: {a} pesa {n} veces más que {b}.',
    'dhint': 'Pista: va un bloque de {}',
    'wood': 'madera',
    'ice': 'hielo',
    'water': 'agua',
    'glass': 'vidrio',
    'alu': 'aluminio',
    'iron': 'hierro',
    'lead': 'plomo',
    'gold': 'oro',
  },
  'en': {
    'm_density': 'The balance',
    'h_density':
        'Level the balance! Drag samples of the materials onto the empty pan: a copy stays there and you can put on as many as you like. To take one off, drag it away. Each material weighs differently even at the same size: that is density.',
    'dkeys': 'Drag the samples onto the pan · drag them off to take them away',
    'dlevel': 'Level!',
    'dmore': '{} g to go',
    'dless': '{} g too much',
    'dfull': 'No room for more: take one off',
    'drule': 'mass = density × volume',
    'dsame': 'Same size, different weight: {a} weighs {n} times as much as {b}.',
    'dhint': 'Hint: a block of {} goes on',
    'wood': 'wood',
    'ice': 'ice',
    'water': 'water',
    'glass': 'glass',
    'alu': 'aluminium',
    'iron': 'iron',
    'lead': 'lead',
    'gold': 'gold',
  },
};

/// A material: its name in the texts, its density in tenths of a gram per
/// cubic centimetre (rounded, as in a school table) and its colour.
typedef Material = ({String id, int tenths, Color colour});

const materials = <Material>[
  (id: 'wood', tenths: 5, colour: Color(0xFFC89A5B)),
  (id: 'ice', tenths: 9, colour: Color(0xFFCFEBF7)),
  (id: 'water', tenths: 10, colour: Color(0xFF5DB1E4)),
  (id: 'glass', tenths: 25, colour: Color(0xFFA7DCCB)),
  (id: 'alu', tenths: 27, colour: Color(0xFFC3CAD2)),
  (id: 'iron', tenths: 79, colour: Color(0xFF6B7480)),
  (id: 'lead', tenths: 113, colour: Color(0xFF4A4F63)),
  (id: 'gold', tenths: 193, colour: Color(0xFFF2B632)),
];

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

  /// The materials and the sizes (in cm³) in play: fewer for the younger.
  late final List<Material> stuff = ctx.older
      ? materials
      : [materials[0], materials[2], materials[4], materials[5]];
  List<int> get sizes => ctx.older ? const [10, 20, 50] : const [10, 20];
  static const most = 8;

  int target = 0; // grams on the left pan
  List<({int m, int v})> answer = []; // one way to do it
  final pan = <({int m, int v})>[]; // what the player has put on
  int pick = 0, size = 0;
  int solved = 0;
  double _tilt = 0, _done = 0, _age = 0, _full = 0;
  String _lesson = '';

  String _t(String k) =>
      (densityStrings[ctx.lang] ?? densityStrings['ca']!)[k] ?? k;

  /// Grams of a block of material [m] and [v] cm³: always a whole number,
  /// since the sizes are tens.
  int grams(int m, int v) => stuff[m].tenths * v ~/ 10;
  int get total => pan.fold(0, (a, b) => a + grams(b.m, b.v));

  String _dens(int tenths) {
    final s = '${tenths ~/ 10}.${tenths % 10}';
    return ctx.lang == 'en' ? s : s.replaceAll('.', ',');
  }

  void _next() {
    // The weight is made from blocks that exist, so it can always be done.
    final n = ctx.older ? 2 + rnd.nextInt(2) : 1 + math.min(1, solved ~/ 2) + rnd.nextInt(2);
    for (var tries = 0; tries < 20; tries++) {
      answer = [
        for (var i = 0; i < n; i++)
          (m: rnd.nextInt(stuff.length), v: sizes[rnd.nextInt(sizes.length)])
      ];
      final t = answer.fold(0, (a, b) => a + grams(b.m, b.v));
      if (t != target) {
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
    final want = ((total - target) / math.max(40, target) * .9).clamp(-.2, .2);
    _tilt += (want - _tilt) * math.min(1.0, dt * 5);
    if (_done > 0) {
      _done -= dt;
      if (_done <= 0) _next();
    }
  }

  void put([int? m, int? v]) {
    if (_done > 0) return;
    if (pan.length >= most) {
      _full = 1.6;
      return;
    }
    pan.add((m: m ?? pick, v: v ?? sizes[size]));
    if (total != target) return;
    solved++;
    add(60 + math.max(0, 40 - _age).round());
    // What this one shows: two blocks of the same size on the table.
    final light = stuff.first, heavy = stuff[pan.last.m];
    _lesson = heavy.tenths > light.tenths
        ? _t('dsame')
            .replaceFirst('{a}', _t(heavy.id))
            .replaceFirst('{b}', _t(light.id))
            .replaceFirst('{n}', _dens((heavy.tenths * 10 / light.tenths).round()))
        : _t('drule');
    _done = 3.2;
  }

  @override
  void key(String k) {
    if (_done > 0) return;
    switch (k) {
      case 'left':
        pick = (pick - 1 + stuff.length) % stuff.length;
      case 'right':
        pick = (pick + 1) % stuff.length;
      case 'up':
        size = math.min(sizes.length - 1, size + 1);
      case 'down':
        size = math.max(0, size - 1);
      case ' ' || 'enter':
        put();
      case 'back':
        if (pan.isNotEmpty) pan.removeLast();
    }
  }

  // Where the samples and the blocks on the pan are, for the mouse, and
  // the block being dragged.
  final _samples = <({Rect r, int m, int v})>[];
  final _onPan = <Rect>[];
  Rect _panArea = Rect.zero;
  ({int m, int v})? _drag;
  Offset _dragAt = Offset.zero;

  @override
  void pointer(String kind, Offset at) {
    _dragAt = at;
    if (_done > 0) {
      _drag = null;
      return;
    }
    if (kind == 'down') {
      // A block on the pan comes off in the hand; a sample gives a copy.
      for (var i = _onPan.length - 1; i >= 0; i--) {
        if (i < pan.length && _onPan[i].inflate(4).contains(at)) {
          _drag = pan.removeAt(i);
          return;
        }
      }
      for (final e in _samples) {
        if (e.r.inflate(6).contains(at)) {
          _drag = (m: e.m, v: e.v);
          pick = e.m;
          size = sizes.indexOf(e.v);
          return;
        }
      }
    } else if (kind == 'up') {
      final d = _drag;
      _drag = null;
      // Let go over the pan, it stays; anywhere else, it is gone.
      if (d != null && _panArea.contains(at)) put(d.m, d.v);
    }
  }

  /// The side of a cube of [v] cm³ on the screen: true to scale, so twice
  /// the volume is not twice the side.
  double _side(int v) => 20 * math.pow(v / 10, 1 / 3).toDouble();

  void _cube(Canvas c, Offset foot, double s, Color col, {String? text}) {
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
    c.drawRect(r, _s(Vint.ink, 2));
    if (text != null) {
      label(c, text, r.center, math.min(15, s * .42),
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

    // The materials to choose from: a cube of the size picked, the name,
    // the density, and what that block weighs.
    final n = stuff.length;
    final cw = math.min(132.0, (w - 16) / n - 6);
    final left = (w - n * (cw + 6) + 6) / 2;
    final k = math.min(1.0, cw / 118); // smaller cubes on a narrow screen
    _samples.clear();
    for (var i = 0; i < n; i++) {
      final r = Rect.fromLTWH(left + i * (cw + 6), 8, cw, 150);
      final on = i == pick;
      card(c, r, on ? Colors.white : const Color(0xFFF7F1E3),
          radius: 10, edge: on ? 3 : 2, drop: 2);
      label(c, _t(stuff[i].id), Offset(r.center.dx, r.top + 14), 16, Vint.ink,
          font: 'Rubik', weight: FontWeight.w800, maxWidth: cw - 6);
      label(c, '${_dens(stuff[i].tenths)} g/cm³',
          Offset(r.center.dx, r.top + 31), 12, Vint.inkSoft,
          font: 'Rubik', weight: FontWeight.w700, maxWidth: cw - 6);
      // A sample of each size, to scale, with what it weighs under it.
      final each = (cw - 8) / sizes.length;
      for (var j = 0; j < sizes.length; j++) {
        final sd = _side(sizes[j]) * k;
        final foot = Offset(r.left + 4 + each * (j + .5) - sd * .1, r.top + 100);
        final box = Rect.fromLTWH(foot.dx - sd / 2, foot.dy - sd, sd, sd);
        _samples.add((r: box, m: i, v: sizes[j]));
        if (on && j == size) {
          c.drawRRect(
              RRect.fromRectAndRadius(box.inflate(7), const Radius.circular(6)),
              _p(Vint.mustard.withAlpha(150)));
        }
        _cube(c, foot, sd, stuff[i].colour);
        label(c, '${grams(i, sizes[j])} g', Offset(foot.dx, r.top + 114), 13,
            Vint.ink,
            font: 'Rubik', weight: FontWeight.w800, maxWidth: each);
        label(c, '${sizes[j]} cm³', Offset(foot.dx, r.top + 131), 10,
            Vint.inkSoft,
            font: 'Rubik', weight: FontWeight.w600, maxWidth: each);
      }
    }

    // The balance: a post, a beam that tips, and a pan hanging at each end.
    final pivot = Offset(w / 2, 224);
    final arm = math.min(w * .5 - 70, 250.0);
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
    c.drawLine(pivot, pivot + Offset(-math.sin(_tilt), -math.cos(_tilt)).scale(-1, 1) * 30,
        _s(Vint.red, 3));
    Offset plate(Offset end) {
      final at = end + const Offset(0, 84);
      for (final dx in [-52.0, 52.0]) {
        c.drawLine(end, at + Offset(dx, 0), _s(Vint.ink, 2));
      }
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: at + const Offset(0, 4), width: 124, height: 10),
              const Radius.circular(5)),
          _p(Vint.ink));
      return at;
    }

    final lp = plate(l), rp = plate(r);
    // On the left, the weight to match, with its grams on it.
    final ws = (34 + math.sqrt(target) * 1.6).clamp(40.0, 84.0);
    final weight = Path()
      ..moveTo(lp.dx - ws * .5, lp.dy)
      ..lineTo(lp.dx - ws * .36, lp.dy - ws * .8)
      ..lineTo(lp.dx + ws * .36, lp.dy - ws * .8)
      ..lineTo(lp.dx + ws * .5, lp.dy)
      ..close();
    c.drawPath(weight, _p(const Color(0xFF3A3F47)));
    c.drawPath(weight, _s(Vint.ink, 2.5));
    c.drawCircle(lp - Offset(0, ws * .8 + 7), 8, _s(Vint.ink, 4));
    label(c, '$target g', lp - Offset(0, ws * .38), math.min(22, ws * .3),
        Colors.white);
    // On the right, the blocks put on: side by side, then a second row.
    _onPan.clear();
    _panArea = Rect.fromLTRB(rp.dx - 95, rp.dy - 150, rp.dx + 95, rp.dy + 40);
    if (_drag != null && _panArea.contains(_dragAt)) {
      c.drawRRect(
          RRect.fromRectAndRadius(_panArea, const Radius.circular(14)),
          _p(const Color(0x333FAE5A)));
    }
    var x = rp.dx - 54, y = rp.dy, rowH = 0.0;
    for (final b in pan) {
      final s = _side(b.v);
      if (x + s > rp.dx + 60) {
        x = rp.dx - 54;
        y -= rowH + 2;
        rowH = 0;
      }
      _onPan.add(Rect.fromLTWH(x, y - s, s, s));
      _cube(c, Offset(x + s / 2, y), s, stuff[b.m].colour,
          text: s > 30 ? '${grams(b.m, b.v)}' : null);
      x += s + 5;
      rowH = math.max(rowH, s);
    }
    label(c, '$total g', rp + const Offset(0, 26), 22,
        total == target ? const Color(0xFF2F7D3B) : Vint.ink);

    // The block in the hand follows the mouse.
    final d = _drag;
    if (d != null) {
      final sd = _side(d.v) * 1.15;
      _cube(c, _dragAt + Offset(0, sd / 2), sd, stuff[d.m].colour,
          text: '${grams(d.m, d.v)}');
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
