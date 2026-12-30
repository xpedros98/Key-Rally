import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'minigames.dart' show sumFor;

/// The questions of the quiz minigame: a bank of facts in every language,
/// and questions made on the spot (sums, clocks, flags, maps...), by topic
/// and by level. To add facts, add lines to the lists at the end.

/// A question, ready to ask.
class QuizItem {
  QuizItem(this.topic, this.question, String right, Iterable<String> wrong,
      math.Random r,
      {this.picture, this.wide = false}) {
    final others = <String>{...wrong}..remove(right);
    options = [right, ...others.take(3)]..shuffle(r);
    this.right = options.indexOf(right);
  }

  /// A key of [quizTopics].
  final String topic;
  final String question;
  late final List<String> options; // two to four
  late final int right;

  /// A drawing that goes with the question, painted inside the given box.
  final void Function(Canvas c, Rect box)? picture;

  /// The drawing is twice as wide as it is tall (a map).
  final bool wide;
}

/// The topics, in each language.
const quizTopics = {
  'maths': ['Matemàtiques', 'Matemáticas', 'Maths'],
  'time': ['El temps', 'El tiempo', 'Time'],
  'shapes': ['Geometria', 'Geometría', 'Shapes'],
  'maps': ['Mapes', 'Mapas', 'Maps'],
  'flags': ['Banderes', 'Banderas', 'Flags'],
  'geo': ['Geografia', 'Geografía', 'Geography'],
  'nature': ['Natura i ciència', 'Naturaleza y ciencia', 'Nature and science'],
  'lang': ['Llengua', 'Lengua', 'Language'],
  'english': ['Anglès', 'Inglés', 'English'],
};

int _l(String lang) => lang == 'es'
    ? 1
    : lang == 'en'
        ? 2
        : 0;

String quizTopic(String topic, String lang) =>
    quizTopics[topic]?[_l(lang)] ?? topic;

/// Asks questions one after another, a different topic each time, and
/// never the same fact twice while there are others.
class QuizBank {
  QuizBank(this.rnd, {required this.lang, required this.older}) : _i = _l(lang);

  final math.Random rnd;
  final String lang;
  final bool older;
  final int _i;
  final _asked = <String>{};
  List<String> _round = [];

  String _t(List<String> all) => all[_i];

  /// Whether something marked for [level] (0 everyone, 9 the younger, 13
  /// the older) is for this class.
  bool _fits(int level) => level == 0 || (level == 13) == older;

  QuizItem next() {
    if (_round.isEmpty) {
      _round = [
        'maths', 'maths', 'time', 'shapes', 'maps', 'flags', //
        'geo', 'geo', 'nature', 'nature', 'lang', 'english',
      ]..shuffle(rnd);
    }
    final topic = _round.removeLast();
    for (var tries = 0; tries < 12; tries++) {
      final q = _make(topic);
      final id = '${q.question}|${q.options[q.right]}';
      if (q.options.length < 2) continue;
      if (_asked.add(id) || tries > 8) return q;
    }
    return _sum();
  }

  QuizItem _make(String topic) {
    switch (topic) {
      case 'maths':
        return _pick([
          _sum, _sum, _biggest, _series, _missing, _half, _roman, _units, //
          _trueFalse, if (older) ...[_percent, _area, _fractionOf, _round10],
        ])();
      case 'time':
        return _pick([_clock, _clock, _timeFact])();
      case 'shapes':
        return _pick([_sides, _shapeName, if (older) _angles])();
      case 'maps':
        return _pick([_continent, _compass, _grid, _grid, _mapFact])();
      case 'flags':
        return _flag();
      case 'geo':
        return _pick([_capital, _whichContinent, _geoFact, _geoFact])();
      case 'nature':
        return _fact('nature', _nature);
      case 'lang':
        return _fact('lang', _language);
      default:
        return lang == 'en' ? _fact('lang', _language) : _vocab();
    }
  }

  T _pick<T>(List<T> from) => from[rnd.nextInt(from.length)];

  /// [text] with its {} filled with a country's [name]. In Catalan "de el"
  /// and "de els" are written "del" and "dels".
  String _with(List<String> text, String name) => _t(text)
      .replaceFirst('{}', name)
      .replaceAll(' de el ', ' del ')
      .replaceAll(' de els ', ' dels ');

  QuizItem _q(
          String topic, String question, Object right, Iterable<Object> wrong,
          {void Function(Canvas, Rect)? picture, bool wide = false}) =>
      QuizItem(topic, question, '$right', wrong.map((w) => '$w'), rnd,
          picture: picture, wide: wide);

  /// Wrong numbers near [a], never negative.
  List<int> _near(int a, [List<int> steps = const [1, -1, 2, -2, 10, -10]]) => [
        for (final d in List.of(steps)..shuffle(rnd))
          if (a + d >= 0) a + d
      ];

  // ---------------------------------------------------------------- maths

  QuizItem _sum() {
    final p = sumFor(rnd, older);
    final a = int.parse(p.$1);
    return _q('maths', '${p.$2} = ?', a, _near(a));
  }

  QuizItem _biggest() {
    final small = rnd.nextBool();
    final ns = <int>{};
    while (ns.length < 4) {
      ns.add(older ? 1000 + rnd.nextInt(99000) : 10 + rnd.nextInt(990));
    }
    final sorted = ns.toList()..sort();
    final right = small ? sorted.first : sorted.last;
    return _q(
        'maths',
        _t(small
            ? const [
                'Quin és el més petit?',
                '¿Cuál es el menor?',
                'Which is the smallest?'
              ]
            : const [
                'Quin és el més gran?',
                '¿Cuál es el mayor?',
                'Which is the biggest?'
              ]),
        right,
        sorted.where((n) => n != right));
  }

  QuizItem _series() {
    final start = 1 + rnd.nextInt(20),
        step = older ? 6 + rnd.nextInt(20) : 2 + rnd.nextInt(8);
    final a = start + 2 * step;
    return _q('maths', '$start, ${start + step}, ?, ${start + 3 * step}', a,
        _near(a, [1, -1, step, -step, 2]));
  }

  QuizItem _missing() {
    if (older) {
      final a = 3 + rnd.nextInt(10), b = 4 + rnd.nextInt(9);
      return _q('maths', '$a × ? = ${a * b}', b, _near(b));
    }
    final a = 2 + rnd.nextInt(9), b = 2 + rnd.nextInt(9);
    return _q('maths', '$a + ? = ${a + b}', b, _near(b));
  }

  QuizItem _half() {
    final twice = rnd.nextBool();
    final n = older ? 2 * (25 + rnd.nextInt(200)) : 2 * (3 + rnd.nextInt(25));
    final right = twice ? n * 2 : n ~/ 2;
    return _q(
        'maths',
        _t(twice
                ? const ['El doble de {}?', '¿El doble de {}?', 'Double {}?']
                : const ['La meitat de {}?', '¿La mitad de {}?', 'Half of {}?'])
            .replaceFirst('{}', '$n'),
        right,
        _near(right, [2, -2, 10, -10, 4, -1]));
  }

  QuizItem _roman() {
    const young = {'IV': 4, 'VI': 6, 'IX': 9, 'XI': 11, 'XV': 15, 'XX': 20};
    const old = {
      'XL': 40, 'XC': 90, 'LX': 60, 'CD': 400, 'CM': 900, 'XIV': 14, //
      'XIX': 19, 'LXV': 65, 'MM': 2000, 'CL': 150, 'DC': 600,
    };
    final e = _pick((older ? old : young).entries.toList());
    return _q(
        'maths',
        _t(const [
          'Quin nombre és {} en xifres romanes?',
          '¿Qué número es {} en romanos?',
          'Which number is {} in Roman numerals?'
        ]).replaceFirst('{}', e.key),
        e.value,
        _near(
            e.value, e.value > 30 ? [10, -10, 50, -50, 100] : [1, -1, 2, -2]));
  }

  QuizItem _units() {
    final all = older
        ? const [
            ('2,5 km', 'm', 2500), ('3,2 kg', 'g', 3200),
            ('1,5 l', 'ml', 1500), //
            ('4 m', 'cm', 400), ('0,5 kg', 'g', 500), ('7 cm', 'mm', 70),
            ('2 h', 'min', 120), ('3 min', 's', 180), ('250 cm', 'm', 0),
          ]
        : const [
            ('1 km', 'm', 1000), ('1 kg', 'g', 1000), ('1 m', 'cm', 100), //
            ('2 m', 'cm', 200), ('1 h', 'min', 60), ('1 min', 's', 60),
            ('3 km', 'm', 3000), ('1 l', 'ml', 1000),
          ];
    final u = _pick(all.where((x) => x.$3 > 0).toList());
    return _q('maths', '${u.$1} = ? ${u.$2}', '${u.$3} ${u.$2}', [
      for (final n in {u.$3 * 10, u.$3 ~/ 10, u.$3 * 2, u.$3 ~/ 2})
        if (n > 0 && n != u.$3) '$n ${u.$2}'
    ]);
  }

  QuizItem _trueFalse() {
    final p = sumFor(rnd, older);
    final a = int.parse(p.$1);
    final ok = rnd.nextBool();
    final shown = ok ? a : _pick(_near(a, [1, -1, 2, 10, -10]));
    final yes = _t(const ['Cert', 'Verdadero', 'True']),
        no = _t(const ['Fals', 'Falso', 'False']);
    return _q('maths', '${p.$2} = $shown', ok ? yes : no, [ok ? no : yes]);
  }

  QuizItem _percent() {
    final (pc, base) = _pick(const [
      (50, 80), (25, 80), (10, 250), (20, 60), (75, 40), (50, 150), //
      (10, 90), (25, 200), (5, 100), (20, 150), (30, 50),
    ]);
    final a = base * pc ~/ 100;
    return _q(
        'maths',
        _t(const ['El {}% de {}?', '¿El {}% de {}?', '{}% of {}?'])
            .replaceFirst('{}', '$pc')
            .replaceFirst('{}', '$base'),
        a,
        _near(a, [5, -5, 10, -10, 2, a]));
  }

  QuizItem _area() {
    final a = 3 + rnd.nextInt(9), b = 2 + rnd.nextInt(8);
    final around = rnd.nextBool();
    final right = around ? 2 * (a + b) : a * b;
    return _q(
        'maths',
        _t(around
                ? const [
                    'Perímetre d\'un rectangle de {} × {} cm?',
                    '¿Perímetro de un rectángulo de {} × {} cm?',
                    'Perimeter of a {} × {} cm rectangle?'
                  ]
                : const [
                    'Àrea d\'un rectangle de {} × {} cm?',
                    '¿Área de un rectángulo de {} × {} cm?',
                    'Area of a {} × {} cm rectangle?'
                  ])
            .replaceFirst('{}', '$a')
            .replaceFirst('{}', '$b'),
        '$right cm${around ? '' : '²'}',
        [
          for (final n in {a * b, 2 * (a + b), a + b, a * b + a, 2 * a * b})
            if (n != right) '$n cm${around ? '' : '²'}'
        ]);
  }

  QuizItem _fractionOf() {
    final d = _pick(const [2, 3, 4, 5]), n = 1 + rnd.nextInt(d - 1);
    final base = d * (2 + rnd.nextInt(9));
    final a = base * n ~/ d;
    return _q(
        'maths',
        _t(const ['{} de {}?', '¿{} de {}?', '{} of {}?'])
            .replaceFirst('{}', '$n/$d')
            .replaceFirst('{}', '$base'),
        a,
        _near(a, [1, -1, base ~/ d, -(base ~/ d), 2]));
  }

  QuizItem _round10() {
    final n = 110 + rnd.nextInt(880);
    final a = (n / 100).round() * 100;
    return _q(
        'maths',
        _t(const [
          'Arrodoneix {} a la centena',
          'Redondea {} a la centena',
          'Round {} to the nearest hundred'
        ]).replaceFirst('{}', '$n'),
        a,
        {a + 100, a - 100, (n / 10).round() * 10, n ~/ 100 * 100 + 50}
            .where((x) => x != a));
  }

  // ----------------------------------------------------------------- time

  String _clockText(int h, int m) => '$h:${m.toString().padLeft(2, '0')}';

  QuizItem _clock() {
    final h = 1 + rnd.nextInt(12);
    final m = older ? rnd.nextInt(12) * 5 : _pick(const [0, 15, 30, 45]);
    final wrong = <String>{
      _clockText(h % 12 + 1, m),
      _clockText((h + 10) % 12 + 1, m),
      _clockText(h, (m + 30) % 60),
      // The hands read the wrong way round.
      if (m > 0 && m ~/ 5 != h % 12)
        _clockText(m ~/ 5 == 0 ? 12 : m ~/ 5, h % 12 * 5),
      _clockText(h, (m + 15) % 60),
    }..remove(_clockText(h, m));
    return _q(
        'time',
        _t(const ['Quina hora és?', '¿Qué hora es?', 'What time is it?']),
        _clockText(h, m),
        wrong.toList()..shuffle(rnd),
        picture: (c, box) => paintClock(c, box, h, m));
  }

  QuizItem _timeFact() => _fact('time', _time);

  // --------------------------------------------------------------- shapes

  static const _shapes = [
    (3, ['Triangle', 'Triángulo', 'Triangle']),
    (4, ['Quadrat', 'Cuadrado', 'Square']),
    (5, ['Pentàgon', 'Pentágono', 'Pentagon']),
    (6, ['Hexàgon', 'Hexágono', 'Hexagon']),
    (8, ['Octàgon', 'Octógono', 'Octagon']),
    (0, ['Cercle', 'Círculo', 'Circle']),
  ];

  QuizItem _sides() {
    final s = _pick(_shapes.where((s) => s.$1 > 0).toList());
    return _q(
        'shapes',
        _t(const [
          'Quants costats té?',
          '¿Cuántos lados tiene?',
          'How many sides does it have?'
        ]),
        s.$1,
        _near(s.$1, [1, -1, 2, -2, 3]).where((n) => n > 2),
        picture: (c, box) => paintShape(c, box, s.$1));
  }

  QuizItem _shapeName() {
    final s = _pick(_shapes);
    return _q(
        'shapes',
        _t(const [
          'Com es diu aquesta figura?',
          '¿Cómo se llama esta figura?',
          'What is this shape called?'
        ]),
        _t(s.$2),
        (_shapes.where((o) => o != s).toList()..shuffle(rnd))
            .map((o) => _t(o.$2)),
        picture: (c, box) => paintShape(c, box, s.$1));
  }

  QuizItem _angles() => _fact('shapes', _geometry);

  // ----------------------------------------------------------------- maps

  static const continents = [
    ['Europa', 'Europa', 'Europe'],
    ['Àsia', 'Asia', 'Asia'],
    ['Àfrica', 'África', 'Africa'],
    ['Amèrica del Nord', 'América del Norte', 'North America'],
    ['Amèrica del Sud', 'América del Sur', 'South America'],
    ['Oceania', 'Oceanía', 'Oceania'],
  ];

  QuizItem _continent() {
    final k = rnd.nextInt(continents.length);
    return _q(
        'maps',
        _t(const [
          'Quin continent és el pintat?',
          '¿Qué continente está pintado?',
          'Which continent is coloured in?'
        ]),
        _t(continents[k]),
        (List.generate(6, (i) => i)..shuffle(rnd))
            .where((i) => i != k)
            .map((i) => _t(continents[i])),
        picture: (c, box) => paintWorld(c, box, k),
        wide: true);
  }

  static const _winds = [
    ['Nord', 'Norte', 'North'],
    ['Nord-est', 'Noreste', 'North-east'],
    ['Est', 'Este', 'East'],
    ['Sud-est', 'Sureste', 'South-east'],
    ['Sud', 'Sur', 'South'],
    ['Sud-oest', 'Suroeste', 'South-west'],
    ['Oest', 'Oeste', 'West'],
    ['Nord-oest', 'Noroeste', 'North-west'],
  ];

  QuizItem _compass() {
    final k = older ? rnd.nextInt(8) : rnd.nextInt(4) * 2;
    final others = [
      for (var i = 0; i < 8; i++)
        if (i != k && (older || i.isEven)) i
    ]..shuffle(rnd);
    return _q(
        'maps',
        _t(const [
          'Cap a on apunta la fletxa?',
          '¿Hacia dónde apunta la flecha?',
          'Which way does the arrow point?'
        ]),
        _t(_winds[k]),
        others.map((i) => _t(_winds[i])),
        picture: (c, box) => paintCompass(c, box, k));
  }

  static const _things = [
    ['la casa', 'la casa', 'the house'],
    ['l\'arbre', 'el árbol', 'the tree'],
    ['el llac', 'el lago', 'the lake'],
    ['la muntanya', 'la montaña', 'the mountain'],
    ['el tresor', 'el tesoro', 'the treasure'],
  ];

  QuizItem _grid() {
    final n = older ? 5 : 4;
    final cells = List.generate(n * n, (i) => i)..shuffle(rnd);
    final at = cells.take(_things.length).toList();
    String name(int cell) =>
        '${String.fromCharCode(65 + cell % n)}${cell ~/ n + 1}';
    final k = rnd.nextInt(_things.length);
    void picture(Canvas c, Rect box) => paintGridMap(c, box, n, at);
    if (rnd.nextBool()) {
      return _q(
          'maps',
          _t(const ['On és {}?', '¿Dónde está {}?', 'Where is {}?'])
              .replaceFirst('{}', _t(_things[k])),
          name(at[k]),
          [
            for (var i = 0; i < at.length; i++)
              if (i != k) name(at[i])
          ]..shuffle(rnd),
          picture: picture);
    }
    String cap(String s) => s[0].toUpperCase() + s.substring(1);
    return _q(
        'maps',
        _t(const ['Què hi ha a {}?', '¿Qué hay en {}?', 'What is at {}?'])
            .replaceFirst('{}', name(at[k])),
        cap(_t(_things[k])),
        [
          for (var i = 0; i < at.length; i++)
            if (i != k) cap(_t(_things[i]))
        ]..shuffle(rnd),
        picture: picture);
  }

  QuizItem _mapFact() => _fact('maps', _maps);

  // ---------------------------------------------------------------- flags

  QuizItem _flag() {
    final all =
        _countries.where((c) => c.flag != null && _fits(c.level)).toList();
    final c = _pick(all);
    return _q(
        'flags',
        _t(const [
          'De quin país és aquesta bandera?',
          '¿De qué país es esta bandera?',
          'Which country has this flag?'
        ]),
        _t(c.name),
        (all.where((o) => o != c).toList()..shuffle(rnd))
            .map((o) => _t(o.name)),
        picture: (canvas, box) => paintFlag(canvas, box, c.flag!));
  }

  // ------------------------------------------------------------ geography

  QuizItem _capital() {
    final all = _countries.where((c) => _fits(c.level)).toList();
    final c = _pick(all);
    return _q(
        'geo',
        _with(const [
          'Quina és la capital de {}?',
          '¿Cuál es la capital de {}?',
          'What is the capital of {}?'
        ], _t(c.name)),
        _t(c.capital),
        (all.where((o) => o != c).toList()..shuffle(rnd))
            .map((o) => _t(o.capital)));
  }

  QuizItem _whichContinent() {
    final c = _pick(_countries.where((c) => _fits(c.level)).toList());
    return _q(
        'geo',
        _with(const [
          'A quin continent és {}?',
          '¿En qué continente está {}?',
          'Which continent is {} in?'
        ], _t(c.name)),
        _t(continents[c.continent]),
        (List.generate(6, (i) => i)..shuffle(rnd))
            .where((i) => i != c.continent)
            .map((i) => _t(continents[i])));
  }

  QuizItem _geoFact() => _fact('geo', _geo);

  // ----------------------------------------------------------- vocabulary

  QuizItem _vocab() {
    final all = _words.where((w) => _fits(w.$1)).toList();
    final w = _pick(all);
    final others = all.where((o) => o != w).toList()..shuffle(rnd);
    if (rnd.nextBool()) {
      return _q(
          'english',
          _t(const [
            'Com es diu «{}» en anglès?',
            '¿Cómo se dice «{}» en inglés?',
            ''
          ]).replaceFirst('{}', w.$2[_i]),
          w.$2[2],
          others.map((o) => o.$2[2]));
    }
    return _q(
        'english',
        _t(const ['Què vol dir «{}»?', '¿Qué significa «{}»?', ''])
            .replaceFirst('{}', w.$2[2]),
        w.$2[_i],
        others.map((o) => o.$2[_i]));
  }

  // ---------------------------------------------------------------- facts

  /// A fact out of [bank]: a level, then for each language the question,
  /// the right answer and the wrong ones, separated by '|'.
  QuizItem _fact(String topic, List<(int, List<String>)> bank) {
    final all = bank.where((f) => _fits(f.$1)).toList();
    final parts = _pick(all).$2[math.min(_i, 2)].split('|');
    return _q(topic, parts[0], parts[1], parts.skip(2));
  }
}

// ---------------------------------------------------------------- pictures

const _ink = Color(0xFF2B2440);
const _paper = Color(0xFFFFFBF0);

Paint _line(double width, [Color color = _ink]) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A clock with hands at [h]:[m].
void paintClock(Canvas c, Rect box, int h, int m) {
  final o = box.center, r = box.shortestSide / 2 - 3;
  c.drawCircle(o + const Offset(0, 3), r, Paint()..color = _ink);
  c.drawCircle(o, r, Paint()..color = const Color(0xFFE0483A));
  c.drawCircle(o, r * .86, Paint()..color = _paper);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    final d = Offset(math.sin(a), -math.cos(a));
    c.drawLine(o + d * r * (i % 3 == 0 ? .64 : .72), o + d * r * .8,
        _line(i % 3 == 0 ? r * .07 : r * .035));
  }
  final ma = m * math.pi / 30, ha = (h % 12 + m / 60) * math.pi / 6;
  c.drawLine(
      o, o + Offset(math.sin(ha), -math.cos(ha)) * r * .44, _line(r * .11));
  c.drawLine(o, o + Offset(math.sin(ma), -math.cos(ma)) * r * .68,
      _line(r * .07, const Color(0xFF2F55A4)));
  c.drawCircle(o, r * .08, Paint()..color = _ink);
}

/// A regular shape with [sides] sides; 0 is a circle.
void paintShape(Canvas c, Rect box, int sides) {
  final o = box.center, r = box.shortestSide / 2 - 5;
  const fills = {
    0: Color(0xFFE0483A), 3: Color(0xFFF0B429), 4: Color(0xFF2F9E6B), //
    5: Color(0xFF2F55A4), 6: Color(0xFF7B4FD6), 8: Color(0xFFE2457D),
  };
  final path = Path();
  if (sides == 0) {
    path.addOval(Rect.fromCircle(center: o, radius: r));
  } else {
    final turn = sides == 4 ? math.pi / 4 : 0.0;
    for (var i = 0; i < sides; i++) {
      final a = -math.pi / 2 + turn + i * 2 * math.pi / sides;
      final p = o + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
  }
  c.drawPath(path.shift(const Offset(0, 4)), Paint()..color = _ink);
  c.drawPath(path, Paint()..color = fills[sides] ?? fills[0]!);
  c.drawPath(path, _line(3.5));
}

/// A compass rose, and an arrow pointing to wind [k] of eight, north first.
void paintCompass(Canvas c, Rect box, int k) {
  final o = box.center, r = box.shortestSide / 2 - 3;
  c.drawCircle(o + const Offset(0, 3), r, Paint()..color = _ink);
  c.drawCircle(o, r, Paint()..color = const Color(0xFFF3D9A4));
  c.drawCircle(o, r * .8, Paint()..color = _paper);
  c.drawCircle(o, r, _line(3));
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    final d = Offset(math.sin(a), -math.cos(a));
    final side = Offset(d.dy, -d.dx);
    final long = i.isEven ? r * .62 : r * .38;
    c.drawPath(
        Path()
          ..moveTo((o + d * long).dx, (o + d * long).dy)
          ..lineTo((o + side * r * .1).dx, (o + side * r * .1).dy)
          ..lineTo((o - side * r * .1).dx, (o - side * r * .1).dy)
          ..close(),
        Paint()
          ..color =
              i.isEven ? const Color(0xFFB9B4D6) : const Color(0xFFDDD9EE));
  }
  // The letter of the north, the same in every language.
  final tp = TextPainter(
    text: TextSpan(
        text: 'N',
        style: TextStyle(
            fontFamily: 'Lilita', fontSize: r * .3, color: _ink, height: 1)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, o + Offset(-tp.width / 2, -r * .98));
  final a = k * math.pi / 4;
  final d = Offset(math.sin(a), -math.cos(a)), side = Offset(d.dy, -d.dx);
  final tip = o + d * r * .7;
  c.drawLine(o - d * r * .25, o + d * r * .45,
      _line(r * .13, const Color(0xFFE0483A)));
  c.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo((o + d * r * .38 + side * r * .2).dx,
            (o + d * r * .38 + side * r * .2).dy)
        ..lineTo((o + d * r * .38 - side * r * .2).dx,
            (o + d * r * .38 - side * r * .2).dy)
        ..close(),
      Paint()..color = const Color(0xFFE0483A));
  c.drawCircle(o, r * .08, Paint()..color = _ink);
}

/// A little map in squares, [n] by [n], lettered across and numbered down,
/// with a house, a tree, a lake, a mountain and a treasure in [at].
void paintGridMap(Canvas c, Rect box, int n, List<int> at) {
  final side = box.shortestSide;
  final edge = side * .14;
  final cell = (side - edge) / n;
  final o =
      Offset(box.center.dx - side / 2 + edge, box.center.dy - side / 2 + edge);
  final land = Rect.fromLTWH(o.dx, o.dy, cell * n, cell * n);
  c.drawRect(land.shift(const Offset(0, 3)), Paint()..color = _ink);
  c.drawRect(land, Paint()..color = const Color(0xFFCBE6A3));
  for (var i = 0; i < n * n; i++) {
    if ((i % n + i ~/ n).isEven) {
      c.drawRect(
          Rect.fromLTWH(o.dx + i % n * cell, o.dy + i ~/ n * cell, cell, cell),
          Paint()..color = const Color(0xFFDDF0BE));
    }
  }
  for (var i = 0; i <= n; i++) {
    c.drawLine(o + Offset(i * cell, 0), o + Offset(i * cell, cell * n),
        _line(1, const Color(0x662B2440)));
    c.drawLine(o + Offset(0, i * cell), o + Offset(cell * n, i * cell),
        _line(1, const Color(0x662B2440)));
  }
  c.drawRect(land, _line(2.5));
  void text(String s, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontFamily: 'Lilita',
              fontSize: edge * .82,
              color: _ink,
              height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
  }

  for (var i = 0; i < n; i++) {
    text(String.fromCharCode(65 + i), o + Offset((i + .5) * cell, -edge * .5));
    text('${i + 1}', o + Offset(-edge * .5, (i + .5) * cell));
  }
  for (var k = 0; k < at.length; k++) {
    final m = o + Offset((at[k] % n + .5) * cell, (at[k] ~/ n + .5) * cell);
    final u = cell * .36;
    switch (k) {
      case 0: // house
        c.drawRect(
            Rect.fromCenter(
                center: m + Offset(0, u * .3), width: u * 1.3, height: u),
            Paint()..color = const Color(0xFFFFF3E4));
        c.drawPath(
            Path()
              ..moveTo(m.dx - u * .9, m.dy - u * .2)
              ..lineTo(m.dx, m.dy - u)
              ..lineTo(m.dx + u * .9, m.dy - u * .2)
              ..close(),
            Paint()..color = const Color(0xFFE0483A));
        c.drawRect(
            Rect.fromCenter(
                center: m + Offset(0, u * .5), width: u * .34, height: u * .6),
            Paint()..color = const Color(0xFF8A5A3A));
      case 1: // tree
        c.drawRect(
            Rect.fromCenter(
                center: m + Offset(0, u * .55), width: u * .28, height: u * .8),
            Paint()..color = const Color(0xFF8A5A3A));
        c.drawCircle(m - Offset(0, u * .2), u * .68,
            Paint()..color = const Color(0xFF2F9E6B));
        c.drawCircle(m - Offset(u * .2, u * .4), u * .2,
            Paint()..color = const Color(0x55FFFFFF));
      case 2: // lake
        c.drawOval(Rect.fromCenter(center: m, width: u * 2.1, height: u * 1.3),
            Paint()..color = const Color(0xFF3D8FD6));
        c.drawOval(
            Rect.fromCenter(
                center: m - Offset(u * .3, u * .15),
                width: u * .7,
                height: u * .25),
            Paint()..color = const Color(0x88FFFFFF));
      case 3: // mountain
        c.drawPath(
            Path()
              ..moveTo(m.dx - u, m.dy + u * .8)
              ..lineTo(m.dx, m.dy - u * .9)
              ..lineTo(m.dx + u, m.dy + u * .8)
              ..close(),
            Paint()..color = const Color(0xFF8E88B4));
        c.drawPath(
            Path()
              ..moveTo(m.dx - u * .33, m.dy - u * .33)
              ..lineTo(m.dx, m.dy - u * .9)
              ..lineTo(m.dx + u * .33, m.dy - u * .33)
              ..lineTo(m.dx, m.dy - u * .1)
              ..close(),
            Paint()..color = Colors.white);
      default: // treasure: a red cross
        c.drawLine(m - Offset(u * .6, u * .6), m + Offset(u * .6, u * .6),
            _line(u * .34, const Color(0xFFE0483A)));
        c.drawLine(m - Offset(u * .6, -u * .6), m + Offset(u * .6, -u * .6),
            _line(u * .34, const Color(0xFFE0483A)));
    }
  }
}

/// The continents as corners in degrees east and north, in this order:
/// Europe, Asia, Africa, North America, South America, Oceania.
const _lands = <List<List<double>>>[
  [
    [-9, 37], [-9, 43], [-2, 43.5], [-1, 46], [-4.5, 48.5], [2, 51], //
    [4, 53], [8.5, 54], [8, 57], [10.5, 57.5], [12, 56], [10, 59], [5, 59],
    [5, 62], [12, 66], [15, 69], [25, 71], [31, 70], [41, 67], [44, 66],
    [40, 65], [36, 64], [44, 68], [55, 69], [60, 69], [60, 60], [58, 55],
    [52, 52], [48, 46], [40, 47], [37, 45], [33, 45], [31, 46.5], [28, 44],
    [28.5, 41], [26, 40.5], [23, 40], [24, 38], [22, 36.5], [19.5, 40.5],
    [19, 42], [14, 45], [12.5, 44], [18, 40], [16, 38], [12.5, 41.5],
    [9, 44], [6, 43], [3, 43], [0, 40], [-.5, 38], [-5, 36],
  ],
  [
    [58, 55], [60, 60], [60, 69], [68, 69], [73, 72], [80, 73], [98, 76], //
    [105, 77.5], [113, 74], [130, 71], [140, 73], [160, 70], [170, 70],
    [180, 68.5], [179, 65], [172, 61], [163, 60], [156, 57], [162, 55],
    [156, 51], [155, 59], [143, 59], [135, 55], [141, 52], [140, 48],
    [133, 43], [128, 40], [129, 36], [126, 35], [125, 39], [121, 40],
    [118, 39], [122, 37], [119, 35], [121, 31], [122, 28], [117, 23.5],
    [110, 21], [108, 21.5], [106, 19], [109, 13], [105, 9], [100, 13.5],
    [99, 9], [103, 2], [101, 3], [98, 8], [98, 16], [94, 17], [92, 22],
    [87, 21.5], [80, 15.5], [80, 10], [77.5, 8], [73, 17], [72.5, 21],
    [68, 23.5], [62, 25], [57, 26], [56.5, 24.5], [59.5, 22.5], [55, 17],
    [45, 13], [43, 13], [39, 21], [35, 28], [34, 31], [36, 36.5],
    [30, 36.5], [26, 39], [28.5, 41], [33, 42], [41, 41.5], [41.5, 43],
    [38, 44.5], [40, 47], [48, 46], [52, 52],
  ],
  [
    [-17, 21], [-16, 24], [-13, 28], [-10, 30], [-6, 35.5], [-2, 35], //
    [3, 37], [10, 37], [11, 34], [15, 32.5], [20, 31], [25, 32], [32, 31],
    [34, 28], [35.5, 24], [37, 21], [38.5, 18], [43, 12], [51, 12], [48, 5],
    [42, -1], [39, -6], [40.5, -15], [35.5, -21], [35, -24.5], [32.5, -27],
    [30.5, -31], [26, -34], [20, -35], [18, -33], [15, -27], [12, -18],
    [13.5, -11], [12, -5], [9, -1], [9.5, 4], [5, 6], [1, 6], [-4, 5],
    [-8, 4.5], [-13, 8], [-17, 14.5],
  ],
  [
    [-168, 66], [-162, 70], [-156, 71], [-141, 70], [-128, 70], //
    [-115, 68], [-108, 68], [-95, 72], [-90, 69], [-82, 69], [-81, 64],
    [-87, 64], [-94, 60], [-93, 57], [-82, 55], [-80, 51], [-79, 55],
    [-77, 60], [-78, 62], [-72, 62], [-65, 60], [-62, 57], [-56, 53],
    [-60, 50], [-66, 50], [-65, 48], [-61, 46], [-66, 44.5], [-70, 43],
    [-70, 41.5], [-74, 40.5], [-76, 37], [-76, 35], [-81, 31.5], [-80, 27],
    [-81, 25], [-83, 29.5], [-89, 30], [-94, 29.5], [-97.5, 26], [-97, 20],
    [-94, 18.5], [-91, 19], [-90, 21.5], [-87, 21], [-88, 16], [-83.5, 15],
    [-83.5, 11], [-81, 9], [-79, 9.5], [-77, 8], [-80, 7.5], [-85, 10],
    [-87.5, 13], [-92, 14.5], [-96, 16], [-105, 20], [-106, 23], [-112, 29],
    [-113, 31], [-115, 30], [-110, 23], [-112, 25], [-115, 29], [-117, 33],
    [-121, 35], [-124, 40], [-124, 47], [-128, 51], [-134, 57], [-140, 60],
    [-148, 60.5], [-152, 58], [-158, 56.5], [-163, 55], [-158, 58.5],
    [-162, 60], [-165, 62], [-161, 64],
  ],
  [
    [-77, 8], [-72, 12], [-68, 12], [-62, 10.5], [-60, 8.5], [-52, 5], //
    [-50, 0], [-44, -2.5], [-37, -5], [-35, -8], [-39, -13], [-39, -18],
    [-41, -22], [-48, -25.5], [-48.5, -28], [-52, -33], [-56.5, -34.5],
    [-57, -38], [-62, -39], [-65, -41], [-65, -45], [-69, -51], [-68, -54.5],
    [-72, -53], [-75, -50], [-73, -42], [-73, -37], [-71, -30], [-70, -18.5],
    [-76, -14], [-81, -6], [-80, -2.5], [-78, 1.5],
  ],
  [
    [113.5, -22], [114, -26], [115.5, -34], [119, -34.5], [124, -33], //
    [129, -31.5], [134, -32.5], [138, -35], [141, -38], [146, -39],
    [150, -37], [153, -31], [153, -25], [149, -21.5], [146, -19],
    [145.5, -15], [142.5, -11], [141, -16.5], [136, -12], [131, -12],
    [129, -15], [125, -14], [122, -18],
  ],
];

/// The big islands, each with the continent it is coloured with (-1 for
/// Greenland, which is ice).
const _isles = <(int, List<List<double>>)>[
  (-1, [
    [-73, 78], [-60, 82], [-32, 83.5], [-18, 80], [-20, 74], [-23, 70], //
    [-33, 68], [-41, 65], [-43, 60], [-48, 61], [-52, 65], [-54, 70],
    [-60, 76],
  ]),
  (0, [[-5.5, 50], [1, 51], [1.5, 53], [-2, 56], [-3, 58.5], [-6, 57], [-3, 54], [-5, 52]]),
  (0, [[-10, 52], [-6, 52.5], [-6, 55], [-9, 54.5]]),
  (0, [[-24, 65], [-18, 66.5], [-14, 65], [-19, 63.5]]),
  (1, [
    [130, 31.5], [132, 34], [136, 34], [140, 35.5], [142, 40], [141.5, 43], //
    [145, 44], [141.5, 45.5], [140, 42], [139.5, 38], [136, 36.5], [131, 34],
  ]),
  (1, [[95.5, 5.5], [100, 2], [104, -2], [106, -6], [102, -4.5], [98, 0]]),
  (1, [[109, 1], [114, 5], [117, 7], [119, 1], [116, -3.5], [111, -3]]),
  (1, [[105.5, -6.5], [111, -6.5], [114.5, -8], [108, -8]]),
  (1, [[120.5, 18], [122, 17], [122.5, 13], [126, 8.5], [125, 6], [122, 8], [120, 13]]),
  (1, [[80, 9.5], [82, 7.5], [80.5, 6]]),
  (2, [[44, -16], [48, -13], [50, -16], [47.5, -25], [44, -23]]),
  (3, [[-85, 22], [-80, 23], [-75, 20.5], [-77.5, 20]]),
  (5, [
    [131, -1], [135, -3.5], [141, -2.5], [147, -6], [150.5, -10.5], //
    [145, -8], [141, -9], [138, -8], [134, -4],
  ]),
  (5, [[172.5, -34.5], [176, -37.5], [178, -38], [175, -41.5], [173, -39.5]]),
  (5, [[172, -41], [174, -42], [171, -46], [167, -46], [168.5, -44]]),
];

/// Dry land: where, how wide and how tall, in degrees.
const _deserts = <List<double>>[
  [10, 23, 52, 15], // the Sahara
  [47, 23, 18, 14], // Arabia
  [58, 33, 16, 10],
  [78, 41, 34, 9], // the heart of Asia
  [103, 42, 22, 8], // the Gobi
  [132, -25, 26, 14], // the middle of Australia
  [-110, 34, 14, 12],
  [20, -24, 12, 10], // the Kalahari
  [-69, -44, 6, 16], // Patagonia
  [-70, -23, 4, 12],
];

/// Thick forest, darker.
const _forests = <List<double>>[
  [-62, -4, 26, 16], // the Amazon
  [21, 0, 20, 12], // the Congo
  [103, 14, 12, 14],
  [-120, 56, 30, 10],
  [90, 60, 80, 9], // the taiga
  [30, 60, 30, 8],
];

/// The great ranges, as lines of peaks.
const _ranges = <List<List<double>>>[
  [[-150, 62], [-128, 56], [-118, 48], [-110, 40], [-106, 33], [-102, 24]],
  [[-76, 7], [-78, -3], [-75, -12], [-68, -19], [-70, -32], [-72, -44], [-72, -51]],
  [[72, 36], [78, 33], [84, 29], [92, 28], [99, 28]],
  [[6, 45], [10, 46.5], [15, 47]],
  [[59, 66], [59, 60], [58, 52]],
  [[-6, 32], [0, 34], [7, 35.5]],
  [[37, 11], [36, 2], [33, -6], [30, -14]],
  [[147, -20], [150, -28], [148, -36]],
  [[42, 42.5], [47, 41.5]],
  [[88, 49], [96, 50], [104, 51]],
];

double _wh(num n) {
  final x = math.sin(n * 91.7 + 2.3) * 43758.5453;
  return x - x.floorToDouble();
}

/// A coast through [pts], rounded: no corner where the list has one.
Path _coast(List<Offset> pts) {
  final n = pts.length;
  Offset mid(int i) => (pts[i % n] + pts[(i + 1) % n]) / 2;
  final p = Path()..moveTo(mid(0).dx, mid(0).dy);
  for (var i = 1; i <= n; i++) {
    final m = mid(i);
    p.quadraticBezierTo(pts[i % n].dx, pts[i % n].dy, m.dx, m.dy);
  }
  return p..close();
}

final _worldKept = <(double, double, int), ui.Picture>{};

/// A map of the world in relief, with continent [k] coloured in: a deep
/// sea paler where it is shallow, green land with its deserts, forests,
/// ranges and ice. Drawn once for each size and kept.
void paintWorld(Canvas c, Rect box, int k) {
  final key = (box.width, box.height, k);
  var kept = _worldKept[key];
  if (kept == null) {
    if (_worldKept.length > 10) {
      for (final p in _worldKept.values) {
        p.dispose();
      }
      _worldKept.clear();
    }
    final rec = ui.PictureRecorder();
    _drawWorld(Canvas(rec), Offset.zero & box.size, k);
    kept = _worldKept[key] = rec.endRecording();
  }
  c.save();
  c.translate(box.left, box.top);
  c.drawPicture(kept);
  c.restore();
}

void _drawWorld(Canvas c, Rect box, int k) {
  final w = box.width, h = box.height;
  final u = w / 360; // a degree across
  final sea = RRect.fromRectAndRadius(box, const Radius.circular(10));
  c.drawRRect(sea.shift(const Offset(0, 4)), Paint()..color = _ink);
  Offset at(List<double> p) => Offset(
      box.left + (p[0] + 180) / 360 * w, box.top + (84 - p[1]) / 150 * h);
  Rect patch(List<double> d) => Rect.fromCenter(
      center: at(d), width: d[2] * u, height: d[3] / 150 * h);
  c.save();
  c.clipRRect(sea);
  // The sea: deep, and darker towards the edges.
  c.drawRect(
      box,
      Paint()
        ..shader = const RadialGradient(
                radius: .9,
                colors: [Color(0xFF2A78C2), Color(0xFF1B5CA6), Color(0xFF123F7E)],
                stops: [0, .6, 1])
            .createShader(box));
  // Its swell: short curves, lighter and darker, all over it.
  final light = Path(), dark = Path();
  for (var i = 0; i < 520; i++) {
    final x = box.left + _wh(i) * w, y = box.top + _wh(i + 900) * h;
    final len = u * (3 + _wh(i + 400) * 5);
    (i.isEven ? light : dark)
      ..moveTo(x - len, y)
      ..quadraticBezierTo(x, y - len * .45, x + len, y);
  }
  c.drawPath(light, _line(math.max(.8, u * .35), const Color(0x334FA6E8)));
  c.drawPath(dark, _line(math.max(.8, u * .35), const Color(0x3308284F)));

  final lands = [for (final l in _lands) _coast([for (final p in l) at(p)])];
  final isles = [
    for (final (_, l) in _isles) _coast([for (final p in l) at(p)])
  ];
  final all = Path();
  for (final p in [...lands, ...isles]) {
    all.addPath(p, Offset.zero);
  }
  // The south's ice, with an edge that is not a ruler's.
  final ice = Path()..moveTo(box.left, box.bottom);
  for (var x = -180.0; x <= 180; x += 6) {
    ice.lineTo(at([x, 0]).dx,
        at([0, -55 - _wh(x) * 4 - math.sin(x * .05) * 2]).dy);
  }
  ice
    ..lineTo(box.right, box.bottom)
    ..close();

  // Shallow water round every coast: a pale shelf.
  for (final (wide, colour) in [
    (u * 7, const Color(0x5540C8D8)),
    (u * 3.2, const Color(0x8868E0E0)),
  ]) {
    c.drawPath(
        all,
        Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = wide
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, wide * .3));
  }
  // The land stands above the sea: its shadow first.
  c.drawPath(all.shift(Offset(u * .9, u * 1.3)),
      Paint()..color = const Color(0x99082040));
  c.drawPath(ice.shift(Offset(0, -u * 1.2)),
      Paint()..color = const Color(0x6640C8D8));
  c.drawPath(all, Paint()..color = const Color(0xFF5FA63C));

  c.save();
  c.clipPath(all);
  // Forest, desert, and the cold of the far north.
  for (final f in _forests) {
    c.drawOval(
        patch(f),
        Paint()
          ..color = const Color(0xCC2F7A2E)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * 3));
  }
  for (final d in _deserts) {
    c.drawOval(
        patch(d),
        Paint()
          ..color = const Color(0xF2E2C27A)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * 3));
  }
  final north = Rect.fromLTRB(box.left, box.top, box.right, at([0, 58]).dy);
  c.drawRect(
      north,
      Paint()
        ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xEEF4F8FA), Color(0x00DDE8E0)],
                stops: [.25, 1])
            .createShader(north));
  // The grain of the ground.
  final specks = Path(), shine = Path();
  for (var i = 0; i < 900; i++) {
    final o = Offset(box.left + _wh(i + 2000) * w, box.top + _wh(i + 3000) * h);
    (i % 3 == 0 ? shine : specks)
        .addOval(Rect.fromCircle(center: o, radius: u * (.3 + _wh(i) * .5)));
  }
  c.drawPath(specks, Paint()..color = const Color(0x22203A10));
  c.drawPath(shine, Paint()..color = const Color(0x22FFF6C0));
  // The ranges: a row of peaks, lit from the north-west.
  for (final r in _ranges) {
    for (var i = 1; i < r.length; i++) {
      final a = at(r[i - 1]), b = at(r[i]);
      final n = math.max(1, ((b - a).distance / (u * 3.2)).round());
      for (var j = 0; j <= n; j++) {
        final o = Offset.lerp(a, b, j / n)!;
        final s = u * (2.2 + _wh(i * 31 + j) * 1.4);
        c.drawPath(
            Path()
              ..moveTo(o.dx - s, o.dy + s * .6)
              ..lineTo(o.dx, o.dy - s * .9)
              ..lineTo(o.dx + s, o.dy + s * .6)
              ..close(),
            Paint()..color = const Color(0xFF8A6E48));
        c.drawPath(
            Path()
              ..moveTo(o.dx - s, o.dy + s * .6)
              ..lineTo(o.dx, o.dy - s * .9)
              ..lineTo(o.dx - s * .1, o.dy + s * .6)
              ..close(),
            Paint()..color = const Color(0xFFD9C29A));
        c.drawPath(
            Path()
              ..moveTo(o.dx - s * .3, o.dy - s * .45)
              ..lineTo(o.dx, o.dy - s * .9)
              ..lineTo(o.dx + s * .3, o.dy - s * .45)
              ..close(),
            Paint()..color = Colors.white);
      }
    }
  }
  c.restore();

  // Greenland is ice, and so is the south.
  for (var i = 0; i < _isles.length; i++) {
    if (_isles[i].$1 == -1) {
      c.drawPath(isles[i], Paint()..color = const Color(0xFFF4F8FA));
      c.drawPath(isles[i].shift(Offset(u * .5, u * .7)),
          _line(u * .5, const Color(0x33405870)));
    }
  }
  c.drawPath(ice, Paint()..color = const Color(0xFFF4F8FA));
  c.drawPath(ice.shift(Offset(0, u * 2.2)),
      Paint()..color = const Color(0xFFDCE6EC));
  // The one asked about, coloured in with its islands.
  if (k >= 0 && k < lands.length) {
    final mine = Path()..addPath(lands[k], Offset.zero);
    for (var i = 0; i < _isles.length; i++) {
      if (_isles[i].$1 == k) mine.addPath(isles[i], Offset.zero);
    }
    c.drawPath(mine, Paint()..color = const Color(0xCCE0483A));
    c.drawPath(mine, _line(2));
  }
  // The coast, a thin dark line; and the equator.
  c.drawPath(all, _line(math.max(.8, u * .3), const Color(0xAA12301A)));
  final eq = at([0, 0]).dy;
  for (var x = box.left; x < box.right; x += 10) {
    c.drawLine(
        Offset(x, eq), Offset(x + 5, eq), _line(1, const Color(0x88FFFFFF)));
  }
  c.restore();
  c.drawRRect(sea, _line(2.5));
}

/// How to draw a flag: stripes down ('v') or across ('h') with their
/// colours and, if they are not equal, their widths; or one of the special
/// ones.
class Flag {
  const Flag(this.kind, this.colors, [this.parts]);
  final String kind; // v, h, disc, cross, swiss, star, brazil, sun
  final List<int> colors;
  final List<int>? parts;
}

void paintFlag(Canvas c, Rect box, Flag f) {
  // Three to two, like most flags.
  final w = math.min(box.width, box.height * 1.5);
  final r = Rect.fromCenter(center: box.center, width: w, height: w / 1.5);
  final all = RRect.fromRectAndRadius(r, const Radius.circular(5));
  c.drawRRect(all.shift(const Offset(0, 3)), Paint()..color = _ink);
  c.save();
  c.clipRRect(all);
  Paint p(int i) => Paint()..color = Color(f.colors[i]);
  void stripes(bool across, int count) {
    final parts = f.parts ?? List.filled(count, 1);
    final sum = parts.fold<int>(0, (a, b) => a + b);
    var from = 0.0;
    for (var i = 0; i < count; i++) {
      final size = parts[i] / sum;
      c.drawRect(
          across
              ? Rect.fromLTWH(
                  r.left, r.top + from * r.height, r.width, size * r.height + 1)
              : Rect.fromLTWH(
                  r.left + from * r.width, r.top, size * r.width + 1, r.height),
          p(i));
      from += size;
    }
  }

  void cross(Color color, double thick) {
    final x = r.left + r.width * .36, y = r.center.dy;
    c.drawRect(Rect.fromLTWH(x - thick / 2, r.top, thick, r.height),
        Paint()..color = color);
    c.drawRect(Rect.fromLTWH(r.left, y - thick / 2, r.width, thick),
        Paint()..color = color);
  }

  Path star(Offset at, double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final q = at +
          Offset(math.cos(a), math.sin(a)) * (i.isEven ? radius : radius * .4);
      i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
    }
    return path..close();
  }

  switch (f.kind) {
    case 'v':
      stripes(false, f.colors.length);
    case 'h':
      stripes(true, f.colors.length);
    case 'sun':
      stripes(true, 3);
      c.drawCircle(
          r.center, r.height * .13, Paint()..color = const Color(0xFFF0B429));
    case 'disc':
      c.drawRect(r, p(0));
      c.drawCircle(r.center, r.height * .3, p(1));
    case 'cross':
      c.drawRect(r, p(0));
      cross(Color(f.colors[1]), r.height * (f.colors.length > 2 ? .26 : .18));
      if (f.colors.length > 2) cross(Color(f.colors[2]), r.height * .12);
    case 'swiss':
      c.drawRect(r, p(0));
      c.drawRect(
          Rect.fromCenter(
              center: r.center, width: r.height * .6, height: r.height * .2),
          p(1));
      c.drawRect(
          Rect.fromCenter(
              center: r.center, width: r.height * .2, height: r.height * .6),
          p(1));
    case 'star':
      c.drawRect(r, p(0));
      c.drawPath(
          star(r.center, r.height * .26),
          f.colors.length > 2
              ? (_line(r.height * .05, Color(f.colors[1])))
              : p(1));
    default: // brazil
      c.drawRect(r, p(0));
      c.drawPath(
          Path()
            ..moveTo(r.left + r.width * .1, r.center.dy)
            ..lineTo(r.center.dx, r.top + r.height * .12)
            ..lineTo(r.right - r.width * .1, r.center.dy)
            ..lineTo(r.center.dx, r.bottom - r.height * .12)
            ..close(),
          p(1));
      c.drawCircle(r.center, r.height * .22, p(2));
  }
  c.restore();
  c.drawRRect(all, _line(2.5));
}

// ------------------------------------------------------------------- lists

class _Country {
  const _Country(this.name, this.capital, this.continent, this.level,
      [this.flag]);
  final List<String> name, capital; // ca, es, en
  final int continent; // an index of QuizBank.continents
  final int level;
  final Flag? flag;
}

const _blue = 0xFF1F4FA3, _red = 0xFFD52B1E, _white = 0xFFFFFFFF;
const _yellow = 0xFFF8D000, _green = 0xFF1E8C45, _black = 0xFF1A1A1A;
const _sky = 0xFF74ACDF, _orange = 0xFFFF883E;

const _countries = [
  _Country(['França', 'Francia', 'France'], ['París', 'París', 'Paris'], 0, 0,
      Flag('v', [_blue, _white, _red])),
  _Country(['Espanya', 'España', 'Spain'], ['Madrid', 'Madrid', 'Madrid'], 0, 0,
      Flag('h', [_red, _yellow, _red], [1, 2, 1])),
  _Country(['Itàlia', 'Italia', 'Italy'], ['Roma', 'Roma', 'Rome'], 0, 0,
      Flag('v', [_green, _white, _red])),
  _Country(['Alemanya', 'Alemania', 'Germany'], ['Berlín', 'Berlín', 'Berlin'],
      0, 0, Flag('h', [_black, _red, _yellow])),
  _Country(['Portugal', 'Portugal', 'Portugal'], ['Lisboa', 'Lisboa', 'Lisbon'],
      0, 0),
  _Country(['el Regne Unit', 'Reino Unido', 'the United Kingdom'],
      ['Londres', 'Londres', 'London'], 0, 0),
  _Country(['Suïssa', 'Suiza', 'Switzerland'], ['Berna', 'Berna', 'Bern'], 0, 0,
      Flag('swiss', [_red, _white])),
  _Country(
      ['Grècia', 'Grecia', 'Greece'], ['Atenes', 'Atenas', 'Athens'], 0, 0),
  _Country(['Irlanda', 'Irlanda', 'Ireland'], ['Dublín', 'Dublín', 'Dublin'], 0,
      13, Flag('v', [_green, _white, _orange])),
  _Country(
      ['Bèlgica', 'Bélgica', 'Belgium'],
      ['Brussel·les', 'Bruselas', 'Brussels'],
      0,
      13,
      Flag('v', [_black, _yellow, _red])),
  _Country(
      ['els Països Baixos', 'Países Bajos', 'the Netherlands'],
      ['Amsterdam', 'Ámsterdam', 'Amsterdam'],
      0,
      13,
      Flag('h', [_red, _white, _blue])),
  _Country(
      ['Suècia', 'Suecia', 'Sweden'],
      ['Estocolm', 'Estocolmo', 'Stockholm'],
      0,
      13,
      Flag('cross', [0xFF1B6BA8, _yellow])),
  _Country(['Noruega', 'Noruega', 'Norway'], ['Oslo', 'Oslo', 'Oslo'], 0, 13,
      Flag('cross', [_red, _white, _blue])),
  _Country(
      ['Dinamarca', 'Dinamarca', 'Denmark'],
      ['Copenhaguen', 'Copenhague', 'Copenhagen'],
      0,
      13,
      Flag('cross', [_red, _white])),
  _Country(
      ['Finlàndia', 'Finlandia', 'Finland'],
      ['Hèlsinki', 'Helsinki', 'Helsinki'],
      0,
      13,
      Flag('cross', [_white, _blue])),
  _Country(['Polònia', 'Polonia', 'Poland'], ['Varsòvia', 'Varsovia', 'Warsaw'],
      0, 13, Flag('h', [_white, _red])),
  _Country(['Àustria', 'Austria', 'Austria'], ['Viena', 'Viena', 'Vienna'], 0,
      13, Flag('h', [_red, _white, _red])),
  _Country(['Rússia', 'Rusia', 'Russia'], ['Moscou', 'Moscú', 'Moscow'], 0, 13,
      Flag('h', [_white, _blue, _red])),
  _Country(['Ucraïna', 'Ucrania', 'Ukraine'], ['Kíiv', 'Kiev', 'Kyiv'], 0, 13,
      Flag('h', [0xFF2A6FD6, _yellow])),
  _Country(
      ['Romania', 'Rumanía', 'Romania'],
      ['Bucarest', 'Bucarest', 'Bucharest'],
      0,
      13,
      Flag('v', [_blue, _yellow, _red])),
  _Country(['el Marroc', 'Marruecos', 'Morocco'], ['Rabat', 'Rabat', 'Rabat'],
      2, 0, Flag('star', [_red, _green, 0])),
  _Country(
      ['Egipte', 'Egipto', 'Egypt'], ['el Caire', 'El Cairo', 'Cairo'], 2, 0),
  _Country(['el Japó', 'Japón', 'Japan'], ['Tòquio', 'Tokio', 'Tokyo'], 1, 0,
      Flag('disc', [_white, 0xFFBC002D])),
  _Country(['la Xina', 'China', 'China'], ['Pequín', 'Pekín', 'Beijing'], 1, 0),
  _Country(['l\'Índia', 'la India', 'India'],
      ['Nova Delhi', 'Nueva Delhi', 'New Delhi'], 1, 13),
  _Country(['els Estats Units', 'Estados Unidos', 'the United States'],
      ['Washington', 'Washington', 'Washington'], 3, 0),
  _Country(
      ['el Canadà', 'Canadá', 'Canada'], ['Ottawa', 'Ottawa', 'Ottawa'], 3, 13),
  _Country(['Mèxic', 'México', 'Mexico'],
      ['Ciutat de Mèxic', 'Ciudad de México', 'Mexico City'], 3, 0),
  _Country(
      ['el Brasil', 'Brasil', 'Brazil'],
      ['Brasília', 'Brasilia', 'Brasília'],
      4,
      0,
      Flag('brazil', [0xFF159B3A, _yellow, 0xFF1F3F8F])),
  _Country(
      ['l\'Argentina', 'Argentina', 'Argentina'],
      ['Buenos Aires', 'Buenos Aires', 'Buenos Aires'],
      4,
      0,
      Flag('sun', [_sky, _white, _sky])),
  _Country(['el Perú', 'Perú', 'Peru'], ['Lima', 'Lima', 'Lima'], 4, 13,
      Flag('v', [_red, _white, _red])),
  _Country(['Colòmbia', 'Colombia', 'Colombia'], ['Bogotà', 'Bogotá', 'Bogotá'],
      4, 13, Flag('h', [_yellow, _blue, _red], [2, 1, 1])),
  _Country(['Austràlia', 'Australia', 'Australia'],
      ['Canberra', 'Canberra', 'Canberra'], 5, 0),
];

/// Words to learn in English: the level, then Catalan, Spanish, English.
const _words = [
  (0, ['gos', 'perro', 'dog']), (0, ['gat', 'gato', 'cat']), //
  (0, ['casa', 'casa', 'house']), (0, ['llibre', 'libro', 'book']),
  (0, ['aigua', 'agua', 'water']), (0, ['poma', 'manzana', 'apple']),
  (0, ['escola', 'escuela', 'school']), (0, ['cadira', 'silla', 'chair']),
  (0, ['taula', 'mesa', 'table']), (0, ['finestra', 'ventana', 'window']),
  (0, ['porta', 'puerta', 'door']), (0, ['arbre', 'árbol', 'tree']),
  (0, ['ocell', 'pájaro', 'bird']), (0, ['peix', 'pez', 'fish']),
  (0, ['sol', 'sol', 'sun']), (0, ['lluna', 'luna', 'moon']),
  (9, ['vermell', 'rojo', 'red']), (9, ['blau', 'azul', 'blue']),
  (9, ['verd', 'verde', 'green']), (9, ['groc', 'amarillo', 'yellow']),
  (0, ['dilluns', 'lunes', 'Monday']), (0, ['divendres', 'viernes', 'Friday']),
  (0, ['hivern', 'invierno', 'winter']), (0, ['estiu', 'verano', 'summer']),
  (0, ['germà', 'hermano', 'brother']), (0, ['germana', 'hermana', 'sister']),
  (0, ['cuina', 'cocina', 'kitchen']), (0, ['formatge', 'queso', 'cheese']),
  (0, ['pa', 'pan', 'bread']), (0, ['llet', 'leche', 'milk']),
  (0, ['cavall', 'caballo', 'horse']), (0, ['núvol', 'nube', 'cloud']),
  (0, ['pluja', 'lluvia', 'rain']), (0, ['muntanya', 'montaña', 'mountain']),
  (0, ['riu', 'río', 'river']), (0, ['platja', 'playa', 'beach']),
  (13, ['papallona', 'mariposa', 'butterfly']),
  (13, ['ganivet', 'cuchillo', 'knife']),
  (13, ['forquilla', 'tenedor', 'fork']),
  (13, ['butxaca', 'bolsillo', 'pocket']), (13, ['genoll', 'rodilla', 'knee']),
  (13, ['espatlla', 'hombro', 'shoulder']), (13, ['ahir', 'ayer', 'yesterday']),
  (13, ['demà', 'mañana', 'tomorrow']), (13, ['sovint', 'a menudo', 'often']),
  (13, ['mai', 'nunca', 'never']), (13, ['esmorzar', 'desayuno', 'breakfast']),
  (13, ['veí', 'vecino', 'neighbour']), (13, ['cullera', 'cuchara', 'spoon']),
];

// Facts: the level (0 everyone, 9 the younger, 13 the older) and, in
// Catalan, Spanish and English, 'question|right answer|wrong|wrong|wrong'.

const _time = <(int, List<String>)>[
  (
    0,
    [
      'Quants minuts té una hora?|60|30|100|24',
      '¿Cuántos minutos tiene una hora?|60|30|100|24',
      'How many minutes are there in an hour?|60|30|100|24'
    ]
  ),
  (
    0,
    [
      'Quantes hores té un dia?|24|12|60|48',
      '¿Cuántas horas tiene un día?|24|12|60|48',
      'How many hours are there in a day?|24|12|60|48'
    ]
  ),
  (
    9,
    [
      'Quants dies té una setmana?|7|5|6|10',
      '¿Cuántos días tiene una semana?|7|5|6|10',
      'How many days are there in a week?|7|5|6|10'
    ]
  ),
  (
    0,
    [
      'Quants mesos té un any?|12|10|24|52',
      '¿Cuántos meses tiene un año?|12|10|24|52',
      'How many months are there in a year?|12|10|24|52'
    ]
  ),
  (
    0,
    [
      'Quants dies té un any de traspàs?|366|365|364|360',
      '¿Cuántos días tiene un año bisiesto?|366|365|364|360',
      'How many days are there in a leap year?|366|365|364|360'
    ]
  ),
  (
    0,
    [
      'Quin mes té menys dies?|Febrer|Gener|Abril|Novembre',
      '¿Qué mes tiene menos días?|Febrero|Enero|Abril|Noviembre',
      'Which month has the fewest days?|February|January|April|November'
    ]
  ),
  (
    13,
    [
      'Quants anys té un segle?|100|10|50|1000',
      '¿Cuántos años tiene un siglo?|100|10|50|1000',
      'How many years are there in a century?|100|10|50|1000'
    ]
  ),
  (
    13,
    [
      'Quants segons té una hora?|3600|600|360|6000',
      '¿Cuántos segundos tiene una hora?|3600|600|360|6000',
      'How many seconds are there in an hour?|3600|600|360|6000'
    ]
  ),
  (
    0,
    [
      'Quina estació ve després de l\'hivern?|Primavera|Estiu|Tardor|Hivern',
      '¿Qué estación viene después del invierno?|Primavera|Verano|Otoño|Invierno',
      'Which season comes after winter?|Spring|Summer|Autumn|Winter'
    ]
  ),
  (
    13,
    [
      'Les 17:30 són…|dos quarts de sis de la tarda|dos quarts de set del matí|les cinc en punt|mitjanit',
      'Las 17:30 son…|las cinco y media de la tarde|las siete y media de la mañana|las cinco en punto|medianoche',
      '17:30 is…|half past five in the afternoon|half past seven in the morning|five o\'clock|midnight'
    ]
  ),
];

const _geometry = <(int, List<String>)>[
  (
    13,
    [
      'Quant sumen els angles d\'un triangle?|180°|90°|360°|270°',
      '¿Cuánto suman los ángulos de un triángulo?|180°|90°|360°|270°',
      'What do the angles of a triangle add up to?|180°|90°|360°|270°'
    ]
  ),
  (
    13,
    [
      'Quants graus té un angle recte?|90°|45°|180°|60°',
      '¿Cuántos grados tiene un ángulo recto?|90°|45°|180°|60°',
      'How many degrees are there in a right angle?|90°|45°|180°|60°'
    ]
  ),
  (
    13,
    [
      'Un angle de menys de 90° és…|agut|obtús|recte|pla',
      'Un ángulo de menos de 90° es…|agudo|obtuso|recto|llano',
      'An angle of less than 90° is…|acute|obtuse|right|straight'
    ]
  ),
  (
    13,
    [
      'Un triangle amb tots els costats iguals és…|equilàter|isòsceles|escalè|rectangle',
      'Un triángulo con todos los lados iguales es…|equilátero|isósceles|escaleno|rectángulo',
      'A triangle with all sides equal is…|equilateral|isosceles|scalene|right-angled'
    ]
  ),
  (
    13,
    [
      'Quantes cares té un cub?|6|4|8|12',
      '¿Cuántas caras tiene un cubo?|6|4|8|12',
      'How many faces does a cube have?|6|4|8|12'
    ]
  ),
  (
    13,
    [
      'Dues rectes que no es tallen mai són…|paral·leles|perpendiculars|secants|corbes',
      'Dos rectas que nunca se cortan son…|paralelas|perpendiculares|secantes|curvas',
      'Two lines that never meet are…|parallel|perpendicular|crossing|curved'
    ]
  ),
];

const _maps = <(int, List<String>)>[
  (
    0,
    [
      'Cap a on apunta l\'agulla d\'una brúixola?|Al nord|Al sud|A l\'est|A l\'oest',
      '¿Hacia dónde apunta la aguja de una brújula?|Al norte|Al sur|Al este|Al oeste',
      'Which way does a compass needle point?|North|South|East|West'
    ]
  ),
  (
    0,
    [
      'Per on surt el Sol?|Per l\'est|Per l\'oest|Pel nord|Pel sud',
      '¿Por dónde sale el Sol?|Por el este|Por el oeste|Por el norte|Por el sur',
      'Where does the Sun rise?|In the east|In the west|In the north|In the south'
    ]
  ),
  (
    0,
    [
      'Què explica la llegenda d\'un mapa?|Què volen dir els símbols|Qui l\'ha dibuixat|Quin temps fa|On és el nord',
      '¿Qué explica la leyenda de un mapa?|Qué significan los símbolos|Quién lo dibujó|Qué tiempo hace|Dónde está el norte',
      'What does the key of a map explain?|What the symbols mean|Who drew it|What the weather is|Where north is'
    ]
  ),
  (
    0,
    [
      'Un mapa que mostra muntanyes i rius és un mapa…|físic|polític|del temps|de carreteres',
      'Un mapa que muestra montañas y ríos es un mapa…|físico|político|del tiempo|de carreteras',
      'A map that shows mountains and rivers is a…|physical map|political map|weather map|road map'
    ]
  ),
  (
    0,
    [
      'Un mapa que mostra els països i les fronteres és un mapa…|polític|físic|del temps|del tresor',
      'Un mapa que muestra países y fronteras es un mapa…|político|físico|del tiempo|del tesoro',
      'A map that shows countries and borders is a…|political map|physical map|weather map|treasure map'
    ]
  ),
  (
    0,
    [
      'En un mapa, de quin color es pinta el mar?|Blau|Verd|Marró|Groc',
      'En un mapa, ¿de qué color se pinta el mar?|Azul|Verde|Marrón|Amarillo',
      'On a map, what colour is the sea?|Blue|Green|Brown|Yellow'
    ]
  ),
  (
    13,
    [
      'Què indica l\'escala d\'un mapa?|Quant s\'ha reduït la realitat|On és el nord|L\'altura de les muntanyes|El clima',
      '¿Qué indica la escala de un mapa?|Cuánto se ha reducido la realidad|Dónde está el norte|La altura de las montañas|El clima',
      'What does the scale of a map tell you?|How much smaller the map is|Where north is|How high the mountains are|The climate'
    ]
  ),
  (
    13,
    [
      'Les línies que van de pol a pol són els…|meridians|paral·lels|tròpics|equadors',
      'Las líneas que van de polo a polo son los…|meridianos|paralelos|trópicos|ecuadores',
      'The lines that run from pole to pole are…|meridians|parallels|tropics|equators'
    ]
  ),
  (
    13,
    [
      'A escala 1:100, 1 cm del mapa són…|1 metre|10 metres|1 quilòmetre|10 centímetres',
      'A escala 1:100, 1 cm del mapa son…|1 metro|10 metros|1 kilómetro|10 centímetros',
      'At a scale of 1:100, 1 cm on the map is…|1 metre|10 metres|1 kilometre|10 centimetres'
    ]
  ),
  (
    13,
    [
      'La línia que parteix la Terra en nord i sud és…|l\'equador|el meridià de Greenwich|el tròpic de Càncer|el cercle polar',
      'La línea que divide la Tierra en norte y sur es…|el ecuador|el meridiano de Greenwich|el trópico de Cáncer|el círculo polar',
      'The line that splits the Earth into north and south is…|the equator|the Greenwich meridian|the Tropic of Cancer|the polar circle'
    ]
  ),
  (
    0,
    [
      'Si mires al nord, què tens a la dreta?|L\'est|L\'oest|El sud|El nord',
      'Si miras al norte, ¿qué tienes a la derecha?|El este|El oeste|El sur|El norte',
      'If you face north, what is on your right?|East|West|South|North'
    ]
  ),
];

const _geo = <(int, List<String>)>[
  (
    0,
    [
      'Quin és l\'oceà més gran?|Pacífic|Atlàntic|Índic|Àrtic',
      '¿Cuál es el océano más grande?|Pacífico|Atlántico|Índico|Ártico',
      'Which is the biggest ocean?|Pacific|Atlantic|Indian|Arctic'
    ]
  ),
  (
    0,
    [
      'Quin oceà hi ha entre Europa i Amèrica?|Atlàntic|Pacífic|Índic|Àrtic',
      '¿Qué océano hay entre Europa y América?|Atlántico|Pacífico|Índico|Ártico',
      'Which ocean lies between Europe and America?|Atlantic|Pacific|Indian|Arctic'
    ]
  ),
  (
    0,
    [
      'Quin és el continent més gran?|Àsia|Àfrica|Amèrica|Europa',
      '¿Cuál es el continente más grande?|Asia|África|América|Europa',
      'Which is the biggest continent?|Asia|Africa|America|Europe'
    ]
  ),
  (
    0,
    [
      'Quina és la muntanya més alta del món?|Everest|Mont Blanc|Kilimanjaro|Aconcagua',
      '¿Cuál es la montaña más alta del mundo?|Everest|Mont Blanc|Kilimanjaro|Aconcagua',
      'Which is the highest mountain in the world?|Everest|Mont Blanc|Kilimanjaro|Aconcagua'
    ]
  ),
  (
    0,
    [
      'Quin és el desert càlid més gran del món?|Sàhara|Gobi|Atacama|Kalahari',
      '¿Cuál es el desierto cálido más grande del mundo?|Sáhara|Gobi|Atacama|Kalahari',
      'Which is the biggest hot desert in the world?|Sahara|Gobi|Atacama|Kalahari'
    ]
  ),
  (
    0,
    [
      'Quin és el país més gran del món?|Rússia|la Xina|el Canadà|el Brasil',
      '¿Cuál es el país más grande del mundo?|Rusia|China|Canadá|Brasil',
      'Which is the biggest country in the world?|Russia|China|Canada|Brazil'
    ]
  ),
  (
    0,
    [
      'Quin és el riu més llarg d\'Àfrica?|Nil|Congo|Níger|Zambezi',
      '¿Cuál es el río más largo de África?|Nilo|Congo|Níger|Zambeze',
      'Which is the longest river in Africa?|Nile|Congo|Niger|Zambezi'
    ]
  ),
  (
    0,
    [
      'A quin continent hi ha el riu Amazones?|Amèrica del Sud|Àfrica|Àsia|Oceania',
      '¿En qué continente está el río Amazonas?|América del Sur|África|Asia|Oceanía',
      'Which continent is the Amazon river in?|South America|Africa|Asia|Oceania'
    ]
  ),
  (
    0,
    [
      'Quina serralada separa la península Ibèrica de França?|Pirineus|Alps|Andes|Atles',
      '¿Qué cordillera separa la península Ibérica de Francia?|Pirineos|Alpes|Andes|Atlas',
      'Which mountains separate Spain from France?|Pyrenees|Alps|Andes|Atlas'
    ]
  ),
  (
    0,
    [
      'Quin mar banya Barcelona?|Mediterrani|Cantàbric|Negre|del Nord',
      '¿Qué mar baña Barcelona?|Mediterráneo|Cantábrico|Negro|del Norte',
      'Which sea is Barcelona on?|Mediterranean|Cantabrian|Black|North'
    ]
  ),
  (
    9,
    [
      'Quina és la capital de Catalunya?|Barcelona|Girona|Tarragona|Lleida',
      '¿Cuál es la capital de Cataluña?|Barcelona|Girona|Tarragona|Lleida',
      'What is the capital of Catalonia?|Barcelona|Girona|Tarragona|Lleida'
    ]
  ),
  (
    9,
    [
      'Quantes províncies té Catalunya?|4|3|5|6',
      '¿Cuántas provincias tiene Cataluña?|4|3|5|6',
      'How many provinces does Catalonia have?|4|3|5|6'
    ]
  ),
  (
    0,
    [
      'Quin és el riu més cabalós de Catalunya?|Ebre|Ter|Llobregat|Segre',
      '¿Cuál es el río más caudaloso de Cataluña?|Ebro|Ter|Llobregat|Segre',
      'Which river carries the most water in Catalonia?|Ebro|Ter|Llobregat|Segre'
    ]
  ),
  (
    0,
    [
      'Quina és l\'illa més gran de les Balears?|Mallorca|Menorca|Eivissa|Formentera',
      '¿Cuál es la isla más grande de Baleares?|Mallorca|Menorca|Ibiza|Formentera',
      'Which is the biggest of the Balearic Islands?|Majorca|Minorca|Ibiza|Formentera'
    ]
  ),
  (
    0,
    [
      'Quina és la capital d\'Andorra?|Andorra la Vella|Encamp|Canillo|Ordino',
      '¿Cuál es la capital de Andorra?|Andorra la Vella|Encamp|Canillo|Ordino',
      'What is the capital of Andorra?|Andorra la Vella|Encamp|Canillo|Ordino'
    ]
  ),
  (
    9,
    [
      'Un tros de terra envoltat d\'aigua és…|una illa|una península|un cap|un golf',
      'Un trozo de tierra rodeado de agua es…|una isla|una península|un cabo|un golfo',
      'A piece of land with water all around is…|an island|a peninsula|a cape|a gulf'
    ]
  ),
  (
    0,
    [
      'Terra envoltada d\'aigua per tot arreu menys per un costat:|península|illa|arxipèlag|llac',
      'Tierra rodeada de agua por todas partes menos por una:|península|isla|archipiélago|lago',
      'Land with water on every side but one:|peninsula|island|archipelago|lake'
    ]
  ),
  (
    9,
    [
      'A quina ciutat hi ha la Torre Eiffel?|París|Londres|Roma|Berlín',
      '¿En qué ciudad está la Torre Eiffel?|París|Londres|Roma|Berlín',
      'Which city is the Eiffel Tower in?|Paris|London|Rome|Berlin'
    ]
  ),
  (
    9,
    [
      'A quina ciutat hi ha la Sagrada Família?|Barcelona|Madrid|València|Sevilla',
      '¿En qué ciudad está la Sagrada Familia?|Barcelona|Madrid|Valencia|Sevilla',
      'Which city is the Sagrada Família in?|Barcelona|Madrid|Valencia|Seville'
    ]
  ),
  (
    13,
    [
      'Quin és el pic més alt dels Pirineus?|Aneto|Pica d\'Estats|Puigmal|Canigó',
      '¿Cuál es el pico más alto de los Pirineos?|Aneto|Pica d\'Estats|Puigmal|Canigó',
      'Which is the highest peak in the Pyrenees?|Aneto|Pica d\'Estats|Puigmal|Canigó'
    ]
  ),
  (
    13,
    [
      'Quin és el riu més llarg de la península Ibèrica?|Tajo|Ebre|Duero|Guadalquivir',
      '¿Cuál es el río más largo de la península Ibérica?|Tajo|Ebro|Duero|Guadalquivir',
      'Which is the longest river in the Iberian Peninsula?|Tagus|Ebro|Douro|Guadalquivir'
    ]
  ),
  (
    13,
    [
      'Quin volcà hi ha a Tenerife?|Teide|Etna|Vesuvi|Fuji',
      '¿Qué volcán hay en Tenerife?|Teide|Etna|Vesubio|Fuji',
      'Which volcano is on Tenerife?|Teide|Etna|Vesuvius|Fuji'
    ]
  ),
  (
    13,
    [
      'Quantes comunitats autònomes té Espanya?|17|15|19|21',
      '¿Cuántas comunidades autónomas tiene España?|17|15|19|21',
      'How many autonomous communities does Spain have?|17|15|19|21'
    ]
  ),
  (
    13,
    [
      'Quin estret separa Europa d\'Àfrica?|Gibraltar|Bòsfor|Bering|Magallanes',
      '¿Qué estrecho separa Europa de África?|Gibraltar|Bósforo|Bering|Magallanes',
      'Which strait separates Europe from Africa?|Gibraltar|Bosphorus|Bering|Magellan'
    ]
  ),
  (
    13,
    [
      'Quin és el país més petit del món?|el Vaticà|Mònaco|Andorra|San Marino',
      '¿Cuál es el país más pequeño del mundo?|el Vaticano|Mónaco|Andorra|San Marino',
      'Which is the smallest country in the world?|Vatican City|Monaco|Andorra|San Marino'
    ]
  ),
  (
    13,
    [
      'Quin riu passa per París?|Sena|Tàmesi|Danubi|Rin',
      '¿Qué río pasa por París?|Sena|Támesis|Danubio|Rin',
      'Which river runs through Paris?|Seine|Thames|Danube|Rhine'
    ]
  ),
  (
    13,
    [
      'Quina serralada hi ha a l\'Amèrica del Sud?|Andes|Alps|Himàlaia|Urals',
      '¿Qué cordillera hay en América del Sur?|Andes|Alpes|Himalaya|Urales',
      'Which mountain range is in South America?|Andes|Alps|Himalayas|Urals'
    ]
  ),
  (
    13,
    [
      'On és el desert del Sàhara?|Àfrica|Àsia|Oceania|Amèrica',
      '¿Dónde está el desierto del Sáhara?|África|Asia|Oceanía|América',
      'Where is the Sahara desert?|Africa|Asia|Oceania|America'
    ]
  ),
];

const _nature = <(int, List<String>)>[
  (
    0,
    [
      'Quin planeta és el més proper al Sol?|Mercuri|Venus|Mart|la Terra',
      '¿Qué planeta es el más cercano al Sol?|Mercurio|Venus|Marte|la Tierra',
      'Which planet is closest to the Sun?|Mercury|Venus|Mars|Earth'
    ]
  ),
  (
    0,
    [
      'Quin és el planeta més gran del sistema solar?|Júpiter|Saturn|la Terra|Neptú',
      '¿Cuál es el planeta más grande del sistema solar?|Júpiter|Saturno|la Tierra|Neptuno',
      'Which is the biggest planet in the solar system?|Jupiter|Saturn|Earth|Neptune'
    ]
  ),
  (
    0,
    [
      'Quants planetes té el sistema solar?|8|7|9|10',
      '¿Cuántos planetas tiene el sistema solar?|8|7|9|10',
      'How many planets are there in the solar system?|8|7|9|10'
    ]
  ),
  (
    0,
    [
      'Quin planeta es coneix com el planeta vermell?|Mart|Venus|Júpiter|Mercuri',
      '¿Qué planeta se conoce como el planeta rojo?|Marte|Venus|Júpiter|Mercurio',
      'Which planet is known as the red planet?|Mars|Venus|Jupiter|Mercury'
    ]
  ),
  (
    9,
    [
      'Què gira al voltant de la Terra?|la Lluna|el Sol|Mart|Venus',
      '¿Qué gira alrededor de la Tierra?|la Luna|el Sol|Marte|Venus',
      'What goes round the Earth?|the Moon|the Sun|Mars|Venus'
    ]
  ),
  (
    0,
    [
      'Quant triga la Terra a fer una volta al Sol?|Un any|Un dia|Un mes|Una setmana',
      '¿Cuánto tarda la Tierra en dar una vuelta al Sol?|Un año|Un día|Un mes|Una semana',
      'How long does the Earth take to go round the Sun?|A year|A day|A month|A week'
    ]
  ),
  (
    0,
    [
      'Quant triga la Terra a girar sobre si mateixa?|Un dia|Un any|Un mes|Una hora',
      '¿Cuánto tarda la Tierra en girar sobre sí misma?|Un día|Un año|Un mes|Una hora',
      'How long does the Earth take to spin once?|A day|A year|A month|An hour'
    ]
  ),
  (
    0,
    [
      'Què necessiten les plantes per fer la fotosíntesi?|Llum|Foscor|Sorra|Vent',
      '¿Qué necesitan las plantas para hacer la fotosíntesis?|Luz|Oscuridad|Arena|Viento',
      'What do plants need for photosynthesis?|Light|Darkness|Sand|Wind'
    ]
  ),
  (
    9,
    [
      'Quina part de la planta xucla l\'aigua de terra?|l\'arrel|la fulla|la flor|el fruit',
      '¿Qué parte de la planta absorbe el agua del suelo?|la raíz|la hoja|la flor|el fruto',
      'Which part of a plant takes up water from the soil?|the root|the leaf|the flower|the fruit'
    ]
  ),
  (
    13,
    [
      'Quin gas agafen les plantes de l\'aire?|Diòxid de carboni|Oxigen|Heli|Hidrogen',
      '¿Qué gas toman las plantas del aire?|Dióxido de carbono|Oxígeno|Helio|Hidrógeno',
      'Which gas do plants take from the air?|Carbon dioxide|Oxygen|Helium|Hydrogen'
    ]
  ),
  (
    0,
    [
      'Quin gas necessitem respirar per viure?|Oxigen|Heli|Hidrogen|Fum',
      '¿Qué gas necesitamos respirar para vivir?|Oxígeno|Helio|Hidrógeno|Humo',
      'Which gas do we need to breathe to live?|Oxygen|Helium|Hydrogen|Smoke'
    ]
  ),
  (
    9,
    [
      'Quantes potes té una aranya?|8|6|10|4',
      '¿Cuántas patas tiene una araña?|8|6|10|4',
      'How many legs does a spider have?|8|6|10|4'
    ]
  ),
  (
    0,
    [
      'Quantes potes té un insecte?|6|8|4|10',
      '¿Cuántas patas tiene un insecto?|6|8|4|10',
      'How many legs does an insect have?|6|8|4|10'
    ]
  ),
  (
    0,
    [
      'Quin d\'aquests animals és un mamífer?|el dofí|el tauró|el pingüí|el cocodril',
      '¿Cuál de estos animales es un mamífero?|el delfín|el tiburón|el pingüino|el cocodrilo',
      'Which of these animals is a mammal?|the dolphin|the shark|the penguin|the crocodile'
    ]
  ),
  (
    9,
    [
      'Quin d\'aquests animals pon ous?|la gallina|el gos|la vaca|el conill',
      '¿Cuál de estos animales pone huevos?|la gallina|el perro|la vaca|el conejo',
      'Which of these animals lays eggs?|the hen|the dog|the cow|the rabbit'
    ]
  ),
  (
    0,
    [
      'Els animals que només mengen plantes són…|herbívors|carnívors|omnívors|insectívors',
      'Los animales que solo comen plantas son…|herbívoros|carnívoros|omnívoros|insectívoros',
      'Animals that eat only plants are…|herbivores|carnivores|omnivores|insectivores'
    ]
  ),
  (
    0,
    [
      'Quin és l\'animal terrestre més ràpid?|el guepard|el lleó|el cavall|la llebre',
      '¿Cuál es el animal terrestre más rápido?|el guepardo|el león|el caballo|la liebre',
      'Which is the fastest land animal?|the cheetah|the lion|the horse|the hare'
    ]
  ),
  (
    0,
    [
      'Quin és l\'animal més gran del món?|la balena blava|l\'elefant|el tauró blanc|la girafa',
      '¿Cuál es el animal más grande del mundo?|la ballena azul|el elefante|el tiburón blanco|la jirafa',
      'Which is the biggest animal in the world?|the blue whale|the elephant|the white shark|the giraffe'
    ]
  ),
  (
    0,
    [
      'Quin d\'aquests animals és un amfibi?|la granota|la serp|la tortuga|la sargantana',
      '¿Cuál de estos animales es un anfibio?|la rana|la serpiente|la tortuga|la lagartija',
      'Which of these animals is an amphibian?|the frog|the snake|the tortoise|the lizard'
    ]
  ),
  (
    9,
    [
      'Quina au no pot volar?|el pingüí|l\'àguila|l\'oreneta|el colom',
      '¿Qué ave no puede volar?|el pingüino|el águila|la golondrina|la paloma',
      'Which bird cannot fly?|the penguin|the eagle|the swallow|the pigeon'
    ]
  ),
  (
    9,
    [
      'Com es diu la cria de la granota?|capgròs|eruga|cadell|poll',
      '¿Cómo se llama la cría de la rana?|renacuajo|oruga|cachorro|pollito',
      'What is a baby frog called?|tadpole|caterpillar|puppy|chick'
    ]
  ),
  (
    0,
    [
      'En què es converteix una eruga?|En papallona|En abella|En aranya|En formiga',
      '¿En qué se convierte una oruga?|En mariposa|En abeja|En araña|En hormiga',
      'What does a caterpillar turn into?|A butterfly|A bee|A spider|An ant'
    ]
  ),
  (
    0,
    [
      'A quina temperatura bull l\'aigua?|100 °C|0 °C|50 °C|200 °C',
      '¿A qué temperatura hierve el agua?|100 °C|0 °C|50 °C|200 °C',
      'At what temperature does water boil?|100 °C|0 °C|50 °C|200 °C'
    ]
  ),
  (
    0,
    [
      'A quina temperatura es glaça l\'aigua?|0 °C|10 °C|−10 °C|100 °C',
      '¿A qué temperatura se congela el agua?|0 °C|10 °C|−10 °C|100 °C',
      'At what temperature does water freeze?|0 °C|10 °C|−10 °C|100 °C'
    ]
  ),
  (
    0,
    [
      'El pas de líquid a gas es diu…|evaporació|fusió|solidificació|condensació',
      'El paso de líquido a gas se llama…|evaporación|fusión|solidificación|condensación',
      'Turning from liquid into gas is called…|evaporation|melting|freezing|condensation'
    ]
  ),
  (
    13,
    [
      'El pas de sòlid a líquid es diu…|fusió|evaporació|condensació|solidificació',
      'El paso de sólido a líquido se llama…|fusión|evaporación|condensación|solidificación',
      'Turning from solid into liquid is called…|melting|evaporation|condensation|freezing'
    ]
  ),
  (
    9,
    [
      'Quin òrgan bomba la sang?|el cor|el pulmó|el fetge|l\'estómac',
      '¿Qué órgano bombea la sangre?|el corazón|el pulmón|el hígado|el estómago',
      'Which organ pumps the blood?|the heart|the lung|the liver|the stomach'
    ]
  ),
  (
    9,
    [
      'Amb quins òrgans respirem?|els pulmons|els ronyons|el cor|el fetge',
      '¿Con qué órganos respiramos?|los pulmones|los riñones|el corazón|el hígado',
      'Which organs do we breathe with?|the lungs|the kidneys|the heart|the liver'
    ]
  ),
  (
    9,
    [
      'Quants sentits tenim?|5|4|6|3',
      '¿Cuántos sentidos tenemos?|5|4|6|3',
      'How many senses do we have?|5|4|6|3'
    ]
  ),
  (
    9,
    [
      'Amb quin sentit notem els sabors?|el gust|l\'olfacte|el tacte|l\'oïda',
      '¿Con qué sentido notamos los sabores?|el gusto|el olfato|el tacto|el oído',
      'Which sense tells us how things taste?|taste|smell|touch|hearing'
    ]
  ),
  (
    13,
    [
      'Quants ossos té una persona adulta?|206|106|306|406',
      '¿Cuántos huesos tiene una persona adulta?|206|106|306|406',
      'How many bones does an adult have?|206|106|306|406'
    ]
  ),
  (
    13,
    [
      'Quin és l\'os més llarg del cos?|el fèmur|l\'húmer|la tíbia|la costella',
      '¿Cuál es el hueso más largo del cuerpo?|el fémur|el húmero|la tibia|la costilla',
      'Which is the longest bone in the body?|the femur|the humerus|the tibia|the rib'
    ]
  ),
  (
    13,
    [
      'Quina és la unitat bàsica dels éssers vius?|la cèl·lula|l\'àtom|el teixit|l\'òrgan',
      '¿Cuál es la unidad básica de los seres vivos?|la célula|el átomo|el tejido|el órgano',
      'What is the basic unit of living things?|the cell|the atom|the tissue|the organ'
    ]
  ),
  (
    13,
    [
      'Quina és la fórmula de l\'aigua?|H₂O|CO₂|O₂|NaCl',
      '¿Cuál es la fórmula del agua?|H₂O|CO₂|O₂|NaCl',
      'What is the formula of water?|H₂O|CO₂|O₂|NaCl'
    ]
  ),
  (
    0,
    [
      'Quina força ens manté a terra?|la gravetat|el magnetisme|el fregament|l\'electricitat',
      '¿Qué fuerza nos mantiene en el suelo?|la gravedad|el magnetismo|el rozamiento|la electricidad',
      'Which force keeps us on the ground?|gravity|magnetism|friction|electricity'
    ]
  ),
  (
    0,
    [
      'Quina energia aprofita el vent?|eòlica|solar|geotèrmica|hidràulica',
      '¿Qué energía aprovecha el viento?|eólica|solar|geotérmica|hidráulica',
      'Which energy comes from the wind?|wind power|solar power|geothermal|hydropower'
    ]
  ),
  (
    0,
    [
      'Quin d\'aquests materials és atret per un imant?|el ferro|la fusta|el plàstic|el vidre',
      '¿Cuál de estos materiales es atraído por un imán?|el hierro|la madera|el plástico|el vidrio',
      'Which of these does a magnet attract?|iron|wood|plastic|glass'
    ]
  ),
  (
    9,
    [
      'Què fem servir per mesurar la temperatura?|un termòmetre|un regle|una balança|un rellotge',
      '¿Qué usamos para medir la temperatura?|un termómetro|una regla|una balanza|un reloj',
      'What do we use to measure temperature?|a thermometer|a ruler|scales|a clock'
    ]
  ),
  (
    13,
    [
      'Quina capa de gasos envolta la Terra?|l\'atmosfera|la hidrosfera|l\'escorça|el mantell',
      '¿Qué capa de gases rodea la Tierra?|la atmósfera|la hidrosfera|la corteza|el manto',
      'Which layer of gases surrounds the Earth?|the atmosphere|the hydrosphere|the crust|the mantle'
    ]
  ),
  (
    13,
    [
      'Quin metall és líquid a temperatura ambient?|el mercuri|el ferro|l\'or|el plom',
      '¿Qué metal es líquido a temperatura ambiente?|el mercurio|el hierro|el oro|el plomo',
      'Which metal is liquid at room temperature?|mercury|iron|gold|lead'
    ]
  ),
  (
    13,
    [
      'Què estudia la botànica?|les plantes|els animals|les roques|els astres',
      '¿Qué estudia la botánica?|las plantas|los animales|las rocas|los astros',
      'What does botany study?|plants|animals|rocks|stars'
    ]
  ),
  (
    0,
    [
      'Quin tipus d\'animal és una balena?|un mamífer|un peix|un rèptil|un amfibi',
      '¿Qué tipo de animal es una ballena?|un mamífero|un pez|un reptil|un anfibio',
      'What kind of animal is a whale?|a mammal|a fish|a reptile|an amphibian'
    ]
  ),
  (
    0,
    [
      'Quin contenidor és per al paper i el cartró?|el blau|el groc|el verd|el marró',
      '¿Qué contenedor es para el papel y el cartón?|el azul|el amarillo|el verde|el marrón',
      'In Catalonia, which bin is for paper and card?|the blue one|the yellow one|the green one|the brown one'
    ]
  ),
];

/// These are not translations: each language asks about itself.
const _language = <(int, List<String>)>[
  (
    0,
    [
      'Antònim d\'«alt»?|baix|gran|prim|llarg',
      '¿Antónimo de «alto»?|bajo|grande|flaco|largo',
      'Opposite of "tall"?|short|big|thin|long'
    ]
  ),
  (
    0,
    [
      'Antònim de «ràpid»?|lent|fort|veloç|curt',
      '¿Antónimo de «rápido»?|lento|fuerte|veloz|corto',
      'Opposite of "fast"?|slow|strong|quick|short'
    ]
  ),
  (
    9,
    [
      'Antònim d\'«obrir»?|tancar|pujar|entrar|trencar',
      '¿Antónimo de «abrir»?|cerrar|subir|entrar|romper',
      'Opposite of "open"?|close|climb|enter|break'
    ]
  ),
  (
    9,
    [
      'Antònim de «dia»?|nit|tarda|sol|llum',
      '¿Antónimo de «día»?|noche|tarde|sol|luz',
      'Opposite of "day"?|night|noon|sun|light'
    ]
  ),
  (
    0,
    [
      'Sinònim de «content»?|alegre|trist|enfadat|cansat',
      '¿Sinónimo de «contento»?|alegre|triste|enfadado|cansado',
      'Another word for "happy"?|glad|sad|angry|tired'
    ]
  ),
  (
    0,
    [
      'Sinònim de «bonic»?|maco|lleig|gran|vell',
      '¿Sinónimo de «bonito»?|hermoso|feo|grande|viejo',
      'Another word for "pretty"?|beautiful|ugly|big|old'
    ]
  ),
  (
    0,
    [
      'Sinònim de «començar»?|iniciar|acabar|parar|seguir',
      '¿Sinónimo de «empezar»?|comenzar|acabar|parar|seguir',
      'Another word for "begin"?|start|end|stop|wait'
    ]
  ),
  (
    0,
    [
      'Plural de «camió»?|camions|camiós|camiones|camións',
      '¿Plural de «lápiz»?|lápices|lápizes|lápis|lápizs',
      'Plural of "mouse"?|mice|mouses|mices|mouse'
    ]
  ),
  (
    0,
    [
      'Plural de «peix»?|peixos|peixs|peixes|peixons',
      '¿Plural de «pez»?|peces|pezes|peses|pezs',
      'Plural of "child"?|children|childs|childes|childrens'
    ]
  ),
  (
    0,
    [
      'Quina està ben escrita?|cavall|caball|cavayl|kavall',
      '¿Cuál está bien escrita?|caballo|cavallo|cabayo|kaballo',
      'Which is spelled right?|because|becuase|becose|beacause'
    ]
  ),
  (
    0,
    [
      'Quina està ben escrita?|biblioteca|bivlioteca|biblioteka|vibloteca',
      '¿Cuál está bien escrita?|biblioteca|bivlioteca|biblioteka|vibloteca',
      'Which is spelled right?|friend|freind|frend|friennd'
    ]
  ),
  (
    0,
    [
      'Quina està ben escrita?|hivern|ivern|hibern|hiverm',
      '¿Cuál está bien escrita?|hueso|ueso|gueso|hueço',
      'Which is spelled right?|beautiful|beutiful|beatiful|beautifull'
    ]
  ),
  (
    0,
    [
      'Quina paraula és un verb?|córrer|taula|blau|ràpidament',
      '¿Qué palabra es un verbo?|correr|mesa|azul|rápidamente',
      'Which word is a verb?|run|table|blue|quickly'
    ]
  ),
  (
    0,
    [
      'Quina paraula és un adjectiu?|petit|cotxe|saltar|aquí',
      '¿Qué palabra es un adjetivo?|pequeño|coche|saltar|aquí',
      'Which word is an adjective?|small|car|jump|here'
    ]
  ),
  (
    0,
    [
      'Quina paraula és un nom?|muntanya|cantar|verd|lentament',
      '¿Qué palabra es un sustantivo?|montaña|cantar|verde|lentamente',
      'Which word is a noun?|mountain|sing|green|slowly'
    ]
  ),
  (
    13,
    [
      'Quina paraula és un adverbi?|avui|cadira|verd|menjar',
      '¿Qué palabra es un adverbio?|hoy|silla|verde|comer',
      'Which word is an adverb?|today|chair|green|eat'
    ]
  ),
  (
    0,
    [
      'Quantes síl·labes té «papallona»?|4|3|5|2',
      '¿Cuántas sílabas tiene «mariposa»?|4|3|5|2',
      'How many syllables are there in "butterfly"?|3|2|4|5'
    ]
  ),
  (
    9,
    [
      'Quina paraula porta accent?|cançó|casa|taula|arbre',
      '¿Qué palabra lleva tilde?|canción|casa|mesa|papel',
      'Which word rhymes with "cat"?|hat|cut|cot|kite'
    ]
  ),
  (
    0,
    [
      'Femení d\'«actor»?|actriu|actora|actoressa|actrisa',
      '¿Femenino de «actor»?|actriz|actora|actoresa|actrisa',
      'Feminine of "king"?|queen|princess|lady|kingess'
    ]
  ),
  (
    13,
    [
      'Quina paraula és aguda?|camió|taula|música|arbre',
      '¿Qué palabra es aguda?|camión|mesa|música|árbol',
      'Past of "go"?|went|goed|gone|going'
    ]
  ),
  (
    13,
    [
      'Quina paraula és esdrúixola?|música|camió|taula|paper',
      '¿Qué palabra es esdrújula?|música|camión|mesa|papel',
      'Past of "eat"?|ate|eated|eaten|eating'
    ]
  ),
  (
    9,
    [
      'Diminutiu de «casa»?|caseta|casota|casassa|casal',
      '¿Diminutivo de «casa»?|casita|casota|casona|caserío',
      'Which is a question word?|where|went|were|wear'
    ]
  ),
  (
    13,
    [
      'Subjecte de «La Laia menja pa»?|La Laia|menja|pa|menja pa',
      '¿Sujeto de «Laia come pan»?|Laia|come|pan|come pan',
      'Subject of "Laia eats bread"?|Laia|eats|bread|eats bread'
    ]
  ),
  (
    13,
    [
      'Passat de «jo canto»?|jo cantava|jo cantaré|jo cantaria|jo canti',
      '¿Pasado de «yo canto»?|yo cantaba|yo cantaré|yo cantaría|yo cante',
      'Comparative of "good"?|better|gooder|more good|best'
    ]
  ),
  (
    9,
    [
      'Quina lletra és una vocal?|E|T|R|M',
      '¿Qué letra es una vocal?|E|T|R|M',
      'Which letter is a vowel?|E|T|R|M'
    ]
  ),
  (
    0,
    [
      'Quina lletra va després de la M?|N|L|O|P',
      '¿Qué letra va después de la M?|N|L|O|P',
      'Which letter comes after M?|N|L|O|P'
    ]
  ),
  (
    9,
    [
      'Quina paraula va primer al diccionari?|arbre|barca|casa|dau',
      '¿Qué palabra va primero en el diccionario?|árbol|barca|casa|dado',
      'Which word comes first in the dictionary?|apple|boat|cat|dog'
    ]
  ),
  (
    13,
    [
      'Quina paraula va primer al diccionari?|cabra|camí|canó|casa',
      '¿Qué palabra va primero en el diccionario?|cabra|camino|canción|casa',
      'Which word comes first in the dictionary?|cabin|camel|candle|castle'
    ]
  ),
  (
    0,
    [
      'Quina frase és una pregunta?|On vius?|Visc aquí.|Quina sort!|Vine.',
      '¿Qué frase es una pregunta?|¿Dónde vives?|Vivo aquí.|¡Qué suerte!|Ven.',
      'Which sentence is a question?|Where do you live?|I live here.|What luck!|Come.'
    ]
  ),
  (
    13,
    [
      'Sinònim de «enorme»?|gegantí|minúscul|estret|lleuger',
      '¿Sinónimo de «enorme»?|gigantesco|minúsculo|estrecho|ligero',
      'They ___ playing.|are|is|am|be'
    ]
  ),
];
