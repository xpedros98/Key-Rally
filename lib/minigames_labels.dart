// Fill in the gaps: a picture with its names missing (the body, its organs,
// a face, the world, the compass) and the names to put back, one by one.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'quiz_bank.dart';

/// A place on a picture that has a name: where it points ([x], [y]) and
/// where its label goes ([tx], [ty]), all as parts of the picture's box.
/// A label can sit outside the box, at the end of a line.
class Spot {
  const Spot(this.key, this.x, this.y, [this.tx, this.ty]);
  final String key;
  final double x, y;
  final double? tx, ty;
}

/// A picture to label: how wide it is for its height, its spots, and
/// whether it is kept for the older class.
class Diagram {
  const Diagram(this.id, this.aspect, this.spots, {this.older = false});
  final String id;
  final double aspect;
  final List<Spot> spots;
  final bool older;
}

const _bodySpots = [
  Spot('head', .5, .06, 1.5, .05),
  Spot('neck', .5, .2, -.5, .17),
  Spot('shoulder', .7, .25, 1.5, .24),
  Spot('elbow', .17, .4, -.5, .4),
  Spot('hand', .88, .54, 1.5, .55),
  Spot('belly', .5, .47, -.5, .62),
  Spot('knee', .62, .76, 1.5, .77),
  Spot('foot', .36, .95, -.5, .93),
];

const _organSpots = [
  Spot('brain', .5, .08, 1.5, .07),
  Spot('lungs', .42, .33, -.5, .3),
  Spot('heart', .53, .37, 1.5, .31),
  Spot('liver', .42, .45, -.5, .46),
  Spot('stomach', .58, .46, 1.5, .47),
  Spot('kidneys', .6, .525, 1.5, .63),
  Spot('gut', .48, .59, -.5, .64),
];

const _faceSpots = [
  Spot('hair', .5, .1, -.3, .08),
  Spot('forehead', .5, .27, 1.3, .2),
  Spot('eyebrow', .35, .38, -.3, .3),
  Spot('eye', .65, .46, 1.3, .44),
  Spot('ear', .13, .52, -.3, .52),
  Spot('nose', .5, .58, 1.3, .63),
  Spot('cheek', .3, .65, -.3, .72),
  Spot('mouth', .5, .74, 1.3, .82),
  Spot('chin', .5, .9, -.3, .92),
];

const _landSpots = [
  Spot('namerica', .222, .26),
  Spot('samerica', .333, .64),
  Spot('europe', .545, .2),
  Spot('africa', .556, .52),
  Spot('asia', .764, .26),
  Spot('oceania', .875, .73),
  Spot('antarctica', .5, .95),
];

const _seaSpots = [
  Spot('pacific', .075, .5),
  Spot('atlantic', .4, .4),
  Spot('indian', .715, .68),
  Spot('arctic', .32, .04),
];

/// Every picture, the easy ones first.
const diagrams = [
  Diagram('body', .5, _bodySpots),
  Diagram('face', 1, _faceSpots),
  Diagram('world', 2, _landSpots),
  Diagram('compass', 1, [
    Spot('north', .5, .05),
    Spot('east', .95, .5),
    Spot('south', .5, .95),
    Spot('west', .05, .5),
  ]),
  Diagram('organs', .5, _organSpots, older: true),
  Diagram('world', 2, [..._landSpots, ..._seaSpots], older: true),
  Diagram(
      'compass',
      1,
      [
        Spot('north', .5, .05),
        Spot('northeast', .83, .17),
        Spot('east', .95, .5),
        Spot('southeast', .83, .83),
        Spot('south', .5, .95),
        Spot('southwest', .17, .83),
        Spot('west', .05, .5),
        Spot('northwest', .17, .17),
      ],
      older: true),
];

/// The names, and the game's own texts.
const labelStrings = <String, Map<String, String>>{
  'ca': {
    'm_labels': 'Omple els buits',
    'h_labels':
        "Al dibuix hi falten els noms! Mira quina part s'assenyala i prem el número del nom que li toca: 1, 2, 3 o 4.",
    'ask': 'Com es diu el que assenyala la fletxa?',
    'done': 'Complet!',
    'd_body': 'El cos',
    'd_face': 'La cara',
    'd_organs': 'Els òrgans',
    'd_world': 'El món',
    'd_compass': 'Els punts cardinals',
    'head': 'cap',
    'neck': 'coll',
    'shoulder': 'espatlla',
    'elbow': 'colze',
    'hand': 'mà',
    'belly': 'panxa',
    'knee': 'genoll',
    'foot': 'peu',
    'brain': 'cervell',
    'lungs': 'pulmons',
    'heart': 'cor',
    'liver': 'fetge',
    'stomach': 'estómac',
    'kidneys': 'ronyons',
    'gut': 'intestins',
    'hair': 'cabells',
    'forehead': 'front',
    'eyebrow': 'cella',
    'eye': 'ull',
    'ear': 'orella',
    'nose': 'nas',
    'cheek': 'galta',
    'mouth': 'boca',
    'chin': 'barbeta',
    'namerica': 'Amèrica del Nord',
    'samerica': 'Amèrica del Sud',
    'europe': 'Europa',
    'africa': 'Àfrica',
    'asia': 'Àsia',
    'oceania': 'Oceania',
    'antarctica': 'Antàrtida',
    'pacific': 'oceà Pacífic',
    'atlantic': 'oceà Atlàntic',
    'indian': 'oceà Índic',
    'arctic': 'oceà Àrtic',
    'north': 'nord',
    'south': 'sud',
    'east': 'est',
    'west': 'oest',
    'northeast': 'nord-est',
    'southeast': 'sud-est',
    'southwest': 'sud-oest',
    'northwest': 'nord-oest',
  },
  'es': {
    'm_labels': 'Rellena los huecos',
    'h_labels':
        '¡Al dibujo le faltan los nombres! Mira qué parte se señala y pulsa el número del nombre que le toca: 1, 2, 3 o 4.',
    'ask': '¿Cómo se llama lo que señala la flecha?',
    'done': '¡Completo!',
    'd_body': 'El cuerpo',
    'd_face': 'La cara',
    'd_organs': 'Los órganos',
    'd_world': 'El mundo',
    'd_compass': 'Los puntos cardinales',
    'head': 'cabeza',
    'neck': 'cuello',
    'shoulder': 'hombro',
    'elbow': 'codo',
    'hand': 'mano',
    'belly': 'barriga',
    'knee': 'rodilla',
    'foot': 'pie',
    'brain': 'cerebro',
    'lungs': 'pulmones',
    'heart': 'corazón',
    'liver': 'hígado',
    'stomach': 'estómago',
    'kidneys': 'riñones',
    'gut': 'intestinos',
    'hair': 'pelo',
    'forehead': 'frente',
    'eyebrow': 'ceja',
    'eye': 'ojo',
    'ear': 'oreja',
    'nose': 'nariz',
    'cheek': 'mejilla',
    'mouth': 'boca',
    'chin': 'barbilla',
    'namerica': 'América del Norte',
    'samerica': 'América del Sur',
    'europe': 'Europa',
    'africa': 'África',
    'asia': 'Asia',
    'oceania': 'Oceanía',
    'antarctica': 'Antártida',
    'pacific': 'océano Pacífico',
    'atlantic': 'océano Atlántico',
    'indian': 'océano Índico',
    'arctic': 'océano Ártico',
    'north': 'norte',
    'south': 'sur',
    'east': 'este',
    'west': 'oeste',
    'northeast': 'noreste',
    'southeast': 'sureste',
    'southwest': 'suroeste',
    'northwest': 'noroeste',
  },
  'en': {
    'm_labels': 'Fill in the gaps',
    'h_labels':
        'The picture has lost its names! See which part is pointed at and press the number of its name: 1, 2, 3 or 4.',
    'ask': 'What is the arrow pointing at?',
    'done': 'Complete!',
    'd_body': 'The body',
    'd_face': 'The face',
    'd_organs': 'The organs',
    'd_world': 'The world',
    'd_compass': 'The compass',
    'head': 'head',
    'neck': 'neck',
    'shoulder': 'shoulder',
    'elbow': 'elbow',
    'hand': 'hand',
    'belly': 'belly',
    'knee': 'knee',
    'foot': 'foot',
    'brain': 'brain',
    'lungs': 'lungs',
    'heart': 'heart',
    'liver': 'liver',
    'stomach': 'stomach',
    'kidneys': 'kidneys',
    'gut': 'intestines',
    'hair': 'hair',
    'forehead': 'forehead',
    'eyebrow': 'eyebrow',
    'eye': 'eye',
    'ear': 'ear',
    'nose': 'nose',
    'cheek': 'cheek',
    'mouth': 'mouth',
    'chin': 'chin',
    'namerica': 'North America',
    'samerica': 'South America',
    'europe': 'Europe',
    'africa': 'Africa',
    'asia': 'Asia',
    'oceania': 'Oceania',
    'antarctica': 'Antarctica',
    'pacific': 'Pacific Ocean',
    'atlantic': 'Atlantic Ocean',
    'indian': 'Indian Ocean',
    'arctic': 'Arctic Ocean',
    'north': 'north',
    'south': 'south',
    'east': 'east',
    'west': 'west',
    'northeast': 'north-east',
    'southeast': 'south-east',
    'southwest': 'south-west',
    'northwest': 'north-west',
  },
};

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

const _skin = Color(0xFFF2C9A0), _skinDark = Color(0xFFD9A273);

/// A child standing, arms a little out. [bare] is for looking inside: pale
/// and with no clothes drawn on.
void paintFigure(Canvas c, Rect b, {bool bare = false}) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  final skin = bare ? const Color(0xFFF7E3CF) : _skin;
  final limb = _s(skin, w * .19);
  final edge = _s(bare ? const Color(0xFFD9BFA6) : _skinDark, w * .23);
  for (final side in [-1.0, 1.0]) {
    double x(double v) => .5 + side * (v - .5);
    final leg = Path()
      ..moveTo(at(x(.6), .58).dx, at(0, .58).dy)
      ..lineTo(at(x(.62), .76).dx, at(0, .76).dy)
      ..lineTo(at(x(.64), .93).dx, at(0, .93).dy);
    final arm = Path()
      ..moveTo(at(x(.7), .26).dx, at(0, .26).dy)
      ..lineTo(at(x(.83), .4).dx, at(0, .4).dy)
      ..lineTo(at(x(.88), .53).dx, at(0, .53).dy);
    c.drawPath(leg, edge);
    c.drawPath(arm, edge..strokeWidth = w * .2);
    c.drawPath(leg, limb);
    c.drawPath(arm, limb..strokeWidth = w * .16);
    limb.strokeWidth = w * .19;
    edge.strokeWidth = w * .23;
    c.drawCircle(at(x(.88), .545), w * .1, _p(skin));
    c.drawOval(
        Rect.fromCenter(
            center: at(x(.66), .955), width: w * .3, height: w * .15),
        _p(bare ? skin : const Color(0xFF3B2A20)));
  }
  final body = RRect.fromRectAndRadius(
      Rect.fromPoints(at(.28, .22), at(.72, .62)), Radius.circular(w * .16));
  c.drawRect(Rect.fromPoints(at(.44, .16), at(.56, .24)), _p(skin));
  c.drawRRect(body, _p(bare ? skin : const Color(0xFF2F7FBF)));
  if (!bare) {
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromPoints(at(.28, .52), at(.72, .66)),
            Radius.circular(w * .1)),
        _p(const Color(0xFFB5442E)));
  }
  c.drawRRect(body, _s(bare ? const Color(0xFFD9BFA6) : Vint.ink, w * .025));
  final head = at(.5, .095);
  c.drawCircle(head, w * .19, _p(skin));
  c.drawCircle(
      head, w * .19, _s(bare ? const Color(0xFFD9BFA6) : Vint.ink, w * .025));
  if (bare) return;
  c.drawArc(Rect.fromCircle(center: head, radius: w * .19), math.pi * 1.05,
      math.pi * .9, false, _s(const Color(0xFF6B4322), w * .09));
  for (final side in [-1.0, 1.0]) {
    c.drawCircle(head + Offset(side * w * .07, 0), w * .022, _p(Vint.ink));
  }
  c.drawArc(
      Rect.fromCenter(
          center: head + Offset(0, w * .05), width: w * .14, height: w * .1),
      .2,
      math.pi - .4,
      false,
      _s(Vint.ink, w * .02));
}

void _organs(Canvas c, Rect b) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  Rect oval(double x, double y, double rw, double rh) =>
      Rect.fromCenter(center: at(x, y), width: w * rw, height: b.height * rh);
  final ink = _s(Vint.ink, w * .014);
  // The brain, with its folds.
  final brain = oval(.5, .085, .28, .1);
  c.drawOval(brain, _p(const Color(0xFFF2A7B8)));
  c.drawOval(brain, ink);
  for (var i = -1; i <= 1; i++) {
    c.drawArc(brain.deflate(w * .03).shift(Offset(i * w * .05, 0)), 3.6, 1.6,
        false, _s(const Color(0xFFC96F86), w * .014));
  }
  // The lungs, either side, and the heart between them.
  for (final x in [.42, .58]) {
    final r = oval(x, .33, .13, .16);
    c.drawOval(r, _p(const Color(0xFFF4B6C2)));
    c.drawOval(r, ink);
  }
  final h = at(.53, .37), q = w * .045;
  final heart = Path()
    ..moveTo(h.dx, h.dy + q * 1.3)
    ..cubicTo(h.dx - q * 2.2, h.dy - q * .2, h.dx - q, h.dy - q * 1.7, h.dx,
        h.dy - q * .5)
    ..cubicTo(h.dx + q, h.dy - q * 1.7, h.dx + q * 2.2, h.dy - q * .2, h.dx,
        h.dy + q * 1.3);
  c.drawPath(heart, _p(const Color(0xFFD12F2F)));
  c.drawPath(heart, ink);
  // The liver and the stomach, side by side.
  final liver = oval(.43, .45, .24, .055);
  c.drawOval(liver, _p(const Color(0xFF8E4B3A)));
  c.drawOval(liver, ink);
  final stomach = oval(.59, .46, .15, .07);
  c.drawOval(stomach, _p(const Color(0xFFF2B07A)));
  c.drawOval(stomach, ink);
  // The intestines: a long tube folded up.
  final gut = RRect.fromRectAndRadius(
      Rect.fromPoints(at(.36, .535), at(.64, .64)), Radius.circular(w * .07));
  c.drawRRect(gut, _p(const Color(0xFFF0D2B4)));
  c.drawRRect(gut, ink);
  final coil = Path()..moveTo(at(.4, .555).dx, at(0, .555).dy);
  for (var i = 0; i < 4; i++) {
    final y = .555 + i * .022;
    coil
      ..lineTo(at(.6, y).dx, at(0, y).dy)
      ..lineTo(at(.6, y + .011).dx, at(0, y + .011).dy)
      ..lineTo(at(.4, y + .011).dx, at(0, y + .011).dy)
      ..lineTo(at(.4, y + .022).dx, at(0, y + .022).dy);
  }
  c.drawPath(coil, _s(const Color(0xFFC79A6B), w * .016));
  // The kidneys, two beans.
  for (final x in [.4, .6]) {
    final r = oval(x, .525, .07, .035);
    c.drawOval(r, _p(const Color(0xFF9B3B50)));
    c.drawOval(r, ink);
  }
}

void _face(Canvas c, Rect b) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  final ink = _s(Vint.ink, w * .012);
  for (final x in [.13, .87]) {
    final ear = Rect.fromCenter(
        center: at(x, .52), width: w * .12, height: b.height * .16);
    c.drawOval(ear, _p(_skin));
    c.drawOval(ear, ink);
    c.drawOval(ear.deflate(w * .03), _s(_skinDark, w * .01));
  }
  final head = Rect.fromCenter(
      center: at(.5, .53), width: w * .72, height: b.height * .84);
  c.drawOval(head, _p(_skin));
  c.save();
  c.clipPath(Path()..addOval(head.inflate(w * .03)));
  c.drawOval(
      Rect.fromCenter(
          center: at(.5, .1), width: w * .86, height: b.height * .34),
      _p(const Color(0xFF6B4322)));
  c.restore();
  c.drawOval(head, ink);
  for (final x in [.35, .65]) {
    c.drawArc(
        Rect.fromCenter(
            center: at(x, .4), width: w * .16, height: b.height * .06),
        math.pi * 1.1,
        math.pi * .8,
        false,
        _s(const Color(0xFF6B4322), w * .022));
    final eye = Rect.fromCenter(
        center: at(x, .46), width: w * .13, height: b.height * .07);
    c.drawOval(eye, _p(Colors.white));
    c.drawOval(eye, ink);
    c.drawCircle(at(x, .46), w * .028, _p(const Color(0xFF2F5F7F)));
    c.drawCircle(at(x, .46), w * .012, _p(Vint.ink));
    c.drawCircle(
        at(x < .5 ? .3 : .7, .65), w * .055, _p(const Color(0x55E0705A)));
  }
  c.drawPath(
      Path()
        ..moveTo(at(.5, .5).dx, at(0, .5).dy)
        ..lineTo(at(.46, .6).dx, at(0, .6).dy)
        ..lineTo(at(.53, .6).dx, at(0, .6).dy),
      _s(_skinDark, w * .018));
  c.drawArc(
      Rect.fromCenter(
          center: at(.5, .71), width: w * .26, height: b.height * .12),
      .25,
      math.pi - .5,
      false,
      _s(const Color(0xFFB5442E), w * .025));
}

void _compass(Canvas c, Rect b) {
  final o = b.center, r = b.shortestSide * .36;
  c.drawCircle(o, r * 1.06, _p(const Color(0xFFF3D9A4)));
  c.drawCircle(o, r * 1.06, _s(Vint.ink, 3));
  c.drawCircle(o, r * .8, _p(Vint.paperLight));
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4 - math.pi / 2;
    final long = i.isEven ? r : r * .55;
    final tip = o + Offset(math.cos(a), math.sin(a)) * long;
    for (final side in [-1.0, 1.0]) {
      final b0 = o +
          Offset(math.cos(a + side * 1.2), math.sin(a + side * 1.2)) * r * .16;
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy)
            ..lineTo(b0.dx, b0.dy)
            ..lineTo(tip.dx, tip.dy)
            ..close(),
          _p(side < 0
              ? (i == 0 ? Vint.red : Vint.blue)
              : (i == 0 ? const Color(0xFF7A2A1C) : const Color(0xFF1F4460))));
    }
  }
  c.drawCircle(o, r * .08, _p(Vint.mustard));
}

/// Paints picture [id] in [box].
void paintDiagram(Canvas c, String id, Rect box) {
  switch (id) {
    case 'body':
      paintFigure(c, box);
    case 'organs':
      paintFigure(c, box, bare: true);
      _organs(c, box);
    case 'face':
      _face(c, box);
    case 'world':
      paintWorld(c, box, -1);
    default:
      _compass(c, box);
  }
}

/// Fill in the gaps: one name at a time, out of four.
class LabelsMini extends MiniGame {
  LabelsMini(super.seed, super.ctx) {
    _order = [
      for (var i = 0; i < diagrams.length; i++)
        if (diagrams[i].older == ctx.older) i
    ]..shuffle(rnd);
    _open();
  }

  late final List<int> _order;
  int _turn = 0;
  late Diagram diagram;
  List<int> _todo = []; // the spots still without a name, in the order asked
  final filled = <int>{};
  List<int> options = []; // spots whose names are on offer
  final _tried = <int>{}; // options already found wrong
  int streak = 0, done = 0;
  double _good = 0, _bad = 0, _whole = 0;
  int _badAt = -1;
  List<Rect> _cards = [];

  String say(String key) =>
      (labelStrings[ctx.lang] ?? labelStrings['ca']!)[key] ?? key;

  /// The spot being asked about, or -1 between one picture and the next.
  int get asked => _todo.isEmpty ? -1 : _todo.first;

  /// Which of [options] is the right one.
  int get answer => options.indexOf(asked);

  void _open() {
    diagram = diagrams[_order[_turn % _order.length]];
    _turn++;
    filled.clear();
    _todo = List.generate(diagram.spots.length, (i) => i)..shuffle(rnd);
    _offer();
  }

  void _offer() {
    _tried.clear();
    if (_todo.isEmpty) return;
    final others = [
      for (var i = 0; i < diagram.spots.length; i++)
        if (i != asked) i
    ]..shuffle(rnd);
    options = [asked, ...others.take(3)]..shuffle(rnd);
  }

  void choose(int i) {
    if (i < 0 || i >= options.length || asked < 0 || _tried.contains(i)) return;
    if (options[i] != asked) {
      streak = 0;
      _tried.add(i);
      _bad = .45;
      _badAt = i;
      add(-10);
      return;
    }
    // More for a first try, and for several right in a row.
    add((_tried.isEmpty ? 30 : 12) + math.min(streak, 5) * 4);
    if (_tried.isEmpty) streak++;
    filled.add(asked);
    _todo.removeAt(0);
    _good = .35;
    if (_todo.isEmpty) {
      done++;
      add(40);
      _whole = .9; // a look at it whole, and on to the next
    } else {
      _offer();
    }
  }

  @override
  void update(double dt) {
    _good = math.max(0, _good - dt);
    _bad = math.max(0, _bad - dt);
    if (_whole > 0) {
      _whole -= dt;
      if (_whole <= 0) _open();
    }
  }

  @override
  void key(String k) {
    final n = int.tryParse(k);
    if (n != null) choose(n - 1);
  }

  @override
  void pointer(String kind, Offset at) {
    if (kind != 'down') return;
    for (var i = 0; i < _cards.length; i++) {
      if (_cards[i].contains(at)) choose(i);
    }
  }

  void _tag(Canvas c, Offset at, String text, Color fill, Color ink,
      {double width = 118}) {
    final r = Rect.fromCenter(center: at, width: width, height: 26);
    card(c, r, fill, radius: 13, edge: 2, drop: 2);
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              fontFamily: 'Rubik',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ink)),
      textDirection: TextDirection.ltr,
    )..layout();
    final k = math.min(1.0, (width - 12) / tp.width);
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(k);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
    tp.dispose();
  }

  @override
  void draw(Canvas c, double w) {
    const h = MiniGame.high;
    paintPaper(c, Size(w, h));
    final wide = w > 640;
    final area = wide
        ? Rect.fromLTWH(10, 54, w * .64 - 20, h - 64)
        : Rect.fromLTWH(10, 54, w - 20, h - 190);
    label(c, say('d_${diagram.id}'), Offset(area.center.dx, 18), 26, Vint.red);
    label(c, say(_whole > 0 ? 'done' : 'ask'), Offset(area.center.dx, 42), 16,
        _whole > 0 ? Vint.green : Vint.inkSoft,
        font: 'Rubik', weight: FontWeight.w600);

    // The picture, with room at its sides for the names that go outside it.
    final out = diagram.spots.any((s) => s.tx != null);
    final side = out ? 150.0 : 8.0;
    final bh = math.max(40.0,
        math.min(area.height - 8, (area.width - side * 2) / diagram.aspect));
    final box = Rect.fromCenter(
        center: area.center, width: bh * diagram.aspect, height: bh);
    paintDiagram(c, diagram.id, box);
    Offset on(double x, double y) =>
        Offset(box.left + x * box.width, box.top + y * box.height);
    for (var i = 0; i < diagram.spots.length; i++) {
      final s = diagram.spots[i];
      final point = on(s.x, s.y);
      final now = i == asked && _whole <= 0;
      final has = filled.contains(i);
      // Where its name goes: at the end of a line, or on the spot itself.
      final tag = s.tx == null
          ? point
          : Offset(s.tx! < .5 ? box.left - side * .52 : box.right + side * .52,
              box.top + s.ty! * box.height);
      if (s.tx != null) {
        c.drawLine(
            point, tag, _s(now ? Vint.red : Vint.inkSoft, now ? 3 : 1.6));
        c.drawCircle(point, now ? 6 : 4, _p(now ? Vint.red : Vint.ink));
      }
      if (now) {
        // The one being asked for: it beats, so the eye goes to it.
        final beat = 1 + .12 * math.sin(clock * 7);
        c.drawCircle(point, 15 * beat, _s(Vint.red, 3.5));
        _tag(c, tag, '?', Vint.mustard, Vint.ink, width: 62 * beat);
      } else if (has) {
        _tag(c, tag, say(s.key), const Color(0xFFCDE4B5), Vint.ink);
      } else {
        _tag(c, tag, '', Vint.paperLight, Vint.ink, width: 62);
      }
    }

    // The names on offer, each with its number.
    final n = options.length;
    final panel = wide
        ? Rect.fromLTWH(w * .64, 60, w * .36 - 14, h - 80)
        : Rect.fromLTWH(10, h - 132, w - 20, 126);
    final cols = wide ? 1 : 2;
    final rows = (n / cols).ceil();
    final cw = (panel.width - (cols - 1) * 10) / cols;
    final ch = math.min(74.0, (panel.height - (rows - 1) * 12) / rows);
    _cards = [];
    for (var i = 0; i < n; i++) {
      final wrong = _tried.contains(i);
      final shake = _bad > 0 && i == _badAt ? math.sin(clock * 40) * 5 : 0.0;
      final r = Rect.fromLTWH(panel.left + (i % cols) * (cw + 10) + shake,
          panel.top + (i ~/ cols) * (ch + 12), cw, ch);
      _cards.add(r);
      if (_whole > 0) continue;
      card(c, r, wrong ? const Color(0xFFE9C9BE) : Vint.paperLight, radius: 14);
      final dot = r.centerLeft + Offset(ch * .5, 0);
      c.drawCircle(dot, ch * .3, _p(wrong ? Vint.inkSoft : Vint.blue));
      label(c, '${i + 1}', dot, ch * .36, Vint.paperLight);
      final tp = TextPainter(
        text: TextSpan(
            text: say(diagram.spots[options[i]].key),
            style: TextStyle(
                fontFamily: 'Lilita',
                fontSize: math.min(28, ch * .42),
                color: wrong ? Vint.inkSoft : Vint.ink,
                decoration: wrong ? TextDecoration.lineThrough : null)),
        textDirection: TextDirection.ltr,
      )..layout();
      final room = r.width - ch - 14;
      final k = math.min(1.0, room / tp.width);
      c.save();
      c.translate(r.left + ch + room / 2, r.center.dy);
      c.scale(k);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
      tp.dispose();
    }
    if (_good > 0) {
      c.drawRect(Rect.fromLTWH(0, 0, w, h),
          _p(const Color(0xFF6B8E4E).withAlpha((70 * _good / .35).round())));
    }
  }
}
