// Let off steam: a computer on a desk, nine tools to wreck it with and
// one to mend it. The numbers pick the tool, as on a belt; the mouse uses it.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const smashStrings = <String, Map<String, String>>{
  'ca': {
    'm_smash': 'Destrossa-ho tot',
    'h_smash':
        "Un ordinador per destrossar! Tria l'eina amb els números (1 a 9 i 0) i fes-la servir amb el ratolí. Amb el 0, la clau anglesa, l'arregles.",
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
  },
  'es': {
    'm_smash': 'Destrózalo todo',
    'h_smash':
        '¡Un ordenador para destrozar! Elige la herramienta con los números (1 a 9 y 0) y úsala con el ratón. Con el 0, la llave inglesa, lo arreglas.',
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
  },
  'en': {
    'm_smash': 'Wreck it all',
    'h_smash':
        'A computer to wreck! Pick a tool with the numbers (1 to 9 and 0) and use it with the mouse. With 0, the spanner, you mend it.',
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
  },
};

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Something left on the screen. [kind]: 0 crack, 1 scorch, 2 splat,
/// 3 a glitch, 4 frost, 5 a laser burn.
typedef _Mark = ({int kind, Offset at, double size, int seed, Color colour});

class SmashMini extends MiniGame {
  SmashMini(super.seed, super.ctx);

  int tool = 0;
  bool _down = false;
  Offset _at = const Offset(-99, -99);
  Offset _last = const Offset(-99, -99);
  final _marks = <_Mark>[];
  final _flames = <({Offset at, double born, double life})>[];
  final _bits = <({Offset at, Offset v, double born, Color colour})>[];
  final _bolts = <({List<Offset> pts, double born})>[];
  double _shake = 0, _flash = 0, _earn = 0, _spray = 0;
  double _w = 600;

  static const _paints = [
    Color(0xFFE0483A),
    Color(0xFF3565C9),
    Color(0xFFF0B429),
    Color(0xFF2F9E6B),
    Color(0xFF7B4FD6),
    Color(0xFFE2457D),
  ];
  static const _most = 260, tools = 10;
  double _budget = 6; // points that may still be earned: it refills slowly

  String _t(String k) => (smashStrings[ctx.lang] ?? smashStrings['ca']!)[k] ?? k;

  /// The computer's screen, inside its frame.
  Rect get _sheet {
    final wide = math.min(_w - 40, 640.0);
    return Rect.fromCenter(
        center: Offset(_w / 2, 168), width: wide, height: 268);
  }

  /// A few points for every bit of wrecking, never faster than a steady
  /// trickle: this one is for fun, not for the board.
  void _reward(double n) {
    // At most four points a second, however fast the clicking.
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
      colour: colour
    ));
    if (_marks.length > _most) _marks.removeAt(0);
  }

  void _burst(Offset at, int n, Color colour, double power) {
    for (var i = 0; i < n; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final v = power * (.4 + rnd.nextDouble());
      _bits.add((
        at: at,
        v: Offset(math.cos(a), math.sin(a) - .6) * v,
        born: clock,
        colour: colour
      ));
    }
  }

  /// The tool, used at [at]: [first] on the click, not while dragging.
  void _use(Offset at, bool first) {
    if (!_sheet.contains(at)) return;
    switch (tool) {
      case 0: // hammer: a crack at every blow
        if (!first) return;
        _mark(0, at, 46 + rnd.nextDouble() * 40);
        _burst(at, 9, const Color(0xFFDDE6EA), 190);
        _shake = .25;
        _reward(3);
      case 1: // fire: flames that leave the sheet scorched
        if (!first && (at - _last).distance < 14) return;
        _flames.add((at: at, born: clock, life: 1.6 + rnd.nextDouble()));
        if (_flames.length > 70) _flames.removeAt(0);
        _mark(1, at, 22 + rnd.nextDouble() * 16);
        _reward(1);
      case 2: // paint: a big splat, another colour every time
        if (!first && (at - _last).distance < 46) return;
        final colour = _paints[rnd.nextInt(_paints.length)];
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
        _mark(1, at, 40);
        _mark(0, at, 60);
        _burst(at, 14, const Color(0xFFFFF3B0), 260);
        _flash = .25;
        _shake = .35;
        _reward(4);
      case 4: // water: washes away whatever is near, and puts fires out
        final before = _marks.length + _flames.length;
        _marks.removeWhere((m) => (m.at - at).distance < 46);
        _flames.removeWhere((f) => (f.at - at).distance < 60);
        if (before != _marks.length + _flames.length) _reward(1);
        _spray = .15;
      case 5: // laser: burns a thin line wherever it goes
        if (!first && (at - _last).distance < 5) return;
        _mark(5, at, 6);
        _reward(.4);
      case 6: // bomb: a big bang
        if (!first) return;
        _mark(1, at, 90);
        for (var i = 0; i < 3; i++) {
          _mark(0, at + Offset(rnd.nextDouble() * 60 - 30,
              rnd.nextDouble() * 60 - 30), 90);
        }
        _burst(at, 26, const Color(0xFFFF8F3F), 320);
        _burst(at, 12, const Color(0xFF3A3A44), 240);
        _flash = .3;
        _shake = .6;
        _reward(4);
      case 7: // virus: the picture breaks up in coloured bars
        if (!first && (at - _last).distance < 30) return;
        _mark(3, at, 60 + rnd.nextDouble() * 120,
            _paints[rnd.nextInt(_paints.length)]);
        _reward(1.5);
      case 8: // ice: frost creeping over the glass
        if (!first && (at - _last).distance < 26) return;
        _mark(4, at, 30 + rnd.nextDouble() * 22);
        _reward(1);
      case 9: // the spanner: mends whatever is near, good as new
        final before = _marks.length + _flames.length;
        _marks.removeWhere((m) => (m.at - at).distance < 70);
        _flames.removeWhere((f) => (f.at - at).distance < 70);
        if (before != _marks.length + _flames.length) {
          _reward(1);
          _burst(at, 5, const Color(0xFF7BE08A), 120);
        }
        _spray = .15;
    }
    _last = at;
  }

  @override
  void pointer(String kind, Offset at) {
    _at = at;
    if (kind == 'down') {
      // A click on the belt picks the tool too.
      for (var i = 0; i < tools; i++) {
        if (_slot(i).contains(at)) {
          tool = i;
          return;
        }
      }
      _down = true;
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
    _shake = math.max(0, _shake - dt);
    _flash = math.max(0, _flash - dt);
    _spray = math.max(0, _spray - dt);
    _budget = math.min(8, _budget + dt * 4);
    if (_down && (tool == 4 || tool == 9)) _use(_at, false);
    // Fire leaves soot as it burns, and dies down by itself.
    _flames.removeWhere((f) => clock - f.born > f.life);
    _bits.removeWhere((b) => clock - b.born > .7);
    _bolts.removeWhere((b) => clock - b.born > .3);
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
              Rect.fromLTWH(o.dx - 13 + (i.isEven ? 0 : 6), o.dy - 12 + i * 6,
                  20, 4),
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
            _s(const Color(0xFF8E99A3), 6));
        c.drawArc(Rect.fromCircle(center: o + const Offset(8, -8), radius: 7),
            -.4, 4.4, false, _s(const Color(0xFF8E99A3), 5));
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
            ..quadraticBezierTo(foot.dx + wd, foot.dy - h * .6, foot.dx + wd,
                foot.dy)
            ..close(),
          _p(colour));
    }
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    const h = MiniGame.high;
    // A room: a wall, and the desk the computer stands on.
    c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(const Color(0xFF6E8795)));
    c.drawRect(Rect.fromLTWH(0, 336, w, h - 336), _p(const Color(0xFF9A6B45)));
    c.drawRect(Rect.fromLTWH(0, 336, w, 8), _p(const Color(0xFF7A5233)));
    c.save();
    if (_shake > 0) {
      c.translate(math.sin(clock * 60) * 6 * _shake * 3,
          math.cos(clock * 47) * 4 * _shake * 3);
    }
    // The computer: a stand, a frame round the screen, a keyboard.
    final frame = _sheet.inflate(14);
    c.drawRect(Rect.fromCenter(center: Offset(w / 2, 322), width: 60, height: 40),
        _p(const Color(0xFF3A3F47)));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w / 2, 340), width: 190, height: 14),
            const Radius.circular(6)),
        _p(const Color(0xFF2B2F36)));
    c.drawRRect(RRect.fromRectAndRadius(frame, const Radius.circular(12)),
        _p(const Color(0xFF2B2F36)));
    c.drawCircle(Offset(frame.right - 16, frame.bottom - 7), 3,
        _p(const Color(0xFF7BE08A)));
    final keys = Rect.fromCenter(
        center: Offset(w / 2, 368), width: math.min(w - 60, 300), height: 30);
    c.drawRRect(RRect.fromRectAndRadius(keys, const Radius.circular(6)),
        _p(const Color(0xFFD9DEE3)));
    for (var i = 0; i < 3; i++) {
      for (var x = keys.left + 8; x < keys.right - 12; x += 14) {
        c.drawRect(Rect.fromLTWH(x, keys.top + 5 + i * 8, 10, 5),
            _p(const Color(0xFF8E99A3)));
      }
    }
    final sheet = _sheet;
    c.drawRect(sheet, _p(Colors.white));
    c.save();
    c.clipRect(sheet);
    _picture(c, sheet);
    for (final m in _marks) {
      _paintMark(c, m);
    }
    for (final f in _flames) {
      final age = (clock - f.born) / f.life;
      _flame(c, f.at + const Offset(0, 10), 1.5 * (1 - age * .7),
          f.at.dx);
    }
    for (final b in _bolts) {
      final a = (255 * (1 - (clock - b.born) / .3)).round().clamp(0, 255);
      final path = Path()..addPolygon(b.pts, false);
      c.drawPath(path, _s(const Color(0xFF9CC7FF).withAlpha(a), 12));
      c.drawPath(path, _s(Colors.white.withAlpha(a), 4));
    }
    if (_spray > 0 && (tool == 4 || tool == 9)) {
      c.drawCircle(_at, 46,
          _p(tool == 4 ? const Color(0x554FA8E0) : const Color(0x557BE08A)));
      c.drawCircle(_at, 46, _s(const Color(0xAAFFFFFF), 3));
    }
    for (final b in _bits) {
      final t = clock - b.born;
      c.drawCircle(b.at + b.v * t + Offset(0, 420 * t * t), 4 * (1 - t / .7) + 1,
          _p(b.colour));
    }
    if (_flash > 0) {
      c.drawRect(sheet, _p(Colors.white.withAlpha((_flash * 4 * 200).round().clamp(0, 255))));
    }
    c.restore();
    c.restore();

    // The belt: five tools, the one in hand lit, each with its number.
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
    // The tool in hand, by name; at first, how it is played.
    final tag = Rect.fromCenter(
        center: Offset(w / 2, _slot(0).top - 22),
        width: math.min(w - 20, 420),
        height: 26);
    c.drawRRect(RRect.fromRectAndRadius(tag, const Radius.circular(13)),
        _p(const Color(0xCC2B2F36)));
    label(c, clock < 7 ? _t('smashhow') : _t('smash${tool + 1}'), tag.center,
        16, Colors.white,
        font: 'Rubik', weight: FontWeight.w700, maxWidth: tag.width - 16);
    // The tool follows the mouse.
    if (sheet.contains(_at)) {
      c.save();
      c.translate(_at.dx + 12, _at.dy - 12);
      if (tool == 0 && _down) c.rotate(-.6);
      c.scale(1.3);
      _icon(c, tool, Offset.zero);
      c.restore();
    }
  }

  /// What is on the screen: a plain desktop of our own, with a few icons,
  /// an open window and a bar along the bottom.
  void _picture(Canvas c, Rect r) {
    c.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3E7CB1), Color(0xFF7AC7C4)]).createShader(r));
    for (var i = 0; i < 4; i++) {
      final at = Offset(r.left + 34, r.top + 34 + i * 54);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: at, width: 30, height: 26),
              const Radius.circular(5)),
          _p(_paints[(i + 1) % _paints.length]));
      c.drawRect(Rect.fromCenter(center: at + const Offset(0, 21), width: 34, height: 5),
          _p(const Color(0xCCFFFFFF)));
    }
    final win = Rect.fromLTRB(
        r.left + 90, r.top + 30, r.right - 40, r.bottom - 52);
    c.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)),
        _p(const Color(0xFFF4F6F8)));
    c.drawRRect(
        RRect.fromRectAndCorners(
            Rect.fromLTWH(win.left, win.top, win.width, 22),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6)),
        _p(const Color(0xFF4A5560)));
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(win.right - 14 - i * 16, win.top + 11), 5,
          _p(const [Color(0xFFE0483A), Color(0xFFF0B429), Color(0xFF2F9E6B)][i]));
    }
    for (var i = 0; i < 6; i++) {
      c.drawRect(
          Rect.fromLTWH(win.left + 16, win.top + 38 + i * 20,
              (win.width - 32) * const [.9, .7, .82, .5, .76, .35][i], 8),
          _p(const Color(0xFFB8C2CC)));
    }
    final bar = Rect.fromLTWH(r.left, r.bottom - 26, r.width, 26);
    c.drawRect(bar, _p(const Color(0xFF26313B)));
    c.drawCircle(bar.centerLeft + const Offset(18, 0), 8,
        _p(const Color(0xFF7BE08A)));
    for (var i = 0; i < 3; i++) {
      c.drawRect(Rect.fromLTWH(bar.left + 40 + i * 34, bar.top + 6, 26, 14),
          _p(const Color(0xFF4A5560)));
    }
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
          final mid = m.at +
              Offset(math.cos(a + .25), math.sin(a + .25)) * len * .5;
          final end = m.at + Offset(math.cos(a), math.sin(a)) * len;
          path
            ..moveTo(m.at.dx, m.at.dy)
            ..lineTo(mid.dx, mid.dy)
            ..lineTo(end.dx, end.dy);
          final twig = mid + Offset(math.cos(a - .9), math.sin(a - .9)) * len * .3;
          path
            ..moveTo(mid.dx, mid.dy)
            ..lineTo(twig.dx, twig.dy);
        }
        c.drawPath(path, _s(const Color(0x66FFFFFF), 5));
        c.drawPath(path, _s(const Color(0xFF2B2F36), 2));
        c.drawCircle(m.at, 5, _p(const Color(0xFF2B2F36)));
      case 1:
        c.drawCircle(
            m.at,
            m.size,
            Paint()
              ..shader = RadialGradient(colors: const [
                Color(0xE61A1410),
                Color(0x991A1410),
                Color(0x001A1410),
              ], stops: const [
                .3,
                .65,
                1
              ]).createShader(Rect.fromCircle(center: m.at, radius: m.size)));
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
              Rect.fromLTWH(m.at.dx - m.size / 2 + r.nextDouble() * 40 - 20,
                  m.at.dy - 20 + i * 8, m.size * (.4 + r.nextDouble() * .6),
                  3 + r.nextDouble() * 5),
              _p((i.isEven ? m.colour : const Color(0xFF101418))
                  .withAlpha(210)));
        }
      case 4:
        // Frost: a pale patch with a star of ice on it.
        c.drawCircle(m.at, m.size, _p(const Color(0x88DDF3FF)));
        for (var i = 0; i < 3; i++) {
          final a = i * math.pi / 3 + r.nextDouble();
          final d = Offset(math.cos(a), math.sin(a)) * m.size * .8;
          c.drawLine(m.at - d, m.at + d, _s(const Color(0xCCFFFFFF), 2.5));
        }
      case 5:
        c.drawCircle(m.at, m.size, _p(const Color(0xFF1A1410)));
        c.drawCircle(m.at, m.size * .45, _p(const Color(0xFFFF6B3B)));
    }
  }
}
