// A game about mixing colours: a picture with no paint on it, a few pots and
// a brush. Every part of the picture asks for a colour, and it has to be
// mixed drop by drop. A wrong mix says what is missing or left over, and a
// right one goes down in the book of mixes. First the rainbow, with the three
// primaries; then other pictures, with white and black as well.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const paintsStrings = <String, Map<String, String>>{
  'ca': {
    'm_paints': 'El taller de colors',
    'h_paints':
        'Clica els pots per barrejar pintura i pinta cada part del dibuix del color que demana la seva gota.',
    'paintsdemo': 'Mira com es fa',
    'paints0': 'Barreja els pots i pinta cada franja del color de la seva gota',
    'paints1': "Dues gotes d'un color i una d'un altre donen un color nou",
    'paints2': 'El blanc aclareix els colors',
    'paints3': 'El negre enfosqueix els colors',
    'paints4': 'Ara, amb tots els pots!',
    'paintsempty': 'Primer posa pintura al pinzell: clica un pot',
    'paintsfull': 'No hi cap més pintura: renta el pinzell al got',
    'paintslack': 'Has fet {m}. Hi falta {a}',
    'paintsextra': 'Has fet {m}. Hi sobra {a}',
    'paintsmore': 'Has fet {m}. Cal més {a} que {b}',
    'paintssame': 'Has fet {m}. Cal la mateixa quantitat de cada color',
    'paintsprimary': '{a}: és primari, no surt de cap barreja',
    'paintsdone': 'Quin dibuix més bonic!',
    'paintsbook': 'Les meves barreges',
    'paintsother': 'un altre color',
    'red': 'vermell',
    'yellow': 'groc',
    'blue': 'blau',
    'white': 'blanc',
    'black': 'negre',
    'orange': 'taronja',
    'green': 'verd',
    'violet': 'violeta',
    'indigo': 'indi',
    'brown': 'marró',
    'lime': 'verd llimona',
    'amber': 'ambre',
    'turquoise': 'turquesa',
    'pink': 'rosa',
    'sky': 'blau cel',
    'lilac': 'lila',
    'mint': 'verd menta',
    'peach': 'préssec',
    'grey': 'gris',
    'navy': 'blau marí',
    'maroon': 'granat',
    'forest': 'verd fosc',
  },
  'es': {
    'm_paints': 'El taller de colores',
    'h_paints':
        'Haz clic en los botes para mezclar pintura y pinta cada parte del dibujo del color que pide su gota.',
    'paintsdemo': 'Mira cómo se hace',
    'paints0': 'Mezcla los botes y pinta cada franja del color de su gota',
    'paints1': 'Dos gotas de un color y una de otro dan un color nuevo',
    'paints2': 'El blanco aclara los colores',
    'paints3': 'El negro oscurece los colores',
    'paints4': '¡Ahora, con todos los botes!',
    'paintsempty': 'Primero pon pintura en el pincel: haz clic en un bote',
    'paintsfull': 'No cabe más pintura: lava el pincel en el vaso',
    'paintslack': 'Has hecho {m}. Falta {a}',
    'paintsextra': 'Has hecho {m}. Sobra {a}',
    'paintsmore': 'Has hecho {m}. Hace falta más {a} que {b}',
    'paintssame': 'Has hecho {m}. Hace falta la misma cantidad de cada color',
    'paintsprimary': '{a}: es primario, no sale de ninguna mezcla',
    'paintsdone': '¡Qué dibujo más bonito!',
    'paintsbook': 'Mis mezclas',
    'paintsother': 'otro color',
    'red': 'rojo',
    'yellow': 'amarillo',
    'blue': 'azul',
    'white': 'blanco',
    'black': 'negro',
    'orange': 'naranja',
    'green': 'verde',
    'violet': 'violeta',
    'indigo': 'índigo',
    'brown': 'marrón',
    'lime': 'verde lima',
    'amber': 'ámbar',
    'turquoise': 'turquesa',
    'pink': 'rosa',
    'sky': 'azul cielo',
    'lilac': 'lila',
    'mint': 'verde menta',
    'peach': 'melocotón',
    'grey': 'gris',
    'navy': 'azul marino',
    'maroon': 'granate',
    'forest': 'verde oscuro',
  },
  'en': {
    'm_paints': 'The colour workshop',
    'h_paints':
        'Click the pots to mix paint, and paint each part of the picture the colour its drop asks for.',
    'paintsdemo': 'Watch how it is done',
    'paints0': 'Mix the pots and paint each band the colour of its drop',
    'paints1': 'Two drops of one colour and one of another make a new colour',
    'paints2': 'White makes colours lighter',
    'paints3': 'Black makes colours darker',
    'paints4': 'Now with all the pots!',
    'paintsempty': 'Put some paint on the brush first: click a pot',
    'paintsfull': 'No room for more paint: wash the brush in the glass',
    'paintslack': 'You made {m}. It needs {a}',
    'paintsextra': 'You made {m}. There should be no {a}',
    'paintsmore': 'You made {m}. It needs more {a} than {b}',
    'paintssame': 'You made {m}. It needs the same amount of each colour',
    'paintsprimary': '{a}: a primary, no mix makes it',
    'paintsdone': 'What a lovely picture!',
    'paintsbook': 'My mixes',
    'paintsother': 'another colour',
    'red': 'red',
    'yellow': 'yellow',
    'blue': 'blue',
    'white': 'white',
    'black': 'black',
    'orange': 'orange',
    'green': 'green',
    'violet': 'violet',
    'indigo': 'indigo',
    'brown': 'brown',
    'lime': 'lime green',
    'amber': 'amber',
    'turquoise': 'turquoise',
    'pink': 'pink',
    'sky': 'sky blue',
    'lilac': 'lilac',
    'mint': 'mint green',
    'peach': 'peach',
    'grey': 'grey',
    'navy': 'navy blue',
    'maroon': 'maroon',
    'forest': 'dark green',
  },
};

/// The pots, in the order the drops of a mix are counted in.
const pots = ['red', 'yellow', 'blue', 'white', 'black'];

/// Drops of each pot in every colour that has a name.
const recipes = <String, List<int>>{
  'red': [1, 0, 0, 0, 0],
  'yellow': [0, 1, 0, 0, 0],
  'blue': [0, 0, 1, 0, 0],
  'white': [0, 0, 0, 1, 0],
  'black': [0, 0, 0, 0, 1],
  'orange': [1, 1, 0, 0, 0],
  'green': [0, 1, 1, 0, 0],
  'violet': [1, 0, 1, 0, 0],
  'indigo': [1, 0, 2, 0, 0],
  'brown': [1, 1, 1, 0, 0],
  'lime': [0, 2, 1, 0, 0],
  'amber': [1, 2, 0, 0, 0],
  'turquoise': [0, 1, 2, 0, 0],
  'pink': [1, 0, 0, 1, 0],
  'sky': [0, 0, 1, 1, 0],
  'lilac': [1, 0, 1, 1, 0],
  'mint': [0, 1, 1, 1, 0],
  'peach': [1, 1, 0, 1, 0],
  'grey': [0, 0, 0, 1, 1],
  'navy': [0, 0, 1, 0, 1],
  'maroon': [1, 0, 0, 0, 1],
  'forest': [0, 1, 1, 0, 1],
};

/// The colours of the rainbow, from the outside in.
const rainbow = [
  'red', 'orange', 'yellow', 'green', 'blue', 'indigo', 'violet', //
];

/// What each picture may ask for, and with how many pots. The first four
/// of a list are what is new.
const paintLevels = <({int pots, List<String> colours})>[
  (pots: 3, colours: rainbow),
  (
    pots: 3,
    colours: [
      'brown', 'lime', 'amber', 'turquoise', 'orange', 'green', 'violet', //
    ]
  ),
  (
    pots: 4,
    colours: ['pink', 'sky', 'lilac', 'mint', 'peach', 'brown', 'orange']
  ),
  (
    pots: 5,
    colours: ['grey', 'navy', 'maroon', 'forest', 'pink', 'sky', 'violet']
  ),
  (
    pots: 5,
    colours: [
      'orange', 'green', 'violet', 'indigo', 'brown', 'lime', 'amber', //
      'turquoise', 'pink', 'sky', 'lilac', 'mint', 'peach', 'grey', 'navy',
      'maroon', 'forest',
    ]
  ),
];

const _dark = Color(0xFF26222A);

/// The colour that [n] drops of each pot give, as paint does: yellow and
/// blue make green, and the three primaries make brown.
Color mixOf(List<int> n) {
  // No paint, red, yellow, both, and the same four with blue.
  const corner = [
    Color(0xFFFFFFFF), Color(0xFFE3262E), Color(0xFFFFD914), //
    Color(0xFFFF800D), Color(0xFF1C75E0), Color(0xFF7A339E),
    Color(0xFF26A045), Color(0xFF6B4226),
  ];
  final most = math.max(n[0], math.max(n[1], n[2]));
  if (most == 0) {
    final all = n[3] + n[4];
    return Color.lerp(Colors.white, _dark, all == 0 ? 0 : n[4] / all)!;
  }
  final r = n[0] / most, y = n[1] / most, b = n[2] / most;
  Color side(int i) => Color.lerp(Color.lerp(corner[i], corner[i + 1], r),
      Color.lerp(corner[i + 2], corner[i + 3], r), y)!;
  var mix = Color.lerp(side(0), side(4), b)!;
  mix = Color.lerp(mix, Colors.white, n[3] / (n[3] + most) * 1.1)!;
  return Color.lerp(mix, _dark, n[4] / (n[4] + most) * .95)!;
}

/// Whether two mixes have the same share of everything: two drops of red
/// and two of yellow are as orange as one of each.
bool sameMix(List<int> a, List<int> b) {
  final s = a.fold(0, (x, y) => x + y), t = b.fold(0, (x, y) => x + y);
  if (s == 0 || t == 0) return false;
  for (var i = 0; i < pots.length; i++) {
    if (a[i] * t != b[i] * s) return false;
  }
  return true;
}

/// The name of a mix, if it has one.
String? nameOf(List<int> mix) {
  for (final e in recipes.entries) {
    if (sameMix(e.value, mix)) return e.key;
  }
  return null;
}

String _say(MiniCtx ctx, String key) =>
    (paintsStrings[ctx.lang] ?? paintsStrings['ca']!)[key] ?? key;

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A picture to paint: its parts, each with the place of its drop, and the
/// lines that go on top. (0, 0) is the middle of the picture.
class Picture {
  Picture(this.parts, this.tags, [this.lines]);
  final List<Path> parts;
  final List<Offset> tags;
  final void Function(Canvas c)? lines;
}

Path _oval(double x, double y, double w, double h) =>
    Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h));
Path _box(double l, double t, double r, double b) =>
    Path()..addRect(Rect.fromLTRB(l, t, r, b));
Path _shape(List<Offset> points) => Path()..addPolygon(points, true);
Path _less(Path a, Path b) => Path.combine(PathOperation.difference, a, b);
Path _both(Path a, Path b) => Path.combine(PathOperation.union, a, b);
Path _within(Path a, Path b) => Path.combine(PathOperation.intersect, a, b);

Picture _rainbow() {
  const at = Offset(0, 105), out = 240.0, wide = 25.0;
  return Picture([
    for (var i = 0; i < 7; i++)
      Path()
        ..arcTo(Rect.fromCircle(center: at, radius: out - wide * i), math.pi,
            math.pi, true)
        ..arcTo(Rect.fromCircle(center: at, radius: out - wide * (i + 1)), 0,
            -math.pi, false)
        ..close(),
  ], [
    for (var i = 0; i < 7; i++)
      at +
          Offset.fromDirection(-math.pi * (.8 - .1 * i), out - wide * (i + .5)),
  ]);
}

Picture _balloon() {
  final all = _oval(0, -45, 230, 200);
  final mid = _oval(0, -45, 150, 200), core = _oval(0, -45, 66, 200);
  final skirt = _shape(const [
    Offset(-46, 44), Offset(46, 44), Offset(27, 78), Offset(-27, 78), //
  ]);
  return Picture([
    _less(all, mid),
    _less(mid, core),
    core,
    _less(skirt, all),
    _box(-32, 98, 32, 138),
  ], const [
    Offset(-93, -45), Offset(-54, -45), Offset(0, -45), Offset(0, 67), //
    Offset(0, 119),
  ], (c) {
    for (final x in const [-1.0, 1.0]) {
      c.drawLine(Offset(26 * x, 78), Offset(29 * x, 98), _s(Vint.ink, 2.5));
    }
  });
}

Picture _fish() {
  final body = _oval(-15, 0, 300, 180);
  final fins = _both(
      _shape(const [Offset(-80, -60), Offset(-10, -145), Offset(60, -55)]),
      _shape(const [Offset(-50, 60), Offset(10, 135), Offset(50, 55)]));
  return Picture([
    _less(fins, body),
    _less(
        _shape(const [
          Offset(105, 0), Offset(215, -95), Offset(185, 0), Offset(215, 95), //
        ]),
        body),
    _within(body, _box(-200, -100, -75, 100)),
    _within(body, _box(-75, -100, 25, 100)),
    _within(body, _box(25, -100, 200, 100)),
  ], const [
    Offset(-9, -111), Offset(168, 0), Offset(-103, 32), Offset(-25, 0), //
    Offset(75, 0),
  ], (c) {
    c.drawCircle(const Offset(-112, -20), 14, _p(Colors.white));
    c.drawCircle(const Offset(-112, -20), 14, _s(Vint.ink, 2.5));
    c.drawCircle(const Offset(-115, -20), 6, _p(Vint.ink));
  });
}

Picture _butterfly() {
  Path pair(double x, double y, double w, double h) =>
      _both(_oval(-x, y, w, h), _oval(x, y, w, h));
  final body = _oval(0, 5, 34, 200);
  final spots = pair(105, -62, 70, 62), low = pair(76, 78, 54, 48);
  final up = _less(pair(92, -55, 170, 140), body);
  return Picture([
    _less(_less(_less(pair(72, 70, 125, 125), up), low), body),
    _less(up, spots),
    spots,
    low,
    body,
  ], const [
    Offset(-32, 62), Offset(-44, -45), Offset(-105, -62), //
    Offset(-76, 78), Offset(0, 5),
  ], (c) {
    for (final k in const [-1.0, 1.0]) {
      c.drawPath(
          Path()
            ..moveTo(4 * k, -93)
            ..quadraticBezierTo(10 * k, -130, 34 * k, -138),
          _s(Vint.ink, 3));
      c.drawCircle(Offset(34 * k, -138), 5, _p(Vint.ink));
    }
  });
}

Picture _house() {
  final wall = _box(-120, -20, 50, 100), door = _box(-55, 30, -15, 100);
  final crown = _both(_oval(145, -5, 110, 100), _oval(145, -45, 75, 70));
  return Picture([
    _oval(-185, -100, 64, 64),
    _shape(const [Offset(-145, -20), Offset(-35, -125), Offset(75, -20)]),
    _less(wall, door),
    door,
    crown,
    _box(-230, 100, 230, 138),
  ], const [
    Offset(-185, -100), Offset(-35, -60), Offset(-88, 10), Offset(-35, 56), //
    Offset(145, -15), Offset(0, 118),
  ], (c) {
    const trunk = Rect.fromLTRB(136, 45, 154, 100);
    c.drawRect(trunk, _p(const Color(0xFFB08A5E)));
    c.drawRect(trunk, _s(Vint.ink, 2.5));
    const pane = Rect.fromLTRB(0, 8, 34, 42);
    c.drawRect(pane, _p(Colors.white));
    c.drawRect(pane, _s(Vint.ink, 2.5));
    c.drawLine(pane.topCenter, pane.bottomCenter, _s(Vint.ink, 2));
    c.drawLine(pane.centerLeft, pane.centerRight, _s(Vint.ink, 2));
    for (var i = 0; i < 8; i++) {
      final d = Offset.fromDirection(i * math.pi / 4 + .2);
      c.drawLine(const Offset(-185, -100) + d * 38,
          const Offset(-185, -100) + d * 45, _s(Vint.mustard, 4));
    }
  });
}

/// One part of the picture on the easel.
class Patch {
  Patch(this.path, this.tag, this.want);
  final Path path;
  final Offset tag;
  final String want;
  int misses = 0;
  bool painted = false;

  /// Where the brush came down, how far the paint has spread, and how much
  /// longer it shakes because the colour was wrong.
  Offset from = Offset.zero;
  double spread = 0, shake = 0;
}

class PaintsMini extends MiniGame {
  PaintsMini(super.seed, super.ctx) {
    _others = [_balloon(), _fish(), _butterfly(), _house()]..shuffle(rnd);
    _lay();
  }

  late final List<Picture> _others;

  /// Pictures done.
  int level = 0;

  /// The older ones go from the rainbow straight to white paint.
  int get _step => level == 0
      ? 0
      : math.min(level + (ctx.older ? 1 : 0), paintLevels.length - 1);
  int get potCount => paintLevels[_step].pots;

  late Picture picture;
  List<Patch> patches = [];

  /// The drops on the brush, by pot, in the order they went on.
  final List<int> drops = [];
  static const _most = 4;
  List<int> get mix =>
      [for (var i = 0; i < pots.length; i++) drops.where((d) => d == i).length];

  /// The mixes found so far, the newest last.
  final List<String> book = [];
  final List<(Picture, List<Color>)> _done = [];

  /// The example at the start plays itself; a click goes past it.
  bool demo = true;
  double _demoTime = 0;
  int _demoClicks = 0;
  static const _demoEnd = 5.2;

  double _end = 0, _wobble = 0, _noteTime = 0;
  String _note = '';
  Color _noteColour = Vint.paperLight;
  Color _shown = Colors.white;
  Offset? _mouse;

  void _lay() {
    picture = level == 0 ? _rainbow() : _others[(level - 1) % _others.length];
    var wants = paintLevels[_step].colours;
    if (level > 0) {
      // What is new always comes up; in the last level, anything does.
      final fresh = _step == paintLevels.length - 1 ? 0 : 4;
      wants = [
        ...wants.take(fresh),
        ...wants.skip(fresh).toList()..shuffle(rnd),
      ].take(picture.parts.length).toList()
        ..shuffle(rnd);
    }
    patches = [
      for (var i = 0; i < picture.parts.length; i++)
        Patch(picture.parts[i], picture.tags[i], wants[i])
    ];
    drops.clear();
  }

  void _begin() {
    demo = false;
    book.clear();
    _noteTime = 0;
    _lay();
  }

  // The layout: x from the middle of the sheet, y as on the sheet.
  static const _middle = Offset(0, 185);
  static const _potsY = 365.0;
  Offset get _blob =>
      level == 0 ? const Offset(0, 250) : const Offset(340, 240);
  Offset _drop(int i) =>
      _blob + Offset((i - (drops.length - 1) / 2) * 22, level == 0 ? 56 : 68);
  Offset potAt(int i) => Offset((i - (potCount - 1) / 2) * 76 - 36, _potsY);
  Offset get glassAt => Offset(potCount * 38 + 14, _potsY);
  Offset tagAt(int i) => _middle + patches[i].tag;

  double _w = 900;
  double get _k => math.min(1, _w / 880);
  Offset get _origin => Offset(_w / 2, MiniGame.high * (1 - _k) / 2);

  /// From the layout to the sheet.
  Offset onSheet(Offset p) => p * _k + _origin;

  static const _good = Color(0xFFBFE3B4), _bad = Color(0xFFF0B7A6);

  void _tell(String text, Color colour, [double seconds = 5]) {
    _note = text;
    _noteColour = colour;
    _noteTime = seconds;
  }

  /// What is wrong with [have] for someone who wants [want].
  String advice(List<int> have, String want) {
    final need = recipes[want]!;
    String fill(String key, [int a = 0, int b = 0]) => _say(ctx, key)
        .replaceAll('{m}', _say(ctx, nameOf(have) ?? 'paintsother'))
        .replaceAll('{a}', _say(ctx, pots[a]))
        .replaceAll('{b}', _say(ctx, pots[b]));
    for (var i = 0; i < pots.length; i++) {
      if (need[i] == 0 && have[i] > 0) return fill('paintsextra', i);
    }
    for (var i = 0; i < pots.length; i++) {
      if (need[i] > 0 && have[i] == 0) return fill('paintslack', i);
    }
    // The right pots, but not the right amounts.
    final most = need.indexOf(need.reduce(math.max));
    final least = need.indexWhere((n) => n > 0 && n < need[most]);
    return least < 0 ? fill('paintssame') : fill('paintsmore', most, least);
  }

  /// "Red + yellow = orange".
  String _sum(String colour) {
    final need = recipes[colour]!;
    final parts = [
      for (var i = 0; i < pots.length; i++)
        for (var n = 0; n < need[i]; n++) _say(ctx, pots[i])
    ];
    final s = parts.length == 1
        ? _say(ctx, 'paintsprimary').replaceAll('{a}', parts.single)
        : '${parts.join(' + ')} = ${_say(ctx, colour)}';
    return s[0].toUpperCase() + s.substring(1);
  }

  void _pour(int pot) {
    if (drops.length >= _most) {
      _tell(_say(ctx, 'paintsfull'), _bad);
      return;
    }
    if (drops.isEmpty) _shown = _pot(pot);
    drops.add(pot);
    _wobble = 1;
    _noteTime = 0;
  }

  void _brush(Patch p, Offset at) {
    if (p.painted) return;
    if (drops.isEmpty) {
      _tell(_say(ctx, 'paintsempty'), _bad);
      return;
    }
    if (!sameMix(mix, recipes[p.want]!)) {
      p.misses++;
      p.shake = .5;
      _tell(advice(mix, p.want), _bad, 7);
      return;
    }
    p
      ..painted = true
      ..from = at;
    drops.clear();
    _tell(_sum(p.want), _good);
    if (!pots.contains(p.want) && !book.contains(p.want)) book.add(p.want);
    if (demo) return;
    // Trying things out is fine, but thinking first is worth more.
    var points = math.max(6, 14 - 4 * p.misses);
    if (patches.every((q) => q.painted)) {
      points += 20;
      _end = 2.4;
    }
    add(points);
  }

  void _click(Offset at) {
    for (var i = 0; i < potCount; i++) {
      if ((at - potAt(i)).distance < 34) return _pour(i);
    }
    if (Rect.fromCenter(center: glassAt, width: 62, height: 84).contains(at)) {
      drops.clear();
      _noteTime = 0;
      return;
    }
    for (var i = 0; i < drops.length; i++) {
      if ((at - _drop(i)).distance < 11) {
        drops.removeAt(i);
        _wobble = 1;
        return;
      }
    }
    final on = at - _middle;
    for (final p in patches) {
      if (p.path.contains(on)) return _brush(p, on);
    }
  }

  /// The example: yellow and blue for the green band.
  List<(double, Offset)> get _demoAt =>
      [(1.1, potAt(1)), (2.0, potAt(2)), (3.1, tagAt(3))];

  @override
  void update(double dt) {
    dt = math.min(dt, .1);
    _noteTime = math.max(0, _noteTime - dt);
    _wobble = math.max(0, _wobble - dt * 2.5);
    if (drops.isNotEmpty) {
      _shown = Color.lerp(_shown, mixOf(mix), math.min(1, dt * 9))!;
    }
    for (final p in patches) {
      p.shake = math.max(0, p.shake - dt);
      if (p.painted) p.spread = math.min(1, p.spread + dt * 1.3);
    }
    if (demo) {
      _demoTime += dt;
      while (_demoClicks < 3 && _demoTime >= _demoAt[_demoClicks].$1) {
        _click(_demoAt[_demoClicks++].$2);
      }
      if (_demoTime >= _demoEnd) _begin();
      return;
    }
    if (_end > 0) {
      _end -= dt;
      if (_end <= 0) {
        _done
            .add((picture, [for (final p in patches) mixOf(recipes[p.want]!)]));
        if (_done.length > 4) _done.removeAt(0);
        level++;
        _noteTime = 0;
        _lay();
      }
    }
  }

  @override
  void key(String k) {
    if (demo) _begin();
  }

  @override
  void pointer(String kind, Offset at) {
    final p = (at - _origin) / _k;
    _mouse = p;
    if (kind != 'down') return;
    if (demo) {
      _begin();
    } else if (_end <= 0) {
      _click(p);
    }
  }

  void _write(Canvas c, String s, Offset left, double size, double width) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: 'Rubik',
                fontSize: size,
                fontWeight: FontWeight.w800,
                color: Vint.ink)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…')
      ..layout(maxWidth: width);
    tp.paint(c, left - Offset(0, tp.height / 2));
  }

  void _drawPicture(Canvas c) {
    final mouse = _mouse;
    for (final p in patches) {
      c.save();
      if (p.shake > 0) c.translate(math.sin(p.shake * 50) * 12 * p.shake, 0);
      c.drawPath(p.path, _p(const Color(0xFFF4F1EA)));
      if (p.painted) {
        c.save();
        c.clipPath(p.path);
        c.drawCircle(p.from, Curves.easeIn.transform(p.spread) * 500,
            _p(mixOf(recipes[p.want]!)));
        c.restore();
      }
      final over = mouse != null &&
          !demo &&
          !p.painted &&
          p.path.contains(mouse - _middle);
      c.drawPath(p.path, _s(Vint.ink, over ? 4 : 2.2));
      c.restore();
    }
    picture.lines?.call(c);
    for (final p in patches) {
      if (p.painted) continue;
      // The drop of the colour it asks for.
      final d = (Path()
            ..moveTo(0, -12)
            ..cubicTo(3, -6, 8, -3, 8, 3)
            ..arcToPoint(const Offset(-8, 3), radius: const Radius.circular(8))
            ..cubicTo(-8, -3, -3, -6, 0, -12)
            ..close())
          .shift(p.tag);
      c.drawPath(d, _s(Colors.white, 6));
      c.drawPath(d, _p(mixOf(recipes[p.want]!)));
      c.drawPath(d, _s(Vint.ink, 1.8));
      if (p.misses < 2) continue;
      // After two misses it shows how many drops it takes.
      final n = recipes[p.want]!.fold(0, (a, b) => a + b);
      for (var i = 0; i < n; i++) {
        final o = p.tag + Offset(17.0 + i * 11, 2);
        c.drawCircle(o, 4, _p(Colors.white));
        c.drawCircle(o, 4, _s(Vint.ink, 1.6));
      }
    }
  }

  void _drawBlob(Canvas c) {
    final r = (level == 0 ? 34.0 : 46.0) *
        (1 + .12 * math.sin(_wobble * 14) * _wobble);
    if (drops.isEmpty) {
      c.drawCircle(_blob, r * .9, _p(const Color(0x14000000)));
      return;
    }
    final path = Path();
    for (var i = 0; i < 60; i++) {
      final a = i * math.pi / 30;
      final o = _blob +
          Offset.fromDirection(
              a, r * (1 + .09 * math.sin(a * 5 + 1) + .05 * math.sin(a * 3)));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    path.close();
    c.drawPath(path, _p(_shown));
    c.drawPath(path, _s(Vint.ink, 2.2));
    c.drawOval(
        Rect.fromCenter(
            center: _blob + Offset(-r * .35, -r * .45),
            width: r * .5,
            height: r * .25),
        _p(const Color(0x66FFFFFF)));
    // What is in it, drop by drop: a click takes one out.
    for (var i = 0; i < drops.length; i++) {
      c.drawCircle(_drop(i), 9, _p(_pot(drops[i])));
      c.drawCircle(_drop(i), 9, _s(Vint.ink, 2));
    }
  }

  static Color _pot(int i) => mixOf(recipes[pots[i]]!);

  void _drawPots(Canvas c) {
    final mouse = _mouse;
    final plank = RRect.fromLTRBR(potAt(0).dx - 42, _potsY - 36,
        potAt(potCount - 1).dx + 42, _potsY + 32, const Radius.circular(34));
    c.drawRRect(plank.shift(const Offset(0, 6)), _p(const Color(0xFFA96C3F)));
    c.drawRRect(plank, _p(const Color(0xFFD9A066)));
    c.drawRRect(plank, _s(Vint.ink, 2.2));
    for (var i = 0; i < potCount; i++) {
      final at = potAt(i) + const Offset(0, -2);
      final r = mouse != null && (mouse - at).distance < 34 ? 29.0 : 27.0;
      c.drawCircle(at + const Offset(0, 4), r, _p(const Color(0xFF8A5A33)));
      c.drawCircle(at, r, _p(_pot(i)));
      c.drawCircle(at, r, _s(Vint.ink, 2.2));
      c.drawOval(
          Rect.fromCenter(
              center: at + const Offset(-9, -12), width: 16, height: 8),
          _p(const Color(0x77FFFFFF)));
    }
    // The glass of water.
    final g = glassAt;
    Path cup(double top, double half) => _shape([
          g + Offset(-half, top), g + Offset(half, top), //
          g + const Offset(19, 34), g + const Offset(-19, 34),
        ]);
    const edge = Color(0xFF5E93A8);
    final rim = Rect.fromCenter(
        center: g + const Offset(0, -34), width: 50, height: 13);
    c.drawPath(cup(-34, 25), _p(const Color(0xCCF2FAFE)));
    c.drawPath(cup(-14, 23), _p(const Color(0xFFBFE4F5)));
    c.drawPath(cup(-34, 25), _s(edge, 3));
    c.drawOval(rim, _p(const Color(0xFFF6FCFF)));
    c.drawOval(rim, _s(edge, 3));
  }

  void _drawBook(Canvas c) {
    const page = Rect.fromLTRB(-434, 44, -254, 322);
    card(c, page, Vint.paperLight, radius: 10, edge: 2.2, drop: 4);
    label(c, _say(ctx, 'paintsbook'), page.topCenter + const Offset(0, 18), 16,
        Vint.ink,
        maxWidth: 170);
    final last = book.skip(math.max(0, book.length - 10)).toList();
    for (var i = 0; i < 10; i++) {
      final y = page.top + 48 + i * 23.5;
      c.drawLine(Offset(page.left + 10, y + 11.5),
          Offset(page.right - 10, y + 11.5), _s(const Color(0x33A9824F), 1));
      if (i >= last.length) continue;
      final need = recipes[last[i]]!;
      var x = page.left + 17;
      for (var k = 0; k < pots.length; k++) {
        for (var n = 0; n < need[k]; n++) {
          c.drawCircle(Offset(x, y), 6, _p(_pot(k)));
          c.drawCircle(Offset(x, y), 6, _s(Vint.ink, 1.4));
          x += 14;
        }
      }
      _write(c, '=', Offset(page.left + 54, y), 13, 12);
      final swatch = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(page.left + 76, y), width: 18, height: 16),
          const Radius.circular(4));
      c.drawRRect(swatch, _p(mixOf(need)));
      c.drawRRect(swatch, _s(Vint.ink, 1.4));
      _write(c, _say(ctx, last[i]), Offset(page.left + 90, y), 12.5, 86);
    }
  }

  /// The pictures done, hung on the wall.
  void _drawGallery(Canvas c) {
    for (var i = 0; i < _done.length; i++) {
      final (pic, colours) = _done[i];
      final frame = Rect.fromCenter(
          center: Offset(296 + (i % 2) * 94, 76 + (i ~/ 2) * 68),
          width: 86,
          height: 60);
      card(c, frame, Colors.white, radius: 4, edge: 2.2, drop: 3);
      c.save();
      c.translate(frame.center.dx, frame.center.dy);
      c.scale(.165);
      for (var n = 0; n < pic.parts.length; n++) {
        c.drawPath(pic.parts[n], _p(colours[n]));
        c.drawPath(pic.parts[n], _s(Vint.ink, 4));
      }
      pic.lines?.call(c);
      c.restore();
    }
  }

  /// The brush, with its tip on [at] and the mix on it.
  void _drawBrush(Canvas c, Offset at) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(.62);
    final hair = Path()
      ..moveTo(0, 0)
      ..cubicTo(-13, -12, -11, -28, -8, -36)
      ..lineTo(8, -36)
      ..cubicTo(11, -28, 10, -14, 0, 0)
      ..close();
    c.drawPath(hair, _p(const Color(0xFFEFE3CF)));
    if (drops.isNotEmpty) {
      c.save();
      c.clipPath(hair);
      c.drawRect(const Rect.fromLTRB(-20, -25, 20, 2), _p(_shown));
      c.restore();
    }
    c.drawPath(hair, _s(Vint.ink, 2.4));
    const metal = Rect.fromLTRB(-9, -54, 9, -36);
    c.drawRect(metal, _p(const Color(0xFFC9C6D2)));
    c.drawRect(metal, _s(Vint.ink, 2.4));
    final handle = Path()
      ..moveTo(-7, -54)
      ..lineTo(-4, -118)
      ..quadraticBezierTo(0, -126, 4, -118)
      ..lineTo(7, -54)
      ..close();
    c.drawPath(handle, _p(const Color(0xFFCC4E3C)));
    c.drawPath(handle, _s(Vint.ink, 2.4));
    c.restore();
  }

  Offset get _brushAt {
    if (!demo) return _mouse ?? _blob;
    var at = _blob, start = 0.0;
    for (final (t, to) in _demoAt) {
      if (_demoTime < t) {
        final f = ((_demoTime - start) / (t - start) * 1.3).clamp(0.0, 1.0);
        return Offset.lerp(at, to, Curves.easeInOut.transform(f))!;
      }
      at = to;
      start = t;
    }
    return at;
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    paintPaper(c, Size(w, MiniGame.high));
    c.save();
    c.translate(_origin.dx, _origin.dy);
    c.scale(_k);
    _drawBook(c);
    _drawGallery(c);
    c.save();
    c.translate(_middle.dx, _middle.dy);
    _drawPicture(c);
    c.restore();
    _drawBlob(c);
    _drawPots(c);

    // One line at the bottom: what to do, or what came of the last try.
    final (text, colour) = _end > 0 && _end < 1.2
        ? (_say(ctx, 'paintsdone'), _good)
        : _noteTime > 0
            ? (_note, _noteColour)
            : demo
                ? (_say(ctx, 'paintsdemo'), Vint.mustard)
                : (_say(ctx, 'paints$_step'), Vint.paperLight);
    final strip =
        Rect.fromCenter(center: const Offset(0, 427), width: 640, height: 32);
    card(c, strip, colour, radius: 16, edge: 2, drop: 3);
    label(c, text, strip.center, 17, Vint.ink,
        font: 'Rubik', weight: FontWeight.w800, maxWidth: strip.width - 20);
    _drawBrush(c, _brushAt);
    c.restore();
  }
}
