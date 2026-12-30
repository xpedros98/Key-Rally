import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'lessons.dart';
import 'minigames.dart';
import 'painter.dart';
import 'words.dart';

part 'minigames_art.dart';

/// More minigames, each painted in its own style: East Asian (ink, tower,
/// gap), Andean (maze, pairs, dance) and naive art (count, snake).
/// Every one has two levels: for players of about 9 and of about 13.
final Map<String, MiniGame Function(int seed, MiniCtx ctx)> extraMinis = {
  'count': CountMini.new,
  'ink': InkMini.new,
  'maze': MazeMini.new,
  'snake': SnakeMini.new,
  'tower': TowerMini.new,
  'pairs': PairsMini.new,
  'gap': GapMini.new,
  'dance': DanceMini.new,
};

/// Their texts: m_name is the title and h_name the instructions.
const Map<String, Map<String, String>> extraStrings = {
  'ca': {
    'm_count': 'Quants n\'hi ha?',
    'h_count':
        'Mira bé el cel: el dibuix desapareix! Escriu quants n\'has vist.',
    'm_ink': 'Fanals de colors',
    'h_ink':
        'De quin color està pintada la paraula? No la llegeixis! Prem 1, 2, 3 o 4.',
    'm_maze': 'El laberint del sol',
    'h_maze': 'Porta el teu animal fins al sol d\'or amb les fletxes.',
    'm_snake': 'Snake',
    'h_snake':
        'Guia la serp amb les fletxes i menja les lletres de la paraula en ordre.',
    'm_tower': 'La pagoda',
    'h_tower':
        'Prem espai quan el pis estigui just a sobre de la torre. No té sostre: puja tant com aguanti!',
    'm_ttower': 'La pagoda per equips',
    'h_ttower':
        "Tot l'equip construeix la mateixa pagoda: prem espai quan el teu pis estigui just a sobre. Qui arriba primer, posa primer; si falles, cau el teu pis i el de sota. Guanya l'equip que la fa més alta!",
    'm_pairs': 'Parelles',
    'h_pairs':
        'Mou-te amb les fletxes i gira les cartes amb espai. Troba les parelles!',
    'm_gap': 'La lletra perduda',
    'h_gap': 'A la paraula li falta una lletra. Quina és? Escriu-la.',
    'm_dance': 'La dansa del sol',
    'h_dance': 'Prem cada fletxa just quan passa per la línia d\'or.',
    'c_flower': 'Quantes flors?',
    'c_heart': 'Quants cors?',
    'c_bird': 'Quants ocells?',
    'c_star': 'Quantes estrelles?',
    'red': 'VERMELL',
    'blue': 'BLAU',
    'yellow': 'GROC',
    'black': 'NEGRE',
    'floors': 'pisos',
  },
  'es': {
    'm_count': '¿Cuántos hay?',
    'h_count':
        'Mira bien el cielo: ¡el dibujo desaparece! Escribe cuántos has visto.',
    'm_ink': 'Farolillos de colores',
    'h_ink':
        '¿De qué color está pintada la palabra? ¡No la leas! Pulsa 1, 2, 3 o 4.',
    'm_maze': 'El laberinto del sol',
    'h_maze': 'Lleva a tu animal hasta el sol de oro con las flechas.',
    'm_snake': 'Snake',
    'h_snake':
        'Guía la serpiente con las flechas y come las letras de la palabra en orden.',
    'm_tower': 'La pagoda',
    'h_tower':
        'Pulsa espacio cuando el piso esté justo encima de la torre. No tiene techo: ¡sube mientras aguante!',
    'm_ttower': 'La pagoda por equipos',
    'h_ttower':
        'Todo el equipo construye la misma pagoda: pulsa espacio cuando tu piso esté justo encima. Quien llega primero, pone primero; si fallas, cae tu piso y el de debajo. ¡Gana el equipo que la hace más alta!',
    'm_pairs': 'Parejas',
    'h_pairs':
        'Muévete con las flechas y gira las cartas con espacio. ¡Encuentra las parejas!',
    'm_gap': 'La letra perdida',
    'h_gap': 'A la palabra le falta una letra. ¿Cuál es? Escríbela.',
    'm_dance': 'La danza del sol',
    'h_dance': 'Pulsa cada flecha justo cuando pasa por la línea de oro.',
    'c_flower': '¿Cuántas flores?',
    'c_heart': '¿Cuántos corazones?',
    'c_bird': '¿Cuántos pájaros?',
    'c_star': '¿Cuántas estrellas?',
    'red': 'ROJO',
    'blue': 'AZUL',
    'yellow': 'AMARILLO',
    'black': 'NEGRO',
    'floors': 'pisos',
  },
  'en': {
    'm_count': 'How many?',
    'h_count':
        'Look closely at the sky: the picture vanishes! Type how many you saw.',
    'm_ink': 'Colour lanterns',
    'h_ink':
        'What colour is the word painted in? Don\'t read it! Press 1, 2, 3 or 4.',
    'm_maze': 'The maze of the sun',
    'h_maze': 'Take your animal to the golden sun with the arrow keys.',
    'm_snake': 'Snake',
    'h_snake':
        'Steer the snake with the arrows and eat the letters of the word in order.',
    'm_tower': 'The pagoda',
    'h_tower':
        'Press space when the floor is right above the tower. It has no roof: climb for as long as it holds!',
    'm_ttower': 'The team pagoda',
    'h_ttower':
        "The whole team builds the same pagoda: press space when your floor is right above it. First to get there goes first; miss, and your floor falls with the one under it. The team that builds it highest wins!",
    'm_pairs': 'Pairs',
    'h_pairs':
        'Move with the arrows and turn the cards with space. Find the pairs!',
    'm_gap': 'The lost letter',
    'h_gap': 'The word has lost a letter. Which one? Type it.',
    'm_dance': 'The dance of the sun',
    'h_dance': 'Press each arrow just as it crosses the golden line.',
    'c_flower': 'How many flowers?',
    'c_heart': 'How many hearts?',
    'c_bird': 'How many birds?',
    'c_star': 'How many stars?',
    'red': 'RED',
    'blue': 'BLUE',
    'yellow': 'YELLOW',
    'black': 'BLACK',
    'floors': 'floors',
  },
};

// ---------------------------------------------------------------- the paints

/// Woodblock prints and ink scrolls.
class _Asia {
  static const paper = Color(0xFFF5E9CF);
  static const ink = Color(0xFF231F20);
  static const red = Color(0xFFC8321F);
  static const indigo = Color(0xFF1F3A5F);
  static const sea = Color(0xFF3F7391);
  static const gold = Color(0xFFE0A83A);
}

/// Andean weaving, stone and gold.
class _Inca {
  static const dark = Color(0xFF2A1712);
  static const clay = Color(0xFFA63D20);
  static const gold = Color(0xFFF0B42A);
  static const sky = Color(0xFF1C8C84);
  static const wool = Color(0xFFF6E3BC);
  static const plum = Color(0xFF8E2352);
  static const all = [clay, gold, sky, plum];
}

/// Flat, bright and cheerful, like a village painter's.
class _Naive {
  static const sky = Color(0xFF8CCBEA);
  static const cloud = Color(0xFFFFFBF0);
  static const grass = Color(0xFF5BA84F);
  static const leaf = Color(0xFF1F6B45);
  static const pink = Color(0xFFEE6A9A);
  static const sun = Color(0xFFFFCF33);
  static const red = Color(0xFFDD3B2E);
  static const ink = Color(0xFF26303F);
}

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

double _hash(num n) {
  final x = math.sin(n * 91.7 + 11) * 43758.5;
  return x - x.floorToDouble();
}

/// The words of a language that match [shape].
List<String> _wordsLike(String lang, String shape) {
  final re = RegExp(shape);
  final all = (wordLists[lang] ?? wordLists['ca']!)
      .split(RegExp(r'\s+'))
      .where(re.hasMatch)
      .toList();
  return all.isEmpty ? ['casa', 'tren', 'gat'] : all;
}

/// An arrow of about 2 x [r], pointing 0 up, 1 left, 2 down or 3 right.
void _arrow(Canvas c, Offset at, double r, int dir, Color fill, Color edge) {
  final p = Path()
    ..moveTo(0, -r)
    ..lineTo(r * .92, r * .1)
    ..lineTo(r * .4, r * .1)
    ..lineTo(r * .4, r)
    ..lineTo(-r * .4, r)
    ..lineTo(-r * .4, r * .1)
    ..lineTo(-r * .92, r * .1)
    ..close();
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate([0.0, -math.pi / 2, math.pi, math.pi / 2][dir]);
  c.drawPath(p, _line(edge, r * .3));
  c.drawPath(p, _fill(fill));
  c.restore();
}

/// The stepped Andean cross.
Path _chakana(Offset at, double r) {
  final u = r / 3;
  const pts = [
    [-1, -3], [1, -3], [1, -2], [2, -2], [2, -1], [3, -1], //
    [3, 1], [2, 1], [2, 2], [1, 2], [1, 3], [-1, 3],
    [-1, 2], [-2, 2], [-2, 1], [-3, 1], [-3, -1], [-2, -1],
    [-2, -2], [-1, -2],
  ];
  return Path()
    ..addPolygon([for (final p in pts) at + Offset(p[0] * u, p[1] * u)], true);
}

/// A woven band: stepped pyramids up and down, between two threads.
void _band(Canvas c, double w, double y, double h) {
  c.drawRect(Rect.fromLTWH(0, y, w, h), _fill(_Inca.dark));
  final u = h / 5;
  var i = 0;
  for (var x = 0.0; x < w + h * 2; x += u * 7, i++) {
    final col = _Inca.all[i % 4];
    for (var s = 0; s < 3; s++) {
      final half = u * (3 - s) - u * .4;
      c.drawRect(
          Rect.fromLTRB(x - half, y + h - u * (s + 1.5), x + half,
              y + h - u * (s + .5) + .5),
          _fill(col));
      c.drawRect(
          Rect.fromLTRB(x + u * 3.5 - half, y + u * (s + .5) - .5,
              x + u * 3.5 + half, y + u * (s + 1.5)),
          _fill(_Inca.wool.withAlpha(s == 1 ? 255 : 150)));
    }
  }
  c.drawRect(Rect.fromLTWH(0, y, w, 3), _fill(_Inca.gold));
  c.drawRect(Rect.fromLTWH(0, y + h - 3, w, 3), _fill(_Inca.gold));
}

/// A golden sun with a calm face.
void _goldSun(Canvas c, Offset at, double r, double turn) {
  for (var i = 0; i < 16; i++) {
    final a = turn + i * math.pi / 8;
    final far = i.isEven ? 1.0 : .82;
    Offset o(double d, double b) =>
        at + Offset(math.cos(a + b), math.sin(a + b)) * (r * d);
    c.drawPath(Path()..addPolygon([o(.6, -.17), o(far, 0), o(.6, .17)], true),
        _fill(i.isEven ? _Inca.gold : const Color(0xFFD98324)));
  }
  c.drawCircle(at, r * .62, _fill(_Inca.dark));
  c.drawCircle(at, r * .56, _fill(_Inca.gold));
  final p = _line(_Inca.dark, math.max(1, r * .06));
  for (final s in [-1, 1]) {
    c.drawRect(
        Rect.fromCenter(
            center: at + Offset(s * r * .22, -r * .1),
            width: r * .18,
            height: r * .12),
        _fill(_Inca.dark));
  }
  c.drawLine(at + Offset(0, -r * .08), at + Offset(0, r * .12), p);
  c.drawLine(at + Offset(-r * .18, r * .28), at + Offset(r * .18, r * .28), p);
}

void _flower(Canvas c, Offset at, double r, Color petals) {
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    c.drawCircle(
        at + Offset(math.cos(a), math.sin(a)) * r * .6, r * .4, _fill(petals));
  }
  c.drawCircle(at, r * .36, _fill(_Naive.sun));
}

/// What every game here shares: a painted background, kept as a picture so
/// it is drawn only once, and its own floating "+10".
abstract class StyledMini extends MiniGame {
  StyledMini(super.seed, super.ctx);

  /// The harder of the two levels.
  bool get big => ctx.age >= 12;

  String say(String key) =>
      (extraStrings[ctx.lang] ?? extraStrings['ca']!)[key] ?? key;

  void backdrop(Canvas c, double w);
  void scene(Canvas c, double w);

  /// Whether the background is toned down like the others' (see
  /// [calmLayer]). Snake's garden is already as calm as it should be.
  bool get calm => true;

  ui.Picture? _bg;
  double _bgWidth = -1;
  String _said = '';
  double _saidAt = -9;
  bool _good = true;

  @override
  void add(int points) {
    score = math.max(0, score + points);
    _said = points >= 0 ? '+$points' : '−${-points}';
    _good = points >= 0;
    _saidAt = clock;
  }

  @override
  void draw(Canvas c, double w) {
    if (_bg == null || _bgWidth != w) {
      _bg?.dispose();
      final rec = ui.PictureRecorder();
      backdrop(Canvas(rec), w);
      _bg = rec.endRecording();
      _bgWidth = w;
    }
    if (calm) {
      calmLayer(c, w, () => c.drawPicture(_bg!));
    } else {
      c.drawPicture(_bg!);
    }
    scene(c, w);
    final f = (clock - _saidAt) / .8;
    if (f < 1) {
      // On a little tag, to be read over any background.
      final at = Offset(w - 74, 64 - f * 20);
      final a = (255 * (1 - f * f)).round();
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: at, width: 104, height: 46),
              const Radius.circular(23)),
          _fill((_good ? const Color(0xFF2F7D3B) : const Color(0xFFB3261E))
              .withAlpha(a)));
      label(c, _said, at, 30, Colors.white.withAlpha(a));
    }
  }
}

// --------------------------------------------------------------- naive: count

/// Shapes float in the sky and vanish: type how many there were.
class CountMini extends StyledMini {
  CountMini(super.seed, super.ctx) {
    _next();
  }

  static const _kinds = ['flower', 'heart', 'bird', 'star'];
  static const _cols = 9, _rows = 4;

  int asked = 0; // which of [_kinds]
  int count = 0;
  int solved = 0;
  List<({int kind, int cell, double dx, double dy})> things = [];
  String typed = '';
  double showing = 0, reveal = 0;
  bool right = false;
  double _stopped = 0; // when the answer came: everything keeps still
  String _said = ''; // the answer given

  void _next() {
    asked = rnd.nextInt(4);
    typed = '';
    reveal = 0;
    final most = big ? math.min(16, 7 + solved) : math.min(10, 5 + solved ~/ 2);
    count = (big ? 4 : 2) + rnd.nextInt(most - (big ? 3 : 1));
    final others = big
        ? 3 + rnd.nextInt(8)
        : solved < 2
            ? 0
            : 1 + rnd.nextInt(4);
    final cells = List.generate(_cols * _rows, (i) => i)..shuffle(rnd);
    things = [
      for (var i = 0; i < count + others; i++)
        (
          kind: i < count ? asked : (asked + 1 + rnd.nextInt(3)) % 4,
          cell: cells[i],
          dx: rnd.nextDouble() - .5,
          dy: rnd.nextDouble() - .5,
        )
    ];
    showing = big ? 1 + things.length * .1 : 1.6 + things.length * .2;
  }

  @override
  void update(double dt) {
    if (reveal > 0) {
      reveal -= dt;
      if (reveal <= 0) _next();
    } else if (showing > 0) {
      showing -= dt;
    }
  }

  @override
  void key(String k) {
    if (reveal > 0) return;
    if (k == 'back') {
      if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
      return;
    }
    if (!RegExp(r'^[0-9]$').hasMatch(k)) return;
    typed += k;
    if (typed.length < '$count'.length) return;
    right = typed == '$count';
    if (right) {
      solved++;
      add(50 + 5 * count);
    } else {
      solved = math.max(0, solved - 1);
      add(-10);
    }
    showing = 0;
    _stopped = clock;
    _said = typed;
    // Long enough to count them again, most of all after a mistake.
    reveal = right ? 1.1 : 2.4;
  }

  void _thing(Canvas c, int kind, Offset at) {
    switch (kind) {
      case 0:
        _flower(c, at, 23, _Naive.pink);
      case 1:
        final p = Path()
          ..moveTo(at.dx, at.dy + 20)
          ..cubicTo(
              at.dx - 34, at.dy - 4, at.dx - 16, at.dy - 28, at.dx, at.dy - 9)
          ..cubicTo(
              at.dx + 16, at.dy - 28, at.dx + 34, at.dy - 4, at.dx, at.dy + 20);
        c.drawPath(p, _fill(_Naive.red));
        c.drawCircle(at + const Offset(-9, -7), 3.5, _fill(_Naive.cloud));
      case 2:
        c.drawPath(
            Path()
              ..addPolygon([
                at + const Offset(-14, 0),
                at + const Offset(-27, -11),
                at + const Offset(-27, 10),
              ], true),
            _fill(_Naive.ink));
        c.drawOval(Rect.fromCenter(center: at, width: 38, height: 24),
            _fill(const Color(0xFF2F55A4)));
        c.drawOval(
            Rect.fromCenter(
                center: at + const Offset(-4, -4), width: 19, height: 11),
            _fill(_Naive.cloud));
        c.drawPath(
            Path()
              ..addPolygon([
                at + const Offset(17, -5),
                at + const Offset(28, 0),
                at + const Offset(17, 4),
              ], true),
            _fill(_Naive.sun));
        c.drawCircle(at + const Offset(12, -4), 2.6, _fill(Colors.white));
      default:
        c.drawPath(starPath(at, 23), _line(_Naive.ink, 3));
        c.drawPath(starPath(at, 23), _fill(_Naive.sun));
    }
  }

  @override
  void backdrop(Canvas c, double w) {
    c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(_Naive.sky));
    // Hills like patchwork, each with its own rows of crops.
    void hill(double x, double y, double rx, double ry, Color a, Color b) {
      final oval =
          Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);
      c.save();
      c.clipPath(Path()..addOval(oval));
      c.drawRect(oval, _fill(a));
      for (var i = 1; i < 12; i++) {
        c.drawOval(
            Rect.fromCenter(
                center: Offset(x, y + i * 8),
                width: rx * 2 - i * 20,
                height: ry * 2),
            _line(b, 3));
      }
      c.restore();
    }

    hill(w * .15, 460, w * .34, 105, const Color(0xFF86BF55),
        const Color(0xFF5C9A3C));
    hill(w * .85, 465, w * .36, 110, const Color(0xFFE3BF4F),
        const Color(0xFFC1922C));
    hill(w * .5, 480, w * .4, 110, _Naive.grass, const Color(0xFF3F8A3B));
    void house(double x, double y, Color wall, Color roof) {
      c.drawRect(Rect.fromLTWH(x - 20, y - 28, 40, 28), _fill(wall));
      c.drawPath(
          Path()
            ..addPolygon([
              Offset(x - 26, y - 27),
              Offset(x, y - 50),
              Offset(x + 26, y - 27)
            ], true),
          _fill(roof));
      c.drawRect(Rect.fromLTWH(x - 5, y - 16, 10, 16), _fill(_Naive.ink));
      for (final s in [-13.0, 13.0]) {
        c.drawRect(
            Rect.fromCenter(center: Offset(x + s, y - 17), width: 8, height: 8),
            _fill(_Naive.sun));
      }
    }

    void tree(double x, double y) {
      c.drawRect(
          Rect.fromLTWH(x - 3, y - 22, 6, 22), _fill(const Color(0xFF7A4B2A)));
      c.drawCircle(Offset(x, y - 34), 20, _fill(_Naive.leaf));
      for (var i = 0; i < 7; i++) {
        final a = i * 2.4, d = 4.0 + i * 1.7;
        c.drawCircle(Offset(x + math.cos(a) * d, y - 34 + math.sin(a) * d), 2.6,
            _fill(_Naive.red));
      }
    }

    house(w * .12, 408, _Naive.cloud, _Naive.red);
    tree(w * .2, 415);
    house(w * .43, 415, const Color(0xFFF7B7C6), const Color(0xFF2F55A4));
    tree(w * .52, 412);
    tree(w * .57, 418);
    house(w * .79, 408, const Color(0xFFFFE08A), const Color(0xFF9B3B74));
    tree(w * .88, 412);
    for (var i = 0; i < 26; i++) {
      _flower(c, Offset(_hash(i) * w, 428 + _hash(i + 50) * 18), 6,
          [_Naive.pink, _Naive.cloud, _Naive.red][i % 3]);
    }
  }

  @override
  void scene(Canvas c, double w) {
    // The question, on a cloud.
    final cw = math.min(w - 20, 440.0);
    for (var i = 0; i < 7; i++) {
      c.drawCircle(Offset(w / 2 + (i - 3) * cw / 8.4, 44 + (i.isEven ? 5 : -3)),
          33, _fill(_Naive.cloud));
    }
    label(c, say('c_${_kinds[asked]}'), Offset(w / 2, 45), 34, _Naive.ink);
    if (showing > 0 || reveal > 0) {
      final wide = math.min(w - 40, 800.0);
      final cell = Size(wide / _cols, 66);
      // Once the answer is in, everything keeps still to be counted.
      final now = reveal > 0 ? _stopped : clock;
      final mark = right ? const Color(0xFF2E9E5B) : _Naive.red;
      final sorted = [...things]..sort((a, b) => a.cell.compareTo(b.cell));
      var n = 0;
      for (final t in sorted) {
        // Nothing keeps still: each one wanders round its own place, the
        // birds further than the rest, and faster for the older class.
        final k = t.cell * 1.7 + t.dx * 9;
        final far = (t.kind == 2 ? 1.6 : 1.0) * (big ? 1.25 : 1.0);
        final pace = big ? 2.1 : 1.5;
        final at = Offset(
            (w - wide) / 2 +
                (t.cell % _cols + .5) * cell.width +
                t.dx * math.max(0, cell.width - 56) +
                math.sin(now * pace + k) * 15 * far +
                math.sin(now * pace * .43 + k * 2.3) * 9 * far,
            124 +
                (t.cell ~/ _cols) * cell.height +
                t.dy * 10 +
                math.cos(now * pace * .8 + k * 1.3) * 11 * far);
        final counted = reveal > 0 && t.kind == asked;
        if (counted) {
          // A ring round each one that counted: green for a right answer,
          // red for a wrong one.
          c.drawCircle(at, 33, _fill(Color.lerp(mark, Colors.white, .72)!));
          c.drawCircle(at, 33, _line(mark, 5));
        }
        _thing(c, t.kind, at);
        if (counted) {
          // And its number, so the count can be followed.
          n++;
          final tag = at + const Offset(25, -25);
          c.drawCircle(tag, 12.5, _fill(mark));
          label(c, '$n', tag, 16, Colors.white);
        }
      }
    }
    if (showing <= 0) {
      final wrong = reveal > 0 && !right;
      final box = Rect.fromCenter(
          center: Offset(w / 2, 380), width: wrong ? 280 : 170, height: 92);
      final rr = RRect.fromRectAndRadius(box, const Radius.circular(24));
      final mark = right ? const Color(0xFF2E9E5B) : _Naive.red;
      c.drawRRect(
          rr,
          _fill(
              reveal > 0 ? Color.lerp(mark, Colors.white, .8)! : _Naive.cloud));
      c.drawRRect(rr, _line(reveal > 0 ? mark : _Naive.ink, 6));
      if (wrong) {
        // What was said, crossed out, and what it really was.
        final was = box.center - const Offset(72, 0);
        label(c, _said, was, 50, _Naive.red);
        c.drawLine(was + const Offset(-30, 14), was + const Offset(30, -14),
            _line(_Naive.red, 5));
        final arrow = box.center;
        c.drawPath(
            Path()
              ..moveTo(arrow.dx - 18, arrow.dy)
              ..lineTo(arrow.dx + 16, arrow.dy)
              ..moveTo(arrow.dx + 6, arrow.dy - 9)
              ..lineTo(arrow.dx + 16, arrow.dy)
              ..lineTo(arrow.dx + 6, arrow.dy + 9),
            _line(_Naive.ink, 4));
        label(c, '$count', box.center + const Offset(74, 0), 60,
            const Color(0xFF2E9E5B));
      } else {
        label(
            c,
            reveal > 0
                ? '$count'
                : typed.isEmpty
                    ? '?'
                    : typed,
            box.center,
            60,
            reveal > 0 ? mark : _Naive.ink);
      }
    }
  }
}

// ----------------------------------------------------------------- Asia: ink

/// A colour's name written in another colour: which ink is it?
class InkMini extends StyledMini {
  InkMini(super.seed, super.ctx) {
    _next();
  }

  static const _names = ['red', 'blue', 'yellow', 'black'];
  static const _inks = [
    Color(0xFFD02F1C),
    Color(0xFF2064BE),
    Color(0xFFE39A00),
    Color(0xFF1B1819),
  ];

  int written = 0, ink = 0, streak = 0;
  List<int> order = [0, 1, 2, 3]; // which colour each lantern says
  double age = 0, wait = 0;
  int chosen = -1;

  int get answer => order.indexOf(ink);

  void _next() {
    final before = (written, ink);
    do {
      ink = rnd.nextInt(4);
      // Now and then, for the little ones, the word tells the truth.
      written =
          !big && rnd.nextInt(4) == 0 ? ink : (ink + 1 + rnd.nextInt(3)) % 4;
    } while ((written, ink) == before);
    if (big) order.shuffle(rnd);
    age = wait = 0;
    chosen = -1;
  }

  @override
  void update(double dt) {
    age += dt;
    if (wait > 0) {
      wait -= dt;
      if (wait <= 0) _next();
    }
  }

  @override
  void key(String k) {
    final i = ['1', '2', '3', '4'].indexOf(k);
    if (i < 0 || wait > 0) return;
    chosen = i;
    if (i == answer) {
      streak++;
      final quick = (1 - age / (big ? 2 : 3.5)).clamp(0.0, 1.0);
      add(18 + (12 * quick).round() + math.min(streak, 5) * 2);
      wait = .3;
    } else {
      streak = 0;
      add(-20);
      wait = 1.1;
    }
  }

  @override
  void backdrop(Canvas c, double w) {
    final r = Rect.fromLTWH(0, 0, w, MiniGame.high);
    c.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0F1B33), _Asia.indigo, Color(0xFF5C5070)],
              stops: [0, .6, 1]).createShader(r));
    c.drawCircle(Offset(w * .86, 84), 46, _fill(const Color(0xFFF7E8BE)));
    // Clouds: long bars with round ends, as in the old prints.
    void cloud(double x, double y, double len) {
      final p = _line(const Color(0x66C9D3E6), 9);
      c.drawLine(Offset(x, y), Offset(x + len, y), p);
      c.drawLine(
          Offset(x + len * .2, y + 14), Offset(x + len * 1.25, y + 14), p);
      c.drawLine(Offset(x - len * .1, y + 28), Offset(x + len * .7, y + 28), p);
    }

    cloud(w * .76, 96, 100);
    cloud(w * .05, 70, 120);
    // Mountains in washes of ink.
    for (var layer = 0; layer < 3; layer++) {
      final p = Path()..moveTo(0, MiniGame.high);
      for (var x = 0.0; x <= w + 12; x += 12) {
        p.lineTo(
            x,
            330.0 +
                layer * 34 -
                38 * math.sin(x * .009 + layer * 2.1).abs() -
                12 * math.sin(x * .031 + layer));
      }
      p
        ..lineTo(w, MiniGame.high)
        ..close();
      c.drawPath(
          p,
          _fill(const [
            Color(0xFF3E4A6B),
            Color(0xFF28334F),
            Color(0xFF151D33)
          ][layer]));
    }
  }

  /// A paper lantern in [r].
  void _lantern(Canvas c, Rect r, Color paper, double swing, {double? from}) {
    // Its string, up to the rope it hangs from.
    c.drawLine(Offset(r.center.dx - swing * .4, from ?? r.top - 60),
        Offset(r.center.dx, r.top - 8), _line(_Asia.ink, 3));
    c.drawOval(r.inflate(16), _fill(_Asia.gold.withAlpha(45)));
    c.drawOval(r, _fill(paper));
    for (final f in [.34, .68]) {
      c.drawOval(
          Rect.fromCenter(
              center: r.center, width: r.width * f, height: r.height),
          _line(const Color(0x22000000), 2));
    }
    c.drawOval(r, _line(_Asia.ink, 3));
    for (final y in [r.top, r.bottom]) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(r.center.dx, y),
                  width: r.width * .34,
                  height: 12),
              const Radius.circular(3)),
          _fill(_Asia.ink));
    }
    for (var i = -1; i <= 1; i++) {
      c.drawLine(
          Offset(r.center.dx + i * 6, r.bottom + 6),
          Offset(r.center.dx + i * 7 + swing, r.bottom + 24),
          _line(_Asia.red, 3));
    }
  }

  @override
  void scene(Canvas c, double w) {
    // Everything hangs from one rope along the top: the big lantern with
    // the word in the middle, and a lantern of each colour to choose from.
    double ropeAt(double x) {
      final u = 2 * x / w - 1;
      return 16 + 30 * (1 - u * u);
    }

    final rope = Path()..moveTo(-10, ropeAt(0));
    for (var x = 0.0; x <= w + 10; x += 20) {
      rope.lineTo(x, ropeAt(x));
    }
    c.drawPath(rope, _line(_Asia.ink, 4));
    final sway = math.sin(clock * 1.1) * 4;
    final wide = w >= 640;
    final main = Rect.fromCenter(
        center: Offset(w / 2 + sway, wide ? 150 : 140),
        width: math.min(w * (wide ? .4 : .8), 420),
        height: wide ? 170 : 150);
    _lantern(c, main, const Color(0xFFFFF9EA), sway, from: ropeAt(w / 2));
    label(c, say(_names[written]), main.center, math.min(76, main.width * .2),
        _inks[ink]);
    // The four to choose from hang close together, side by side, from a
    // second rope strung under the big one.
    final ew = math.min(150.0, (w - 40) / 4 - 16);
    const eh = 100.0, gapX = 18.0;
    final span = 4 * ew + 3 * gapX + 60;
    final x0 = w / 2 - span / 2, x1 = w / 2 + span / 2;
    double lowAt(double x) {
      final u = 2 * (x - x0) / span - 1;
      return 266 + 16 * (1 - u * u);
    }

    final low = Path()..moveTo(x0, lowAt(x0));
    for (var x = x0; x <= x1; x += 12) {
      low.lineTo(x, lowAt(x));
    }
    c.drawPath(low, _line(_Asia.ink, 4));
    for (final x in [x0, x1]) {
      // Where the rope is tied.
      c.drawCircle(Offset(x, lowAt(x)), 6, _fill(_Asia.ink));
    }
    for (var i = 0; i < 4; i++) {
      final s = math.sin(clock * 1.3 + i * 1.7) * 3;
      final x = w / 2 + (i - 1.5) * (ew + gapX);
      const y = 352.0;
      final right = wait > 0 && i == answer;
      final wrong = wait > 0 && i == chosen && i != answer;
      final r = Rect.fromCenter(
          center: Offset(x + s + (wrong ? math.sin(clock * 40) * 4 : 0), y),
          width: ew * (right ? 1.12 : 1),
          height: eh * (right ? 1.12 : 1));
      // Each one is the colour it stands for.
      final colour = _inks[order[i]];
      _lantern(c, r, colour, s, from: lowAt(x));
      if (right || wrong) {
        c.drawOval(r.inflate(7),
            _line(right ? const Color(0xFF7BE08A) : _Asia.red, 6));
      }
      final dark = colour.computeLuminance() > .45;
      final on = dark ? _Asia.ink : Colors.white;
      final dot = r.center - const Offset(0, 22);
      c.drawCircle(dot, 17, _fill(on));
      label(c, '${i + 1}', dot, 24, colour);
      label(c, say(_names[order[i]]), r.center + const Offset(0, 20),
          math.min(22, ew * .16), on);
    }
  }
}

// --------------------------------------------------------------- Andean: maze

/// Mazes of stone, each bigger than the last: reach the golden sun.
class MazeMini extends StyledMini {
  MazeMini(super.seed, super.ctx) {
    _new();
  }

  static const _dx = [0, -1, 0, 1], _dy = [-1, 0, 1, 0]; // as the arrows

  int done = 0;
  int cols = 0, rows = 0;
  List<int> open = []; // for each cell, a bit for each way out
  int at = 0;
  double _x = 0, _y = 0; // where the animal is drawn, following [_trail]
  final _trail = <int>[];
  double win = 0;

  int get goal => cols * rows - 1;

  /// The one way from the start to the sun, and how far along it this
  /// player has got: the points come little by little along it, so they
  /// say how far everyone is.
  List<int> route = const [];

  /// The colour of this maze's floor, as an angle round the wheel; the
  /// walls take the one right across.
  /// Strong colours, each the negative of the other: a bright floor with
  /// deep walls, and every other maze the other way round, a dark floor
  /// with walls that glow.
  double hue = 40;
  bool dark = false;
  double get _across => (hue + 180) % 360;
  Color get _floorColour => dark
      ? HSLColor.fromAHSL(1, _across, .75, .14).toColor()
      : HSLColor.fromAHSL(1, hue, .9, .66).toColor();
  Color get _wallDark => dark
      ? HSLColor.fromAHSL(1, hue, 1, .35).toColor()
      : HSLColor.fromAHSL(1, _across, .9, .16).toColor();
  Color get _wallLight => dark
      ? HSLColor.fromAHSL(1, hue, 1, .62).toColor()
      : HSLColor.fromAHSL(1, _across, 1, .42).toColor();
  int best = 0;
  int _given = 0;
  int get _worth => cols * rows * (big ? 3 : 4);

  /// The part of the way done, from 0 to 1.
  double get progress => route.length < 2 ? 0 : best / (route.length - 1);

  // The others, as the teacher's page has them: more points, further on.
  List<Rival> _rivals = const [];
  final ghosts = <String, double>{};
  double _asked = 9;

  void _new() {
    final size = math.min(4, done ~/ (big ? 1 : 2));
    cols = (big ? 11 : 7) + size * 2;
    rows = (big ? 6 : 4) + (size + 1) ~/ 2;
    open = List.filled(cols * rows, 0);
    // Wander at random, going back at each dead end.
    final seen = {0};
    final path = [0];
    final from = <int, int>{};
    while (path.isNotEmpty) {
      final cell = path.last;
      final ways = [
        for (var d = 0; d < 4; d++)
          if (_beside(cell, d) case final n? when !seen.contains(n)) (d, n)
      ];
      if (ways.isEmpty) {
        path.removeLast();
        continue;
      }
      final (d, n) = ways[rnd.nextInt(ways.length)];
      open[cell] |= 1 << d;
      open[n] |= 1 << ((d + 2) % 4);
      seen.add(n);
      path.add(n);
      from[n] = cell;
    }
    // Back from the sun to the start: that is the way.
    final back = [goal];
    while (back.last != 0) {
      back.add(from[back.last]!);
    }
    route = back.reversed.toList();
    // A new maze, new colours: a floor and walls that are each other's
    // opposite, so the change is plain to see.
    hue = (hue + 80 + rnd.nextInt(200)) % 360;
    dark = !dark;
    best = _given = 0;
    at = 0;
    _x = _y = win = 0;
    _trail.clear();
    // Nobody is walked back to the start: they are here again once they
    // say they are in this maze.
    ghosts.clear();
  }

  int? _beside(int cell, int d) {
    final x = cell % cols + _dx[d], y = cell ~/ cols + _dy[d];
    return x < 0 || y < 0 || x >= cols || y >= rows ? null : y * cols + x;
  }

  @override
  void update(double dt) {
    var go = dt * 20;
    while (go > 0 && _trail.isNotEmpty) {
      final tx = _trail.first % cols, ty = _trail.first ~/ cols;
      final d = (tx - _x).abs() + (ty - _y).abs();
      if (d <= go) {
        _x = tx.toDouble();
        _y = ty.toDouble();
        _trail.removeAt(0);
        go -= d;
      } else {
        _x += (tx - _x).sign * go;
        _y += (ty - _y).sign * go;
        go = 0;
      }
    }
    if (win > 0) {
      win -= dt;
      if (win <= 0) _new();
    }
    _asked += dt;
    if (_asked >= .3) {
      _asked = 0;
      _rivals = ctx.rivals?.call() ?? const [];
      ghosts.removeWhere((id, _) => !_rivals.any((r) => r.id == id));
    }
    for (final r in _rivals) {
      // Only those in this same maze are here, where they really are;
      // whoever is in another one is not shown at all.
      final seen = r.show;
      if (seen == null || seen ~/ 100 != done) {
        ghosts.remove(r.id);
        continue;
      }
      final to = (seen % 100) / 99;
      final was = ghosts[r.id];
      ghosts[r.id] = was == null || to < was
          ? to
          : was + (to - was) * math.min(1.0, dt * 3);
    }
  }

  /// What the others see: which maze this player is in, and how far
  /// along its way.
  @override
  int? get show => done * 100 + (progress * 99).round().clamp(0, 99);

  /// One press runs along the corridor to the next crossing or corner.
  @override
  void key(String k) {
    final d = ['up', 'left', 'down', 'right'].indexOf(k);
    if (d < 0 || win > 0) return;
    while (open[at] & (1 << d) != 0) {
      at = _beside(at, d)!;
      _trail.add(at);
      if (best + 1 < route.length && route[best + 1] == at) {
        // A step further along the good way: its share of the points.
        best++;
        if (at != goal) {
          final due = (_worth * progress * .6).round();
          score += due - _given;
          _given = due;
        }
      }
      if (at == goal) {
        done++;
        add(_worth - _given);
        win = .7;
        return;
      }
      final sides = (1 << ((d + 1) % 4)) | (1 << ((d + 3) % 4));
      if (open[at] & sides != 0) return;
    }
  }

  @override
  void backdrop(Canvas c, double w) {
    // A wall of stones that fit each other, like Cusco's.
    c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(_Inca.dark));
    var n = 0;
    for (var y = 0.0; y < MiniGame.high; y += 56) {
      for (var x = -_hash(y) * 60; x < w;) {
        final sw = 62 + _hash(n) * 62;
        c.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x + 1.5, y + 1.5, sw - 3, 53),
                Radius.circular(7 + _hash(n + 9) * 6)),
            _fill(Color.lerp(const Color(0xFF8A6A52), const Color(0xFF6B4D3B),
                _hash(n + 5))!));
        x += sw;
        n++;
      }
    }
    _band(c, w, 0, 34);
    _band(c, w, MiniGame.high - 34, 34);
  }

  @override
  void scene(Canvas c, double w) {
    final cell = math.min((w - 50) / cols, 340 / rows);
    c.save();
    c.translate((w - cell * cols) / 2, (MiniGame.high - cell * rows) / 2);
    final floor = Rect.fromLTWH(0, 0, cell * cols, cell * rows);
    c.drawRect(floor.inflate(cell * .16 + 4), _fill(_Inca.gold));
    c.drawRect(floor, _fill(_floorColour));
    final walls = Path()..addRect(floor);
    for (var i = 0; i < open.length; i++) {
      final x = (i % cols) * cell, y = (i ~/ cols) * cell;
      if (i % cols < cols - 1 && open[i] & 8 == 0) {
        walls
          ..moveTo(x + cell, y)
          ..lineTo(x + cell, y + cell);
      }
      if (i ~/ cols < rows - 1 && open[i] & 4 == 0) {
        walls
          ..moveTo(x, y + cell)
          ..lineTo(x + cell, y + cell);
      }
    }
    c.drawPath(walls, _line(_wallDark, cell * .2));
    c.drawPath(walls, _line(_wallLight, cell * .11));
    _goldSun(c, Offset((cols - .5) * cell, (rows - .5) * cell),
        cell * (win > 0 ? .5 + math.sin(win * 9).abs() * .25 : .4), clock * .5);
    // The others, as ghosts on this maze's way: as far along it as their
    // points say.
    for (final r in _rivals.take(10)) {
      if (!ghosts.containsKey(r.id)) continue;
      final f = (ghosts[r.id] ?? 0) * (route.length - 1);
      final i = f.floor().clamp(0, route.length - 1);
      final j = math.min(route.length - 1, i + 1);
      Offset mid(int cellAt) =>
          Offset((cellAt % cols + .5) * cell, (cellAt ~/ cols + .5) * cell);
      final at = Offset.lerp(mid(route[i]), mid(route[j]), f - i)!;
      final rad = cell * .3;
      c.saveLayer(Rect.fromCircle(center: at, radius: rad * 1.4),
          Paint()..color = const Color(0x99FFFFFF));
      c.drawCircle(at, rad + 2.5, _fill(Vint.teams[r.team.clamp(0, 1)]));
      c.drawCircle(at, rad, _fill(Vint.paperDark));
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: rad)));
      c.translate(at.dx - rad * 1.2, at.dy - rad);
      FaceIcon(r.look).paint(c, Size(rad * 2.4, rad * 2));
      c.restore();
      c.restore();
    }
    c.save();
    c.translate((_x + .5) * cell, (_y + .85) * cell);
    drawRider(c, ctx.look, 0, 0, cell * .0045, clock * 3, clock,
        win > 0 ? RideMood.turbo : RideMood.normal,
        style: CharStyle.inca);
    c.restore();
    c.restore();
  }
}

// --------------------------------------------------------------- naive: snake

/// A snake that eats the letters of a word, in order.
class SnakeMini extends StyledMini {
  SnakeMini(super.seed, super.ctx) {
    _words = _wordsLike(ctx.lang, big ? r'^[a-z]{5,8}$' : r'^[a-z]{3,4}$');
    _next();
  }

  static const cols = 16, rows = 9;

  @override
  bool get calm => false;
  static const _dirs = {
    'up': (0, -1),
    'down': (0, 1),
    'left': (-1, 0),
    'right': (1, 0),
  };

  late final List<String> _words;
  String word = '';
  int at = 0, solved = 0;
  List<(int, int)> body = [(4, 4), (3, 4), (2, 4)];
  (int, int) dir = (1, 0);
  final _turns = <(int, int)>[];
  List<({String ch, (int, int) cell})> letters = [];
  double _step = 0, hurt = 0;

  /// How fast this player likes the snake: from half to one and a half
  /// times its pace, set with the mouse on the bar at the edge.
  double speed = 1;
  Rect _bar = Rect.zero;

  double get pace =>
      math.max(big ? .135 : .21, (big ? .2 : .3) - solved * .006) /
      speed /
      (sprint > 0 ? 2 : 1);

  /// Seconds left of a dash: the arrow of the way it is already going
  /// makes it run for a moment.
  double sprint = 0;

  @override
  void pointer(String kind, Offset at) {
    if (kind != 'down' && kind != 'move') return;
    if (!_bar.inflate(22).contains(at)) {
      // The snake itself is steered with the arrows.
      if (kind == 'down') mouseHint();
      return;
    }
    // The top of the bar is the fastest.
    speed = (1.5 - (at.dy - _bar.top) / _bar.height).clamp(.5, 1.5);
  }

  void _next() {
    var w = word;
    for (var i = 0; i < 8 && w == word; i++) {
      w = _words[rnd.nextInt(_words.length)];
    }
    word = w;
    at = 0;
    if (body.length > 3) body = body.sublist(0, 3);
    letters = [];
    for (final ch in word.split('')) {
      letters.add((ch: ch, cell: _free()));
    }
    // And a few that are not in the word.
    for (var i = 0; i < (big ? 4 : 1); i++) {
      String ch;
      do {
        ch = String.fromCharCode(97 + rnd.nextInt(26));
      } while (word.contains(ch));
      letters.add((ch: ch, cell: _free()));
    }
  }

  /// An empty square, not too near the snake's head.
  (int, int) _free() {
    while (true) {
      final p = (rnd.nextInt(cols), rnd.nextInt(rows));
      final h = body.first;
      if ((p.$1 - h.$1).abs() + (p.$2 - h.$2).abs() < 4) continue;
      if (body.contains(p) || letters.any((l) => l.cell == p)) continue;
      return p;
    }
  }

  @override
  void update(double dt) {
    sprint = math.max(0, sprint - dt);
    hurt = math.max(0, hurt - dt);
    _step += dt;
    while (_step >= pace) {
      _step -= pace;
      _move();
    }
  }

  void _move() {
    if (_turns.isNotEmpty) dir = _turns.removeAt(0);
    final h = body.first;
    // Out on one side, in on the other.
    final next = ((h.$1 + dir.$1) % cols, (h.$2 + dir.$2) % rows);
    final i = letters.indexWhere((l) => l.cell == next);
    final grows = i >= 0 && letters[i].ch == word[at];
    if (!grows) body.removeLast();
    final bit = body.indexOf(next);
    if (bit >= 0) {
      body = body.sublist(0, bit);
      hurt = .5;
      add(-20);
    }
    body.insert(0, next);
    while (body.length < 3) {
      body.add(body.last);
    }
    if (i < 0) return;
    if (grows) {
      letters.removeAt(i);
      at++;
      if (at == word.length) {
        solved++;
        add(60);
        _next();
      } else {
        add(big ? 30 : 35);
      }
    } else {
      final l = letters.removeAt(i);
      letters.add((ch: l.ch, cell: _free()));
      hurt = .5;
      add(-10);
    }
  }

  @override
  void key(String k) {
    final d = _dirs[k];
    if (d == null || _turns.length >= 2) return;
    final from = _turns.isEmpty ? dir : _turns.last;
    if (d == from) sprint = 1.2; // the same way again: a dash
    if (d.$1 == from.$1 || d.$2 == from.$2) return; // no change, or backwards
    _turns.add(d);
  }

  double _cell(double w) => math.min((w - 40) / cols, 336 / rows);
  Offset _corner(double w) => Offset((w - _cell(w) * cols) / 2, 92);

  @override
  void backdrop(Canvas c, double w) {
    // A quiet garden: one soft green, and a few big leaves in the corners
    // that hardly stand out. Nothing here should shout.
    final all = Rect.fromLTWH(0, 0, w, MiniGame.high);
    c.drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF2E5E4E), Color(0xFF234A3F)])
              .createShader(all));
    void leaf(Offset root, double a, double len) {
      c.save();
      c.translate(root.dx, root.dy);
      c.rotate(a);
      c.drawPath(
          Path()
            ..quadraticBezierTo(len * .5, -len * .26, len, 0)
            ..quadraticBezierTo(len * .5, len * .26, 0, 0),
          _fill(const Color(0x1AFFFFFF)));
      c.restore();
    }

    for (var i = 0; i < 10; i++) {
      final left = i.isEven, top = i % 4 < 2;
      leaf(
          Offset(left ? -10 : w + 10,
              top ? 10.0 + i * 9 : MiniGame.high - 10 - i * 9),
          (left ? 0 : math.pi) + (top ? .5 : -.5) * (left ? 1 : -1) + i * .07,
          150 + i * 12);
    }
    // The clearing where the snake lives.
    final cell = _cell(w), o = _corner(w);
    final r = Rect.fromLTWH(o.dx, o.dy, cell * cols, cell * rows);
    c.drawRRect(
        RRect.fromRectAndRadius(r.inflate(8), const Radius.circular(14)),
        _fill(_Naive.sun));
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        c.drawRect(
            Rect.fromLTWH(
                o.dx + x * cell, o.dy + y * cell, cell + .5, cell + .5),
            _fill((x + y).isEven
                ? const Color(0xFFCBE3A0)
                : const Color(0xFFBCD98C)));
      }
    }
  }

  @override
  void scene(Canvas c, double w) {
    // The speed, on a bar at the edge: a hare at the top, a snail below.
    _bar = Rect.fromLTWH(w - 30, 110, 12, 230);
    c.drawRRect(RRect.fromRectAndRadius(_bar, const Radius.circular(6)),
        _fill(const Color(0xFF8A5530)));
    c.drawRRect(RRect.fromRectAndRadius(_bar, const Radius.circular(6)),
        _line(_Naive.ink, 2));
    final knob = Offset(_bar.center.dx, _bar.top + (1.5 - speed) * _bar.height);
    c.drawCircle(knob, 13, _fill(_Naive.sun));
    c.drawCircle(knob, 13, _line(_Naive.ink, 3));
    label(c, '+', Offset(_bar.center.dx, _bar.top - 16), 26, _Naive.ink);
    label(c, '−', Offset(_bar.center.dx, _bar.bottom + 16), 26, _Naive.ink);
    final cell = _cell(w), o = _corner(w);
    Offset mid((int, int) p) =>
        o + Offset((p.$1 + .5) * cell, (p.$2 + .5) * cell);
    // The word, on a wooden sign.
    final n = word.length;
    final sign = Rect.fromCenter(
        center: Offset(w / 2, 42), width: n * 38.0 + 40, height: 58);
    c.drawRRect(RRect.fromRectAndRadius(sign, const Radius.circular(12)),
        _fill(const Color(0xFF8A5530)));
    c.drawRRect(RRect.fromRectAndRadius(sign, const Radius.circular(12)),
        _line(_Naive.sun, 3));
    for (var i = 0; i < n; i++) {
      label(
          c,
          word[i].toUpperCase(),
          Offset(w / 2 + (i - (n - 1) / 2) * 38, 42),
          i == at ? 42 : 34,
          i < at
              ? const Color(0xFF9CDB7A)
              : i == at
                  ? _Naive.sun
                  : _Naive.cloud);
    }
    // The letters, each on its fruit.
    for (final l in letters) {
      final p = mid(l.cell);
      // An orange, with its leaf.
      c.drawCircle(p, cell * .47, _fill(const Color(0xFFF28C28)));
      c.drawOval(
          Rect.fromCenter(
              center: p + Offset(cell * .16, -cell * .46),
              width: cell * .36,
              height: cell * .18),
          _fill(const Color(0xFF2F8A4E)));
      c.drawCircle(p, cell * .47, _line(const Color(0xFFB85E12), 2));
      label(c, l.ch.toUpperCase(), p, cell * .64, _Naive.ink);
    }
    final skin = hurt > 0 ? _Naive.red : const Color(0xFF7B3FA0);
    for (var i = body.length - 1; i > 0; i--) {
      final a = mid(body[i]), b = mid(body[i - 1]);
      if ((a - b).distance < cell * 1.5) {
        c.drawLine(a, b, _line(skin, cell * .62));
      } else {
        c.drawCircle(a, cell * .31, _fill(skin));
      }
    }
    final h = mid(body.first);
    final f = Offset(dir.$1.toDouble(), dir.$2.toDouble());
    final side = Offset(-f.dy, f.dx);
    c.drawLine(h, h + f * cell * .68, _line(_Naive.red, 3));
    c.drawCircle(h, cell * .44, _fill(skin));
    for (final s in [-1.0, 1.0]) {
      final e = h + f * cell * .14 + side * s * cell * .19;
      c.drawCircle(e, cell * .13, _fill(Colors.white));
      c.drawCircle(e + f * cell * .04, cell * .07, _fill(_Naive.ink));
    }
  }
}

// --------------------------------------------------------------- Asia: tower

/// Floors slide by: drop each one right on top of the pagoda.
class TowerMini extends StyledMini {
  TowerMini(super.seed, super.ctx) {
    _new();
  }

  static const field = 560.0;

  /// Floors that fit on the screen: above that the view climbs with the
  /// tower, which has no top. It grows for as long as a floor holds.
  static const _inView = 9;
  double _climb = 0;
  static const _base = 404.0, _floor = 25.0;

  final floors = <({double x, double w})>[]; // x is the middle, 0 the centre
  double width = 0; // of the floor that is moving
  double _t = 0;
  int _side = 1;
  double fallen = 0; // time left of the message after a miss
  final chips = <({double x, double w, double y, double at})>[];

  /// Floors placed in the whole game, the ones that fell with a tower
  /// included: what the team version counts.
  int built = 0;

  /// Times the tower has come down.
  int falls = 0;

  /// What the others see: how tall it stands now, and how often it fell,
  /// so that a fall shows even when it has grown back since.
  @override
  int? get show => falls % 900 * 1000 + math.min(999, floors.length - 1);

  // The others, when there are any: their pagodas stand faint behind, as
  // tall as they really are, and they come down when theirs do.
  List<Rival> _rivals = const [];
  final ghosts = <String, double>{};
  final _ghostFalls = <String, int>{};
  final _ghostFell = <String, ({double at, int lost})>{};
  double _asked = 9;

  double get speed => math.min(big ? 640.0 : 440.0,
      (big ? 330.0 : 210.0) + (floors.length - 1) * (big ? 24 : 12));

  /// Where the moving floor is: from side to side.
  double get x {
    const span = field - 120;
    final d = (_t * speed) % (span * 2);
    return _side * ((d < span ? d : span * 2 - d) - span / 2);
  }

  void _new() {
    floors
      ..clear()
      ..add((x: 0, w: big ? 150 : 200));
    width = floors.first.w;
    _again();
  }

  void _again() {
    _t = 0;
    _side = rnd.nextBool() ? 1 : -1;
  }

  /// The next floor comes in from one side: for the game played in teams.
  void again() => _again();

  /// Where the tower stands and how tall a floor is, for whoever paints
  /// around it.
  static const baseY = _base, floorH = _floor;

  double _top(int i) => _base - (i + 1) * _floor;

  @override
  void update(double dt) {
    fallen = math.max(0, fallen - dt);
    if (fallen <= 0) _t += dt;
    final want = math.max(0, floors.length - _inView) * _floor;
    _climb += (want - _climb) * math.min(1.0, dt * 5);
    chips.removeWhere((f) => clock - f.at > 1);
    _asked += dt;
    if (_asked >= .5) {
      _asked = 0;
      _rivals = ctx.rivals?.call() ?? const [];
      ghosts.removeWhere((id, _) => !_rivals.any((r) => r.id == id));
    }
    for (final r in _rivals) {
      final seen = r.show;
      if (seen == null) {
        // Nothing told yet: their points against this player's, as
        // floors, about 24 a floor.
        final to = math.max(0.0, floors.length - 1 + r.ahead / 24);
        final was = ghosts[r.id] ?? to;
        ghosts[r.id] = was + (to - was) * math.min(1.0, dt * 1.5);
        continue;
      }
      final to = (seen % 1000).toDouble(), fell = seen ~/ 1000;
      var was = ghosts[r.id] ?? to;
      final before = _ghostFalls[r.id];
      _ghostFalls[r.id] = fell;
      if ((before != null && fell != before) || was > to + .5) {
        // It came down: what stood there falls, and it starts again.
        _ghostFell[r.id] = (at: clock, lost: was.round());
        was = 0;
      }
      // Up floor by floor, as they are built, not in one jump.
      ghosts[r.id] = math.min(to, was + dt * 4);
    }
    _ghostFell.removeWhere((_, f) => clock - f.at > 1.2);
  }

  /// Painted behind everything else, in screen space: the others' pagodas,
  /// small and faint, as if further away.
  void behind(Canvas c, double w) {
    final list = _rivals.take(6).toList();
    for (var i = 0; i < list.length; i++) {
      final r = list[i];
      final side = i.isEven ? -1 : 1, rank = i ~/ 2 + 1;
      final gx = w / 2 + side * rank * math.min(150.0, w * .14);
      final ring = Vint.teams[r.team.clamp(0, 1)];
      final fell = _ghostFell[r.id];
      if (fell != null) {
        // Their tower coming down: the floors tip over and drop.
        final t = clock - fell.at;
        const base = _base + 20;
        for (var f = 0; f < math.min(fell.lost, 26); f++) {
          c.save();
          c.translate(gx + side * t * (20 + f * 9),
              base - f * _floor * .5 + 300 * t * t);
          c.rotate(side * t * (.5 + f * .12));
          c.scale(.5);
          _storey(c, 0, math.max(60.0, 150 - f * 2.0), -_floor, f,
              (110 * (1 - t / 1.2)).round().clamp(0, 255));
          c.restore();
        }
      }
      ghostPagoda(c, gx, (ghosts[r.id] ?? 0).floor(), r.look, ring,
          scale: .5, alpha: 110, count: r.show != null);
    }
  }

  /// A pagoda of [n] floors seen from afar at [gx], with [look]'s face on
  /// top on a ring of [ring], and how many floors it has.
  void ghostPagoda(Canvas c, double gx, int n, Look? look, Color ring,
      {double scale = .5, int alpha = 90, bool count = false}) {
    const base = _base + 20;
    final shown = math.min(n, (330 / (_floor * scale)).floor());
    c.save();
    c.translate(gx, base);
    c.scale(scale);
    c.translate(0, -_base);
    for (var i = 0; i < shown; i++) {
      _storey(c, 0, math.max(60.0, 150 - i * 2.0), _top(i), i, alpha);
    }
    c.restore();
    final top = Offset(gx, base - shown * _floor * scale - 22);
    final rad = 15.0;
    c.drawCircle(top, rad + 3, _fill(ring.withAlpha(math.min(255, alpha * 2))));
    c.drawCircle(top, rad, _fill(Vint.paperDark));
    if (look != null) {
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: top, radius: rad)));
      c.translate(top.dx - rad * 1.2, top.dy - rad);
      FaceIcon(look).paint(c, Size(rad * 2.4, rad * 2));
      c.restore();
    }
    if (count) {
      label(c, '$n', top - Offset(0, 16 + 28 * scale), 12 + 36 * scale, ring);
    }
  }

  @override
  void key(String k) {
    if (k != ' ' || fallen > 0) return;
    final under = floors.last;
    final here = x;
    final off = here - under.x;
    built++;
    if (off.abs() <= (big ? 6 : 10)) {
      // Perfect: nothing is lost, and a little comes back.
      width = math.min(floors.first.w, under.w + 8);
      floors.add((x: under.x, w: width));
      add(32);
    } else {
      final keep = width - off.abs();
      final y = _top(floors.length);
      if (keep < 14) {
        built--; // that one fell off
        falls++;
        chips.add((x: here, w: width, y: y, at: clock));
        add(-20);
        fallen = .8;
        _new();
        return;
      }
      final lost = width - keep;
      chips.add((
        x: off > 0 ? here + width / 2 - lost / 2 : here - width / 2 + lost / 2,
        w: lost,
        y: y,
        at: clock
      ));
      width = keep;
      floors.add((x: under.x + off / 2, w: keep));
      add(18);
    }
    // No roof: it goes on up, and every ten floors is worth a prize.
    if ((floors.length - 1) % 10 == 0) add(60);
    _again();
  }

  @override
  void backdrop(Canvas c, double w) {
    final r = Rect.fromLTWH(0, 0, w, MiniGame.high);
    c.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF6FA3B0), _Asia.paper, Color(0xFFF2B48A)],
              stops: [0, .45, 1]).createShader(r));
    c.drawCircle(Offset(w * .8, 130), 62, _fill(_Asia.red));
    // The mountain with its snow.
    final m = Offset(w * .22, 150);
    c.drawPath(
        Path()
          ..moveTo(m.dx - 250, 400)
          ..quadraticBezierTo(m.dx - 60, 290, m.dx - 22, m.dy)
          ..lineTo(m.dx + 22, m.dy)
          ..quadraticBezierTo(m.dx + 60, 290, m.dx + 250, 400)
          ..close(),
        _fill(_Asia.sea));
    c.drawPath(
        Path()
          ..moveTo(m.dx - 22, m.dy)
          ..lineTo(m.dx + 22, m.dy)
          ..lineTo(m.dx + 46, 218)
          ..lineTo(m.dx + 28, 206)
          ..lineTo(m.dx + 14, 232)
          ..lineTo(m.dx, 208)
          ..lineTo(m.dx - 16, 230)
          ..lineTo(m.dx - 28, 206)
          ..lineTo(m.dx - 46, 218)
          ..close(),
        _fill(const Color(0xFFFFFAEE)));
    for (var i = 0; i < 4; i++) {
      final y = 70.0 + i * 44;
      final x = w * (.42 + _hash(i) * .5);
      c.drawLine(
          Offset(x, y), Offset(x + 110, y), _line(const Color(0x88FFFAEE), 8));
      c.drawLine(Offset(x + 34, y + 12), Offset(x + 150, y + 12),
          _line(const Color(0x88FFFAEE), 8));
    }
    // The sea: scales of waves, row over row.
    const wave = 26.0;
    for (var row = 0; row < 5; row++) {
      final y = 398.0 + row * 13;
      for (var x = row.isEven ? 0.0 : wave; x < w + wave; x += wave * 2) {
        for (var ring = 0; ring < 4; ring++) {
          c.drawCircle(Offset(x, y + wave * .5), wave - ring * 7,
              _fill(ring.isEven ? _Asia.indigo : const Color(0xFFDCE8E4)));
        }
      }
    }
  }

  /// One floor of the pagoda: a wall with windows under a curved roof.
  void _storey(Canvas c, double x, double wide, double y, int i,
      [int alpha = 255]) {
    Color a(Color col) => col.withAlpha(alpha);
    final wall = Rect.fromLTRB(x - wide / 2, y + 7, x + wide / 2, y + _floor);
    c.drawRect(wall, _fill(a(i.isEven ? _Asia.red : const Color(0xFFDB5A33))));
    for (var p = wall.left + 13; p < wall.right - 9; p += 22) {
      c.drawRect(Rect.fromLTWH(p - 4, y + 12, 9, 9), _fill(a(_Asia.paper)));
    }
    c.drawRect(wall, _line(a(_Asia.ink), 2));
    final l = x - wide / 2 - 13, r = x + wide / 2 + 13;
    final roof = Path()
      ..moveTo(l, y + 1)
      ..quadraticBezierTo(x - wide / 2, y + 7, x - wide / 2 + 5, y - 3)
      ..lineTo(x + wide / 2 - 5, y - 3)
      ..quadraticBezierTo(x + wide / 2, y + 7, r, y + 1)
      ..quadraticBezierTo(x + wide / 2, y + 13, x + wide / 2 - 4, y + 9)
      ..lineTo(x - wide / 2 + 4, y + 9)
      ..quadraticBezierTo(x - wide / 2, y + 13, l, y + 1)
      ..close();
    c.drawPath(roof, _fill(a(_Asia.indigo)));
    c.drawPath(roof, _line(a(_Asia.ink), 1.5));
  }

  @override
  void scene(Canvas c, double w) {
    behind(c, w);
    c.save();
    final k = math.min(1.0, w / field);
    c.translate(w / 2, _climb);
    c.scale(k, 1);
    // The rock it stands on.
    c.drawPath(
        Path()
          ..moveTo(-150, MiniGame.high)
          ..quadraticBezierTo(-140, 408, -112, _base)
          ..lineTo(112, _base)
          ..quadraticBezierTo(140, 408, 150, MiniGame.high)
          ..close(),
        _fill(const Color(0xFF4D4A3F)));
    for (var i = 0; i < floors.length; i++) {
      _storey(c, floors[i].x, floors[i].w, _top(i), i);
    }
    for (final f in chips) {
      final t = clock - f.at;
      _storey(c, f.x, f.w, f.y + 380 * t * t, 1,
          (255 * (1 - t)).round().clamp(0, 255));
    }
    if (fallen <= 0) {
      _storey(c, x, width, _top(floors.length) - 12, floors.length);
    }
    c.restore();
    // How high it is, on a red seal.
    final seal = Rect.fromLTWH(18, 18, 96, 76);
    c.drawRRect(RRect.fromRectAndRadius(seal, const Radius.circular(8)),
        _fill(_Asia.red));
    c.drawRRect(
        RRect.fromRectAndRadius(seal.deflate(5), const Radius.circular(5)),
        _line(_Asia.paper, 2));
    label(c, '${floors.length - 1}', seal.center - const Offset(0, 10), 34,
        _Asia.paper);
    label(c, say('floors'), seal.center + const Offset(0, 18), 16, _Asia.paper);
  }
}

// -------------------------------------------------------------- Andean: pairs

/// Twelve woven cards: an animal and its twin, or a sum and its answer.
class PairsMini extends StyledMini {
  PairsMini(super.seed, super.ctx) {
    _deal();
  }

  static const cols = 4, rows = 3;

  int boards = 0;

  /// [pair] says which cards go together; [text] is empty for an animal.
  List<({int pair, String text, String animal})> cards = [];
  Set<int> found = {};
  List<int> up = [];
  int cursor = 0;
  double wait = 0;

  void _deal() {
    cards = [];
    // The little ones start with the animals; the others, almost only sums.
    if (big ? boards % 3 == 2 : boards.isEven) {
      final all = allLooks.keys.toList()..shuffle(rnd);
      for (var i = 0; i < 6; i++) {
        final a = all[i % all.length];
        cards
          ..add((pair: i, text: '', animal: a))
          ..add((pair: i, text: '', animal: a));
      }
    } else {
      final answers = <String>{};
      while (answers.length < 6) {
        final (a, q) =
            mathProblem(rnd, big ? 2 + rnd.nextInt(2) : rnd.nextInt(2));
        if (!answers.add(a)) continue;
        cards
          ..add((pair: answers.length, text: q, animal: ''))
          ..add((pair: answers.length, text: a, animal: ''));
      }
    }
    cards.shuffle(rnd);
    found = {};
    up = [];
    wait = 0;
  }

  @override
  void update(double dt) {
    if (wait <= 0) return;
    wait -= dt;
    if (wait > 0) return;
    if (found.length == cards.length) {
      boards++;
      _deal();
    } else {
      up = [];
    }
  }

  @override
  void key(String k) {
    final x = cursor % cols, y = cursor ~/ cols;
    switch (k) {
      case 'left':
        cursor = y * cols + (x - 1) % cols;
      case 'right':
        cursor = y * cols + (x + 1) % cols;
      case 'up':
        cursor = (y - 1) % rows * cols + x;
      case 'down':
        cursor = (y + 1) % rows * cols + x;
      case ' ' || 'enter':
        _turn();
    }
  }

  void _turn() {
    if (found.length == cards.length) return;
    if (up.length == 2) {
      // No need to wait: the next card turns the two wrong ones back.
      up = [];
      wait = 0;
    }
    if (found.contains(cursor) || up.contains(cursor)) return;
    up.add(cursor);
    if (up.length < 2) return;
    if (cards[up[0]].pair == cards[up[1]].pair) {
      found.addAll(up);
      up = [];
      final all = found.length == cards.length;
      add((big ? 60 : 50) + (all ? 100 : 0));
      if (all) wait = .9;
    } else {
      wait = 1.2;
    }
  }

  @override
  void backdrop(Canvas c, double w) {
    // A blanket: bands of colour with crosses and zigzags.
    c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(_Inca.clay));
    const h = 50.0;
    for (var i = 0; i < 9; i++) {
      final y = i * h;
      if (i.isEven) {
        _band(c, w, y, h);
        continue;
      }
      final col = [_Inca.plum, _Inca.sky][(i ~/ 2) % 2];
      c.drawRect(Rect.fromLTWH(0, y, w, h), _fill(col));
      for (var x = 20.0; x < w + 20; x += 56) {
        c.drawPath(_chakana(Offset(x, y + h / 2), 19), _fill(_Inca.gold));
        c.drawPath(_chakana(Offset(x, y + h / 2), 9), _fill(_Inca.dark));
      }
    }
    c.drawRect(
        Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(const Color(0x552A1712)));
  }

  @override
  void scene(Canvas c, double w) {
    final cw = math.min(170.0, (w - 30) / cols - 12), ch = 124.0;
    for (var i = 0; i < cards.length; i++) {
      final r = Rect.fromCenter(
          center: Offset(w / 2 + (i % cols - 1.5) * (cw + 14),
              MiniGame.high / 2 + (i ~/ cols - 1) * (ch + 14)),
          width: cw,
          height: ch);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(8));
      final done = found.contains(i), shown = done || up.contains(i);
      if (i == cursor) {
        c.drawRRect(rr.inflate(8), _fill(Colors.white));
        c.drawRRect(rr.inflate(8), _line(_Inca.dark, 2));
      }
      c.drawRRect(
          rr,
          _fill(shown
              ? done
                  ? const Color(0xFFCDE3A8)
                  : _Inca.wool
              : _Inca.dark));
      c.drawRRect(rr.deflate(4), _line(shown ? _Inca.clay : _Inca.gold, 3));
      if (!shown) {
        c.drawPath(_chakana(r.center, 42), _fill(_Inca.clay));
        c.drawPath(_chakana(r.center, 29), _fill(_Inca.gold));
        c.drawPath(_chakana(r.center, 16), _fill(_Inca.sky));
        for (final s in [-1, 1]) {
          c.drawPath(_chakana(r.center + Offset(s * cw * .38, 0), 8),
              _fill(_Inca.plum));
        }
        continue;
      }
      final card = cards[i];
      if (card.text.isEmpty) {
        c.save();
        c.clipRRect(rr.deflate(6));
        drawRider(c, lookOf(card.animal), r.center.dx, r.bottom - 14, .56, 0, 0,
            RideMood.normal,
            style: CharStyle.inca);
        c.restore();
      } else {
        label(c, card.text, r.center, math.min(42, cw * .27), _Inca.dark);
      }
    }
  }
}

// ----------------------------------------------------------------- Asia: gap

/// A word on a scroll has lost a letter: type it.
class GapMini extends StyledMini {
  GapMini(super.seed, super.ctx) {
    _words = _wordsLike(ctx.lang, big ? r'^\S{6,12}$' : r'^\S{3,5}$');
    _all = _wordsLike(ctx.lang, r'^\S+$').toSet();
    _next();
  }

  late final List<String> _words;
  late final Set<String> _all;
  String word = '';
  Set<int> holes = {}; // two of them, for the older ones, after a while
  Map<int, String> filled = {};
  int streak = 0, solved = 0, wrong = 0;
  double shake = 0, reveal = 0;
  bool right = false;

  /// The hole to fill now.
  int get hole =>
      (holes.where((i) => !filled.containsKey(i)).toList()..sort())
          .firstOrNull ??
      -1;

  void _next() {
    final letter = RegExp(r'^[a-z]$');
    List<int> spots(String w) => [
          for (var i = 0; i < w.length; i++)
            if (letter.hasMatch(w[i])) i
        ];
    var w = '';
    do {
      w = _words[rnd.nextInt(_words.length)];
    } while (w == word || spots(w).length < 2);
    word = w;
    holes = (spots(w)..shuffle(rnd)).take(big && solved >= 5 ? 2 : 1).toSet();
    filled = {};
    wrong = 0;
    shake = reveal = 0;
  }

  /// Whether [k] in the hole makes the word, or another one just as real.
  bool _fits(String k) {
    final re = RegExp('^${[
      for (var i = 0; i < word.length; i++)
        i == hole
            ? RegExp.escape(k)
            : holes.contains(i)
                ? RegExp.escape(filled[i] ?? '') +
                    (filled[i] == null ? '.' : '')
                : RegExp.escape(word[i])
    ].join()}\$');
    return _all.any(re.hasMatch);
  }

  @override
  void update(double dt) {
    shake = math.max(0, shake - dt);
    if (reveal > 0) {
      reveal -= dt;
      if (reveal <= 0) _next();
    }
  }

  @override
  void key(String k) {
    if (reveal > 0 || !RegExp(r'^[a-z]$').hasMatch(k)) return;
    if (_fits(k)) {
      filled[hole] = k;
      if (hole >= 0) return;
      right = true;
      streak++;
      solved++;
      add((big ? 45 : 40) + 15 * (holes.length - 1) + math.min(streak, 6) * 3);
      reveal = .45;
      return;
    }
    wrong++;
    streak = 0;
    shake = .35;
    add(-8);
    if (wrong >= 3) {
      // Three misses: show it and go on.
      right = false;
      filled = {for (final i in holes) i: word[i]};
      reveal = 1.4;
    }
  }

  @override
  void backdrop(Canvas c, double w) {
    c.drawRect(
        Rect.fromLTWH(0, 0, w, MiniGame.high), _fill(const Color(0xFFE6DDC8)));
    // Hills in watered ink.
    for (var l = 0; l < 3; l++) {
      final p = Path()..moveTo(0, MiniGame.high);
      for (var x = 0.0; x <= w + 12; x += 12) {
        p.lineTo(
            x,
            280.0 +
                l * 50 -
                70 * math.pow(math.sin(x * .007 + l * 1.7).abs(), 1.6) -
                8 * math.sin(x * .04 + l));
      }
      p
        ..lineTo(w, MiniGame.high)
        ..close();
      c.drawPath(p, _fill(_Asia.ink.withAlpha(24 + l * 14)));
    }
    // Bamboo on both sides, one stroke for each joint.
    void bamboo(double x, double lean, int alpha) {
      final ink = _Asia.ink.withAlpha(alpha);
      for (var i = 0; i < 6; i++) {
        final a = Offset(x + lean * i, 460.0 - i * 82);
        final b = Offset(x + lean * (i + 1), 460.0 - (i + 1) * 82 + 7);
        c.drawLine(a, b, _line(ink, 12)..strokeCap = StrokeCap.butt);
        if (i == 0) continue;
        for (var j = 0; j < 4; j++) {
          final ang = (lean > 0 ? .3 : math.pi - .3) + (j - 1.5) * .5;
          c.save();
          c.translate(a.dx, a.dy);
          c.rotate(ang);
          c.drawPath(
              Path()
                ..moveTo(6, 0)
                ..quadraticBezierTo(30, -8, 58, 0)
                ..quadraticBezierTo(30, 7, 6, 0),
              _fill(ink));
          c.restore();
        }
      }
    }

    bamboo(26, 5, 215);
    bamboo(62, 3, 110);
    bamboo(w - 26, -5, 215);
    bamboo(w - 66, -3, 110);
  }

  @override
  void scene(Canvas c, double w) {
    final wide = math.min(w - 70, 680.0);
    final sheet =
        Rect.fromCenter(center: Offset(w / 2, 225), width: wide, height: 250);
    c.drawRect(sheet.shift(const Offset(5, 7)), _fill(const Color(0x33000000)));
    c.drawRect(sheet, _fill(const Color(0xFF9C3A2B)));
    c.drawRect(sheet.deflate(12), _fill(const Color(0xFFFFFAEC)));
    for (final x in [sheet.left, sheet.right]) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(x, 225), width: 20, height: 290),
              const Radius.circular(8)),
          _fill(_Asia.ink));
      for (final y in [84.0, 366.0]) {
        c.drawCircle(Offset(x, y), 9, _fill(_Asia.gold));
      }
    }
    final n = word.length;
    final step = math.min(82.0, (wide - 70) / n);
    final dx = shake > 0 ? math.sin(clock * 70) * 7 : 0.0;
    for (var i = 0; i < n; i++) {
      final at = Offset(w / 2 + (i - (n - 1) / 2) * step, 220);
      if (!holes.contains(i)) {
        label(c, word[i].toUpperCase(), at, step * .84, _Asia.ink);
        continue;
      }
      // The gap is a red seal.
      final now = i == hole;
      final box = Rect.fromCenter(
          center: at + Offset(now ? dx : 0, 0),
          width: step * .94,
          height: step * 1.12);
      final rr = RRect.fromRectAndRadius(box, const Radius.circular(7));
      final ch = filled[i];
      final col = ch == null || !right && reveal > 0
          ? _Asia.red
          : const Color(0xFF2F7D3B);
      c.drawRRect(rr, _fill(now || ch != null ? col : col.withAlpha(110)));
      c.drawRRect(rr.deflate(4), _line(const Color(0xFFFFFAEC), 2));
      label(c, ch?.toUpperCase() ?? '?', box.center, step * .76,
          const Color(0xFFFFFAEC));
    }
    // A brush stroke for each right word in a row.
    for (var i = 0; i < math.min(streak, 10); i++) {
      final x = w / 2 + (i - (math.min(streak, 10) - 1) / 2) * 24;
      c.drawLine(Offset(x - 4, 322), Offset(x + 3, 300), _line(_Asia.ink, 7));
    }
  }
}

// -------------------------------------------------------------- Andean: dance

/// Arrows come down from the temple: press each on the golden line.
class DanceMini extends StyledMini {
  DanceMini(super.seed, super.ctx);

  static const _keys = ['left', 'down', 'up', 'right'];
  static const _turn = [1, 2, 0, 3]; // each lane's arrow, for [_arrow]
  static const _lineY = 366.0;

  /// The arrows on their way: their lane and when they cross the line.
  final notes = <({int lane, double t})>[];
  final flashes = <({int lane, double at, int kind})>[]; // 0 miss, 1 ok, 2 wow
  double _nextAt = 2;
  int streak = 0;

  double get _fall => big ? 1.5 : 2.3;
  double get window => big ? .15 : .24;
  double get _beat =>
      math.max(big ? .36 : .62, (big ? .56 : .92) - clock * .002);

  @override
  void update(double dt) {
    while (_nextAt < clock + _fall) {
      final lane = rnd.nextInt(4);
      notes.add((lane: lane, t: _nextAt));
      if (big && clock > 25 && rnd.nextInt(5) == 0) {
        // Two at once.
        notes.add((lane: (lane + 1 + rnd.nextInt(3)) % 4, t: _nextAt));
      }
      // Now and then a rest, or for the older ones a quick step.
      final r = rnd.nextInt(6);
      _nextAt += _beat *
          (r == 0
              ? 1.5
              : big && r == 1
                  ? .6
                  : 1);
    }
    while (notes.isNotEmpty && clock - notes.first.t > window) {
      final n = notes.removeAt(0);
      flashes.add((lane: n.lane, at: clock, kind: 0));
      streak = 0;
      add(-5);
    }
    flashes.removeWhere((f) => clock - f.at > .35);
  }

  @override
  void key(String k) {
    final lane = _keys.indexOf(k);
    if (lane < 0) return;
    final i = notes
        .indexWhere((n) => n.lane == lane && (n.t - clock).abs() <= window);
    if (i < 0) {
      streak = 0;
      flashes.add((lane: lane, at: clock, kind: 0));
      add(-5);
      return;
    }
    final off = (notes.removeAt(i).t - clock).abs();
    final wow = off <= window * .4;
    streak++;
    flashes.add((lane: lane, at: clock, kind: wow ? 2 : 1));
    // The slower dance has fewer steps, so each is worth more.
    add((big ? (wow ? 8 : 5) : (wow ? 17 : 12)) + (streak >= 10 ? 1 : 0));
  }

  double _lane(double w) => math.min(104.0, (w - 40) / 4);

  @override
  void backdrop(Canvas c, double w) {
    final all = Rect.fromLTWH(0, 0, w, MiniGame.high);
    c.drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_Inca.plum, _Inca.clay, _Inca.gold]).createShader(all));
    // Stepped temples on both sides.
    for (final s in [-1, 1]) {
      for (var i = 0; i < 7; i++) {
        final half = 190.0 - i * 24;
        final r = Rect.fromLTWH(
            w / 2 + s * w * .37 - half, 392.0 - i * 34, half * 2, 36);
        c.drawRect(
            r,
            _fill(
                i.isEven ? const Color(0xFF7A4A33) : const Color(0xFF915B3E)));
        c.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 5),
            _fill(const Color(0xFFD9A05B)));
      }
      final x = w / 2 + s * w * .37;
      c.drawRect(Rect.fromLTWH(x - 15, 192, 30, 236), _fill(_Inca.dark));
      for (var y = 198.0; y < 428; y += 11) {
        c.drawRect(
            Rect.fromLTWH(x - 12, y, 24, 6), _fill(const Color(0xFFD9A05B)));
      }
      _goldSun(c, Offset(x, 108), 62, 0);
    }
    _band(c, w, MiniGame.high - 34, 34);
    // The carpet the arrows run on.
    final lw = _lane(w);
    final carpet = Rect.fromCenter(
        center: Offset(w / 2, MiniGame.high / 2),
        width: lw * 4,
        height: MiniGame.high);
    c.drawRect(carpet.inflate(9), _fill(_Inca.gold));
    c.drawRect(carpet, _fill(_Inca.dark));
    for (var l = 0; l < 4; l++) {
      final x = carpet.left + l * lw;
      c.drawRect(Rect.fromLTWH(x + 2, 0, lw - 4, MiniGame.high),
          _fill(Color.lerp(_Inca.dark, _Inca.all[l], .22)!));
      for (var y = 28.0; y < 330; y += 72) {
        c.drawPath(_chakana(Offset(x + lw / 2, y), 20),
            _fill(_Inca.all[l].withAlpha(60)));
      }
    }
  }

  @override
  void scene(Canvas c, double w) {
    final lw = _lane(w);
    double mid(int l) => w / 2 + (l - 1.5) * lw;
    final r = math.min(28.0, lw * .32);
    c.drawRect(Rect.fromLTWH(w / 2 - lw * 2, _lineY - 4, lw * 4, 8),
        _fill(_Inca.gold));
    for (var l = 0; l < 4; l++) {
      final at = Offset(mid(l), _lineY);
      c.drawCircle(at, r * 1.5, _fill(_Inca.dark));
      c.drawCircle(at, r * 1.5, _line(_Inca.gold, 4));
      _arrow(c, at, r * .72, _turn[l], const Color(0xFF6B4A3A), _Inca.dark);
    }
    for (final f in flashes) {
      final k = (clock - f.at) / .35;
      final col = const [Color(0xFFFF5A47), Colors.white, _Inca.gold][f.kind];
      c.drawCircle(Offset(mid(f.lane), _lineY), r * (1.5 + k),
          _line(col.withAlpha((255 * (1 - k)).round().clamp(0, 255)), 8));
    }
    for (final n in notes) {
      final y = _lineY - (n.t - clock) / _fall * (_lineY + 40);
      _arrow(c, Offset(mid(n.lane), y), r, _turn[n.lane],
          Color.lerp(_Inca.all[n.lane], Colors.white, .25)!, _Inca.wool);
    }
    if (streak >= 5) {
      _goldSun(c, Offset(52, 50), 44, clock);
      label(c, '×$streak', const Offset(52, 108), 28, Colors.white);
    }
  }
}
