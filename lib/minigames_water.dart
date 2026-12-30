// A game about gravity: a big bucket pours its water out, and the player
// draws guides with the mouse to lead it into a smaller one. What misses
// is lost. It all happens on the Earth, and level by level more things
// stand in the water's way: rocks, planks, a wall, a roof, things that move.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'minigames.dart';

final Map<String, MiniGame Function(int seed, MiniCtx ctx)> waterMinis = {
  'water': WaterMini.new,
};

const waterStrings = <String, Map<String, String>>{
  'ca': {
    'm_water': "El cubell d'aigua",
    'h_water':
        "La gravetat estira l'aigua cap avall. Dibuixa guies amb el ratolí perquè l'aigua del cubell gran esquivi els obstacles i ompli el petit. Quan deixes anar el llapis, surt l'aigua!",
    'waterdraw': "Dibuixa amb el ratolí un camí per a l'aigua",
    'waterkeys':
        "Quan deixes anar el llapis, surt l'aigua · ESBORRA treu l'última guia",
    'waterwhy': "L'aigua només baixa, i com més cau més de pressa va",
    'waterin': "L'aigua cau en",
    'waterg': 'Gravetat',
    'waterredo': 'Torna a començar (R)',
    'waterink': 'Llapis',
    'waterlost': 'Perduda',
    'waterfull': 'Ple!',
    'waterspill': "Massa aigua perduda: torna-hi!",
    'waterlevel': 'Nivell',
  },
  'es': {
    'm_water': 'El cubo de agua',
    'h_water':
        'La gravedad tira del agua hacia abajo. Dibuja guías con el ratón para que el agua del cubo grande esquive los obstáculos y llene el pequeño. ¡Cuando sueltas el lápiz, sale el agua!',
    'waterdraw': 'Dibuja con el ratón un camino para el agua',
    'waterkeys':
        'Cuando sueltas el lápiz, sale el agua · BORRAR quita la última guía',
    'waterwhy': 'El agua solo baja, y cuanto más cae más deprisa va',
    'waterin': 'El agua cae en',
    'waterg': 'Gravedad',
    'waterredo': 'Volver a empezar (R)',
    'waterink': 'Lápiz',
    'waterlost': 'Perdida',
    'waterfull': '¡Lleno!',
    'waterspill': 'Demasiada agua perdida: ¡otra vez!',
    'waterlevel': 'Nivel',
  },
  'en': {
    'm_water': 'The water bucket',
    'h_water':
        'Gravity pulls water down. Draw guides with the mouse so the water from the big bucket gets past the obstacles and fills the small one. When you let go of the pencil, the water comes out!',
    'waterdraw': 'Draw a path for the water with the mouse',
    'waterkeys':
        'Let go of the pencil and the water comes out · BACKSPACE removes the last guide',
    'waterwhy':
        'Water only runs down, and the further it falls the faster it goes',
    'waterin': 'The water falls in',
    'waterg': 'Gravity',
    'waterredo': 'Start again (R)',
    'waterink': 'Pencil',
    'waterlost': 'Lost',
    'waterfull': 'Full!',
    'waterspill': 'Too much water lost: try again!',
    'waterlevel': 'Level',
  },
};

String _say(MiniCtx ctx, String key) =>
    (waterStrings[ctx.lang] ?? waterStrings['ca']!)[key] ?? key;

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The Earth's gravity on the sheet, in its units a second squared.
const _pull = 620.0;

/// A plank in the water's way: where its middle is, half its length and
/// how it leans. Some slide to and fro, some rock like a seesaw, and the
/// roof over the small bucket goes wherever the bucket goes.
class Bar {
  const Bar(this.mid, this.half, this.lean,
      {this.slide = Offset.zero,
      this.rock = 0,
      this.pace = 1,
      this.ride = false});
  final Offset mid, slide;
  final double half, lean, rock, pace;
  final bool ride;
  bool get moves => slide != Offset.zero || rock != 0;

  /// Its two ends at time [t], moved [shift] sideways.
  (Offset, Offset) at(double t, double shift) {
    final s = math.sin(t * pace);
    final m = mid + slide * s + Offset(shift, 0);
    final a = lean + rock * s;
    final u = Offset(math.cos(a), math.sin(a)) * half;
    return (m - u, m + u);
  }
}

class Drop {
  Drop(this.x, this.y, this.vx, this.vy);
  double x, y, vx, vy;
}

class WaterMini extends MiniGame {
  WaterMini(super.seed, super.ctx);

  static const floor = 418.0, total = 100;
  static const _reach = 7.5; // a drop and half a guide
  static const _top = 92.0; // nothing is drawn above the spout

  /// Drops the small bucket needs, how wide it is and how much line there
  /// is to draw with.
  /// Half of what is poured is enough: the small bucket holds no more,
  /// and all of it would run over.
  int get need => 50;
  double get mouth => ctx.older ? 54 : 68;
  double get inkMax => ctx.older ? 780 : 1050;

  double _w = 900;
  bool _laid = false;
  int level = 0;

  /// The spout, the small bucket, which way it lies and what stands in
  /// between: rocks and planks.
  double sx = 0, tx = 0;
  int dir = 1;
  final rocks = <Offset>[];
  final bars = <Bar>[];
  static const _rockSize = 24.0;
  static const _barReach = 10.5; // a drop and half a plank

  /// Where each plank is right now.
  List<(Offset, Offset)> get _planks =>
      [for (final b in bars) b.at(clock, b.ride ? tx - _home : 0)];

  /// From the seventh level on the small bucket does not keep still.
  double _home = 0;
  bool get sliding => level >= 6;

  /// Water that missed: it stays on the ground, in puddles.
  final puddle = <({double x, double t})>[];

  final strokes = <List<Offset>>[];
  double ink = 0;
  bool _drawing = false;

  final drops = <Drop>[];
  final splashes = <({double x, double t})>[];
  int poured = 0, got = 0, lost = 0;

  /// The water waits for the pencil: it comes out a moment after the first
  /// guide is let go of.
  bool released = false;
  double wait = 0, _spawn = 0, _after = 0, _end = 0;

  /// Goes at this level that have gone wrong. It is the same one again
  /// each time, but nobody is stuck in one for ever.
  int misses = 0;
  static const _goes = 4;
  bool won = false;

  bool get pouring => released && wait <= 0 && poured < total;

  /// The colour of the guides: like nothing else there is on the sheet.
  static const _pencil = Color(0xFFFF2E93);
  static const _tall = 46.0; // the small bucket
  double get _bucketTop => floor - _tall;

  double _tilt = .25; // how far the big bucket is tipped
  double _hit = 0; // seconds since water last fell into the small one
  bool _over = false; // the mouse is on that button
  Rect _redo = Rect.zero; // the button that starts the level again

  /// The same level again, just as it was but with no guides and the big
  /// bucket full.
  void restart() {
    if (_end > 0 && won) return;
    _clear();
  }

  void _clear() {
    strokes.clear();
    drops.clear();
    ink = 0;
    poured = got = lost = 0;
    _spawn = _after = _end = 0;
    _drawing = false;
    released = false;
    wait = 0;
    puddle.clear();
    splashes.clear();
  }

  void _pour() {
    if (released) return;
    released = true;
    wait = .3;
  }

  void _lay() {
    _clear();
    misses = 0;
    sx = 80 + rnd.nextDouble() * (_w - 160);
    dir = sx < _w / 2 ? 1 : -1;
    tx = (sx + dir * (170 + rnd.nextDouble() * 150))
        .clamp(70.0, math.max(70.0, _w - 70));
    _home = tx;
    // What stands in the way, a little worse each level. None of it lies
    // flat, so no water is left standing on it, and there is always a way
    // over or under that the pencil can reach.
    rocks.clear();
    bars.clear();
    Offset on(double f, double y) => Offset(sx + (tx - sx) * f, y);
    void rock(double f, double y) => rocks
        .add(on(f + (rnd.nextDouble() - .5) * .1, y + rnd.nextDouble() * 30));
    // Leaning this way a plank runs the water back towards the spout.
    final back = -dir * .28;
    final stage = level + (ctx.older ? 1 : 0);
    switch (stage <= 8 ? stage : 2 + (stage - 2) % 7) {
      case 0:
        break;
      case 1:
        rock(.5, 215);
      case 2:
        bars.add(Bar(on(.5, 235), 52, back));
      case 3: // a wall: over the top or underneath
        bars.add(Bar(on(.55, 235), 62, math.pi / 2 - dir * .12));
      case 4: // a roof over the bucket: the water has to slip in under it
        bars.add(Bar(Offset(tx, 296), 56, dir * .22, ride: true));
        rock(.4, 190);
      case 5: // a plank that will not keep still
        bars.add(
            Bar(on(.5, 240), 50, back, slide: const Offset(55, 0), pace: 1.1));
      case 6: // a seesaw
        bars.add(Bar(on(.45, 225), 58, 0, rock: .45, pace: 1.3));
        rock(.6, 285);
      case 7: // two steps, both the wrong way
        bars.add(Bar(on(.33, 190), 45, back));
        bars.add(Bar(on(.72, 285), 45, back));
      default: // a wall and then a roof
        bars.add(Bar(on(.45, 215), 55, math.pi / 2 - dir * .12));
        bars.add(Bar(Offset(tx, 296), 56, dir * .22, ride: true));
    }
    // The second time round, a rock more.
    if (stage > 8) rock(.6, 160);
  }

  void _finish(bool ok) {
    won = ok;
    _end = 2.8;
    if (ok) {
      add(60);
    } else {
      misses++;
    }
  }

  /// The small bucket's two sides: water that hits them from outside
  /// bounces off.
  List<(Offset, Offset)> get _walls {
    final m = mouth / 2;
    return [
      (Offset(tx - m, _bucketTop), Offset(tx - m + 5, floor)),
      (Offset(tx + m, _bucketTop), Offset(tx + m - 5, floor)),
    ];
  }

  void _bounce(Drop d, Offset a, Offset b, [double reach = _reach]) {
    final ab = b - a, len2 = ab.distanceSquared;
    final p = Offset(d.x, d.y);
    final f = len2 == 0
        ? 0.0
        : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
    final q = a + ab * f;
    var n = p - q;
    final dist = n.distance;
    if (dist >= reach) return;
    n = dist < .001 ? const Offset(0, -1) : n / dist;
    d.x = q.dx + n.dx * reach;
    d.y = q.dy + n.dy * reach;
    final into = d.vx * n.dx + d.vy * n.dy;
    if (into < 0) {
      d.vx -= n.dx * into * 1.05;
      d.vy -= n.dy * into * 1.05;
    }
    // A little rub: on a flat guide the water ends up standing still.
    d.vx *= .997;
    d.vy *= .997;
  }

  void _step(double h) {
    final walls = _walls;
    final planks = _planks;
    final m = mouth / 2;
    for (var i = drops.length - 1; i >= 0; i--) {
      final d = drops[i];
      d.vy += _pull * h;
      final speed = math.sqrt(d.vx * d.vx + d.vy * d.vy);
      if (speed > 900) {
        d.vx *= 900 / speed;
        d.vy *= 900 / speed;
      }
      d.x += d.vx * h;
      d.y += d.vy * h;
      for (final s in strokes) {
        for (var j = 1; j < s.length; j++) {
          _bounce(d, s[j - 1], s[j]);
        }
      }
      for (final (a, b) in walls) {
        _bounce(d, a, b);
      }
      for (final (a, b) in planks) {
        _bounce(d, a, b, _barReach);
      }
      for (final r in rocks) {
        final n = Offset(d.x, d.y) - r;
        final dist = n.distance;
        if (dist < _rockSize + 4 && dist > .001) {
          final u = n / dist;
          d.x = r.dx + u.dx * (_rockSize + 4);
          d.y = r.dy + u.dy * (_rockSize + 4);
          final into = d.vx * u.dx + d.vy * u.dy;
          if (into < 0) {
            d.vx -= u.dx * into * 1.2;
            d.vy -= u.dy * into * 1.2;
          }
        }
      }
      if (d.y > _bucketTop + 10 && (d.x - tx).abs() < m - 2) {
        if (got < need) {
          drops.removeAt(i);
          got++;
          _hit = .18;
          score++;
        } else {
          // Full to the brim: what comes now runs over the side.
          final side = d.x < tx ? -1.0 : 1.0;
          d
            ..x = tx + side * (m + _reach + 1)
            ..y = _bucketTop - 2
            ..vx = side * (50 + rnd.nextDouble() * 50)
            ..vy = -60;
        }
      } else if (d.y > floor || d.x < -20 || d.x > _w + 20) {
        drops.removeAt(i);
        lost++;
        if (d.y > floor) {
          // It does not vanish: it stays where it fell.
          splashes.add((x: d.x, t: clock));
          puddle.add((x: d.x, t: clock));
          if (puddle.length > 140) puddle.removeAt(0);
        }
      }
    }
  }

  @override
  void update(double dt) {
    if (!_laid) {
      _laid = true;
      _lay();
    }
    dt = math.min(dt, .05);
    if (sliding && _end <= 0) {
      tx = (_home + math.sin(clock * .9) * 46)
          .clamp(50.0, math.max(50.0, _w - 50));
    }
    splashes.removeWhere((s) => clock - s.t > .4);
    _hit = math.max(0, _hit - dt);
    final tip = !released || wait > 0
        ? .25
        : poured < total
            ? 1.75
            : 1.1;
    _tilt += (tip - _tilt) * math.min(1.0, dt * 4);
    if (_end > 0) {
      _end -= dt;
      if (_end <= 0) {
        if (won || misses >= _goes) {
          level++;
          _lay();
        } else {
          _clear();
        }
        return;
      }
    } else if (!released) {
      // Nothing yet: there is all the time in the world to draw.
    } else if (wait > 0) {
      wait -= dt;
    } else if (poured < total) {
      _spawn += dt * 26;
      while (_spawn >= 1 && poured < total) {
        _spawn--;
        poured++;
        drops.add(Drop(sx + (rnd.nextDouble() - .5) * 8, 82,
            dir * 22 + (rnd.nextDouble() - .5) * 22, 40));
      }
    } else {
      _after += dt;
      // Water left standing on a flat guide never arrives: it is lost too.
      if (drops.isEmpty || _after > 6) _finish(got >= need);
    }
    final n = (dt * 240).ceil().clamp(1, 12);
    for (var i = 0; i < n; i++) {
      _step(dt / n);
    }
    if (_end <= 0 && got >= need) _finish(true);
    // Not enough left to fill it: no need to watch the rest go by.
    if (_end <= 0 && lost > total - need) _finish(false);
  }

  @override
  void key(String k) {
    if (k == 'r') restart();
    if (_end > 0) return;
    if (k == 'back' && strokes.isNotEmpty) {
      final s = strokes.removeLast();
      for (var j = 1; j < s.length; j++) {
        ink -= (s[j] - s[j - 1]).distance;
      }
      ink = math.max(0, ink);
      _drawing = false;
    } else if (k == ' ' || k == 'enter') {
      _pour();
    }
  }

  @override
  void pointer(String kind, Offset at) {
    _over = _redo.contains(at);
    if (kind == 'down' && _over) {
      restart();
      return;
    }
    if (_end > 0) return;
    final p = Offset(
        at.dx.clamp(4.0, math.max(4.0, _w - 4)), at.dy.clamp(_top, floor - 4));
    switch (kind) {
      case 'down':
        _drawing = ink < inkMax;
        if (_drawing) strokes.add([p]);
      case 'move':
        if (!_drawing || strokes.isEmpty) return;
        final d = (p - strokes.last.last).distance;
        if (d < 8 || ink + d > inkMax) return;
        strokes.last.add(p);
        ink += d;
      case 'up':
        if (!_drawing) return;
        _drawing = false;
        if (strokes.isNotEmpty && strokes.last.length < 2) strokes.removeLast();
        // A slip of the hand is not a guide yet.
        if (ink >= 40) _pour();
    }
  }

  void _sky(Canvas c, double w) {
    const h = MiniGame.high;
    final all = Rect.fromLTWH(0, 0, w, h);
    const colours = [Color(0xFFA3C4D1), Color(0xFFE6DDCA)];
    c.drawRect(
        all,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colours)
              .createShader(all));
    for (var i = 0; i < 4; i++) {
      final x = ((i * 280.0 + clock * (6 + i * 2)) % (w + 240)) - 120;
      final y = 120.0 + (i * 61) % 130;
      for (final (dx, k) in const [(-24.0, .7), (0.0, 1.0), (24.0, .75)]) {
        c.drawCircle(Offset(x + dx, y), 22 * k, _p(const Color(0xBBFFFFFF)));
      }
    }
    c.drawRect(
        Rect.fromLTWH(0, floor, w, h - floor), _p(const Color(0xFF8FC25A)));
    c.drawRect(Rect.fromLTWH(0, floor, w, 5), _p(const Color(0x33000000)));
  }

  /// A wooden bucket [wide] at the mouth and [tall], standing on (0, 0),
  /// with water up to [full] of it and a surface that never quite settles.
  void _bucket(Canvas c, double wide, double tall, double full) {
    final shape = Path()
      ..moveTo(-wide / 2, -tall)
      ..lineTo(wide / 2, -tall)
      ..lineTo(wide / 2 - 5, 0)
      ..lineTo(-wide / 2 + 5, 0)
      ..close();
    // The handle, behind.
    c.drawArc(
        Rect.fromCenter(
            center: Offset(0, -tall), width: wide * .9, height: tall * .7),
        math.pi,
        math.pi,
        false,
        _s(const Color(0xFF6B4322), 3));
    c.drawPath(shape, _p(const Color(0xFFC98F4E)));
    if (full > 0) {
      c.save();
      c.clipPath(shape);
      final top = -tall * full.clamp(0.0, 1.0);
      final water = Path()..moveTo(-wide / 2, 2);
      for (var x = -wide / 2; x <= wide / 2 + 4; x += 4) {
        water.lineTo(x, top + math.sin(clock * 5 + x * .22) * 2.2);
      }
      water
        ..lineTo(wide / 2, 2)
        ..close();
      c.drawPath(water, _p(const Color(0xFF3D9BE9)));
      c.drawPath(water.shift(const Offset(0, 5)), _p(const Color(0x332A6FB8)));
      c.restore();
    }
    c.drawPath(shape, _s(Vint.ink, 3));
    for (final f in const [.25, .75]) {
      c.drawLine(Offset(-wide / 2 + 5 * f, -tall * (1 - f)),
          Offset(wide / 2 - 5 * f, -tall * (1 - f)), _s(Vint.ink, 2.5));
    }
  }

  /// The button to start the level again. It beats when that is the only
  /// thing left to do: no pencil and the bucket not filling.
  void _drawRedo(Canvas c, Offset at) {
    final stuck = _end > 0 ? !won : ink > inkMax - 12 && _hit <= 0;
    final k = (_over ? 1.05 : 1.0) + (stuck ? .05 * math.sin(clock * 8) : 0.0);
    _redo = Rect.fromCenter(center: at, width: 240, height: 44);
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(k);
    final r = Rect.fromCenter(center: Offset.zero, width: 240, height: 44);
    card(c, r, Vint.red, radius: 22, edge: 3, drop: 4);
    // An arrow that goes round.
    const o = Offset(-97, 0);
    c.drawArc(Rect.fromCircle(center: o, radius: 10), -.6, -4.9, false,
        _s(Colors.white, 4));
    final tip = o + Offset.fromDirection(-.6, 10);
    c.drawPath(
        Path()
          ..moveTo(tip.dx + 5, tip.dy - 7)
          ..lineTo(tip.dx + 4, tip.dy + 6)
          ..lineTo(tip.dx - 8, tip.dy + 2)
          ..close(),
        _p(Colors.white));
    label(c, _say(ctx, 'waterredo'), const Offset(14, 0), 17, Colors.white,
        font: 'Rubik', weight: FontWeight.w800, maxWidth: 200);
    c.restore();
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    _sky(c, w);
    const fg = Vint.ink;

    // The rock in the way.
    for (final r in rocks) {
      c.drawCircle(r, _rockSize, _p(const Color(0xFF8D8478)));
      c.drawCircle(r + const Offset(-7, -8), 8, _p(const Color(0x55FFFFFF)));
      c.drawCircle(r, _rockSize, _s(Vint.ink, 3));
    }

    // The planks: dark wood the ones that keep still, red the ones that
    // move, each with what it moves on.
    for (var i = 0; i < bars.length; i++) {
      final bar = bars[i];
      final (a, b) = bar.at(clock, bar.ride ? tx - _home : 0);
      if (bar.slide != Offset.zero) {
        c.drawLine(bar.mid - bar.slide - (b - a) / 2,
            bar.mid + bar.slide + (b - a) / 2, _s(const Color(0x44000000), 3));
      }
      if (bar.rock != 0) {
        c.drawPath(
            Path()
              ..moveTo(bar.mid.dx, bar.mid.dy)
              ..lineTo(bar.mid.dx - 13, bar.mid.dy + 26)
              ..lineTo(bar.mid.dx + 13, bar.mid.dy + 26)
              ..close(),
            _p(const Color(0xFF8D8478)));
      }
      c.drawLine(a, b, _s(Vint.ink, 15));
      c.drawLine(
          a,
          b,
          _s(bar.moves ? const Color(0xFFD2694C) : const Color(0xFF9A6B3F),
              10));
      if (bar.rock != 0) c.drawCircle(bar.mid, 3.5, _p(Vint.ink));
    }

    // The guides.
    for (final s in strokes) {
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      c.drawPath(path, _s(Colors.white, 13));
      c.drawPath(path, _s(Vint.ink, 10));
      c.drawPath(path, _s(_pencil, 6.5));
    }

    // The water.
    // Drops that touch run into one another, as water does: they are
    // painted soft and the edge is made sharp again, so that a stream is a
    // stream and not a string of beads. The puddles go in with them.
    final all = Rect.fromLTWH(0, 0, w, MiniGame.high);
    c.saveLayer(
        all,
        Paint()
          ..colorFilter = const ColorFilter.matrix(<double>[
            1, 0, 0, 0, 0, //
            0, 1, 0, 0, 0, //
            0, 0, 1, 0, 0, //
            0, 0, 0, 24, -2300,
          ]));
    c.saveLayer(
        all, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4));
    const water = Color(0xFF3D9BE9);
    for (final d in drops) {
      // Stretched along the way it is going.
      final v = Offset(d.vx, d.vy);
      final long = (v.distance / 90).clamp(0.0, 9.0);
      final u = v.distance < 1 ? Offset.zero : v / v.distance;
      c.drawLine(Offset(d.x, d.y) - u * long, Offset(d.x, d.y) + u * long,
          _s(water, 13));
    }
    for (final q in puddle) {
      final f = ((clock - q.t) / .5).clamp(0.0, 1.0);
      c.drawOval(
          Rect.fromCenter(
              center: Offset(q.x, floor - 2), width: 14 + f * 16, height: 12),
          _p(water));
    }
    c.restore();
    c.restore();
    // The light on it.
    for (var i = 0; i < drops.length; i += 3) {
      final d = drops[i];
      c.drawCircle(
          Offset(d.x - 1.6, d.y - 2), 1.6, _p(const Color(0xCCFFFFFF)));
    }
    for (var i = 0; i < puddle.length; i += 3) {
      c.drawLine(Offset(puddle[i].x - 5, floor - 3),
          Offset(puddle[i].x + 3, floor - 3), _s(const Color(0x88FFFFFF), 1.5));
    }
    for (final s in splashes) {
      final f = (clock - s.t) / .4;
      c.drawArc(
          Rect.fromCenter(
              center: Offset(s.x, floor), width: 10 + f * 26, height: 14),
          math.pi,
          math.pi,
          false,
          _s(const Color(0xFF3D9BE9).withAlpha((220 * (1 - f)).round()), 2.5));
    }

    // The big bucket, tipping over when it pours.
    c.save();
    c.translate(sx - dir * 30, 66);
    c.rotate(dir * _tilt);
    c.translate(0, 28);
    // It empties as it pours.
    _bucket(c, 64, 56, .85 * (1 - poured / total));
    c.restore();
    if (pouring) {
      // The stream out of it, never quite the same width.
      c.drawLine(Offset(sx - dir * 4, 70), Offset(sx, 86),
          _s(const Color(0xDD3D9BE9), 8 + math.sin(clock * 22) * 1.5));
    }
    // The small one, filling up.
    c.save();
    // A little shake each time water lands in it, and a few drops thrown
    // up over the rim.
    c.translate(tx + (_hit > 0 ? math.sin(clock * 60) * 1.5 : 0), floor);
    _bucket(c, mouth, _tall, got / need);
    if (_hit > 0) {
      final f = 1 - _hit / .18;
      for (final k in const [-1.0, 0.0, 1.0]) {
        c.drawCircle(Offset(k * mouth * .3, -_tall - 6 - f * 16),
            3 * (1 - f) + 1, _p(const Color(0xCC3D9BE9)));
      }
    }
    c.restore();
    label(c, '${(100 * got / need).clamp(0, 100).round()}%',
        Offset(tx, _bucketTop - 20), 24, fg);

    // In the top corner away from the big bucket: the button that starts
    // the level again, and under it which way gravity pulls.
    final corner = dir > 0 ? w - 135 : 135.0;
    _drawRedo(c, Offset(corner, 31));
    label(
        c,
        '${_say(ctx, 'waterlevel')} ${level + 1} · ${_say(ctx, 'waterg')}: 9,8 m/s²',
        Offset(corner + 12, 76),
        15,
        fg,
        maxWidth: 230);
    final arrow = Offset(corner - 112, 64);
    const long = 16.0;
    c.drawLine(arrow, arrow + const Offset(0, long), _s(Vint.red, 4));
    c.drawPath(
        Path()
          ..moveTo(arrow.dx - 7, arrow.dy + long - 2)
          ..lineTo(arrow.dx + 7, arrow.dy + long - 2)
          ..lineTo(arrow.dx, arrow.dy + long + 8)
          ..close(),
        _p(Vint.red));

    // The pencil that is left, and the water that got away.
    const bar = Rect.fromLTWH(18, 420, 150, 12);
    label(c, _say(ctx, 'waterink'), Offset(bar.center.dx, 406), 16, fg,
        font: 'Rubik', weight: FontWeight.w800);
    c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(6)),
        _p(const Color(0x55000000)));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(bar.left, bar.top,
                bar.width * (1 - ink / inkMax).clamp(0.0, 1.0), bar.height),
            const Radius.circular(6)),
        _p(_pencil));
    c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(6)),
        _s(Vint.ink, 2));
    if (lost > 0) {
      label(c, '${_say(ctx, 'waterlost')}: $lost', Offset(w - 90, 426), 18,
          lost > total - need ? Vint.red : Vint.ink,
          font: 'Rubik', weight: FontWeight.w800);
    }

    if (_end > 0) {
      // How it went, on a band along the top edge.
      final band = Rect.fromCenter(
          center: Offset(w / 2, 26), width: math.min(w - 330, 420), height: 40);
      if (band.width > 120) {
        card(c, band, won ? const Color(0xFF3FAE5A) : const Color(0xFFF0B7A6),
            radius: 20, edge: 2, drop: 3);
        label(c, _say(ctx, won ? 'waterfull' : 'waterspill'), band.center, 22,
            won ? Colors.white : Vint.ink,
            maxWidth: band.width - 20);
      }
    }
    // What to do, in a strip along the bottom edge, out of the way of
    // the drawing; and why, small, under the gravity at the top.
    final strip = Rect.fromLTRB(190, 419, w - 170, 447);
    if ((level == 0 || !released) && _end <= 0 && strip.width > 180) {
      card(c, strip, const Color(0xE6FBF1DA), radius: 12, edge: 2, drop: 2);
      label(c, _say(ctx, 'waterdraw'), strip.center - const Offset(0, 6), 13,
          Vint.ink,
          font: 'Rubik', weight: FontWeight.w800, maxWidth: strip.width - 14);
      label(c, _say(ctx, 'waterkeys'), strip.center + const Offset(0, 7), 11,
          Vint.inkSoft,
          font: 'Rubik', weight: FontWeight.w700, maxWidth: strip.width - 14);
    }
    if (!released && strokes.isEmpty) {
      label(c, _say(ctx, 'waterwhy'), Offset(corner, 104), 12, fg,
          font: 'Rubik', weight: FontWeight.w700, maxWidth: 250);
    }
  }
}
