// Two games of aim and timing: shooting at the tins that fall, and keeping
// a feather in the air by clapping under it.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'minigames_extra.dart' show sceneHorizon;

final Map<String, MiniGame Function(int seed, MiniCtx ctx)> airMinis = {
  'cans': CansMini.new,
  'feather': FeatherMini.new,
};

const airStrings = <String, Map<String, String>>{
  'ca': {
    'm_cans': 'Tir a les llaunes',
    'h_cans':
        "Clica les llaunes que cauen abans que toquin a terra. Les daurades valen més. Les bombes, ni tocar-les! La caixa verda et dona una metralleta: mantén el botó premut. Les dianes que s'aixequen posen la càmera lenta: com més al centre, més dura.",
    'canshint': 'Apunta amb el ratolí i clica',
    'm_feather': 'La ploma',
    'h_feather':
        "Que no caigui la ploma! Posa la manxa a sota amb ← → o el ratolí i prem-la amb ESPAI per bufar.",
    'featherhint': '← → mou la manxa · ESPAI bufa',
  },
  'es': {
    'm_cans': 'Tiro a las latas',
    'h_cans':
        'Haz clic en las latas que caen antes de que toquen el suelo. Las doradas valen más. ¡Las bombas, ni tocarlas! La caja verde te da una ametralladora: mantén el botón pulsado. Las dianas que se levantan ponen la cámara lenta: cuanto más al centro, más dura.',
    'canshint': 'Apunta con el ratón y haz clic',
    'm_feather': 'La pluma',
    'h_feather':
        '¡Que no caiga la pluma! Pon el fuelle debajo con ← → o el ratón y apriétalo con ESPACIO para soplar.',
    'featherhint': '← → mueve el fuelle · ESPACIO sopla',
  },
  'en': {
    'm_cans': 'Tin shooting',
    'h_cans':
        'Click the tins as they fall, before they reach the ground. Golden ones are worth more. Leave the bombs alone! The green crate gives you a machine gun: hold the button down. The targets that pop up bring slow motion: the nearer the middle, the longer it lasts.',
    'canshint': 'Aim with the mouse and click',
    'm_feather': 'The feather',
    'h_feather':
        'Keep the feather up! Put the bellows under it with ← → or the mouse and squeeze them with SPACE to blow.',
    'featherhint': '← → move the bellows · SPACE blows',
  },
};

String _say(MiniCtx ctx, String key) =>
    (airStrings[ctx.lang] ?? airStrings['ca']!)[key] ?? key;

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

// -------------------------------------------------------------------- tins

/// A tin on its way down. [kind]: 0 a plain one, 1 golden, 2 a bomb,
/// 3 a crate with a machine gun in it.
class Tin {
  Tin(this.x, this.y, this.vy, this.kind, this.colour);
  double x, y, vy, vx = 0, turn = 0, spin = 0, gone = 0;
  final int kind;
  final Color colour;
  bool hit = false;
}

class _Coin {
  _Coin(this.x, this.y, this.vx, this.vy);
  double x, y, vx, vy;
  bool landed = false;
}

/// Tins fall from above: a click on one sends it flying.
class CansMini extends MiniGame {
  CansMini(super.seed, super.ctx);

  static const _floor = 404.0, reach = 36.0;
  static const _colours = [
    Color(0xFFE0483A),
    Color(0xFF2E9E5B),
    Color(0xFF3565C9),
    Color(0xFF7B4FD6),
    Color(0xFFFF8F3F),
  ];

  final tins = <Tin>[];
  final _sparks = <({Offset at, Offset v, double t})>[];

  /// What a bomb leaves on the screen, and how long each stain lasts.
  static const sootSeconds = 5.0;
  final _soot = <({Offset at, double r, double t})>[];
  double _blast = 0;

  /// Coins in the air, and how many have landed in each strip of floor:
  /// they pile up there for the rest of the game.
  final _coins = <_Coin>[];
  final _piles = <int, int>{};
  static const _coinsEach = 22, _pileMost = 32;

  /// The strip where a coin that comes down on [strip] ends up: it rolls
  /// down the sides of the pile, so that they grow as heaps, not towers.
  int _settle(int strip, int first, int last) {
    int tall(int s) => s < first || s > last ? 9999 : _piles[s] ?? 0;
    for (var at = strip;;) {
      final next = tall(at - 1) <= tall(at + 1) ? at - 1 : at + 1;
      if (tall(at) - tall(next) < 3) return at;
      at = next;
    }
  }
  Offset _blastAt = Offset.zero;
  double _wait = .8, _w = 900;
  Offset aim = const Offset(450, 220);
  double _bang = 0;
  Offset _bangAt = Offset.zero;
  int streak = 0, shot = 0;

  double get _pace => math.max(ctx.older ? .32 : .5, .95 - clock * .006);

  /// The stall is narrower for the younger ones: less far to go with the
  /// mouse from one tin to the next.
  double get _wide => ctx.older ? _w - 120 : math.min(_w - 120, 520.0);
  double get _from => (_w - _wide) / 2;

  /// Bullets of the machine gun, which fires by itself while the button
  /// is held down.
  int ammo = 0;
  static const crate = 24, mostAmmo = 48;
  bool _held = false;
  double _next = 0, _rattle = 0;

  /// What a burst leaves in the air: bullets on their way, empty shells,
  /// smoke from the muzzle and the marks where they strike.
  final _fx = math.Random();
  final _tracers = <({Offset from, Offset to, double t})>[];
  final _shells = <({Offset at, Offset v, double t})>[];
  final _smoke = <({Offset at, double t})>[];
  final _strikes = <({Offset at, double turn, double t})>[];
  static const _tracerLife = .1, _shellLife = .9, _smokeLife = .6;
  static const _strikeLife = .22, _barrel = 78.0;

  /// The gun stands on the counter and turns towards the sights.
  Offset get _mount => Offset(_w / 2, _floor + 12);
  double get _gunTurn {
    final d = aim - _mount;
    return math.atan2(math.min(d.dy, -24), d.dx);
  }

  Offset get _muzzle => _mount + Offset.fromDirection(_gunTurn, _barrel);

  void _burstFx() {
    double off(double r) => (_fx.nextDouble() - .5) * 2 * r;
    final to = aim + Offset(off(9), off(9));
    _tracers.add((from: _muzzle, to: to, t: clock));
    _strikes.add((at: to, turn: off(math.pi), t: clock));
    _smoke.add((at: _muzzle + Offset(off(5), off(5)), t: clock));
    // Shells jump out to the side away from the shot.
    final side = aim.dx > _mount.dx ? -1.0 : 1.0;
    _shells.add((
      at: _mount + Offset.fromDirection(_gunTurn, 14),
      v: Offset(side * (130 + off(50)), -270 + off(60)),
      t: clock
    ));
  }

  /// Targets that pop up from the counter, as at the fair: each one hit
  /// adds seconds of slow motion, with more tins falling. The nearer the
  /// middle, the more seconds.
  final pops = <({double x, double at})>[];
  static const popSeconds = 3.2, mostSlow = 16.0;
  double slow = 0, _popWait = 5;

  /// The rings of a target from the middle out: how far each reaches, the
  /// seconds it gives and its points.
  static const rings = [
    (r: 11.0, seconds: 8.0, points: 30),
    (r: 22.0, seconds: 5.0, points: 20),
    (r: 33.0, seconds: 3.0, points: 15),
    (r: 44.0, seconds: 1.5, points: 10),
  ];

  /// The seconds just won, shown for a moment where the target was.
  final _won = <({Offset at, double seconds, double t})>[];

  /// How far up a target is, from 0 to 1.
  double _risen(({double x, double at}) p) {
    final t = clock - p.at;
    return (math.min(t, popSeconds - t) / .25).clamp(0.0, 1.0);
  }

  Offset _popAt(({double x, double at}) p) =>
      Offset(p.x, _floor + 48 - 148 * _risen(p));

  @override
  void update(double dt) {
    _bang = math.max(0, _bang - dt);
    _blast = math.max(0, _blast - dt);
    for (final k in _coins) {
      k.vy += 900 * dt;
      // Inside the stall, where the curtains do not hide them.
      k.x = (k.x + k.vx * dt).clamp(_from - 20, _from + _wide + 20);
      k.y += k.vy * dt;
      final strip = k.x ~/ 18;
      final top = _floor - 3 - (_piles[strip] ?? 0) * 5.0;
      if (k.y >= top) {
        k.landed = true;
        final to =
            _settle(strip, (_from - 20) ~/ 18, (_from + _wide + 20) ~/ 18);
        final n = _piles[to] ?? 0;
        if (n < _pileMost) _piles[to] = n + 1;
      }
    }
    _coins.removeWhere((k) => k.landed);
    _soot.removeWhere((x) => clock - x.t > sootSeconds);
    slow = math.max(0, slow - dt);
    _rattle = math.max(0, _rattle - dt);
    // In slow motion the tins take their time, and there are more of them.
    final pace = slow > 0 ? .45 : 1.0;
    pops.removeWhere((p) => clock - p.at > popSeconds);
    _popWait -= dt;
    if (_popWait <= 0) {
      _popWait = 6 + rnd.nextDouble() * 5;
      pops.add((x: _from + 46 + rnd.nextDouble() * (_wide - 92), at: clock));
    }
    if (_held && ammo > 0) {
      _next -= dt;
      if (_next <= 0) {
        _next = .09;
        ammo--;
        _rattle = .12;
        _burstFx();
        _fire(aim, burst: true);
      }
    }
    _wait -= dt * (slow > 0 ? 1.6 : 1);
    if (_wait <= 0) {
      _wait = _pace * (.6 + rnd.nextDouble() * .8);
      final roll = rnd.nextDouble();
      final kind = roll < .1
          ? 1
          : roll < (ctx.older ? .28 : .2)
              ? 2
              : roll > .94 && ammo == 0 && clock > 5
                  ? 3
                  : 0;
      tins.add(Tin(
          _from + rnd.nextDouble() * _wide,
          -30,
          (ctx.older ? 120 : 90) +
              math.min(110.0, clock * 1.1) +
              rnd.nextDouble() * 40,
          kind,
          _colours[rnd.nextInt(_colours.length)])
        ..spin = (rnd.nextDouble() - .5) * 2);
    }
    for (final t in tins) {
      if (t.hit) {
        t.vy += 500 * dt;
        t.gone += dt;
      }
      t.y += t.vy * dt * (t.hit ? 1 : pace);
      t.x += t.vx * dt;
      t.turn += t.spin * dt;
    }
    tins.removeWhere((t) =>
        t.gone > .9 ||
        t.y > MiniGame.high + 60 ||
        t.x < -80 ||
        t.x > _w + 80 ||
        (!t.hit && t.y > _floor));
    _sparks.removeWhere((p) => clock - p.t > .35);
    _won.removeWhere((x) => clock - x.t > 1.2);
    _tracers.removeWhere((x) => clock - x.t > _tracerLife);
    _shells.removeWhere((x) => clock - x.t > _shellLife);
    _smoke.removeWhere((x) => clock - x.t > _smokeLife);
    _strikes.removeWhere((x) => clock - x.t > _strikeLife);
  }

  @override
  void key(String k) {}

  @override
  bool get hidesMouse => true;

  @override
  void pointer(String kind, Offset at) {
    // The sights stop at the curtains: the whole ring stays in the stall.
    if (_wide < _w - 130) {
      at = Offset(
          at.dx.clamp(_from - 34 + 24, _from + _wide + 34 - 24).toDouble(),
          at.dy);
    }
    aim = at;
    if (kind == 'up') _held = false;
    if (kind != 'down') return;
    _held = true;
    _next = .09;
    _fire(at);
  }

  /// A shot at [at]. One of a [burst] of the machine gun does not break
  /// the streak when it misses.
  void _fire(Offset at, {bool burst = false}) {
    if (!burst) {
      _bang = .22;
      _bangAt = at;
    }
    // The nearest one under the sights.
    Tin? best;
    var near = reach;
    for (final t in tins) {
      final d = (Offset(t.x, t.y) - at).distance;
      if (!t.hit && d < near) {
        near = d;
        best = t;
      }
    }
    // A target standing up comes first: slow motion, and the more of
    // them, the longer it lasts.
    for (final p in pops) {
      final off = (_popAt(p) - at).distance;
      if (_risen(p) > .6 && off <= rings.last.r) {
        final ring = rings.firstWhere((x) => off <= x.r);
        pops.remove(p);
        slow = math.min(mostSlow, slow + ring.seconds);
        _won.add((at: _popAt(p), seconds: ring.seconds, t: clock));
        add(ring.points);
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6;
          _sparks.add((
            at: _popAt(p),
            v: Offset(math.cos(a), math.sin(a)) * 220,
            t: clock
          ));
        }
        return;
      }
    }
    if (best == null) {
      if (!burst) streak = 0;
      return;
    }
    // Blown away by the shot: off it goes, away from where it was hit,
    // spinning and getting smaller as it flies into the distance.
    final from = Offset(best.x, best.y) - at;
    final dir = from.distance < 4
        ? const Offset(0, -1)
        : from / from.distance + const Offset(0, -.9);
    best
      ..hit = true
      ..vx = dir.dx * 620 + (rnd.nextDouble() - .5) * 200
      ..vy = dir.dy * 620 - 260
      ..spin = 26 * (rnd.nextBool() ? 1 : -1);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + rnd.nextDouble() * .5;
      _sparks.add((
        at: Offset(best.x, best.y),
        v: Offset(math.cos(a), math.sin(a)) * (160 + rnd.nextDouble() * 180),
        t: clock
      ));
    }
    if (best.kind == 2) {
      // It goes off: a flash, and soot all over the stall for a while.
      streak = 0;
      add(-25);
      best.gone = 9;
      _blast = .5;
      _blastAt = Offset(best.x, best.y);
      for (var i = 0; i < 16; i++) {
        _soot.add((
          at: Offset(rnd.nextDouble() * _w,
              40 + rnd.nextDouble() * (MiniGame.high - 80)),
          r: 34 + rnd.nextDouble() * 70,
          t: clock
        ));
      }
      return;
    }
    if (best.kind == 3) {
      // The crate: a machine gun, with so many bullets and no more.
      ammo = math.min(mostAmmo, ammo + crate);
      add(5);
      return;
    }
    if (best.kind == 1) {
      // A golden one is full of coins: out they come.
      for (var i = 0; i < _coinsEach; i++) {
        _coins.add(_Coin(best.x, best.y, (rnd.nextDouble() - .5) * 340,
            -100 - rnd.nextDouble() * 330));
      }
    }
    shot++;
    streak++;
    add((best.kind == 1 ? 30 : 10) + math.min(streak, 10));
  }

  /// A machine gun seen from the side, its middle at [at].
  void _gun(Canvas c, Offset at, double k) {
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(k);
    final dark = _p(const Color(0xFF23262B));
    c.drawRect(const Rect.fromLTWH(-34, -8, 50, 13), dark);
    c.drawRect(const Rect.fromLTWH(16, -5, 26, 6), dark);
    c.drawRect(const Rect.fromLTWH(-44, -6, 12, 16), _p(const Color(0xFF7A5230)));
    c.drawRect(const Rect.fromLTWH(-12, 5, 9, 16), dark);
    c.drawRect(const Rect.fromLTWH(2, 5, 8, 20), _p(const Color(0xFFE9B949)));
    c.restore();
  }

  /// The machine gun at work: the gun on its stand, kicking back with each
  /// bullet, the flash at its muzzle, the bullets, and what they strike.
  void _burst(Canvas c) {
    // 1 just after a bullet, 0 when it is still.
    final kick = (_rattle / .12).clamp(0.0, 1.0);
    for (final x in _strikes) {
      final f = ((clock - x.t) / _strikeLife).clamp(0.0, 1.0);
      final a = (255 * (1 - f)).round();
      c.drawCircle(x.at, 8 + f * 18,
          _p(const Color(0xFFF3E6CC).withAlpha((a * .45).round())));
      for (var i = 0; i < 5; i++) {
        final d = Offset.fromDirection(x.turn + i * math.pi * .4);
        c.drawLine(x.at + d * (6 + f * 20), x.at + d * (14 + f * 30),
            _s(const Color(0xFFFFC23A).withAlpha(a), 3));
      }
      c.drawCircle(x.at, 7 * (1 - f), _p(const Color(0xFFFFFBE6)));
    }
    for (final x in _tracers) {
      // A streak that runs from the muzzle to where it strikes.
      final f = ((clock - x.t) / _tracerLife).clamp(0.0, 1.0);
      final head = Offset.lerp(x.from, x.to, math.min(1, f * 1.3 + .25))!;
      final tail = Offset.lerp(x.from, x.to, math.max(0, f * 1.3 - .3))!;
      c.drawLine(tail, head, _s(const Color(0x66FF9A2E), 11));
      c.drawLine(tail, head, _s(const Color(0xFFFFD35A), 5));
      c.drawLine(tail, head, _s(const Color(0xFFFFFBE6), 2));
    }
    for (final x in _smoke) {
      final f = ((clock - x.t) / _smokeLife).clamp(0.0, 1.0);
      c.drawCircle(x.at + Offset(math.sin(x.t * 40) * 10 * f, -46 * f),
          5 + 13 * f, _p(Colors.white.withAlpha((100 * (1 - f)).round())));
    }
    if (ammo > 0 || _rattle > 0) {
      final dark = _p(const Color(0xFF23262B)), grey = _p(const Color(0xFF4A5058));
      // The stand, and the gun turned towards the sights.
      final m = _mount;
      for (final d in const [-1.0, 1.0]) {
        c.drawLine(m, m + Offset(d * 26, 40), _s(const Color(0xFF23262B), 7));
      }
      c.save();
      c.translate(m.dx, m.dy);
      c.rotate(_gunTurn);
      // Upright whichever side it looks at.
      if (aim.dx < m.dx) c.scale(1, -1);
      c.translate(-7 * kick, 0);
      c.drawRect(const Rect.fromLTWH(-6, 6, 20, 20), _p(const Color(0xFF55723F)));
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-34, -10, 62, 20), const Radius.circular(5)),
          dark);
      c.drawRect(const Rect.fromLTWH(-26, -6, 40, 4), grey);
      c.drawRect(const Rect.fromLTWH(28, -6, 38, 12), grey);
      for (var x = 32.0; x < 64; x += 8) {
        c.drawRect(Rect.fromLTWH(x, -6, 3, 12), dark);
      }
      c.drawRect(const Rect.fromLTWH(66, -4, 12, 8), dark);
      c.drawCircle(Offset.zero, 6, _p(const Color(0xFFE9B949)));
      if (kick > .35) {
        // The flash, another shape for every bullet.
        final big = kick * (ammo.isEven ? 1.0 : .78);
        c.translate(_barrel, 0);
        c.drawCircle(
            Offset.zero,
            52 * big,
            Paint()
              ..shader = const RadialGradient(
                      colors: [Color(0xAAFFC23A), Color(0x00FFC23A)])
                  .createShader(
                      Rect.fromCircle(center: Offset.zero, radius: 52 * big)));
        for (final (col, k) in const [
          (Color(0xFFFF8F2E), 1.0),
          (Color(0xFFFFE27A), .68),
          (Color(0xFFFFFBE6), .36),
        ]) {
          final flame = Path()..moveTo(0, -6 * k);
          final spikes = [(-.9, 20.0), (-.4, 32.0), (0.0, 50.0), (.4, 30.0), (.9, 22.0)];
          for (final (i, (turn, far)) in spikes.indexed) {
            final tip = Offset.fromDirection(
                turn, far * k * big * ((i + ammo) % 2 == 0 ? 1.1 : .85));
            final dip = Offset.fromDirection(turn + .22, 13 * k * big);
            flame
              ..lineTo(tip.dx, tip.dy)
              ..lineTo(dip.dx, dip.dy);
          }
          c.drawPath(
              flame
                ..lineTo(0, 6 * k)
                ..close(),
              _p(col));
        }
      }
      c.restore();
    }
    for (final x in _shells) {
      final t = clock - x.t;
      final at = x.at + x.v * t + Offset(0, 450 * t * t);
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(t * 17 + x.t * 9);
      const shell = Rect.fromLTWH(-6, -2.5, 12, 5);
      c.drawRect(shell, _p(const Color(0xFFE9B949)));
      c.drawRect(shell, _s(const Color(0xFF8A5A1C), 1));
      c.restore();
    }
  }

  void _tin(Canvas c, Tin t) {
    c.save();
    c.translate(t.x, t.y);
    c.rotate(t.turn);
    c.scale((1 - t.gone * .9).clamp(.15, 1.0));
    if (t.kind == 3) {
      // A crate, with what is inside painted on it.
      final box = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 52, height: 40),
          const Radius.circular(4));
      c.drawRRect(box, _p(const Color(0xFF55723F)));
      c.drawRRect(box, _s(Vint.ink, 2.5));
      c.drawLine(const Offset(-26, -8), const Offset(26, -8),
          _s(const Color(0x66203010), 2));
      _gun(c, const Offset(-2, 4), .55);
    } else if (t.kind == 2) {
      c.drawCircle(Offset.zero, 21, _p(const Color(0xFF2A2630)));
      c.drawCircle(const Offset(-7, -8), 5, _p(const Color(0x66FFFFFF)));
      c.drawLine(const Offset(8, -18), const Offset(15, -30),
          _s(const Color(0xFF9A6430), 4));
      c.drawCircle(const Offset(15, -30), 5 + math.sin(clock * 20) * 1.5,
          _p(const Color(0xFFFFB03A)));
    } else {
      final gold = t.kind == 1;
      final body = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 34, height: 46),
          const Radius.circular(5));
      c.drawRRect(
          body, _p(gold ? const Color(0xFFF2C14B) : const Color(0xFFC9CED6)));
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: 34, height: 22),
          _p(gold ? const Color(0xFFE39A00) : t.colour));
      c.drawRect(
          const Rect.fromLTWH(-12, -21, 5, 42), _p(const Color(0x55FFFFFF)));
      c.drawOval(
          Rect.fromCenter(center: const Offset(0, -23), width: 34, height: 9),
          _p(gold ? const Color(0xFFFFE9A8) : const Color(0xFFE9ECF0)));
      c.drawRRect(body, _s(Vint.ink, 2.5));
      if (gold) {
        c.drawPath(starPath(Offset.zero, 8), _p(const Color(0xFFFFF3C4)));
      }
    }
    c.restore();
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    const h = MiniGame.high;
    // Slow motion looks like an old film: everything in sepia.
    final old = slow > 0;
    if (old) {
      final k = math.min(1.0, slow / .6);
      c.saveLayer(
          Rect.fromLTWH(0, 0, w, h),
          Paint()
            ..colorFilter = ColorFilter.matrix(<double>[
              1 - .607 * k, .769 * k, .189 * k, 0, 0, //
              .349 * k, 1 - .314 * k, .168 * k, 0, 0, //
              .272 * k, .534 * k, 1 - .869 * k, 0, 0, //
              0, 0, 0, 1, 0,
            ]));
    }
    // A stall at the fair: sky, a striped awning and a wooden counter.
    c.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF9DBFCC), Color(0xFFE6DCC6)])
              .createShader(Rect.fromLTWH(0, 0, w, h)));
    for (var x = 0.0; x < w; x += 60) {
      c.drawPath(
          Path()
            ..moveTo(x, 0)
            ..lineTo(x + 60, 0)
            ..lineTo(x + 60, 26)
            ..quadraticBezierTo(x + 30, 44, x, 26)
            ..close(),
          _p((x ~/ 60).isEven ? Vint.red : Vint.paperLight));
    }
    // The stall stands in the desert: dunes and pyramids far behind.
    sceneHorizon(c, w, 1, _floor, 8, alpha: 110);
    c.drawRect(
        Rect.fromLTWH(0, _floor, w, h - _floor), _p(const Color(0xFF9A6430)));
    c.drawRect(Rect.fromLTWH(0, _floor, w, 8), _p(const Color(0xFFD9A35B)));
    for (var x = 40.0; x < w; x += 110) {
      c.drawLine(
          Offset(x, _floor + 10), Offset(x, h), _s(const Color(0x55503C28), 2));
    }
    // The coins that have landed, in their piles, and the ones still
    // falling.
    void coin(Offset at) {
      final r = Rect.fromCenter(center: at, width: 17, height: 7);
      c.drawOval(r.shift(const Offset(0, 1.5)), _p(const Color(0xFFB9791F)));
      c.drawOval(r, _p(const Color(0xFFF2C14B)));
      c.drawOval(r.deflate(2), _s(const Color(0xFFFFE9A8), 1));
    }

    for (final e in _piles.entries) {
      for (var i = 0; i < e.value; i++) {
        coin(Offset(
            e.key * 18.0 + 9 + (i.isEven ? 0 : 2), _floor - 3 - i * 5.0));
      }
    }
    for (final k in _coins) {
      coin(Offset(k.x, k.y));
    }
    // The targets of the fair, up on their sticks.
    for (final p in pops) {
      final at = _popAt(p);
      c.save();
      // It comes up from behind the counter.
      c.clipRect(Rect.fromLTWH(0, 0, w, _floor));
      c.drawLine(Offset(p.x, _floor), at, _s(const Color(0xFF7A5230), 9));
      for (var i = rings.length - 1; i >= 0; i--) {
        c.drawCircle(at, rings[i].r,
            _p(i.isEven ? const Color(0xFFD12F2F) : const Color(0xFFFFFFFF)));
      }
      c.drawCircle(at, rings.last.r, _s(Vint.ink, 3));
      c.restore();
    }
    for (final t in tins) {
      _tin(c, t);
    }
    if (_wide < w - 130) {
      // The sides of the stall, closed off by its curtains.
      for (final side in [0, 1]) {
        final r = side == 0
            ? Rect.fromLTRB(0, 26, _from - 34, _floor)
            : Rect.fromLTRB(_from + _wide + 34, 26, w, _floor);
        c.drawRect(r, _p(const Color(0xFF8E3B34)));
        for (var x = r.left + 14; x < r.right; x += 28) {
          c.drawLine(Offset(x, r.top), Offset(x, r.bottom),
              _s(const Color(0x33200808), 6));
        }
        c.drawLine(side == 0 ? r.topRight : r.topLeft,
            side == 0 ? r.bottomRight : r.bottomLeft, _s(Vint.ink, 3));
      }
    }
    _burst(c);
    for (final p in _sparks) {
      final f = (clock - p.t) / .35;
      final at = p.at + p.v * (clock - p.t);
      c.drawLine(at, at + p.v * .05,
          _s(const Color(0xFFFFE08A).withAlpha((255 * (1 - f)).round()), 4));
    }
    if (_bang > 0) {
      final f = 1 - _bang / .22;
      c.drawCircle(_bangAt, 10 + f * 34,
          _s(Colors.white.withAlpha((255 * (1 - f)).round()), 5));
    }
    // Soot from a bomb: blots that hide the tins and clear little by
    // little.
    for (final x in _soot) {
      final f = (clock - x.t) / sootSeconds;
      final a = (235 * (1 - f * f)).round();
      c.drawCircle(x.at, x.r, _p(const Color(0xFF1B1819).withAlpha(a)));
      for (var k = 0; k < 6; k++) {
        final d = Offset(math.cos(k * 1.05 + x.r), math.sin(k * 1.05 + x.r));
        c.drawCircle(
            x.at + d * x.r * (.9 + (k % 3) * .2),
            x.r * (.22 + (k % 2) * .12),
            _p(const Color(0xFF1B1819).withAlpha(a)));
      }
    }
    if (_blast > 0) {
      final f = 1 - _blast / .5;
      c.drawCircle(_blastAt, 30 + f * 260,
          _p(const Color(0xFFFFC23A).withAlpha((230 * (1 - f)).round())));
      c.drawPath(starPath(_blastAt, 40 + f * 120),
          _p(const Color(0xFFE0483A).withAlpha((255 * (1 - f)).round())));
    }
    // The sights.
    // They open a little with each bullet of a burst.
    final open = 22 + 50 * _rattle;
    c.drawCircle(aim, open, _s(Vint.ink, 3));
    c.drawCircle(aim, open, _s(Vint.red, 1.5));
    for (var i = 0; i < 4; i++) {
      final d = Offset(math.cos(i * math.pi / 2), math.sin(i * math.pi / 2));
      c.drawLine(aim + d * 12, aim + d * 32, _s(Vint.ink, 3));
    }
    c.drawCircle(aim, 3, _p(Vint.red));
    if (clock < 3.5) {
      label(c, _say(ctx, 'canshint'), Offset(w / 2, 70), 24, Vint.ink);
    }
    if (streak > 2) {
      label(c, '×$streak', Offset(58, 70), 34, Vint.mustard);
    }
    if (old) {
      // The edges darker, as through an old lens.
      final all = Rect.fromLTWH(0, 0, w, h);
      c.drawRect(
          all,
          Paint()
            ..shader = const RadialGradient(
                    radius: .85,
                    colors: [Color(0x00000000), Color(0x66201008)],
                    stops: [.6, 1])
                .createShader(all));
      c.restore();
    }
    if (ammo > 0) {
      // The machine gun and what is left in it: hold the button down.
      final box = Rect.fromLTWH(w - 196, h - 42, 184, 34);
      card(c, box, const Color(0xE6FBF1DA), radius: 10, edge: 2, drop: 2);
      _gun(c, Offset(box.left + 34, box.center.dy - 3), .6);
      final full = Rect.fromLTWH(box.left + 68, box.top + 11, 72, 12);
      c.drawRect(full, _p(const Color(0x33000000)));
      c.drawRect(
          Rect.fromLTWH(full.left, full.top, full.width * ammo / mostAmmo, 12),
          _p(const Color(0xFFE9B949)));
      c.drawRect(full, _s(Vint.ink, 2));
      label(c, '$ammo', Offset(box.right - 22, box.center.dy), 20, Vint.ink);
    }
    for (final x in _won) {
      final f = (clock - x.t) / 1.2;
      final top = x.seconds == rings.first.seconds;
      final secs = x.seconds.toStringAsFixed(x.seconds % 1 == 0 ? 0 : 1);
      label(c, '+$secs s', x.at - Offset(0, 20 + 46 * f), top ? 40 : 28,
          (top ? Vint.red : Vint.ink)
              .withAlpha((255 * math.min(1.0, (1 - f) * 2)).round()));
    }
    if (slow > 0) {
      // Slow motion: a clock that empties.
      final at = Offset(w / 2, 104);
      c.drawCircle(at, 24, _p(const Color(0xE6FBF1DA)));
      c.drawArc(Rect.fromCircle(center: at, radius: 20), -math.pi / 2,
          2 * math.pi * slow / mostSlow, true, _p(const Color(0xFF3565C9)));
      c.drawCircle(at, 24, _s(Vint.ink, 3));
      label(c, '${slow.ceil()}', at, 20, Colors.white);
    }
  }
}

// ----------------------------------------------------------------- feather

/// A feather that must not come down: a clap under it sends it up again.
class FeatherMini extends MiniGame {
  FeatherMini(super.seed, super.ctx);

  static const _floor = 404.0, _hands = 372.0, reach = 120.0;

  double fx = 450, fy = 120, vx = 0, vy = 0;
  double hx = 450; // where the hands are
  double _w = 900;
  double _clap = 0; // seconds left of the hands being together
  double _cool = 0;
  double _points = 0;
  int drops = 0;
  final stars = <({double x, double y})>[];
  double _star = 3;
  bool _placed = false;

  /// How fast it falls when left alone, and how hard the wind pushes.
  double get _sink => ctx.older ? 95 : 70;
  double get _gust => ctx.older ? 70 : 40;

  void clap() {
    if (_cool > 0) return;
    _cool = .22;
    _clap = .16;
    final d = fx - hx;
    final high = _hands - fy;
    if (d.abs() > reach || high < 0 || high > 300) return;
    // The nearer the hands, the harder the puff; off to one side, it blows
    // the feather the other way.
    final power = (1 - d.abs() / reach) * (1 - high / 420);
    vy = math.min(vy, 0) - 330 * power;
    vx += d * 2.2 * power;
  }

  @override
  void update(double dt) {
    if (!_placed) {
      _placed = true;
      fx = hx = _w / 2;
    }
    _clap = math.max(0, _clap - dt);
    _cool = math.max(0, _cool - dt);
    // It floats: the air holds it back both ways, and the wind wanders.
    vy += (_sink - vy) * math.min(1.0, dt * 1.6);
    vx += (math.sin(clock * .9) * _gust +
            math.sin(clock * 2.3) * _gust * .4 -
            vx) *
        math.min(1.0, dt * .9);
    fx += vx * dt;
    fy += vy * dt;
    if (fx < 30 || fx > _w - 30) {
      fx = fx.clamp(30.0, _w - 30);
      vx = -vx * .5;
    }
    if (fy < 36) {
      fy = 36;
      vy = math.max(vy, 0);
    }
    _points += dt * 5;
    if (fy >= _floor - 8) {
      // Down it came: from the top again.
      drops++;
      _points = math.max(0, _points - 25);
      add(-25);
      fx = _w * (.3 + rnd.nextDouble() * .4);
      fy = 60;
      vx = vy = 0;
    }
    _star -= dt;
    if (_star <= 0 && stars.length < 3) {
      _star = 2.5 + rnd.nextDouble() * 2.5;
      stars.add((
        x: 60 + rnd.nextDouble() * (_w - 120),
        y: 70 + rnd.nextDouble() * 170
      ));
    }
    for (var i = stars.length - 1; i >= 0; i--) {
      if ((Offset(stars[i].x, stars[i].y) - Offset(fx, fy)).distance < 40) {
        stars.removeAt(i);
        _points += 25;
        add(25);
      }
    }
    score = _points.round();
  }

  @override
  void key(String k) {
    switch (k) {
      case 'left':
        hx = math.max(40, hx - 70);
      case 'right':
        hx = math.min(_w - 40, hx + 70);
      case ' ' || 'up' || 'enter':
        clap();
    }
  }

  @override
  void pointer(String kind, Offset at) {
    hx = at.dx.clamp(40.0, _w - 40);
    if (kind == 'down') clap();
  }

  /// A pair of bellows, nozzle up: two wooden boards hinged at the nozzle,
  /// leather folded between them, pressed together by [squeeze] (0 to 1).
  void _bellows(Canvas c, Offset at, double squeeze) {
    const wood = Color(0xFFB9793F), woodDark = Color(0xFF7A4B25);
    const leather = Color(0xFF8E2F2A);
    final open = .5 * (1 - squeeze * .85); // the angle of each board
    c.save();
    c.translate(at.dx, at.dy);
    // The leather, between the boards.
    final tipL = Offset(-math.sin(open) * 74, math.cos(open) * 74);
    final tipR = Offset(math.sin(open) * 74, math.cos(open) * 74);
    final bag = Path()
      ..moveTo(0, 6)
      ..lineTo(tipL.dx, tipL.dy)
      ..quadraticBezierTo(0, tipL.dy + 14, tipR.dx, tipR.dy)
      ..close();
    c.drawPath(bag, _p(leather));
    for (var i = 1; i <= 3; i++) {
      final f = i / 4;
      c.drawLine(Offset.lerp(Offset.zero, tipL, f)!,
          Offset.lerp(Offset.zero, tipR, f)!, _s(const Color(0x66000000), 2));
    }
    c.drawPath(bag, _s(Vint.ink, 2.5));
    // The two boards, each with its handle.
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.rotate(-side * open);
      final board = Path()
        ..moveTo(-9, 0)
        ..lineTo(9, 0)
        ..quadraticBezierTo(24, 40, 12, 78)
        ..lineTo(-12, 78)
        ..quadraticBezierTo(-24, 40, -9, 0)
        ..close();
      c.drawPath(board, _p(side < 0 ? wood : woodDark));
      c.drawPath(board, _s(Vint.ink, 2.5));
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-6, 76, 12, 30), const Radius.circular(6)),
          _p(woodDark));
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-6, 76, 12, 30), const Radius.circular(6)),
          _s(Vint.ink, 2.5));
      c.restore();
    }
    // The nozzle, of brass.
    final nozzle = Path()
      ..moveTo(-10, 6)
      ..lineTo(10, 6)
      ..lineTo(5, -30)
      ..lineTo(-5, -30)
      ..close();
    c.drawPath(nozzle, _p(const Color(0xFFE2B23A)));
    c.drawPath(nozzle, _s(Vint.ink, 2.5));
    c.drawLine(const Offset(-8, -4), const Offset(8, -4), _s(Vint.ink, 2));
    c.restore();
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    const h = MiniGame.high;
    c.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFA9C6D2), Color(0xFFE6DDCA)])
              .createShader(Rect.fromLTWH(0, 0, w, h)));
    for (var i = 0; i < 5; i++) {
      final x = ((i * 260.0 + clock * (8 + i * 3)) % (w + 240)) - 120;
      final y = 50.0 + (i * 53) % 150;
      for (final (dx, k) in const [(-26.0, .7), (0.0, 1.0), (26.0, .75)]) {
        c.drawCircle(Offset(x + dx, y), 24 * k, _p(const Color(0xCCFFFFFF)));
      }
    }
    c.drawRect(
        Rect.fromLTWH(0, _floor, w, h - _floor), _p(const Color(0xFF8FC25A)));
    c.drawRect(Rect.fromLTWH(0, _floor, w, 6), _p(const Color(0xFF5E9E45)));
    for (final s in stars) {
      final at = Offset(s.x, s.y + math.sin(clock * 3 + s.x) * 4);
      c.drawPath(starPath(at, 15), _p(const Color(0xFFB9791F)));
      c.drawPath(
          starPath(at - const Offset(0, 2), 13), _p(const Color(0xFFF2C14B)));
    }
    // Where the feather would land, as a shadow: it says where to stand.
    c.drawOval(
        Rect.fromCenter(
            center: Offset(fx, _floor + 5),
            width: 60 - (_floor - fy) * .1,
            height: 8),
        _p(const Color(0x33203A1C)));
    // The feather: a quill and its barbs, leaning the way it drifts.
    c.save();
    c.translate(fx, fy);
    c.rotate((vx * .004).clamp(-.7, .7) + math.sin(clock * 2.2) * .18);
    final vane = Path()
      ..moveTo(0, -34)
      ..quadraticBezierTo(17, -10, 5, 26)
      ..quadraticBezierTo(0, 30, -5, 26)
      ..quadraticBezierTo(-17, -10, 0, -34);
    c.drawPath(vane.shift(const Offset(2, 3)), _p(const Color(0x33203A1C)));
    c.drawPath(vane, _p(Colors.white));
    c.drawPath(vane, _s(const Color(0xFF8AA7C2), 2));
    c.drawLine(const Offset(0, -30), const Offset(0, 40),
        _s(const Color(0xFF8AA7C2), 2.5));
    for (var i = -3; i <= 2; i++) {
      c.drawLine(Offset(0, i * 8.0), Offset(9, i * 8.0 - 6),
          _s(const Color(0x668AA7C2), 1.4));
      c.drawLine(Offset(0, i * 8.0), Offset(-9, i * 8.0 - 6),
          _s(const Color(0x668AA7C2), 1.4));
    }
    c.restore();
    // The bellows, and the puff of air when they are squeezed.
    _bellows(c, Offset(hx, _hands - 28), _clap > 0 ? _clap / .16 : 0);
    if (_clap > 0) {
      final f = 1 - _clap / .16;
      for (var i = -2; i <= 2; i++) {
        c.drawLine(
            Offset(hx + i * 5.0, _hands - 66 - f * 50),
            Offset(hx + i * (9 + f * 14), _hands - 96 - f * 110),
            _s(Colors.white.withAlpha((230 * (1 - f)).round()), 4));
      }
    }
    if (clock < 4) {
      label(c, _say(ctx, 'featherhint'), Offset(w / 2, 40), 22, Vint.ink,
          font: 'Rubik', weight: FontWeight.w800);
    }
  }
}
