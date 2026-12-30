// Let off steam: a desk with a computer, a lamp, a mug, a plant, books, a
// clock and a picture, nine tools to wreck them with and one to mend them. The numbers pick the tool, as on a belt; the mouse uses it.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const smashStrings = <String, Map<String, String>>{
  'ca': {
    'm_smash': 'Destrossa-ho tot',
    'h_smash':
        "Un escriptori sencer per destrossar! Tria l'eina amb els números (1 a 9 i 0) i fes-la servir amb el ratolí. Amb el 0, la clau anglesa, l'arregles.",
    'smash1': 'Martell',
    'smash2': 'Foc',
    'smash3': 'Pintura',
    'smash4': 'Llamp',
    'smash5': 'Aigua',
    'smash6': 'Làser',
    'smash7': 'Bomba',
    'smash8': 'Virus',
    'smash9': 'Gel',
    'smash10': 'Clau anglesa: arregla',
    'smashhow': 'Números 1-9 i 0: eina · Ratolí: fes-la servir',
    'smashkeys': "L'eina es canvia amb els números del teclat",
  },
  'es': {
    'm_smash': 'Destrózalo todo',
    'h_smash':
        '¡Un escritorio entero para destrozar! Elige la herramienta con los números (1 a 9 y 0) y úsala con el ratón. Con el 0, la llave inglesa, lo arreglas.',
    'smash1': 'Martillo',
    'smash2': 'Fuego',
    'smash3': 'Pintura',
    'smash4': 'Rayo',
    'smash5': 'Agua',
    'smash6': 'Láser',
    'smash7': 'Bomba',
    'smash8': 'Virus',
    'smash9': 'Hielo',
    'smash10': 'Llave inglesa: arregla',
    'smashhow': 'Números 1-9 y 0: herramienta · Ratón: úsala',
    'smashkeys': "La herramienta se cambia con los números del teclado",
  },
  'en': {
    'm_smash': 'Wreck it all',
    'h_smash':
        'A whole desk to wreck! Pick a tool with the numbers (1 to 9 and 0) and use it with the mouse. With 0, the spanner, you mend it.',
    'smash1': 'Hammer',
    'smash2': 'Fire',
    'smash3': 'Paint',
    'smash4': 'Lightning',
    'smash5': 'Water',
    'smash6': 'Laser',
    'smash7': 'Bomb',
    'smash8': 'Virus',
    'smash9': 'Ice',
    'smash10': 'Spanner: mends it',
    'smashhow': 'Numbers 1-9 and 0: tool · Mouse: use it',
    'smashkeys': "Change the tool with the number keys",
  },
};

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Something left behind. [kind]: 0 a crack in glass, 1 soot on the wall, 2 splat,
/// 3 a glitch, 4 frost, 6 a hole, 7 the great hole a bomb leaves.
typedef _Mark = ({
  int kind,
  Offset at,
  double size,
  int seed,
  Color colour,
  double born
});

/// Something on the desk or on the wall that can be knocked about.
class _Thing {
  _Thing(this.id, this.home, this.size, {this.wall = false});
  final String id;
  final Offset home; // its middle, where it belongs
  final Size size;
  final bool wall; // hangs on the wall: knocked off, it falls on the desk
  Offset off = Offset.zero, v = Offset.zero;
  double turn = 0, spin = 0;
  int harm = 0;
  bool loose = false, mending = false;

  /// How far it has burnt (at 1 there is nothing left but ash), how much
  /// ash lies under it and where, and how frozen it is.
  double burn = 0, ash = 0, ashX = 0, ice = 0;
  bool lit = false; // burning by itself
  bool get gone => burn >= 1;

  /// How fast it burns, and how far: paper goes in no time, the metal of
  /// the lamp and the china of the mug only go black.
  double get burns => switch (id) {
        'books' => .36,
        'plant' => .28,
        'frame' => .22,
        'clock' => .13,
        'lamp' => .12,
        _ => .1,
      };
  double get most => id == 'lamp' || id == 'mug' ? .3 : 1;

  Offset get at => home + off;
  Rect get box =>
      Rect.fromCenter(center: at, width: size.width, height: size.height);
}

class SmashMini extends MiniGame {
  SmashMini(super.seed, super.ctx);

  int tool = 0;
  bool _down = false;
  Offset _at = const Offset(-99, -99);
  Offset _last = const Offset(-99, -99);
  final _marks = <_Mark>[];
  final _flames = <({Offset at, double born, double life})>[];
  final _bits =
      <({Offset at, Offset v, double born, Color colour, double size})>[];
  final _bolts = <({List<Offset> pts, double born})>[];
  final _smoke = <({Offset at, double born, bool steam})>[];
  final _drops = <({Offset from, Offset to, double born})>[];

  /// Paint on its way from the gun, and the colour loaded for the next
  /// shot.
  final _shots = <({Offset from, Offset to, Color colour, double born})>[];
  Color _load = _paints[0];
  final _rings = <({Offset at, double born})>[];
  final _drips = <({Offset at, double born, double len})>[];

  /// Water thrown up where the jet lands, and beads left sitting there.
  final _splash = <({Offset at, Offset v, double born, double size})>[];
  final _beads = <({Offset at, double born, double size})>[];

  /// Bombs going off, no two alike.
  final _blasts = <({Offset at, double born, int seed})>[];

  /// Flakes of ash on their way down.
  final _ash = <({Offset at, double born, double sway, double size})>[];

  /// The shape of each patch of frost, by its seed, a unit across.
  final _frost = <int, ({Path patch, Path fern})>{};

  /// What the laser has burnt: lines, each point with when it was made.
  final _cuts = <List<({Offset p, double t})>>[];
  final _things = <_Thing>[];
  final _keysGone = <int>{};
  double _shake = 0, _flash = 0, _earn = 0, _note = 0, _puff = 0;
  double _w = 0;
  int _screen = 0; // blows the screen has taken

  static const _paints = [
    Color(0xFFE0483A),
    Color(0xFF3565C9),
    Color(0xFFF0B429),
    Color(0xFF2F9E6B),
    Color(0xFF7B4FD6),
    Color(0xFFE2457D),
  ];
  static const _most = 260, tools = 10, _desk = 300.0, _flight = .16;
  double _budget = 6; // points that may still be earned: it refills slowly

  String _t(String k) =>
      (smashStrings[ctx.lang] ?? smashStrings['ca']!)[k] ?? k;

  /// The computer's screen, inside its frame.
  Rect get _sheet {
    final wide = (_w - 320).clamp(240.0, 420.0);
    return Rect.fromCenter(
        center: Offset(_w / 2, 142), width: wide, height: 196);
  }

  Rect get _keys => Rect.fromCenter(
      center: Offset(_w / 2, 326), width: math.min(_w - 60, 280), height: 30);

  /// The laser pointer and the guns (water, paint, fire) are held just
  /// beside the mouse, aimed at it: which way they lie from there, and
  /// the tip, where the beam or the jet comes out.
  Offset get _hold => Offset(_at.dx > _w - 100 ? -.77 : .77, .64);
  Offset get _gun => _at + _hold * 56;
  double _fired = 0; // when the button went down

  /// Everything in its place, for a sheet [w] wide: what does not fit on
  /// a narrow one is left out.
  void _lay(double w) {
    _w = w;
    _things.clear();
    final s = _sheet;
    Offset onDesk(double x, double tall) => Offset(x, _desk + 6 - tall / 2);
    _things.add(_Thing(
        'clock', Offset(math.max(44, s.left / 2 - 30), 70), const Size(64, 64),
        wall: true));
    _things.add(_Thing(
        'frame',
        Offset(math.min(w - 54, (s.right + w) / 2 + 30), 76),
        const Size(84, 64),
        wall: true));
    if (w >= 560) {
      _things
          .add(_Thing('lamp', onDesk(s.left - 62, 130), const Size(70, 130)));
      _things.add(_Thing('mug', onDesk(s.right + 44, 44), const Size(44, 44)));
    }
    if (w >= 760) {
      _things
          .add(_Thing('plant', onDesk(s.left - 150, 96), const Size(64, 96)));
      _things
          .add(_Thing('books', onDesk(s.right + 128, 50), const Size(86, 50)));
    }
  }

  /// A few points for every bit of wrecking, never faster than a steady
  /// trickle: this one is for fun, not for the board.
  void _reward(double n) {
    n = math.min(n, _budget);
    _budget -= n;
    _earn += n;
    if (_earn >= 1) {
      final whole = _earn.floor();
      _earn -= whole;
      score += whole;
    }
  }

  void _mark(int kind, Offset at, double size, [Color colour = Colors.black]) {
    _marks.add((
      kind: kind,
      at: at,
      size: size,
      seed: rnd.nextInt(1 << 20),
      colour: colour,
      born: clock
    ));
    if (_marks.length > _most) _marks.removeAt(0);
  }

  /// What fire blackens evenly instead of leaving a blot on it: the desk,
  /// the keyboard and the frame of the screen, each from 0 to 1.
  final _singe = <String, double>{};

  /// Which of those is at [at], if any: the rest is wall.
  String? _part(Offset at) => _keys.inflate(6).contains(at)
      ? 'keys'
      : _sheet.inflate(12).contains(at)
          ? 'frame'
          : at.dy >= _desk
              ? 'desk'
              : null;

  /// Something hot at [at]: soot on the wall, behind everything, or what
  /// is there goes a little darker all over.
  void _scorch(Offset at, double size) {
    final part = _part(at);
    // Charred where the fire was, and the whole of it a touch darker.
    _mark(1, at, size);
    if (part != null) {
      _singe[part] = math.min(1, (_singe[part] ?? 0) + size / 1000);
    }
  }

  /// Soft black and a warm brown edge, each made once on a circle of
  /// radius one and stretched to wherever it is wanted.
  static final _coal = Paint()
    ..shader = const RadialGradient(
            colors: [Color(0xE00E0B09), Color(0x8A14100C), Color(0x0014100C)],
            stops: [.15, .55, 1])
        .createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
  static final _singed = Paint()
    ..shader = const RadialGradient(
            colors: [Color(0x804A2E18), Color(0x4D4A2E18), Color(0x004A2E18)],
            stops: [.4, .7, 1])
        .createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

  /// What fire leaves at [m] on [part] (the wall if none): a browned
  /// edge and a cloud of black with no clean outline and, on top, what
  /// burning does to each thing. Wood cracks into scales with ash round
  /// them, paint blisters and peels off the plaster, plastic bubbles and
  /// runs, glass crazes. The cracks glow for a few seconds and go out.
  /// [flat] squashes it on what lies down.
  void _char(Canvas c, _Mark m, double flat, String? part) {
    final r = math.Random(m.seed);
    final k = m.size;
    Offset round(double a, double d) =>
        m.at + Offset(math.cos(a), math.sin(a) * flat) * d;
    void puff(Offset at, double rx, double ry, Paint p) {
      c.save();
      c.translate(at.dx, at.dy);
      c.scale(rx, ry);
      c.drawCircle(Offset.zero, 1, p);
      c.restore();
    }

    final glass = part == 'frame' && _sheet.contains(m.at);
    puff(m.at, k * 1.45, k * 1.45 * flat, _singed);
    puff(m.at, k * .78, k * .78 * flat, _coal);
    for (var i = 0; i < 5; i++) {
      final wide = k * (.32 + r.nextDouble() * .3);
      puff(round(r.nextDouble() * math.pi * 2, k * (.3 + r.nextDouble() * .4)),
          wide, wide * flat, _coal);
    }
    if (part == null || part == 'frame') {
      // Soot goes up.
      for (var i = 0; i < 3; i++) {
        final dx = (r.nextDouble() - .5) * k * 1.1;
        final tall = k * (.8 + r.nextDouble() * .9);
        puff(m.at + Offset(dx, -tall * .55), k * (.16 + r.nextDouble() * .12),
            tall, _coal);
      }
    }
    // The fine work goes on one mark in two: they overlap, and all of it
    // on every one would be a scribble.
    if (m.seed.isOdd) return;
    final glow = (1 - (clock - m.born) / 5).clamp(0.0, 1.0);

    // Cracks from the middle, each with kinks and now and then a branch.
    final cracks = Path();
    final n = part == 'desk' ? 6 : 4;
    for (var i = 0; i < n; i++) {
      var a = i * math.pi * 2 / n + r.nextDouble() * .9;
      var d = k * .08;
      var at = round(a, d);
      cracks.moveTo(at.dx, at.dy);
      for (var j = 0; j < 3; j++) {
        a += r.nextDouble() * .9 - .45;
        d += k * (.16 + r.nextDouble() * .14);
        at = round(a, d);
        cracks.lineTo(at.dx, at.dy);
        if (j == 1 && r.nextBool()) {
          final twig = round(a + .8, d + k * .16);
          cracks
            ..lineTo(twig.dx, twig.dy)
            ..moveTo(at.dx, at.dy);
        }
      }
    }
    if (part == 'desk') {
      // Along the grain it burns deeper.
      for (var i = 0; i < 3; i++) {
        final y = m.at.dy + (r.nextDouble() - .5) * k * flat * 1.1;
        final x = m.at.dx + (r.nextDouble() - .5) * k * .6;
        final long = k * (.5 + r.nextDouble() * .5);
        c.drawLine(Offset(x - long, y), Offset(x + long, y + 1.5),
            _s(const Color(0x70120C07), 1.6));
      }
    }
    if (glow > 0) {
      c.drawPath(
          cracks,
          _s(
              const Color(0xFFFF8A2A).withAlpha(
                  (230 * glow * (.7 + .3 * math.sin(clock * 9 + m.seed)))
                      .round()),
              3)
            ..blendMode = BlendMode.plus);
    }
    if (glass) {
      // Glass crazes with the heat: fine pale lines, no char.
      c.drawPath(
          cracks.shift(const Offset(.8, .8)), _s(const Color(0x88FFFFFF), 1));
      c.drawPath(cracks, _s(const Color(0xB014181C), .9));
      return;
    }
    c.drawPath(cracks, _s(const Color(0xE60A0806), 1.2));

    void bubble(Offset at, double size) {
      final box = Rect.fromCircle(center: at, radius: size);
      c.drawCircle(at, size, _p(const Color(0x30FFFFFF)));
      c.drawArc(box, -.4, 2.4, false, _s(const Color(0xA60E0A07), 1.2));
      c.drawArc(box, 2.8, 1.6, false, _s(const Color(0x8CFFFFFF), 1));
    }

    switch (part) {
      case null:
        // Paint blisters, and flakes of it peel off the plaster.
        for (var i = 0; i < 4; i++) {
          bubble(
              round(r.nextDouble() * math.pi * 2,
                  k * (.35 + r.nextDouble() * .7)),
              1.8 + r.nextDouble() * 3.2);
        }
        for (var i = 0; i < 2; i++) {
          final at = round(
              r.nextDouble() * math.pi * 2, k * (.3 + r.nextDouble() * .5));
          final size = k * (.1 + r.nextDouble() * .1);
          final turn = r.nextDouble() * 3;
          final flake = Path()
            ..addPolygon([
              for (var j = 0; j < 5; j++)
                at +
                    Offset.fromDirection(turn + j * math.pi * .4,
                        size * (.6 + r.nextDouble() * .6)),
            ], true);
          c.drawPath(flake, _p(const Color(0xFFD9D0C2)));
          c.drawPath(flake, _s(const Color(0x99120C07), 1));
          // The curl of paint still hanging from it.
          c.drawArc(
              Rect.fromCircle(center: at + Offset(0, size), radius: size * .7),
              .3,
              2.4,
              false,
              _s(const Color(0xFF5E7785), 1.6));
        }
      case 'desk' || 'keys':
        // Ash, pale, where it burnt out.
        for (var i = 0; i < 7; i++) {
          final at = round(
              r.nextDouble() * math.pi * 2, k * (.55 + r.nextDouble() * .7));
          c.drawOval(
              Rect.fromCenter(
                  center: at,
                  width: 2.5 + r.nextDouble() * 3.5,
                  height: 1.2 + r.nextDouble() * 1.4),
              _p(const Color(0xB8C4BDB0)));
        }
      default:
        // Plastic bubbles, and runs.
        for (var i = 0; i < 3; i++) {
          bubble(
              round(
                  r.nextDouble() * math.pi * 2, k * (.3 + r.nextDouble() * .6)),
              1.6 + r.nextDouble() * 2.6);
        }
        for (var i = 0; i < 2; i++) {
          final from = m.at + Offset((r.nextDouble() - .5) * k, k * .2);
          final to = from + Offset(0, k * (.5 + r.nextDouble() * .7));
          c.drawLine(from, to, _s(const Color(0xF216181C), 4.5));
          c.drawCircle(to, 3.6, _p(const Color(0xF216181C)));
          c.drawLine(from + const Offset(-1.2, 2), to + const Offset(-1.2, -1),
              _s(const Color(0x59FFFFFF), 1));
        }
    }
    // Sparks still alight, for a moment.
    if (glow > 0) {
      for (var i = 0; i < 4; i++) {
        final at =
            round(r.nextDouble() * math.pi * 2, k * (.2 + r.nextDouble() * .7));
        final lit = glow * (.5 + .5 * math.sin(clock * 13 + i * 2.1 + m.seed));
        c.drawCircle(
            at,
            1.2 + lit,
            _p(const Color(0xFFFFB03A).withAlpha((255 * lit).round()))
              ..blendMode = BlendMode.plus);
      }
    }
  }

  /// Everything charred on [part], kept inside [clip] and all on one
  /// layer, so that however much there is what is under still shows.
  void _chars(Canvas c, String? part, RRect clip, double flat, int most) {
    if (!_marks.any((m) => m.kind == 1)) return;
    c.save();
    c.clipRRect(clip);
    c.saveLayer(clip.outerRect, _p(Color.fromARGB(most, 0, 0, 0)));
    for (final m in _marks) {
      if (m.kind == 1 && _part(m.at) == part) {
        _char(c, m, flat, part);
      }
    }
    c.restore();
    c.restore();
  }

  /// The darkness over [part], at most [most] of it.
  Paint _soot(String part, double most) => _p(const Color(0xFF14100C)
      .withAlpha((255 * most * (_singe[part] ?? 0)).round()));

  void _burst(Offset at, int n, Color colour, double power, [double size = 4]) {
    for (var i = 0; i < n; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final v = power * (.4 + rnd.nextDouble());
      _bits.add((
        at: at,
        v: Offset(math.cos(a), math.sin(a) - .6) * v,
        born: clock,
        colour: colour,
        size: size * (.6 + rnd.nextDouble() * .8)
      ));
    }
    if (_bits.length > 240) _bits.removeRange(0, _bits.length - 240);
  }

  _Thing? _thingAt(Offset at) {
    for (final t in _things.reversed) {
      if (!t.gone && t.box.inflate(4).contains(at)) return t;
    }
    return null;
  }

  bool _glass(Offset at) =>
      _sheet.contains(at) ||
      _things.any((t) =>
          (t.id == 'clock' || t.id == 'frame') &&
          !t.loose &&
          !t.gone &&
          t.off == Offset.zero &&
          t.box.contains(at));

  /// A blow to [t]: it is the worse for it, and off it goes.
  void _knock(_Thing t, Offset push, [int harm = 1]) {
    if (t.ice >= .5) {
      // Frozen through: the ice goes to splinters, and it with them.
      harm++;
      _burst(t.at, 18, const Color(0xFFD6F1FF), 280, 6);
      _burst(t.at, 8, Colors.white, 200, 3);
    }
    t.ice = 0;
    t.harm = math.min(3, t.harm + harm);
    t.loose = true;
    t.mending = false;
    t.v = push;
    t.spin = (rnd.nextDouble() - .5) * 14;
    _burst(t.at, 6, _dust(t), 170);
    if (t.id == 'mug' && t.harm == 1) {
      // The coffee goes everywhere.
      _mark(2, Offset(t.at.dx, _desk + 14), 26, const Color(0xFF5A3A22));
    }
  }

  Color _dust(_Thing t) => switch (t.id) {
        'plant' => const Color(0xFF4F9E4A),
        'books' => const Color(0xFFF4EEDD),
        'mug' => const Color(0xFFF4F1EA),
        'lamp' => const Color(0xFFE9B949),
        _ => const Color(0xFFDDE6EA),
      };

  /// A blow at [at] that is not on a thing: glass cracks, a key or two
  /// jump off the keyboard, anything else gets a hole.
  void _blow(Offset at, double size) {
    if (_keys.inflate(4).contains(at)) {
      for (var i = 0; i < 54; i++) {
        if ((_keyAt(i).center - at).distance < size * .45 && _keysGone.add(i)) {
          _burst(_keyAt(i).center, 1, const Color(0xFF8E99A3), 260, 7);
        }
      }
      return;
    }
    if (_glass(at)) {
      if (_sheet.contains(at)) _screen++;
      _mark(0, at, size);
      _burst(at, 10, const Color(0xFFDDE6EA), 200, 3.5);
    } else if (at.dy < MiniGame.high - 70) {
      _mark(6, at, size * .6);
      _burst(at, 7, const Color(0xFFCFC6B6), 170, 3);
    }
  }

  Rect _keyAt(int i) {
    final k = _keys;
    final col = i % 18, row = i ~/ 18;
    final kw = (k.width - 12) / 18;
    return Rect.fromLTWH(k.left + 6 + col * kw, k.top + 4 + row * 8, kw - 2, 6);
  }

  /// The tool, used at [at]: [first] on the click, not while dragging.
  void _use(Offset at, bool first) {
    if (at.dy > MiniGame.high - 68) return; // the belt
    final thing = _thingAt(at);
    switch (tool) {
      case 0: // hammer: breaks what it hits, and sends it flying
        if (!first) return;
        if (thing != null) {
          _knock(
              thing,
              Offset((rnd.nextDouble() - .5) * 320,
                  -240 - rnd.nextDouble() * 120));
        } else {
          _blow(at, 50 + rnd.nextDouble() * 40);
        }
        _shake = .25;
        _reward(3);
      case 1: // fire: flames that blacken things and the wall
        if (!first && (at - _last).distance < 14) return;
        _flames.add((at: at, born: clock, life: 1.8 + rnd.nextDouble()));
        if (_flames.length > 70) _flames.removeAt(0);
        _scorch(at, 22 + rnd.nextDouble() * 16);
        if (thing != null) thing.harm = math.max(thing.harm, 1);
        _reward(1);
      case 2: // paint: a big splat, another colour every time
        if (!first && (at - _last).distance < 46) return;
        final colour = _load;
        _load = _paints[rnd.nextInt(_paints.length)];
        _shots.add((from: _gun, to: at, colour: colour, born: clock));
        _mark(2, at, 30 + rnd.nextDouble() * 30, colour);
        _burst(at, 6, colour, 150);
        _reward(2);
      case 3: // lightning: down from the top, and a flash
        if (!first) return;
        final pts = <Offset>[Offset(at.dx + rnd.nextDouble() * 80 - 40, 0)];
        while (pts.last.dy < at.dy - 30) {
          pts.add(Offset(
              pts.last.dx +
                  (at.dx - pts.last.dx) * .3 +
                  rnd.nextDouble() * 50 -
                  25,
              pts.last.dy + 22 + rnd.nextDouble() * 22));
        }
        pts.add(at);
        _bolts.add((pts: pts, born: clock));
        _scorch(at, 40);
        if (thing != null) {
          _knock(thing, Offset((rnd.nextDouble() - .5) * 200, -200), 2);
        } else {
          _blow(at, 60);
        }
        _burst(at, 14, const Color(0xFFFFF3B0), 260);
        _flash = .25;
        _shake = .35;
        _reward(4);
      case 4: // water: a jet from the gun, as long as the button is down
        _drops.add((
          from: _gun,
          to: at +
              Offset(rnd.nextDouble() * 24 - 12, rnd.nextDouble() * 24 - 12),
          born: clock
        ));
        if (_drops.length > 90) _drops.removeAt(0);
      case 5: // laser: burns a line wherever it goes
        if (first || _cuts.isEmpty) _cuts.add([]);
        final line = _cuts.last;
        if (line.isEmpty || (line.last.p - at).distance > 3) {
          line.add((p: at, t: clock));
          _reward(.3);
          if (rnd.nextInt(3) == 0) {
            _burst(at, 1, const Color(0xFFFFD0A0), 160, 2);
          }
          if (thing != null && rnd.nextInt(14) == 0) {
            thing.harm = math.min(3, thing.harm + 1);
          }
        }
        var n = 0;
        for (final l in _cuts) {
          n += l.length;
        }
        if (n > 1400) _cuts.removeAt(0);
      case 6: // bomb: a big bang that throws everything about
        if (!first) return;
        // Against the wall, the desk or the screen it goes right through;
        // on a thing or on the keyboard, those take it.
        final through = thing == null && !_keys.inflate(6).contains(at);
        if (through) {
          _mark(7, at, 52 + rnd.nextDouble() * 16);
        } else {
          _scorch(at, 90);
        }
        for (var i = 0; i < 3; i++) {
          final a = rnd.nextDouble() * math.pi * 2;
          final d =
              through ? 75 + rnd.nextDouble() * 25 : rnd.nextDouble() * 60;
          _blow(at + Offset(math.cos(a), math.sin(a)) * d, through ? 45 : 80);
        }
        if (through && _sheet.contains(at)) _screen += 3;
        for (final t in _things) {
          final d = t.at - at;
          if (t.gone || d.distance > 260) continue;
          // Singed, more the nearer it was; what is already half burnt
          // catches fire. Ice keeps it from burning, this once.
          if (t.ice < .5) {
            final heat = .4 * math.max(0, 1 - d.distance / 230);
            t.burn = math.max(t.burn, math.min(t.most - .02, t.burn + heat));
            if (t.most == 1 && t.burn > .5) t.lit = true;
          }
          final away = d.distance < 1 ? const Offset(0, -1) : d / d.distance;
          _knock(t, away * 520 * (1 - d.distance / 300) + const Offset(0, -220),
              2);
        }
        _burst(at, 18, const Color(0xFF3A3A44), 300, 6);
        _blasts.add((at: at, born: clock, seed: rnd.nextInt(1 << 20)));
        if (_blasts.length > 5) _blasts.removeAt(0);
        _flash = .12;
        _shake = .7;
        _reward(4);
      case 7: // virus: the picture on the screen breaks up
        if (!_sheet.contains(at)) return;
        if (!first && (at - _last).distance < 30) return;
        _mark(3, at, 60 + rnd.nextDouble() * 120,
            _paints[rnd.nextInt(_paints.length)]);
        _reward(1.5);
      case 8: // ice: frost creeping over everything
        if (!first && (at - _last).distance < 26) return;
        _mark(4, at, 32 + rnd.nextDouble() * 24);
        _burst(at, 3, const Color(0xFFE8F7FF), 90, 2.5);
        _smoke.add((at: at, born: clock, steam: true));
        _flames.removeWhere((f) => (f.at - at).distance < 44);
        if (thing != null) {
          thing
            ..lit = false
            ..ice = math.min(1, thing.ice + .3);
        }
        _reward(1);
      case 9: // the spanner: mends whatever is near, good as new
        final before = _marks.length + _flames.length + _cuts.length;
        _marks.removeWhere((m) => (m.at - at).distance < 70);
        _flames.removeWhere((f) => (f.at - at).distance < 70);
        _cuts.removeWhere((l) => l.any((q) => (q.p - at).distance < 40));
        var mended = before != _marks.length + _flames.length + _cuts.length;
        if (_singe.remove(_part(at)) != null) mended = true;
        for (final t in _things) {
          final near = (t.at - at).distance < 90 ||
              (t.ash > 0 && (Offset(t.ashX, _desk) - at).distance < 70);
          if (near &&
              (t.harm > 0 ||
                  t.burn > 0 ||
                  t.ash > 0 ||
                  t.ice > 0 ||
                  t.off != Offset.zero)) {
            _flames.removeWhere((f) => t.box.inflate(16).contains(f.at));
            t
              ..harm = 0
              ..burn = 0
              ..ash = 0
              ..ice = 0
              ..lit = false
              ..loose = false
              ..mending = true;
            mended = true;
          }
        }
        if (_sheet.contains(at) && _screen > 0) {
          _screen = 0;
          mended = true;
        }
        if (_keys.inflate(30).contains(at) && _keysGone.isNotEmpty) {
          _keysGone.clear();
          mended = true;
        }
        if (mended) {
          _reward(1);
          _burst(at, 5, const Color(0xFF7BE08A), 120);
        }
    }
    _last = at;
  }

  @override
  void pointer(String kind, Offset at) {
    _at = at;
    if (kind == 'down') {
      // The belt is not for the mouse: the numbers pick the tool.
      if (at.dy > MiniGame.high - 68) {
        _note = 1.6;
        return;
      }
      _down = true;
      _fired = clock;
      _use(at, true);
    } else if (kind == 'up') {
      _down = false;
    } else if (kind == 'move' && _down) {
      _use(at, false);
    }
  }

  @override
  void key(String k) {
    final n = int.tryParse(k);
    if (n != null && k.length == 1) tool = n == 0 ? 9 : n - 1;
  }

  @override
  void update(double dt) {
    if (_w == 0) return;
    _shake = math.max(0, _shake - dt);
    _flash = math.max(0, _flash - dt);
    _note = math.max(0, _note - dt);
    _budget = math.min(8, _budget + dt * 4);
    if (_down && (tool == 4 || tool == 9)) _use(_at, false);
    // Water that gets there: a splash, and whatever was there is washed
    // away. Fire it puts out goes up in steam.
    for (final d in _drops.where((d) => clock - d.born >= _flight).toList()) {
      _drops.remove(d);
      final before = _marks.length;
      _marks.removeWhere((m) =>
          m.kind != 0 &&
          m.kind != 6 &&
          m.kind != 7 &&
          (m.at - d.to).distance < 30);
      final part = _part(d.to);
      final soot = _singe[part] ?? 0;
      if (part != null && soot > 0) _singe[part] = math.max(0, soot - .02);
      final fires = _flames.where((f) => (f.at - d.to).distance < 44).toList();
      for (final f in fires) {
        _flames.remove(f);
        _smoke.add((at: f.at, born: clock, steam: true));
      }
      if (before != _marks.length || fires.isNotEmpty) _reward(.5);
      for (final t in _things) {
        if (t.box.inflate(8).contains(d.to)) t.lit = false;
        if ((Offset(t.ashX, _desk + 8) - d.to).distance < 40) {
          t.ash = t.ash < .1 ? 0 : t.ash * .85;
        }
      }
      for (var i = 0; i < 3; i++) {
        // Back towards the hose and up, as water bounces.
        _splash.add((
          at: d.to,
          v: Offset(rnd.nextDouble() * 220 - 90, -40 - rnd.nextDouble() * 170),
          born: clock,
          size: 1.1 + rnd.nextDouble() * 1.7
        ));
      }
      if (rnd.nextInt(3) == 0) {
        final a = rnd.nextDouble() * math.pi * 2, far = rnd.nextDouble() * 34;
        _beads.add((
          at: d.to + Offset(math.cos(a), math.sin(a)) * far,
          born: clock,
          size: 1.3 + rnd.nextDouble() * 2.2
        ));
        if (_beads.length > 90) _beads.removeAt(0);
      }
      if (rnd.nextInt(3) == 0) _rings.add((at: d.to, born: clock));
      if (rnd.nextInt(5) == 0 && d.to.dy < _desk) {
        _drips.add((at: d.to, born: clock, len: 30 + rnd.nextDouble() * 70));
      }
    }
    _splash.removeWhere((s) => clock - s.born > .6);
    _shots.removeWhere((s) => clock - s.born > .1);
    _beads.removeWhere((b) => clock - b.born > 5);
    _rings.removeWhere((r) => clock - r.born > .4);
    _drips.removeWhere((d) => clock - d.born > 3);
    // Fire smokes as it burns, and dies down by itself.
    _puff -= dt;
    if (_puff <= 0 && _flames.isNotEmpty) {
      _puff = .12;
      final f = _flames[rnd.nextInt(_flames.length)];
      _smoke.add((at: f.at - const Offset(0, 24), born: clock, steam: false));
      // Frost by a fire melts, and runs down.
      final thaw = _marks
          .where((m) =>
              m.kind == 4 && _flames.any((f) => (f.at - m.at).distance < 40))
          .firstOrNull;
      if (thaw != null) {
        _marks.remove(thaw);
        _smoke.add((at: thaw.at, born: clock, steam: true));
        _drips.add((at: thaw.at, born: clock, len: 40 + rnd.nextDouble() * 60));
      }
    }
    _burnThings(dt);
    _smoke.removeWhere((s) => clock - s.born > 1.8);
    if (_smoke.length > 60) _smoke.removeRange(0, _smoke.length - 60);
    _flames.removeWhere((f) => clock - f.born > f.life);
    _bits.removeWhere((b) => clock - b.born > .9);
    _blasts.removeWhere((b) => clock - b.born > 2);
    _bolts.removeWhere((b) => clock - b.born > .3);
    // What has been knocked falls, bounces on the desk and comes to rest.
    for (final t in _things) {
      if (t.mending) {
        t.off = t.off * math.max(0.0, 1 - dt * 7);
        t.turn *= math.max(0.0, 1 - dt * 7);
        if (t.off.distance < 1) {
          t
            ..off = Offset.zero
            ..turn = 0
            ..mending = false;
        }
        continue;
      }
      if (!t.loose || t.gone) continue;
      t.v += Offset(0, 1100 * dt);
      t.off += t.v * dt;
      t.turn += t.spin * dt;
      final half = math.min(t.size.width, t.size.height) / 2;
      final floor = _desk + 8 - half;
      if (t.at.dy > floor) {
        t.off = Offset(t.off.dx, floor - t.home.dy);
        if (t.v.dy.abs() < 90) {
          // Lying on its side, wherever it stopped.
          t
            ..loose = false
            ..v = Offset.zero
            ..turn = (t.turn / (math.pi / 2)).roundToDouble() * math.pi / 2;
          if (t.turn % math.pi == 0) t.turn += math.pi / 2;
        } else {
          t
            ..v = Offset(t.v.dx * .6, -t.v.dy * .35)
            ..spin *= .5;
          _burst(Offset(t.at.dx, _desk + 6), 3, _dust(t), 110, 3);
        }
      }
      final x = t.at.dx.clamp(30.0, _w - 30);
      if (x != t.at.dx) {
        t
          ..off = Offset(x - t.home.dx, t.off.dy)
          ..v = Offset(-t.v.dx * .5, t.v.dy);
      }
    }
  }

  /// Fire eats what it touches, each thing at its own pace, and what it
  /// eats comes down as ash.
  void _burnThings(double dt) {
    for (final t in _things) {
      if (t.gone || t.mending) continue;
      final touched = _flames.any((f) => t.box.inflate(10).contains(f.at));
      if (!touched && !t.lit) continue;
      if (t.ice > 0) {
        // The ice has to go first.
        t.ice = math.max(0, t.ice - dt * .8);
        continue;
      }
      if (t.most == 1) t.lit = true;
      t.burn = math.min(t.most, t.burn + dt * t.burns);
      if (t.id == 'lamp' && t.burn > .15) t.harm = math.max(t.harm, 2);
      if (t.lit && _flames.length < 60 && rnd.nextDouble() < dt * 8) {
        final top = _eaten(t);
        _flames.add((
          at: t.at +
              Offset((rnd.nextDouble() - .5) * t.size.width * .8,
                  top + rnd.nextDouble() * 14),
          born: clock,
          life: .5 + rnd.nextDouble() * .4
        ));
      }
      if (t.most == 1 && t.burn > .2) {
        if (t.ash == 0) t.ashX = t.at.dx;
        t.ash = math.max(t.ash, (t.burn - .2) / .8);
        if (rnd.nextDouble() < dt * 22) {
          _ash.add((
            at: t.at +
                Offset((rnd.nextDouble() - .5) * t.size.width * .8, _eaten(t)),
            born: clock,
            sway: rnd.nextDouble() * 6,
            size: 1.5 + rnd.nextDouble() * 2.5
          ));
        }
      }
      if (t.gone) {
        t
          ..lit = false
          ..loose = false
          ..harm = 3;
        for (var i = 0; i < 16; i++) {
          _ash.add((
            at: t.at +
                Offset((rnd.nextDouble() - .5) * t.size.width,
                    (rnd.nextDouble() - .2) * t.size.height * .6),
            born: clock,
            sway: rnd.nextDouble() * 6,
            size: 2 + rnd.nextDouble() * 3
          ));
        }
        _smoke.add((at: t.at, born: clock, steam: false));
        _reward(4);
      }
    }
    _ash.removeWhere((a) => _flake(a.at, a.born, a.sway).dy > _desk + 12);
    if (_ash.length > 160) _ash.removeRange(0, _ash.length - 160);
  }

  /// Down to where the fire has eaten [t], from its middle.
  double _eaten(_Thing t) =>
      -t.size.height / 2 +
      ((t.burn - .3) / .7).clamp(0.0, 1.0) * (t.size.height + 8);

  Offset _flake(Offset from, double born, double sway) {
    final age = clock - born;
    return from +
        Offset(math.sin(age * 4 + sway) * 9, 20 * age + 55 * age * age);
  }

  /// What the fire and the ice have done to [t], over its picture: only
  /// where there is something of it, as it is painted on its own layer.
  void _paintBurnt(Canvas c, _Thing t) {
    final w = t.size.width, h = t.size.height;
    final all =
        Rect.fromCenter(center: Offset.zero, width: w + 24, height: h + 24);
    if (t.burn > 0) {
      c.drawRect(
          all,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..color = const Color(0xFF14100C)
                .withAlpha((math.min(.9, t.burn * 2.6) * 255).round()));
    }
    if (t.burn > .3) {
      // The edge of what is left: ragged, and glowing while it burns.
      final r = math.Random(t.id.hashCode);
      final y = _eaten(t);
      final edge = <Offset>[
        for (var i = 0; i <= 14; i++)
          Offset(all.left + all.width * i / 14, y + r.nextDouble() * 14 - 7)
      ];
      final line = Path()..addPolygon(edge, false);
      if (t.lit) {
        final glow = (190 + 60 * math.sin(clock * 9)).round();
        c.drawPath(
            line,
            _s(const Color(0xFFE0483A).withAlpha(glow), 13)
              ..blendMode = BlendMode.srcATop);
        c.drawPath(
            line,
            _s(const Color(0xFFFFC24A).withAlpha(glow), 6)
              ..blendMode = BlendMode.srcATop);
      }
      c.drawPath(
          Path()
            ..addPolygon([
              ...edge,
              Offset(all.right, all.top - 80),
              Offset(all.left, all.top - 80)
            ], true),
          Paint()..blendMode = BlendMode.clear);
    }
    if (t.ice > 0) {
      // Under ice: blue, lit from the top corner, with the light on it.
      c.drawRect(
          all,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFF2FBFF).withAlpha((210 * t.ice).round()),
                  const Color(0xFF8FD3F4).withAlpha((170 * t.ice).round()),
                  const Color(0xFF3F8FC4).withAlpha((190 * t.ice).round()),
                ]).createShader(all));
      for (final (x, wide) in const [(-.2, 7.0), (.02, 3.0)]) {
        c.drawLine(
            Offset(w * (x + .3), -h / 2),
            Offset(w * (x - .3), h / 2),
            _s(Colors.white.withAlpha((150 * t.ice).round()), wide)
              ..blendMode = BlendMode.srcATop);
      }
    }
  }

  /// A bomb going off, [age] seconds ago: a flash with points, a wave that
  /// runs outwards, a ball of fire that boils up and turns to smoke, and
  /// burning splinters that leave a trail.
  void _paintBlast(Canvas c, Offset at, double age, int seed) {
    final r = math.Random(seed);
    final big = .85 + r.nextDouble() * .4;
    Offset to(double a, double d) => Offset(math.cos(a), math.sin(a)) * d;
    double ease(double f) => 1 - math.pow(1 - f.clamp(0.0, 1.0), 3).toDouble();

    // The light it throws on the room.
    if (age < .7) {
      final f = 1 - age / .7, wide = 300 * big;
      c.drawCircle(
          at,
          wide,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFA040).withAlpha((170 * f).round()),
              const Color(0x00FF6A20)
            ]).createShader(Rect.fromCircle(center: at, radius: wide)));
    }

    // The fire and its smoke: puffs thrown outwards, that slow down, swell
    // and go up, each burning out in its own time. The late ones go behind.
    const heat = [
      Color(0xFFFFFBE0),
      Color(0xFFFFD84A),
      Color(0xFFFF8A24),
      Color(0xFFC93A1C),
      Color(0xFF4A3A36),
      Color(0xFF38383C),
    ];
    for (var i = 0; i < 26; i++) {
      final a = r.nextDouble() * math.pi * 2;
      final far = (26 + 64 * r.nextDouble()) * big * (1 - i / 60);
      final wide = (20 + 20 * r.nextDouble()) * big;
      final life = 1.1 + r.nextDouble() * .8;
      final f = age / life;
      if (f >= 1) continue;
      final puff =
          at + to(a, far * ease(age / .4)) - Offset(0, 95 * f * f + 20 * f);
      final size = wide * (.35 + .65 * ease(age / .25)) * (1 + .5 * f);
      final hot = math.min(f * 1.9, 1.0) * (heat.length - 1);
      final k = math.min(hot.floor(), heat.length - 2);
      final colour = Color.lerp(heat[k], heat[k + 1], hot - k)!;
      final fade = (255 * math.min(1, (1 - f) * 1.8)).round();
      c.drawCircle(puff, size, _p(colour.withAlpha(fade * 4 ~/ 5)));
      // Lit from inside while it is hot, from above when it is smoke.
      c.drawCircle(
          puff - Offset(size * .2, size * .28),
          size * .55,
          _p(Color.lerp(colour, Colors.white, hot < 3 ? .4 : .12)!
              .withAlpha(fade ~/ 2)));
    }

    // The wave.
    if (age < .5) {
      final f = age / .5, wide = 240 * big * ease(f);
      c.drawCircle(
          at,
          wide,
          _s(Colors.white.withAlpha((190 * (1 - f)).round()),
              2 + 16 * (1 - f)));
      c.drawCircle(at, wide * .86,
          _s(const Color(0xFFFFC27A).withAlpha((110 * (1 - f)).round()), 4));
    }

    // Splinters on fire, in arcs.
    for (var i = 0; i < 20; i++) {
      final a = r.nextDouble() * math.pi * 2;
      final v = to(a, (190 + 330 * r.nextDouble()) * big) - const Offset(0, 90);
      final life = .6 + r.nextDouble() * .7;
      if (age >= life) continue;
      Offset where(double t) => at + v * t + Offset(0, 330 * t * t);
      final fade = (255 * (1 - age / life)).round();
      final tail = where(math.max(0, age - .09)), tip = where(age);
      c.drawLine(tail, tip, _s(const Color(0xFFFF7A24).withAlpha(fade), 5));
      c.drawLine(Offset.lerp(tail, tip, .5)!, tip,
          _s(const Color(0xFFFFF0B0).withAlpha(fade), 2.5));
    }

    // The flash itself: a star with uneven points.
    if (age < .16) {
      final f = age / .16;
      final points = 9 + r.nextInt(5), turn = r.nextDouble() * math.pi;
      final reach = (70 + 80 * f) * big;
      Path star(double k) => Path()
        ..addPolygon([
          for (var i = 0; i < points * 2; i++)
            at +
                to(turn + i * math.pi / points,
                    reach * k * (i.isEven ? 1 + .25 * (i % 3) : .45))
        ], true);
      final fade = (255 * (1 - f * f)).round();
      c.drawPath(star(1), _p(const Color(0xFFFFC23A).withAlpha(fade)));
      c.drawPath(star(.65), _p(Colors.white.withAlpha(fade)));
    }
  }

  /// The hole a bomb leaves: bricks behind the plaster, splinters round
  /// the desk, or the insides of the computer behind its glass.
  void _paintCrater(Canvas c, _Mark m, math.Random r) {
    final glass = _sheet.contains(m.at), wood = m.at.dy >= _desk;
    final k = m.size;
    // The desk is seen from the side: what is round there looks flat.
    final flat = wood ? .55 : 1.0;
    Offset to(double a, double d) =>
        m.at + Offset(math.cos(a), math.sin(a) * flat) * d;
    // Soot round it, but only on the wall.
    if (!glass && !wood) {
      c.drawCircle(
          m.at,
          k * 1.9,
          Paint()
            ..shader = const RadialGradient(colors: [
              Color(0xF01A1410),
              Color(0xA01A1410),
              Color(0x001A1410)
            ], stops: [
              .45,
              .65,
              1
            ]).createShader(Rect.fromCircle(center: m.at, radius: k * 1.9)));
    }
    const n = 18;
    final far = [for (var i = 0; i < n; i++) .78 + r.nextDouble() * .3];
    Path ring(double f) => Path()
      ..addPolygon(
          [for (var i = 0; i < n; i++) to(i * math.pi * 2 / n, k * far[i] * f)],
          true);
    // Cracks running from it.
    for (var i = 0; i < 9; i++) {
      final a = r.nextDouble() * math.pi * 2;
      final mid = to(a + .1, k * 1.35),
          end = to(a - .08, k * (1.6 + r.nextDouble() * .5));
      final crack = Path()..addPolygon([to(a, k * .8), mid, end], false);
      c.drawPath(
          crack,
          _s(glass ? const Color(0xAAFFFFFF) : const Color(0xCC17130F),
              glass ? 1.3 : 2));
    }
    // The broken edge, and what is behind it.
    c.drawPath(
        ring(1.14),
        _p(glass
            ? const Color(0xFFBFD4DC)
            : wood
                ? const Color(0xFFD9AE7C)
                : const Color(0xFFD8D2C4)));
    final hole = ring(1);
    c.drawPath(hole, _p(const Color(0xFF4A2E1A)));
    c.save();
    c.clipPath(hole);
    if (glass) {
      // A board, its tracks and chips, and a spark now and then.
      c.drawRect(Rect.fromCircle(center: m.at, radius: k * 1.2),
          _p(const Color(0xFF14382A)));
      for (var i = 0; i < 7; i++) {
        final y = m.at.dy - k + i * k * .32;
        final x = m.at.dx + (r.nextDouble() - .5) * k;
        c.drawPath(
            Path()
              ..addPolygon([
                Offset(m.at.dx - k * 1.2, y),
                Offset(x, y),
                Offset(x + 10, y + 10),
                Offset(m.at.dx + k * 1.2, y + 10)
              ], false),
            _s(const Color(0xFF3F8F5F), 2));
      }
      for (var i = 0; i < 4; i++) {
        c.drawRect(
            Rect.fromCenter(
                center: to(r.nextDouble() * math.pi * 2, k * .5),
                width: 12 + r.nextDouble() * 14,
                height: 10 + r.nextDouble() * 6),
            _p(const Color(0xFF17191D)));
      }
      if (math.sin(clock * 7 + m.seed) > .85) {
        final at = to(clock * 3 % 6.28, k * .45);
        for (var i = 0; i < 5; i++) {
          final a = i * 1.26 + clock * 9;
          c.drawLine(at, at + Offset(math.cos(a), math.sin(a)) * 11,
              _s(const Color(0xFFBFE6FF), 1.8));
        }
      }
    } else if (!wood) {
      // Bricks, darker towards the middle, where it goes right through.
      for (var row = -5; row <= 5; row++) {
        for (var col = -4; col <= 4; col++) {
          final brick = Rect.fromLTWH(
              m.at.dx + col * 30 + (row.isEven ? 0 : 15) - 15,
              m.at.dy + row * 15 - 7,
              28,
              13);
          c.drawRect(
              brick,
              _p(Color.lerp(const Color(0xFF9A4A34), const Color(0xFF6E3222),
                  r.nextDouble())!));
        }
      }
      c.drawPath(ring(.6), _p(const Color(0xFF3E1E15)));
    }
    // The near edge throws its shadow in.
    c.drawPath(hole.shift(const Offset(3, 5)),
        _s(const Color(0x77000000), 10)..blendMode = BlendMode.srcOver);
    c.restore();
    if (wood) {
      // Splinters sticking out over the hole.
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6 + r.nextDouble() * .3;
        c.drawPath(
            Path()
              ..addPolygon([
                to(a - .11, k * 1.05),
                to(a + (r.nextDouble() - .5) * .2,
                    k * (.5 + r.nextDouble() * .3)),
                to(a + .11, k * 1.05)
              ], true),
            _p(i.isEven ? const Color(0xFFC08A58) : const Color(0xFF7A4F2E)));
      }
    }
    c.drawPath(hole, _s(const Color(0xAA17130F), 1.5));
  }

  /// A drop of water going towards [dir]: round in front and pointed
  /// behind, darker round the rim, with the light on it. Without a
  /// direction it is a bead, sitting still.
  void _drop(Canvas c, Offset at, Offset dir, double size, double alpha) {
    if (alpha <= 0) return;
    int a(int full) => (full * alpha).round();
    final still = dir == Offset.zero;
    final body = Path();
    if (still) {
      body.addOval(Rect.fromCenter(
          center: Offset.zero, width: size * 2, height: size * 2.2));
    } else {
      body
        ..moveTo(-size * 2.3, 0)
        ..cubicTo(-size * 1.3, -size * .25, -size * .9, -size, 0, -size)
        ..arcToPoint(Offset(0, size), radius: Radius.circular(size))
        ..cubicTo(-size * .9, size, -size * 1.3, size * .25, -size * 2.3, 0)
        ..close();
    }
    c.save();
    c.translate(at.dx, at.dy);
    if (still) {
      c.drawOval(
          Rect.fromCenter(
              center: Offset(size * .2, size * .5),
              width: size * 2.1,
              height: size * 2),
          _p(const Color(0xFF0E2A3A).withAlpha(a(70))));
    } else {
      c.rotate(dir.direction);
    }
    c.drawPath(
        body, _p(const Color(0xFF6FBCE8).withAlpha(a(still ? 110 : 200))));
    c.drawPath(body, _s(const Color(0xFF2B7DB3).withAlpha(a(190)), size * .22));
    if (!still) c.rotate(-dir.direction);
    // The light comes from above, whichever way it goes; and it shows
    // through, paler, on the other side.
    c.drawArc(Rect.fromCircle(center: Offset.zero, radius: size * .58), .3, 1.3,
        false, _s(const Color(0xFFD8F2FF).withAlpha(a(200)), size * .28));
    c.drawCircle(Offset(-size * .32, -size * .36), size * .28,
        _p(Colors.white.withAlpha(a(245))));
    c.restore();
  }

  /// The heap of ash under what has burnt.
  void _paintAsh(Canvas c, _Thing t) {
    final wide = t.size.width * (.35 + .45 * t.ash), tall = 4 + 13 * t.ash;
    final foot = Offset(t.ashX, _desk + 13);
    final r = math.Random(t.id.hashCode);
    c.drawOval(Rect.fromCenter(center: foot, width: wide * 2.1 * .6, height: 9),
        _p(const Color(0x55000000)));
    final heap = Path()..moveTo(foot.dx - wide * .6, foot.dy + 2);
    for (var i = 1; i < 10; i++) {
      final f = i / 10;
      heap.lineTo(
          foot.dx - wide * .6 + wide * 1.2 * f,
          foot.dy -
              math.sin(f * math.pi) * tall * (.75 + r.nextDouble() * .35));
    }
    heap
      ..lineTo(foot.dx + wide * .6, foot.dy + 2)
      ..close();
    c.drawPath(
        heap,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFB9B4AE), Color(0xFF5E5A56)])
              .createShader(heap.getBounds()));
    for (var i = 0; i < 22; i++) {
      final f = r.nextDouble() * 2 - 1;
      final at = foot +
          Offset(f * wide * .55, -r.nextDouble() * tall * .8 * (1 - f * f));
      final ember = t.lit && i < 6;
      c.drawCircle(
          at,
          1 + r.nextDouble() * 1.4,
          _p(ember
              ? const Color(0xFFFF8F3F)
                  .withAlpha((150 + 100 * math.sin(clock * 6 + i)).round())
              : i.isEven
                  ? const Color(0xFF2E2B29)
                  : const Color(0xFFDAD6D0)));
    }
  }

  /// The shape of a patch of frost: a ragged pane, and six arms of ice
  /// with twigs that have twigs of their own.
  ({Path patch, Path fern}) _frostOf(int seed) {
    if (_frost.length > _most * 2) _frost.clear();
    return _frost.putIfAbsent(seed, () {
      final r = math.Random(seed);
      Offset to(double a, double d) => Offset(math.cos(a), math.sin(a)) * d;
      final patch = Path()
        ..addPolygon([
          for (var i = 0; i < 20; i++)
            to(i * math.pi / 10,
                (i.isEven ? .92 : .7) + r.nextDouble() * .16 - .08)
        ], true);
      final fern = Path();
      void line(Offset a, Offset b) => fern
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
      final turn = r.nextDouble() * math.pi;
      for (var i = 0; i < 6; i++) {
        final a = turn + i * math.pi / 3 + r.nextDouble() * .2 - .1;
        final long = .8 + r.nextDouble() * .3;
        line(Offset.zero, to(a, long));
        for (var k = 1; k <= 4; k++) {
          final root = to(a, long * (.12 + k * .19));
          final len = long * (.36 - k * .06) * (.8 + r.nextDouble() * .4);
          for (final side in const [-1.0, 1.0]) {
            final b = a + side * math.pi / 3;
            line(root, root + to(b, len));
            if (k < 3) {
              final mid = root + to(b, len * .55);
              line(mid, mid + to(a, len * .35));
            }
          }
        }
      }
      return (patch: patch, fern: fern);
    });
  }

  void _paintFrost(Canvas c, _Mark m, math.Random r) {
    final age = clock - m.born;
    // It creeps outwards, fast and then slower.
    final grown = 1 - math.pow(1 - (age / .8).clamp(0.0, 1.0), 3).toDouble();
    final k = m.size * math.max(.05, grown);
    final shape = _frostOf(m.seed);
    // Icicles, hanging from under it and growing.
    final drop = (age / 4).clamp(0.0, 1.0);
    for (var i = 0; i < 3; i++) {
      final x = (r.nextDouble() - .5) * m.size * 1.1;
      final len = m.size * (.35 + r.nextDouble() * .6) * drop;
      final wide = 2.5 + r.nextDouble() * 2.5;
      if (len < 3) continue;
      final top = m.at + Offset(x, m.size * .45);
      final spike = Path()
        ..moveTo(top.dx - wide, top.dy)
        ..quadraticBezierTo(
            top.dx - wide * .5, top.dy + len * .5, top.dx, top.dy + len)
        ..quadraticBezierTo(
            top.dx + wide * .7, top.dy + len * .4, top.dx + wide, top.dy)
        ..close();
      c.drawPath(spike, _p(const Color(0xCC9ED8F2)));
      c.drawPath(spike, _s(const Color(0x885AA6CF), .8));
      c.drawLine(top + Offset(-wide * .3, 1), top + Offset(-.4, len * .7),
          _s(const Color(0xEEFFFFFF), 1.2));
    }
    c.save();
    c.translate(m.at.dx, m.at.dy);
    c.scale(k);
    c.drawPath(
        shape.patch,
        Paint()
          ..shader = const RadialGradient(colors: [
            Color(0xB3F4FCFF),
            Color(0x80C4E9FA),
            Color(0x4D9AD6F2)
          ], stops: [
            0,
            .6,
            1
          ]).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)));
    c.drawPath(shape.patch, _s(const Color(0x99FFFFFF), 1.2 / k));
    // The crystals, in relief: a blue shadow, and white on top.
    c.save();
    c.translate(1.2 / k, 1.4 / k);
    c.drawPath(shape.fern, _s(const Color(0x885AA6CF), 1.8 / k));
    c.restore();
    c.drawPath(shape.fern, _s(const Color(0xF2FFFFFF), 1.3 / k));
    c.restore();
    // Glints that come and go.
    for (var i = 0; i < 3; i++) {
      final a = r.nextDouble() * math.pi * 2, d = r.nextDouble() * k * .8;
      final on = math.sin(clock * 2.2 + r.nextDouble() * 20);
      if (on < .5) continue;
      final at = m.at + Offset(math.cos(a), math.sin(a)) * d;
      final l = 6 * (on - .5) * 2;
      c.drawLine(at - Offset(l, 0), at + Offset(l, 0), _s(Colors.white, 1.3));
      c.drawLine(at - Offset(0, l), at + Offset(0, l), _s(Colors.white, 1.3));
    }
  }

  Rect _slot(int i) {
    const gap = 6.0;
    final size = math.min(50.0, (_w - 16 - gap * (tools - 1)) / tools);
    final left = (_w - (tools * size + (tools - 1) * gap)) / 2;
    return Rect.fromLTWH(
        left + i * (size + gap), MiniGame.high - 8 - size, size, size);
  }

  /// The little picture of tool [i], in a box about 30 across round [o].
  void _icon(Canvas c, int i, Offset o) {
    switch (i) {
      case 0:
        c.drawLine(o + const Offset(-9, 11), o + const Offset(5, -3),
            _s(const Color(0xFF8B5A2B), 5));
        c.save();
        c.translate(o.dx + 6, o.dy - 5);
        c.rotate(math.pi / 4);
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.zero, width: 22, height: 11),
                const Radius.circular(3)),
            _p(const Color(0xFF6B7480)));
        c.restore();
      case 1:
        _flame(c, o + const Offset(0, 12), 1.1, 0);
      case 2:
        c.drawCircle(o, 10, _p(_paints[0]));
        c.drawCircle(o + const Offset(10, 6), 5, _p(_paints[1]));
        c.drawCircle(o + const Offset(-9, -8), 4, _p(_paints[2]));
      case 3:
        c.drawPath(
            Path()
              ..moveTo(o.dx + 4, o.dy - 14)
              ..lineTo(o.dx - 8, o.dy + 2)
              ..lineTo(o.dx, o.dy + 2)
              ..lineTo(o.dx - 4, o.dy + 14)
              ..lineTo(o.dx + 9, o.dy - 3)
              ..lineTo(o.dx + 1, o.dy - 3)
              ..close(),
            _p(const Color(0xFFF2B632)));
      case 4:
        c.drawPath(
            Path()
              ..moveTo(o.dx, o.dy - 13)
              ..quadraticBezierTo(o.dx + 13, o.dy + 4, o.dx, o.dy + 12)
              ..quadraticBezierTo(o.dx - 13, o.dy + 4, o.dx, o.dy - 13),
            _p(const Color(0xFF4FA8E0)));
      case 5:
        c.drawLine(o + const Offset(-12, 10), o + const Offset(12, -10),
            _s(const Color(0xFFFF3B6B), 4));
        c.drawCircle(o + const Offset(12, -10), 5, _p(Colors.white));
      case 6:
        c.drawCircle(o + const Offset(-2, 3), 11, _p(const Color(0xFF2B2F36)));
        c.drawLine(o + const Offset(5, -6), o + const Offset(11, -13),
            _s(const Color(0xFF8B5A2B), 3));
        c.drawCircle(o + const Offset(12, -14), 4, _p(const Color(0xFFFFB02E)));
      case 7:
        for (var i = 0; i < 4; i++) {
          c.drawRect(
              Rect.fromLTWH(
                  o.dx - 13 + (i.isEven ? 0 : 6), o.dy - 12 + i * 6, 20, 4),
              _p(_paints[i + 1]));
        }
      case 8:
        for (var i = 0; i < 3; i++) {
          final a = i * math.pi / 3;
          final d = Offset(math.cos(a), math.sin(a)) * 13;
          c.drawLine(o - d, o + d, _s(const Color(0xFF8FD3F4), 3));
        }
      case 9:
        c.drawLine(o + const Offset(-10, 10), o + const Offset(6, -6),
            _s(const Color(0xFF2F7D3B), 6));
        c.drawArc(Rect.fromCircle(center: o + const Offset(8, -8), radius: 7),
            -.4, 4.4, false, _s(const Color(0xFF2F7D3B), 5));
    }
  }

  void _flame(Canvas c, Offset foot, double k, double phase) {
    final lick = math.sin(clock * 11 + phase) * 4 * k;
    for (final (colour, s) in const [
      (Color(0xFFE0483A), 1.0),
      (Color(0xFFFF8F3F), .7),
      (Color(0xFFFFE27A), .4),
    ]) {
      final h = 30 * k * s, wd = 11 * k * s;
      c.drawPath(
          Path()
            ..moveTo(foot.dx - wd, foot.dy)
            ..quadraticBezierTo(
                foot.dx - wd, foot.dy - h * .6, foot.dx + lick, foot.dy - h)
            ..quadraticBezierTo(
                foot.dx + wd, foot.dy - h * .6, foot.dx + wd, foot.dy)
            ..close(),
          _p(colour));
    }
  }

  /// One of the things, in its own corner of the world: its middle at
  /// zero.
  void _paintThing(Canvas c, _Thing t) {
    final w = t.size.width, h = t.size.height;
    final hurt = t.harm;
    c.save();
    c.translate(t.at.dx, t.at.dy);
    c.rotate(t.turn);
    final layer = t.burn > 0 || t.ice > 0;
    if (layer) {
      c.saveLayer(
          Rect.fromCenter(center: Offset.zero, width: w + 200, height: h + 80),
          Paint());
    }
    switch (t.id) {
      case 'clock':
        c.drawCircle(const Offset(2, 3), w / 2, _p(const Color(0x44000000)));
        c.drawCircle(Offset.zero, w / 2, _p(const Color(0xFF7A5233)));
        c.drawCircle(Offset.zero, w / 2 - 5, _p(const Color(0xFFFBF6E8)));
        for (var i = 0; i < 12; i++) {
          final d =
              Offset(math.sin(i * math.pi / 6), -math.cos(i * math.pi / 6));
          c.drawLine(d * (w / 2 - 9), d * (w / 2 - (i % 3 == 0 ? 15 : 12)),
              _s(const Color(0xFF3A3F47), 2));
        }
        // The hands go round while it works; a broken one has stopped.
        final time = hurt >= 2 ? 3.3 : clock;
        Offset hand(double a, double len) =>
            Offset(math.sin(a), -math.cos(a)) * len;
        c.drawLine(Offset.zero, hand(time * .1, w * .22),
            _s(const Color(0xFF23262B), 4));
        c.drawLine(Offset.zero, hand(time * 1.2, w * .32),
            _s(const Color(0xFF23262B), 2.5));
        c.drawLine(
            Offset.zero,
            hand((time * 2).floor() * math.pi / 30, w * .34),
            _s(const Color(0xFFD12F2F), 1.2));
        c.drawCircle(Offset.zero, 3, _p(const Color(0xFF23262B)));
        c.drawArc(Rect.fromCircle(center: Offset.zero, radius: w / 2 - 8), -2.2,
            1, false, _s(const Color(0x55FFFFFF), 4));
      case 'frame':
        final r = Rect.fromCenter(center: Offset.zero, width: w, height: h);
        c.drawRect(r.shift(const Offset(2, 4)), _p(const Color(0x44000000)));
        c.drawRect(r, _p(const Color(0xFF8A5A2B)));
        final inside = r.deflate(7);
        c.drawRect(inside, _p(const Color(0xFFA9D6E8)));
        c.save();
        c.clipRect(inside);
        c.drawCircle(inside.topRight + const Offset(-16, 14), 8,
            _p(const Color(0xFFFFD45A)));
        c.drawPath(
            Path()
              ..moveTo(inside.left, inside.bottom)
              ..lineTo(inside.left + w * .3, inside.top + 12)
              ..lineTo(inside.left + w * .5, inside.bottom - 10)
              ..lineTo(inside.left + w * .68, inside.top + 22)
              ..lineTo(inside.right, inside.bottom)
              ..close(),
            _p(const Color(0xFF5E8F6A)));
        c.drawLine(
            inside.topLeft + const Offset(6, 20),
            inside.topLeft + const Offset(26, 4),
            _s(const Color(0x66FFFFFF), 5));
        c.restore();
        c.drawRect(r, _s(const Color(0xFF4A3018), 2));
      case 'lamp':
        final foot = Offset(0, h / 2);
        c.drawOval(
            Rect.fromCenter(
                center: foot - const Offset(0, 4), width: 54, height: 12),
            _p(const Color(0xFF2B2F36)));
        final elbow = Offset(-18, -h * .05), head = Offset(12, -h / 2 + 22);
        c.drawLine(
            foot - const Offset(0, 6), elbow, _s(const Color(0xFF4A5560), 6));
        c.drawLine(elbow, head, _s(const Color(0xFF4A5560), 6));
        c.drawCircle(elbow, 5, _p(const Color(0xFF23262B)));
        final shade = Path()
          ..moveTo(head.dx - 12, head.dy - 14)
          ..lineTo(head.dx + 8, head.dy - 18)
          ..lineTo(head.dx + 30, head.dy + 16)
          ..lineTo(head.dx - 22, head.dy + 20)
          ..close();
        c.drawPath(shade, _p(const Color(0xFFE9B949)));
        c.drawPath(shade, _s(const Color(0xFF8A6A1E), 2));
        final lit = hurt == 0 || (hurt == 1 && math.sin(clock * 37) > -.2);
        if (lit && !t.loose && t.off == Offset.zero) {
          // Its light, falling on the desk.
          final cone = Path()
            ..moveTo(head.dx - 20, head.dy + 20)
            ..lineTo(head.dx + 28, head.dy + 17)
            ..lineTo(head.dx + 90, h / 2)
            ..lineTo(head.dx - 60, h / 2)
            ..close();
          c.drawPath(
              cone,
              Paint()
                ..blendMode = BlendMode.plus
                ..shader = const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66FFE9A0), Color(0x00FFE9A0)])
                    .createShader(cone.getBounds()));
          c.drawCircle(
              head + const Offset(2, 16), 6, _p(const Color(0xFFFFF6C8)));
        }
      case 'mug':
        final body =
            Rect.fromCenter(center: Offset.zero, width: w * .72, height: h);
        if (hurt >= 2) {
          // In pieces.
          for (final (dx, a) in const [(-12.0, -.3), (4.0, .2), (16.0, .5)]) {
            c.save();
            c.translate(dx, 6);
            c.rotate(a);
            c.drawPath(
                Path()
                  ..moveTo(-8, 14)
                  ..lineTo(-6, -12)
                  ..lineTo(5, -6)
                  ..lineTo(8, 14)
                  ..close(),
                _p(const Color(0xFFF4F1EA)));
            c.restore();
          }
          break;
        }
        c.drawArc(
            Rect.fromCenter(center: Offset(w * .36, 0), width: 22, height: 24),
            -1.6,
            3.2,
            false,
            _s(const Color(0xFFD9D4C8), 6));
        c.drawRRect(
            RRect.fromRectAndRadius(body, const Radius.circular(5)),
            Paint()
              ..shader = const LinearGradient(colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF4F1EA),
                Color(0xFFC9C3B6)
              ]).createShader(body));
        c.drawRect(Rect.fromLTWH(body.left, -4, body.width, 9),
            _p(const Color(0xFFD12F2F)));
        c.drawOval(
            Rect.fromCenter(
                center: Offset(0, -h / 2 + 2), width: body.width, height: 8),
            _p(hurt == 0 ? const Color(0xFF5A3A22) : const Color(0xFFE2DDD0)));
        if (hurt == 0 && !t.loose) {
          // Steam off the coffee.
          for (var i = 0; i < 2; i++) {
            final x = -6.0 + i * 12;
            c.drawPath(
                Path()
                  ..moveTo(x, -h / 2 - 4)
                  ..quadraticBezierTo(
                      x + math.sin(clock * 2 + i) * 8,
                      -h / 2 - 16,
                      x + math.sin(clock * 1.4 + i * 2) * 5,
                      -h / 2 - 30),
                _s(const Color(0x66FFFFFF), 3));
          }
        } else if (hurt == 1) {
          c.drawPath(
              Path()
                ..moveTo(-4, -h / 2 + 4)
                ..lineTo(2, -4)
                ..lineTo(-3, 6)
                ..lineTo(4, h / 2 - 2),
              _s(const Color(0xFF3A3F47), 1.6));
        }
      case 'plant':
        final pot = Path()
          ..moveTo(-w * .34, h / 2 - 36)
          ..lineTo(w * .34, h / 2 - 36)
          ..lineTo(w * .26, h / 2)
          ..lineTo(-w * .26, h / 2)
          ..close();
        final leaves = hurt >= 2
            ? 2
            : hurt == 1
                ? 4
                : 7;
        for (var i = 0; i < leaves; i++) {
          final a = -math.pi / 2 +
              (i - (leaves - 1) / 2) * .42 +
              math.sin(clock * 1.3 + i) * .05;
          final tip = Offset(math.cos(a), math.sin(a)) * (h * .52) +
              Offset(0, h / 2 - 38);
          final leaf = Path()
            ..moveTo(0, h / 2 - 38)
            ..quadraticBezierTo(
                tip.dx * .5 - 12, tip.dy * .5 + 8, tip.dx, tip.dy)
            ..quadraticBezierTo(
                tip.dx * .5 + 12, tip.dy * .5 + 8, 0, h / 2 - 38);
          c.drawPath(leaf,
              _p(i.isEven ? const Color(0xFF3F8F4A) : const Color(0xFF5FB36A)));
          c.drawLine(
              Offset(0, h / 2 - 38), tip, _s(const Color(0x66245A2C), 1.4));
        }
        c.drawPath(pot, _p(const Color(0xFFC7663A)));
        c.drawRect(Rect.fromLTWH(-w * .38, h / 2 - 42, w * .76, 9),
            _p(const Color(0xFFDA7B4E)));
        if (hurt >= 1) {
          c.drawLine(Offset(-6, h / 2 - 30), Offset(4, h / 2 - 4),
              _s(const Color(0xFF5A2A14), 1.6));
        }
      case 'books':
        const spines = [
          Color(0xFF3565C9),
          Color(0xFFE0483A),
          Color(0xFF2F9E6B)
        ];
        for (var i = 0; i < 3; i++) {
          final skew = hurt == 0 ? (i - 1) * 3.0 : (i - 1) * 14.0 * hurt;
          final r = Rect.fromLTWH(
              -w / 2 + skew, h / 2 - (i + 1) * (h / 3), w - 8, h / 3 - 1);
          c.drawRect(r, _p(spines[i]));
          c.drawRect(Rect.fromLTWH(r.right - 5, r.top + 2, 5, r.height - 4),
              _p(const Color(0xFFF4EEDD)));
          c.drawRect(
              Rect.fromLTWH(r.left + 10, r.top + r.height / 2 - 2, w * .3, 4),
              _p(const Color(0x88FFFFFF)));
          c.drawRect(r, _s(const Color(0x66000000), 1.2));
        }
    }
    // What it has been through shows on it.
    if (hurt > 0 && t.id != 'mug') {
      final r = math.Random(t.id.hashCode);
      for (var i = 0; i < hurt * 2; i++) {
        final a = Offset(
            (r.nextDouble() - .5) * w * .7, (r.nextDouble() - .5) * h * .7);
        c.drawLine(
            a,
            a + Offset(r.nextDouble() * 22 - 11, r.nextDouble() * 22 - 11),
            _s(const Color(0xCC14181C), 1.5));
      }
    }
    if (layer) {
      _paintBurnt(c, t);
      c.restore();
    }
    c.restore();
  }

  @override
  void draw(Canvas c, double w) {
    if (w != _w) _lay(w);
    const h = MiniGame.high;
    // A room: a wall, and the desk in front of it.
    final wall = Rect.fromLTWH(0, 0, w, _desk);
    c.drawRect(
        wall,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF7F97A4), Color(0xFF5E7785)])
              .createShader(wall));
    final top = Rect.fromLTWH(0, _desk, w, h - _desk);
    c.drawRect(
        top,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFB07E52), Color(0xFF8A5E3A)])
              .createShader(top));
    for (var i = 0; i < 7; i++) {
      // The grain of the wood.
      final y = _desk + 14 + i * 22.0;
      c.drawLine(Offset(0, y), Offset(w, y + (i.isEven ? 4 : -3)),
          _s(const Color(0x22402410), 1.5));
    }
    c.drawRect(Rect.fromLTWH(0, _desk, w, 6), _p(const Color(0xFFD0A070)));
    c.drawRect(top, _soot('desk', .4));
    _chars(c, 'desk', RRect.fromRectAndRadius(top, Radius.zero), .5, 0xC8);
    c.save();
    if (_shake > 0) {
      c.translate(math.sin(clock * 60) * 6 * _shake * 3,
          math.cos(clock * 47) * 4 * _shake * 3);
    }
    // Soot on the wall, behind everything: all of it on one layer, so that
    // however much there is the wall still shows through.
    _chars(c, null, RRect.fromRectAndRadius(wall, Radius.zero), 1, 0xC8);
    c.save();
    c.clipRect(wall);
    for (final line in _cuts) {
      c.drawPath(Path()..addPolygon([for (final q in line) q.p], false),
          _s(const Color(0xFF14100C), 5));
    }
    c.restore();
    // Holes in the wall and in the desk, behind everything else.
    for (final m in _marks) {
      if (m.kind != 7 || _sheet.contains(m.at)) continue;
      c.save();
      c.clipRect(m.at.dy < _desk ? wall : top);
      _paintMark(c, m);
      c.restore();
    }
    for (final t in _things.where((t) => t.wall && !t.gone)) {
      _paintThing(c, t);
    }
    // The computer: a stand, a frame round the screen, a keyboard.
    final sheet = _sheet;
    final frame = sheet.inflate(12);
    c.drawOval(
        Rect.fromCenter(
            center: Offset(w / 2, _desk + 8), width: 220, height: 18),
        _p(const Color(0x44000000)));
    c.drawRect(
        Rect.fromCenter(
            center: Offset(w / 2, (frame.bottom + _desk) / 2),
            width: 46,
            height: _desk - frame.bottom + 8),
        _p(const Color(0xFF3A3F47)));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(w / 2, _desk + 4), width: 170, height: 12),
            const Radius.circular(6)),
        _p(const Color(0xFF2B2F36)));
    c.drawRRect(
        RRect.fromRectAndRadius(frame, const Radius.circular(12)),
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4A5560), Color(0xFF1E2126)])
              .createShader(frame));
    c.drawRRect(RRect.fromRectAndRadius(frame, const Radius.circular(12)),
        _soot('frame', .6));
    c.drawCircle(Offset(frame.right - 16, frame.bottom - 6), 2.5,
        _p(_screen >= 8 ? const Color(0xFFE0483A) : const Color(0xFF7BE08A)));
    c.save();
    c.clipRect(sheet);
    if (_screen >= 8) {
      // Dead: black, with a line of noise running down it.
      c.drawRect(sheet, _p(const Color(0xFF0C0E11)));
      final y = sheet.top + (clock * 90) % sheet.height;
      c.drawRect(Rect.fromLTWH(sheet.left, y, sheet.width, 3),
          _p(const Color(0x33FFFFFF)));
    } else {
      _picture(c, sheet);
      if (_screen >= 4 && math.sin(clock * 23) > .6) {
        c.drawRect(sheet, _p(const Color(0x33000000)));
      }
    }
    // The light of the room on the glass.
    c.drawPath(
        Path()
          ..moveTo(sheet.left, sheet.top)
          ..lineTo(sheet.left + sheet.width * .34, sheet.top)
          ..lineTo(sheet.left + sheet.width * .1, sheet.bottom)
          ..lineTo(sheet.left, sheet.bottom)
          ..close(),
        _p(const Color(0x14FFFFFF)));
    c.restore();
    // Charred over the frame and smoked over the glass.
    _chars(c, 'frame',
        RRect.fromRectAndRadius(frame, const Radius.circular(12)), 1, 0xA6);
    final keys = _keys;
    c.drawRRect(
        RRect.fromRectAndRadius(
            keys.shift(const Offset(0, 3)), const Radius.circular(6)),
        _p(const Color(0x55000000)));
    c.drawRRect(RRect.fromRectAndRadius(keys, const Radius.circular(6)),
        _p(const Color(0xFFD9DEE3)));
    // Darker between the keys than on them, so that they can be told apart.
    c.drawRRect(RRect.fromRectAndRadius(keys, const Radius.circular(6)),
        _soot('keys', .5));
    for (var i = 0; i < 54; i++) {
      final k = _keyAt(i);
      c.drawRect(
          k,
          _p(_keysGone.contains(i)
              ? const Color(0xFF6A737C)
              : const Color(0xFFF7F9FA)));
      if (!_keysGone.contains(i)) {
        c.drawRect(Rect.fromLTWH(k.left, k.bottom - 1.5, k.width, 1.5),
            _p(const Color(0xFF9AA5AF)));
      }
    }
    c.drawRRect(RRect.fromRectAndRadius(keys, const Radius.circular(6)),
        _soot('keys', .35));
    _chars(c, 'keys', RRect.fromRectAndRadius(keys, const Radius.circular(6)),
        .6, 0xB4);
    for (final t in _things.where((t) => !t.wall && !t.gone)) {
      _paintThing(c, t);
    }
    for (final t in _things.where((t) => t.ash > 0)) {
      _paintAsh(c, t);
    }

    // What has been done to it all.
    for (final m in _marks) {
      if (m.kind == 1) continue; // on the wall, already painted
      if (m.kind == 7 && !sheet.contains(m.at)) continue;
      if (m.kind == 3 || m.kind == 7) {
        c.save();
        c.clipRect(sheet);
        _paintMark(c, m);
        c.restore();
      } else {
        _paintMark(c, m);
      }
    }
    // The laser's lines: a thin scratch, and still glowing where they are new.
    for (final line in _cuts) {
      if (line.length < 2) continue;
      final path = Path()..addPolygon([for (final q in line) q.p], false);
      c.drawPath(path, _s(const Color(0x885A4436), 1.8));
      for (var i = 1; i < line.length; i++) {
        final age = clock - line[i].t;
        if (age > 1.4) continue;
        final f = 1 - age / 1.4;
        c.drawLine(
            line[i - 1].p,
            line[i].p,
            Paint()
              ..blendMode = BlendMode.plus
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFFF5A1F).withAlpha((200 * f).round())
              ..strokeWidth = 9
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
        c.drawLine(
            line[i - 1].p,
            line[i].p,
            Paint()
              ..blendMode = BlendMode.plus
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFFFE9B0).withAlpha((255 * f * f).round())
              ..strokeWidth = 2.5);
      }
    }
    for (final d in _drips) {
      // Water running down in fits and starts, a drop at the end of it.
      final age = clock - d.born;
      final run = math.min(
          d.len, math.max(0.0, age * 55 + math.sin(age * 9 + d.len) * 5));
      final a = (1 - age / 3).clamp(0.0, 1.0);
      Offset way(double y) => d.at + Offset(math.sin(y * .09 + d.len) * 2.5, y);
      final trail = Path()..moveTo(d.at.dx, d.at.dy);
      for (var y = 0.0; y < run; y += 5) {
        final q = way(y);
        trail.lineTo(q.dx, q.dy);
      }
      c.drawPath(
          trail, _s(const Color(0xFFCDEBFA).withAlpha((80 * a).round()), 3));
      _drop(c, way(run), const Offset(0, 1), 3.4, a);
    }
    for (final b in _beads) {
      final a = math.min(1.0, (5 - (clock - b.born)) / 1.5).clamp(0.0, 1.0);
      _drop(c, b.at, Offset.zero, b.size, a);
    }
    for (final f in _flames) {
      final age = (clock - f.born) / f.life;
      c.drawCircle(
          f.at,
          46,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(colors: [
              const Color(0xFFFF8F3F).withAlpha((90 * (1 - age)).round()),
              const Color(0x00FF8F3F)
            ]).createShader(Rect.fromCircle(center: f.at, radius: 46)));
      _flame(c, f.at + const Offset(0, 10), 1.5 * (1 - age * .7), f.at.dx);
    }
    for (final a in _ash) {
      // Flakes that turn as they fall, the new ones still glowing.
      final age = clock - a.born;
      final at = _flake(a.at, a.born, a.sway);
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(age * 3 + a.sway);
      c.drawRect(
          Rect.fromCenter(
              center: Offset.zero,
              width: a.size * 1.8,
              height: a.size * (.4 + .6 * math.sin(age * 7 + a.sway).abs())),
          _p(Color.lerp(const Color(0xFFFF8F3F), const Color(0xFF6E6A66),
              (age / .5).clamp(0.0, 1.0))!));
      c.restore();
    }
    for (final s in _smoke) {
      final age = clock - s.born;
      if (age < 0) continue;
      final f = age / 1.8;
      final at = s.at + Offset(math.sin(age * 3 + s.at.dx) * 8, -60 * age);
      c.drawCircle(
          at,
          10 + f * 26,
          _p((s.steam ? const Color(0xFFFFFFFF) : const Color(0xFF9A9A9A))
              .withAlpha((110 * (1 - f)).round())));
    }
    for (final b in _blasts) {
      _paintBlast(c, b.at, clock - b.born, b.seed);
    }
    for (final b in _bolts) {
      final a = (255 * (1 - (clock - b.born) / .3)).round().clamp(0, 255);
      final path = Path()..addPolygon(b.pts, false);
      c.drawPath(
          path,
          _s(const Color(0xFF9CC7FF).withAlpha(a), 16)
            ..blendMode = BlendMode.plus
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      c.drawPath(path, _s(Colors.white.withAlpha(a), 4));
    }
    // The water gun: a jet in a slight arc, whole as it leaves and broken
    // into drops by the time it gets there.
    for (final d in _drops) {
      final f = ((clock - d.born) / _flight).clamp(0.0, 1.0);
      Offset where(double f) =>
          Offset.lerp(d.from, d.to, f)! - Offset(0, math.sin(f * math.pi) * 8);
      final way = where(f + .02) - where(f - .02);
      final dir = way.distance < .01 ? const Offset(0, 1) : way / way.distance;
      final r = math.Random(d.to.dx.toInt() * 7919 + d.to.dy.toInt());
      if (f < .45) {
        c.drawLine(
            where(math.max(0, f - .16)),
            where(f),
            _s(const Color(0xFF8CCBEE).withAlpha((150 * (1 - f / .45)).round()),
                8));
      }
      for (var i = 0; i < 2; i++) {
        final side = (r.nextDouble() - .5) * 14 * f;
        final size = 1.8 + math.pow(r.nextDouble(), 2) * 3.2;
        final at =
            where(math.max(0, f - i * .06)) + Offset(-dir.dy, dir.dx) * side;
        _drop(c, at, dir, size, .95);
      }
    }
    for (final r in _rings) {
      // On the desk it spreads flat; on what stands up, all round.
      final f = (clock - r.born) / .4;
      final wide = 12 + f * 44;
      c.drawOval(
          Rect.fromCenter(
              center: r.at,
              width: wide,
              height: r.at.dy > _desk ? wide * .4 : wide),
          _s(const Color(0xFFE8F7FF).withAlpha((170 * (1 - f)).round()),
              2.2 * (1 - f) + .4));
    }
    for (final s in _splash) {
      final t = clock - s.born;
      final v = s.v + Offset(0, 1400 * t);
      _drop(c, s.at + s.v * t + Offset(0, 700 * t * t),
          v / v.distance.clamp(1, 9999), s.size, (1 - t / .6).clamp(0.0, 1.0));
    }
    // Paint on its way from the gun to where it splats.
    for (final s in _shots) {
      final f = ((clock - s.born) / .1).clamp(0.0, 1.0);
      final at = Offset.lerp(s.from, s.to, f)!;
      c.drawLine(Offset.lerp(s.from, s.to, math.max(0, f - .35))!, at,
          _s(s.colour, 6));
      c.drawCircle(at, 7, _p(s.colour));
    }
    if (_down && tool == 1 && _at.dy < h - 68) {
      // The flame thrower: a jet that widens and reddens on its way, and
      // never holds still.
      for (var i = 0; i < 11; i++) {
        final f = i / 10;
        final side = Offset(-_hold.dy, _hold.dx) *
            (math.sin(clock * 31 + i * 1.7) * 7 * f);
        final at = Offset.lerp(_gun, _at, f)! +
            side -
            Offset(0, f * f * 8 + math.sin(clock * 23 + i) * 2);
        final r = 5 + f * 17 + math.sin(clock * 40 + i * 2.3) * 2.5;
        c.drawCircle(
            at,
            r,
            _p(Color.lerp(
                    const Color(0xFFFFF3B0), const Color(0xFFE0483A), f * .9)!
                .withAlpha((200 - f * 110).round()))
              ..blendMode = BlendMode.plus);
        c.drawCircle(at, r * .45,
            _p(const Color(0x99FFFFFF))..blendMode = BlendMode.plus);
      }
    }
    if (_down && tool == 5 && _at.dy < h - 68) {
      // The beam, and the light it throws where it lands: it
      // shoots out of the pointer until it touches.
      final reach = ((clock - _fired) / .12).clamp(0.0, 1.0);
      final end = Offset.lerp(_gun, _at, reach)!;
      c.drawLine(
          _gun,
          end,
          Paint()
            ..blendMode = BlendMode.plus
            ..strokeCap = StrokeCap.round
            ..color = const Color(0x88FF2F5A)
            ..strokeWidth = 14
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      c.drawLine(
          _gun,
          end,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = const Color(0xFFFFD0DC)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
      if (reach >= 1) {
        final r = 70 + math.sin(clock * 40) * 8;
        c.drawCircle(
            _at,
            r,
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = const RadialGradient(colors: [
                Color(0xCCFFFFFF),
                Color(0x66FF4F6F),
                Color(0x00FF2F5A)
              ], stops: [
                0,
                .25,
                1
              ]).createShader(Rect.fromCircle(center: _at, radius: r)));
      }
    }
    for (final b in _bits) {
      final t = clock - b.born;
      final at = b.at + b.v * t + Offset(0, 520 * t * t);
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(t * 9 + b.size);
      c.drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: b.size * 1.6, height: b.size),
          _p(b.colour.withAlpha((255 * (1 - t / .9)).round().clamp(0, 255))));
      c.restore();
    }
    if (_flash > 0) {
      c.drawRect(Rect.fromLTWH(-20, -20, w + 40, h + 40),
          _p(Colors.white.withAlpha((_flash * 4 * 180).round().clamp(0, 255))));
    }
    c.restore();

    // The belt: ten tools, the one in hand lit, each with its number.
    for (var i = 0; i < tools; i++) {
      final r = _slot(i);
      final on = i == tool;
      card(c, on ? r.inflate(4) : r,
          on ? Vint.paperLight : const Color(0xFF8E99A3),
          radius: 8, edge: on ? 4 : 2, drop: 3);
      c.save();
      c.translate(r.center.dx + 2, r.center.dy + 3);
      c.scale(r.width / 54);
      _icon(c, i, Offset.zero);
      c.restore();
      label(c, '${(i + 1) % 10}', r.topLeft + const Offset(9, 10), 14, Vint.ink,
          font: 'Rubik', weight: FontWeight.w800);
    }
    // The tool in hand, by name; at first, how it is played; and, to
    // whoever clicks on the belt, how the tool is changed.
    final tag = Rect.fromCenter(
        center: Offset(w / 2, _slot(0).top - 20),
        width: math.min(w - 20, 420),
        height: 26);
    c.drawRRect(RRect.fromRectAndRadius(tag, const Radius.circular(13)),
        _p(_note > 0 ? const Color(0xF2B5442E) : const Color(0xCC2B2F36)));
    label(
        c,
        _note > 0
            ? _t('smashkeys')
            : clock < 4
                ? _t('smashhow')
                : _t('smash${tool + 1}'),
        tag.center,
        16,
        Colors.white,
        font: 'Rubik',
        weight: FontWeight.w700,
        maxWidth: tag.width - 16);
    // The tool follows the mouse.
    if (_at.dy < h - 68 && _at.dx > 0 && tool == 5) {
      // The laser pointer: a pen with its lit tip towards the mouse.
      final tail = _gun + _hold * 44;
      c.drawLine(_gun, tail, _s(const Color(0xFF23262B), 13));
      c.drawLine(_gun + _hold * 12, tail, _s(const Color(0xFF6B7480), 8));
      c.drawCircle(_gun + _hold * 22, 3.5, _p(const Color(0xFFE0483A)));
      c.drawCircle(_gun, 4, _p(_down ? Colors.white : const Color(0xFFFF4F6F)));
    } else if (_at.dy < h - 68 &&
        _at.dx > 0 &&
        (tool == 1 || tool == 2 || tool == 4)) {
      _pistol(c);
    } else if (_at.dy < h - 68 && _at.dx > 0) {
      c.save();
      c.translate(_at.dx + 12, _at.dy - 12);
      if (tool == 0 && _down) c.rotate(-.6);
      c.scale(1.3);
      _icon(c, tool, Offset.zero);
      c.restore();
    }
  }

  /// The gun in hand, its muzzle towards the mouse: the flame thrower
  /// (tool 1), the paint gun (2) or the water gun (4).
  void _pistol(Canvas c) {
    const ink = Color(0xFF23262B);
    final u = _hold, m = _gun;
    var p = Offset(-u.dy, u.dx);
    if (p.dy < 0) p = -p; // downwards, whichever side it is held on
    final fire = tool == 1;
    final (body, trim) = switch (tool) {
      1 => (const Color(0xFF4A5560), const Color(0xFFD9412F)),
      2 => (const Color(0xFFB8C2CC), const Color(0xFF4A5560)),
      _ => (const Color(0xFF2F9BD8), const Color(0xFFF29A2E)),
    };
    final back = m + u * (fire ? 50 : 34);
    void rod(Offset a, Offset b, double wide, Color colour) {
      c.drawLine(a, b, _s(ink, wide + 4));
      c.drawLine(a, b, _s(colour, wide));
    }

    // The grip, and the trigger in front of it.
    final grip = m + u * (fire ? 42 : 26);
    rod(grip, grip + p * 17 + u * 5, 7, fire ? ink : body);
    c.drawLine(grip - u * 7 + p * 5, grip - u * 5 + p * 11, _s(ink, 2.5));
    if (fire) {
      // The tank of fuel slung under the barrel, and a second grip.
      rod(m + u * 14 + p * 12, m + u * 34 + p * 12, 9, trim);
      c.drawLine(m + u * 18 + p * 12, m + u * 18 + p * 5, _s(ink, 3));
      c.drawLine(m + u * 30 + p * 12, m + u * 30 + p * 5, _s(ink, 3));
    } else {
      // The tank on top: water, or the paint that comes out next.
      final tank = m + u * 22 - p * 12;
      c.drawLine(tank, tank + p * 8, _s(ink, 7));
      c.drawCircle(tank, 10.5, _p(ink));
      c.drawCircle(tank, 8.5, _p(tool == 2 ? _load : const Color(0xFF8CCBEE)));
      c.drawCircle(
          tank - const Offset(2.5, 3), 2.5, _p(const Color(0x99FFFFFF)));
    }
    rod(m + u * 4, back, 9, body);
    c.drawLine(
        m + u * 12, back - u * 4 - p * 0, _s(const Color(0x33FFFFFF), 2.5));
    // The nozzle.
    rod(m, m + u * 6, fire ? 7 : 5, trim);
    if (fire) {
      // The pilot light, always burning.
      final lick = math.sin(clock * 27) * 1.5;
      c.drawCircle(
          m - u * 4 - Offset(0, 2 + lick), 4, _p(const Color(0xFFFFB03A)));
      c.drawCircle(m - u * 3 - Offset(0, 1), 2, _p(const Color(0xFFFFF3B0)));
    }
  }

  /// What is on the screen: a plain desktop of our own, with a few icons,
  /// an open window where something is being written, and a bar along the
  /// bottom with something loading.
  void _picture(Canvas c, Rect r) {
    c.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3E7CB1), Color(0xFF7AC7C4)]).createShader(r));
    for (var i = 0; i < 3; i++) {
      final at = Offset(r.left + 28, r.top + 30 + i * 46);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: at, width: 26, height: 22),
              const Radius.circular(5)),
          _p(_paints[(i + 1) % _paints.length]));
      c.drawRect(
          Rect.fromCenter(
              center: at + const Offset(0, 18), width: 30, height: 4),
          _p(const Color(0xCCFFFFFF)));
    }
    final win =
        Rect.fromLTRB(r.left + 70, r.top + 22, r.right - 26, r.bottom - 44);
    c.drawRRect(
        RRect.fromRectAndRadius(
            win.shift(const Offset(3, 4)), const Radius.circular(6)),
        _p(const Color(0x33000000)));
    c.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)),
        _p(const Color(0xFFF4F6F8)));
    c.drawRRect(
        RRect.fromRectAndCorners(
            Rect.fromLTWH(win.left, win.top, win.width, 20),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6)),
        _p(const Color(0xFF4A5560)));
    for (var i = 0; i < 3; i++) {
      c.drawCircle(
          Offset(win.right - 12 - i * 14, win.top + 10),
          4,
          _p(const [
            Color(0xFFE0483A),
            Color(0xFFF0B429),
            Color(0xFF2F9E6B)
          ][i]));
    }
    // Lines of writing, the last one still being typed.
    const lines = [.9, .7, .82, .5, .76];
    final typing = (clock * .5) % 1;
    for (var i = 0; i < lines.length; i++) {
      final full = (win.width - 28) * lines[i];
      final wide = i == lines.length - 1 ? full * typing : full;
      final y = win.top + 32 + i * 17.0;
      c.drawRect(Rect.fromLTWH(win.left + 14, y, wide, 7),
          _p(const Color(0xFFB8C2CC)));
      if (i == lines.length - 1 && clock % .8 < .4) {
        c.drawRect(Rect.fromLTWH(win.left + 16 + wide, y - 2, 2, 11),
            _p(const Color(0xFF26313B)));
      }
    }
    final bar = Rect.fromLTWH(r.left, r.bottom - 24, r.width, 24);
    c.drawRect(bar, _p(const Color(0xFF26313B)));
    c.drawCircle(
        bar.centerLeft + const Offset(16, 0), 7, _p(const Color(0xFF7BE08A)));
    final load = Rect.fromLTWH(bar.left + 36, bar.top + 8, 90, 8);
    c.drawRect(load, _p(const Color(0xFF4A5560)));
    c.drawRect(
        Rect.fromLTWH(load.left, load.top, load.width * ((clock * .2) % 1), 8),
        _p(const Color(0xFF7AC7C4)));
  }

  void _paintMark(Canvas c, _Mark m) {
    final r = math.Random(m.seed);
    switch (m.kind) {
      case 0:
        // A crack: rays from the blow, each with a kink and a branch.
        final n = 6 + r.nextInt(4);
        final path = Path();
        for (var i = 0; i < n; i++) {
          final a = i * math.pi * 2 / n + r.nextDouble() * .5;
          final len = m.size * (.5 + r.nextDouble() * .6);
          final mid =
              m.at + Offset(math.cos(a + .25), math.sin(a + .25)) * len * .5;
          final end = m.at + Offset(math.cos(a), math.sin(a)) * len;
          path
            ..moveTo(m.at.dx, m.at.dy)
            ..lineTo(mid.dx, mid.dy)
            ..lineTo(end.dx, end.dy);
          final twig =
              mid + Offset(math.cos(a - .9), math.sin(a - .9)) * len * .3;
          path
            ..moveTo(mid.dx, mid.dy)
            ..lineTo(twig.dx, twig.dy);
        }
        // Rings between the rays, as glass breaks, and the crushed middle.
        for (final f in const [.28, .55]) {
          for (var i = 0; i < n; i++) {
            if (r.nextDouble() < .35) continue;
            final a0 = i * math.pi * 2 / n, a1 = (i + 1) * math.pi * 2 / n;
            path
              ..moveTo(m.at.dx + math.cos(a0) * m.size * f,
                  m.at.dy + math.sin(a0) * m.size * f)
              ..lineTo(m.at.dx + math.cos(a1) * m.size * f * .94,
                  m.at.dy + math.sin(a1) * m.size * f * .94);
          }
        }
        c.drawPath(path.shift(const Offset(1.2, 1.2)),
            _s(const Color(0x99FFFFFF), 1.6));
        c.drawPath(path, _s(const Color(0xDD14181C), 1.4));
        c.drawCircle(m.at, m.size * .1, _p(const Color(0xCCE8F0F4)));
        c.drawCircle(m.at, m.size * .05, _p(const Color(0xFF14181C)));
      case 1:
        _char(c, m, 1, null);
      case 2:
        c.drawCircle(m.at, m.size * .6, _p(m.colour));
        for (var i = 0; i < 9; i++) {
          final a = r.nextDouble() * math.pi * 2;
          final d = m.size * (.5 + r.nextDouble() * .7);
          c.drawCircle(m.at + Offset(math.cos(a), math.sin(a)) * d,
              m.size * (.1 + r.nextDouble() * .2), _p(m.colour));
        }
        // A drip.
        c.drawLine(m.at, m.at + Offset(0, m.size * (1 + r.nextDouble())),
            _s(m.colour, m.size * .16));
      case 3:
        // A glitch: bars of colour torn sideways.
        for (var i = 0; i < 5; i++) {
          c.drawRect(
              Rect.fromLTWH(
                  m.at.dx - m.size / 2 + r.nextDouble() * 40 - 20,
                  m.at.dy - 20 + i * 8,
                  m.size * (.4 + r.nextDouble() * .6),
                  3 + r.nextDouble() * 5),
              _p((i.isEven ? m.colour : const Color(0xFFE8F0F4))
                  .withAlpha(210)));
        }
      case 4:
        _paintFrost(c, m, r);
      case 7:
        _paintCrater(c, m, r);
      case 6:
        // A hole knocked in something that is not glass: broken edges, the
        // dark inside, and short cracks running from it.
        const n = 9;
        final hole = Path();
        for (var i = 0; i < n; i++) {
          final a = i * math.pi * 2 / n;
          final d = m.size * (.32 + r.nextDouble() * .2);
          final at = m.at + Offset(math.cos(a), math.sin(a)) * d;
          i == 0 ? hole.moveTo(at.dx, at.dy) : hole.lineTo(at.dx, at.dy);
        }
        hole.close();
        c.drawPath(
            hole.shift(const Offset(-2, -2)), _p(const Color(0x66FFFFFF)));
        c.drawPath(
            hole,
            _p(switch (_part(m.at)) {
              'desk' => const Color(0xFF5A3A22),
              null => const Color(0xFF7A3B29), // the bricks
              _ => const Color(0xFF6A737C),
            }));
        for (var i = 0; i < 5; i++) {
          final a = r.nextDouble() * math.pi * 2;
          final from = m.at + Offset(math.cos(a), math.sin(a)) * m.size * .45;
          final to = m.at + Offset(math.cos(a + .2), math.sin(a + .2)) * m.size;
          c.drawLine(from, to, _s(const Color(0xAA17130F), 1.6));
        }
    }
  }
}
