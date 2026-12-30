// The keys and the mouse of each minigame, drawn as they are on the table
// and pressing themselves one after another: what to use, at a glance.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart' show Vint;

const keyStrings = <String, Map<String, String>>{
  'ca': {
    'k_move': 'moure\'t',
    'k_jump': 'salta',
    'k_duck': 'ajup-te',
    'k_blow': 'bufa',
    'k_shoot': 'dispara',
    'k_water': 'aigua',
    'k_straw': 'palla',
    'k_place': 'col·loca',
    'k_turn': 'gira',
    'k_drop': 'deixa caure',
    'k_write': 'escriu',
    'k_choose': 'tria',
    'k_tool': 'eina',
    'k_smash': 'destrossa',
    'k_draw': 'dibuixa',
    'k_guess': 'endevina',
    'k_attack': 'ataca',
    'k_drag': 'arrossega',
    'k_brake': 'frena',
    'k_drive': 'condueix',
    'k_stop': 'para',
    'k_find': 'clica-hi',
    'k_paint': 'pinta',
  },
  'es': {
    'k_move': 'moverte',
    'k_jump': 'salta',
    'k_duck': 'agáchate',
    'k_blow': 'sopla',
    'k_shoot': 'dispara',
    'k_water': 'agua',
    'k_straw': 'paja',
    'k_place': 'coloca',
    'k_turn': 'gira',
    'k_drop': 'deja caer',
    'k_write': 'escribe',
    'k_choose': 'elige',
    'k_tool': 'herramienta',
    'k_smash': 'destroza',
    'k_draw': 'dibuja',
    'k_guess': 'adivina',
    'k_attack': 'ataca',
    'k_drag': 'arrastra',
    'k_brake': 'frena',
    'k_drive': 'conduce',
    'k_stop': 'para',
    'k_find': 'haz clic',
    'k_paint': 'pinta',
  },
  'en': {
    'k_move': 'move',
    'k_jump': 'jump',
    'k_duck': 'duck',
    'k_blow': 'blow',
    'k_shoot': 'shoot',
    'k_water': 'water',
    'k_straw': 'straw',
    'k_place': 'place',
    'k_turn': 'turn',
    'k_drop': 'drop',
    'k_write': 'type',
    'k_choose': 'choose',
    'k_tool': 'tool',
    'k_smash': 'smash',
    'k_draw': 'draw',
    'k_guess': 'guess',
    'k_attack': 'attack',
    'k_drag': 'drag',
    'k_brake': 'brake',
    'k_drive': 'drive',
    'k_stop': 'stop',
    'k_find': 'click',
    'k_paint': 'paint',
  },
};

/// Keys that do one thing: the arrows by name, 'space', 'mouse' for a
/// click, 'drag' for the mouse with its button held, or what is written on
/// the key.
typedef KeyUse = ({List<String> keys, String does});

const _sides = ['left', 'right'];
const _arrows = ['up', 'left', 'down', 'right'];
const _four = ['1', '2', '3', '4'];
const _abc = ['A', 'B', 'C'];
const _digits = ['1', '2', '3'];

const Map<String, List<KeyUse>> _uses = {
  'friend': [(keys: ['mouse'], does: 'find')],
  'stop': [(keys: ['space'], does: 'stop')],
  'sea': [(keys: _arrows, does: 'place'), (keys: ['B', '4'], does: 'attack')],
  'draw': [(keys: ['drag'], does: 'draw'), (keys: _abc, does: 'guess')],
  'cans': [(keys: ['mouse'], does: 'shoot')],
  'feather': [(keys: _sides, does: 'move'), (keys: ['space'], does: 'blow')],
  'density': [(keys: ['drag'], does: 'drag')],
  'count': [(keys: _digits, does: 'write')],
  'ink': [(keys: _four, does: 'choose')],
  'maze': [(keys: _arrows, does: 'move')],
  'snake': [(keys: _arrows, does: 'move')],
  'tower': [(keys: ['space'], does: 'drop')],
  'ttower': [(keys: ['space'], does: 'drop')],
  'pairs': [(keys: _arrows, does: 'move'), (keys: ['space'], does: 'turn')],
  'gap': [(keys: _abc, does: 'write')],
  'labels': [(keys: _four, does: 'choose')],
  'paints': [(keys: ['mouse'], does: 'paint')],
  'park': [(keys: _arrows, does: 'drive'), (keys: ['space'], does: 'brake')],
  'smash': [(keys: _digits, does: 'tool'), (keys: ['mouse'], does: 'smash')],
  'tunnel': [(keys: _sides, does: 'move')],
  'water': [(keys: ['drag'], does: 'draw')],
  'wires': [(keys: ['mouse'], does: 'turn')],
  'wall': [
    (keys: _sides, does: 'move'),
    (keys: ['up'], does: 'turn'),
    (keys: ['space'], does: 'drop'),
  ],
  'course': [
    (keys: _sides, does: 'move'),
    (keys: ['space'], does: 'jump'),
    (keys: ['down'], does: 'duck'),
  ],
  'rally': [(keys: _abc, does: 'write')],
  'maths': [(keys: _digits, does: 'write')],
  'rain': [(keys: _abc, does: 'write')],
  'jump': [(keys: ['space'], does: 'jump')],
  'dodge': [
    (keys: _sides, does: 'move'),
    (keys: ['space'], does: 'water'),
    (keys: ['up'], does: 'straw'),
  ],
  'anagram': [(keys: _abc, does: 'write')],
  'quiz': [(keys: _four, does: 'choose')],
};

/// What [game] is played with. The older ones also duck in the log jump.
List<KeyUse> keysOf(String game, {bool older = false}) => [
      ...?_uses[game],
      if (game == 'jump' && older) (keys: const ['down'], does: 'duck'),
    ];

/// The keys of [game] in a row, [k] times their size, each group with what
/// it does under it ([words] off leaves only the keys).
class KeyCaps extends StatelessWidget {
  const KeyCaps(this.game, this.t, this.frame,
      {super.key, this.older = false, this.k = 1, this.words = true});
  final String game;
  final String Function(String key) t;

  /// Makes them move.
  final Listenable frame;
  final bool older, words;
  final double k;

  @override
  Widget build(BuildContext context) {
    final uses = keysOf(game, older: older);
    if (uses.isEmpty) return const SizedBox();
    final p = _KeysPainter(uses, t, frame, k, words);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: RepaintBoundary(child: CustomPaint(size: p.size, painter: p)),
    );
  }
}

class _KeysPainter extends CustomPainter {
  _KeysPainter(this.uses, this.t, Listenable frame, this.k, this.words)
      : super(repaint: frame) {
    for (final u in uses) {
      final w = words ? _text(t('k_${u.does}'), 21, Vint.paperLight).width : 0.0;
      _wide.add(math.max(_keysWide(u.keys), w));
    }
  }

  final List<KeyUse> uses;
  final String Function(String key) t;
  final double k;
  final bool words;
  final _wide = <double>[];
  static final _watch = Stopwatch()..start();

  static const _cap = 52.0, _small = 40.0, _gap = 6.0, _apart = 38.0;
  static const _tall = 90.0;

  Size get size => Size(
          _wide.fold(0.0, (a, b) => a + b) + _apart * (uses.length - 1) + 8,
          _tall + (words ? 30 : 0)) *
      k;

  static bool _cross(List<String> keys) => keys.length == 4 && keys[0] == 'up';

  static double _capWide(String key) => switch (key) {
        'space' => 170,
        'mouse' => 50,
        'drag' => 84,
        _ => _cap,
      };

  static double _keysWide(List<String> keys) => _cross(keys)
      ? _small * 3 + _gap * 2
      : keys.fold(0.0, (a, x) => a + _capWide(x)) + _gap * (keys.length - 1);

  static TextPainter _text(String s, double size, Color colour) => TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(fontFamily: 'Lilita', fontSize: size, color: colour)),
        textDirection: TextDirection.ltr,
      )..layout();

  static Paint _p(Color c) => Paint()..color = c;
  static Paint _line(double w) => Paint()
    ..color = Vint.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas c, Size _) {
    c.save();
    c.scale(k);
    c.translate(4, 0);
    // Each key goes down in turn, then a little rest.
    final all = uses.fold(0, (a, u) => a + u.keys.length);
    final beat = _watch.elapsedMilliseconds / 480 % (all + 1);
    double down(int i) =>
        beat >= i && beat < i + 1 ? math.sin((beat - i) * math.pi) : 0;
    var x = 0.0, n = 0;
    for (final (i, u) in uses.indexed) {
      final left = x + (_wide[i] - _keysWide(u.keys)) / 2;
      if (_cross(u.keys)) {
        const step = _small + _gap;
        for (final (j, at) in const [
          Offset(step, 0),
          Offset(0, step),
          Offset(step, step),
          Offset(step * 2, step)
        ].indexed) {
          _key(c, Rect.fromLTWH(left + at.dx, at.dy, _small, _small), u.keys[j],
              down(n++));
        }
      } else {
        var kx = left;
        for (final key in u.keys) {
          final w = _capWide(key);
          if (key == 'mouse' || key == 'drag') {
            _mouse(c, Offset(kx + w / 2, _tall / 2 - 4), down(n++),
                drag: key == 'drag');
          } else {
            _key(c, Rect.fromLTWH(kx, (_tall - _cap) / 2 - 4, w, _cap), key,
                down(n++));
          }
          kx += w + _gap;
        }
      }
      if (words) {
        final tp = _text(t('k_${u.does}'), 21, Vint.paperLight);
        tp.paint(c, Offset(x + (_wide[i] - tp.width) / 2, _tall + 1));
      }
      x += _wide[i] + _apart;
    }
    c.restore();
  }

  /// A key seen a little from above; [down], from 0 to 1, sinks it.
  void _key(Canvas c, Rect r, String key, double down) {
    const deep = 7.0;
    final round = Radius.circular(r.height * .22);
    final base = RRect.fromRectAndRadius(r.translate(0, deep), round);
    c.drawRRect(base, _p(const Color(0xFFB9A98C)));
    c.drawRRect(base, _line(3));
    final top = r.translate(0, down * (deep - 1.5));
    final face = RRect.fromRectAndRadius(top, round);
    c.drawRRect(
        face, _p(Color.lerp(const Color(0xFFFFFAEE), Vint.mustard, down)!));
    c.drawRRect(face, _line(3));
    final o = top.center;
    final turn = switch (key) {
      'up' => 0.0,
      'right' => math.pi / 2,
      'down' => math.pi,
      'left' => -math.pi / 2,
      _ => null,
    };
    if (turn != null) {
      // Drawn: it does not depend on the letters having arrows.
      final s = r.height * .26;
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(turn);
      c.drawPath(
          Path()
            ..moveTo(0, -s)
            ..lineTo(s, s * .1)
            ..lineTo(s * .38, s * .1)
            ..lineTo(s * .38, s)
            ..lineTo(-s * .38, s)
            ..lineTo(-s * .38, s * .1)
            ..lineTo(-s, s * .1)
            ..close(),
          _p(Vint.ink));
      c.restore();
      return;
    }
    final tp = _text(key == 'space' ? t('space') : key,
        key == 'space' ? 22 : r.height * .56, Vint.ink);
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  /// A mouse, with the button to press in red. With [drag] it goes from
  /// side to side with the button held.
  void _mouse(Canvas c, Offset at, double down, {bool drag = false}) {
    if (drag) {
      c.drawLine(at + const Offset(-32, 41), at + const Offset(32, 41),
          Paint()
            ..color = Vint.mustard
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round);
      at += Offset(math.sin(_watch.elapsedMilliseconds / 420) * 17, 0);
      down = 1;
    }
    final r = Rect.fromCenter(center: at, width: 46, height: 66);
    final body = RRect.fromRectAndRadius(r, const Radius.circular(23));
    c.drawRRect(body.shift(const Offset(0, 5)), _p(Vint.ink));
    c.drawRRect(body, _p(const Color(0xFFFFFAEE)));
    c.save();
    c.clipRRect(body);
    c.drawRect(
        Rect.fromLTRB(r.left, r.top, at.dx, at.dy - 5),
        _p(Color.lerp(const Color(0xFFF2A79B), Vint.red, down)!));
    c.restore();
    c.drawLine(Offset(r.left, at.dy - 5), Offset(r.right, at.dy - 5), _line(3));
    c.drawLine(Offset(at.dx, r.top), Offset(at.dx, at.dy - 5), _line(3));
    c.drawRRect(body, _line(3));
    if (down > .3 && !drag) {
      // Click!
      for (final a in const [-2.7, -2.2, -1.7]) {
        final d = Offset(math.cos(a), math.sin(a));
        final from = at + const Offset(-6, -14);
        c.drawLine(
            from + d * 27,
            from + d * (29 + 8 * down),
            Paint()
              ..color = Vint.mustard
              ..strokeWidth = 4
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(_KeysPainter old) => true;
}
