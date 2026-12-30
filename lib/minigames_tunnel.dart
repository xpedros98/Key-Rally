// A race down a tunnel with no end. The lanes go all the way round it: the
// floor, the walls and the ceiling are one circle, and whoever keeps going
// the same way comes back to where they were. There is nothing to pick up
// and nothing to jump: only things to keep out of the way of.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ghosts.dart';
import 'minigames.dart';
import 'painter.dart';

const tunnelStrings = <String, Map<String, String>>{
  'ca': {
    'm_tunnel': 'El túnel infinit',
    'h_tunnel':
        "Fes la volta al túnel amb ← → i esquiva tot el que ve. Pots passar per terra, per les parets i pel sostre!",
  },
  'es': {
    'm_tunnel': 'El túnel infinito',
    'h_tunnel':
        'Da la vuelta al túnel con ← → y esquiva todo lo que viene. ¡Puedes pasar por el suelo, por las paredes y por el techo!',
  },
  'en': {
    'm_tunnel': 'The endless tunnel',
    'h_tunnel':
        'Go round the tunnel with ← → and dodge everything that comes. You can ride on the floor, the walls and the ceiling!',
  },
};

/// Something in the way, over [wide] lanes from [lane] on. The ones that
/// [slide] go to the next lane and back.
class Hazard {
  Hazard(this.lane, this.wide, {this.laser = false, this.slide = false});
  final int lane, wide;
  final bool laser, slide;

  double at(double clock) =>
      lane + (slide ? .5 - .5 * math.cos(clock * 2.4) : 0);

  /// The lanes it may be found in at one time or another.
  Iterable<int> get lanes =>
      [for (var i = 0; i < wide + (slide ? 1 : 0); i++) (lane + i) % ring];
}

/// How many lanes there are round the tunnel.
const ring = 8;

/// What comes at one point of the tunnel, [at] so far from the start.
class Wave {
  Wave(this.at, this.hazards);
  final double at;
  final List<Hazard> hazards;
  bool passed = false;
}

/// The lane of one of the others: where it is, where it goes, and the last
/// one its player told.
class _Pod {
  _Pod(this.told)
      : lane = told.toDouble(),
        to = told;
  int told, to;
  double lane;
}

class TunnelMini extends MiniGame {
  TunnelMini(super.seed, super.ctx);

  final rows = <Wave>[];

  /// The lane the pod goes to, counted on without going back to 0, and
  /// where it is drawn, catching up. Lane 0 is the floor.
  int lane = 0;
  double turned = 0;
  double gone = 0;

  /// Seconds since the last crash, and rows in a row without one.
  double _since = 9;
  int clean = 0;
  double _points = 0;

  static const _crashSeconds = 1.3;
  double get speed {
    final v = ctx.older
        ? math.min(42.0, 21 + clock * .24)
        : math.min(34.0, 16 + clock * .2);
    return _since >= _crashSeconds
        ? v
        : v * (.3 + .7 * math.pow(_since / _crashSeconds, 2));
  }

  /// The others see which lane this one is in.
  @override
  int? get show => lane % ring;

  /// The others, and the lane each is drawn in: where they said they were,
  /// and out of the way of what comes.
  final ghosts = Ghosts();
  final _pods = <String, _Pod>{};

  // ---- what comes

  /// The lane that is always free, row after row.
  int _free = 0;
  double _next = 34; // where the next row goes
  int _spiral = 0, _way = 1; // rows left of a spiral, and which way it goes

  /// The free lane goes round to [_free] + [step], and the row leaves it
  /// open, [spare] more lanes on each side too.
  Hazard _fence(int spare, bool laser) =>
      Hazard((_free + 1 + spare) % ring, ring - 1 - spare * 2, laser: laser);

  void _spawn() {
    // Seconds between a row and the next: fewer and fewer.
    var pause = math.max(.66, 1.4 - clock * .009) * (ctx.older ? .82 : 1);
    final at = _next;
    final hard = clock + (ctx.older ? 20 : 0);
    if (_spiral > 0) {
      // The way through turns like a corkscrew.
      _spiral--;
      _free = (_free + _way) % ring;
      rows.add(Wave(at, [_fence(1, true)]));
      pause = _spiral > 0 ? math.max(.4, pause * .55) : pause * 1.2;
    } else {
      final was = _free;
      final far = 1 + rnd.nextInt(ctx.older ? 3 : 2);
      _free = (_free + (rnd.nextBool() ? far : -far)) % ring;
      final kind = rnd.nextDouble();
      if (kind < .2 && hard > 12) {
        rows.add(Wave(at, [_fence(hard > 45 && rnd.nextBool() ? 0 : 1, true)]));
      } else if (kind < .32 && hard > 20) {
        _spiral = 4 + rnd.nextInt(4);
        _way = rnd.nextBool() ? 1 : -1;
        rows.add(Wave(at, [_fence(1, true)]));
      } else {
        // Loose blocks. The lane that was free is always among them, so
        // that nobody gets far by staying put.
        final taken = {_free, was};
        final hazards = [Hazard(was, 1)];
        if (hard > 25) {
          for (var n = 0; n < (hard > 60 ? 2 : 1); n++) {
            final a = rnd.nextInt(ring), b = (a + 1) % ring;
            if (taken.contains(a) || taken.contains(b)) continue;
            taken.addAll([a, b]);
            hazards.add(Hazard(a, 1, slide: true));
          }
        }
        final open = [
          for (var i = 0; i < ring; i++)
            if (!taken.contains(i)) i
        ]..shuffle(rnd);
        final many = math.min(5, 1 + rnd.nextInt(2) + hard ~/ 20);
        for (final i in open.take(many)) {
          hazards.add(Hazard(i, 1));
        }
        rows.add(Wave(at, hazards));
      }
    }
    _next = at + math.max(16, speed) * pause;
  }

  /// How far lane [p] is into [h], in lanes: over 0 is a crash.
  double _into(double p, Hazard h) {
    final middle = h.at(clock) + (h.wide - 1) / 2;
    var d = (p - middle) % ring;
    if (d > ring / 2) d = ring - d;
    return h.wide / 2 - d;
  }

  @override
  void update(double dt) {
    dt = math.min(dt, .1);
    _since += dt;
    turned += (lane - turned) * math.min(1, dt * 15);
    final v = speed;
    gone += v * dt;
    _points += v * dt * .45;
    while (_next < gone + _far) {
      _spawn();
    }
    for (final r in rows) {
      if (r.passed || r.at > gone) continue;
      r.passed = true;
      if (_since < _crashSeconds) continue; // still getting over the last
      // Brushing past the edge of something is fine.
      if (r.hazards.any((h) => _into(turned, h) > .12)) {
        _since = 0;
        clean = 0;
        _points = math.max(0, _points - 30);
        add(-30);
      } else {
        _points += 4;
        if (++clean % 10 == 0) {
          _points += 20;
          add(20);
        }
      }
    }
    rows.removeWhere((r) => r.at < gone - _me);
    score = _points.round();

    ghosts.tick(dt, ctx.rivals, fits: (r) => r.show != null);
    _pods.removeWhere((id, _) => ghosts.of(id) == null);
    for (final g in ghosts.all) {
      final said = (g.who.show ?? 0) % ring;
      final pod = _pods.putIfAbsent(g.who.id, () => _Pod(said));
      if (said != pod.told) pod.told = pod.to = said;
      _steer(pod, gone + _ghostAt(g) - _me, v);
      // The short way round.
      final d = (pod.to - pod.lane + ring / 2) % ring - ring / 2;
      pod.lane += d * math.min(1, dt * 8);
    }
  }

  /// What is heard of the others is a couple of seconds old: a pod at [at]
  /// goes round the next thing in its way, as its player will have done.
  void _steer(_Pod pod, double at, double v) {
    for (final r in rows) {
      if (r.at < at - .5) continue;
      if (r.at > at + v * .45) return;
      for (var d = 0; d <= ring ~/ 2; d++) {
        for (final way in const [1, -1]) {
          final l = (pod.to + way * d) % ring;
          if (r.hazards.any((h) => _into(l.toDouble(), h) > -.2)) continue;
          pod.to = l;
          return;
        }
      }
      return;
    }
  }

  @override
  void key(String k) {
    if (k == 'right') lane++;
    if (k == 'left') lane--;
  }

  // ---- the picture

  /// Everything is seen from the middle of the tunnel: the pod is [_me]
  /// ahead, and nothing shows beyond [_far].
  static const _me = 7.0, _far = 74.0, _wall = 192.0;
  static const _step = math.pi * 2 / ring;

  double _w = 900;

  double _size(double z) => _me / z;

  /// The middle of the tunnel [z] ahead: it bends one way and the other.
  Offset _axis(double z) {
    final f = math.max(0.0, z - _me) / _far;
    return Offset(_w / 2 + math.sin(gone * .011) * 50 * f,
        218 + math.sin(gone * .0073 + 1) * 28 * f);
  }

  /// Which way lane [l] is from the middle: 0 is down, and they go up by
  /// the right.
  static double _angle(double l) => math.pi / 2 - l * _step;

  Offset _point(double z, double l, [double r = _wall]) =>
      _axis(z) + Offset.fromDirection(_angle(l), r * _size(z));

  /// A piece of ring: lanes [from] to [to], between two distances and two
  /// radii.
  Path _piece(
      double from, double to, double z1, double r1, double z2, double r2) {
    final a = _angle(from), sweep = -(to - from) * _step;
    // A whole turn in one arc would come out empty.
    final s = sweep.clamp(-math.pi * 1.9999, math.pi * 1.9999);
    return Path()
      ..arcTo(Rect.fromCircle(center: _axis(z1), radius: r1 * _size(z1)), a, s,
          true)
      ..arcTo(Rect.fromCircle(center: _axis(z2), radius: r2 * _size(z2)), a + s,
          -s, false)
      ..close();
  }

  static Paint _p(Color c) => Paint()..color = c;
  static Paint _s(Color c, double w, [StrokeCap cap = StrokeCap.round]) =>
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = cap;

  /// Things come out of the dark at the end.
  static double _light(double z) =>
      (1 - (z - _me) / (_far - _me)).clamp(0.0, 1.0).toDouble();

  /// The colours of the tunnel, stretch after stretch: the next one is seen
  /// coming from the end. No orange or red, which are for the hazards.
  static const _hues = [235.0, 175.0, 290.0, 130.0, 325.0, 200.0, 62.0];
  static const _stretch = 110.0;

  /// The colour at [along] from the start of the tunnel.
  Color _neon(double along, [double turn = 0, double value = 1]) {
    final s = math.max(0.0, along) / _stretch, i = s.floor();
    Color of(int n) =>
        HSVColor.fromAHSV(1, (_hues[n % _hues.length] + turn) % 360, .75, value)
            .toColor();
    // It blends into the next over the last bit.
    final f = ((s - i - .85) / .15).clamp(0.0, 1.0);
    return f == 0 ? of(i) : Color.lerp(of(i), of(i + 1), f)!;
  }

  static const _night = Color(0xFF070918);

  void _drawTube(Canvas c) {
    c.drawRect(Rect.fromLTWH(0, 0, _w, MiniGame.high), _p(_night));
    // Panels, darker and lighter in turn, that come along with the speed.
    const long = 4.0;
    final first = (gone / long).floor();
    double z(int n) => math.max(1.1, n * long - gone + _me);
    for (var n = first + _far ~/ long; n >= first - 1; n--) {
      final near = z(n), far = z(n + 1);
      if (far <= 1.2) continue;
      final light = _light(near);
      for (final odd in [false, true]) {
        final path = Path();
        for (var l = 0; l < ring; l++) {
          if ((l + n).isOdd != odd) continue;
          path.addPath(
              _piece(l - .5, l + .5, near, _wall, far, _wall), Offset.zero);
        }
        c.drawPath(
            path,
            _p(Color.lerp(
                _night, _neon(n * long, 0, odd ? .5 : .32), .25 + .75 * light)!));
      }
      // Every fourth joint is a hoop of light.
      final hoop = n % 4 == 0;
      if (near > 1.2) {
        final a = (light * (hoop ? 230 : 70)).round();
        final o = _axis(near), r = _wall * _size(near);
        if (hoop) {
          c.drawCircle(
              o, r, _s(_neon(n * long, 25).withAlpha(a ~/ 4), 14 * _size(near) + 1));
        }
        c.drawCircle(
            o,
            r,
            _s(_neon(n * long, hoop ? 25 : 0).withAlpha(a),
                (hoop ? 4 : 2) * _size(near)));
      }
    }
    // The lines between the lanes, all the way down.
    for (var l = 0; l < ring; l++) {
      Offset? was;
      for (final d in const [
        1.1,
        3.0,
        7.0,
        10.0,
        14.0,
        19.0,
        25.0,
        32.0,
        40.0,
        50.0,
        61.0,
        74.0
      ]) {
        final at = _point(d, l + .5);
        if (was != null) {
          final a = (190 * _light(d)).round();
          final colour = _neon(gone + d - _me, 12);
          c.drawLine(
              was,
              at,
              _s(colour.withAlpha(a ~/ 3), 7 * _size(d) + 1,
                  StrokeCap.butt));
          c.drawLine(was, at,
              _s(colour.withAlpha(a), 2.4 * _size(d) + .5, StrokeCap.butt));
        }
        was = at;
      }
    }
    // The light at the end that never gets any nearer.
    final end = _axis(_far), r = _wall * _size(_far);
    final glow = _neon(gone + _far, 20);
    c.drawCircle(
        end,
        r * 5,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white.withAlpha(230),
            glow.withAlpha(130),
            glow.withAlpha(0)
          ], stops: const [
            .12,
            .3,
            1
          ]).createShader(Rect.fromCircle(center: end, radius: r * 5)));
  }

  void _drawHazard(Canvas c, Hazard h, double z) {
    final k = _size(z), light = math.min(1.0, _light(z) * 1.6);
    final from = h.at(clock) - .5, to = from + h.wide;
    Color lit(Color x) => Color.lerp(_night, x, light)!;
    if (h.laser) {
      // Beams between two posts, one above the other.
      for (final r in const [.93, .8, .67]) {
        final arc = Rect.fromCircle(center: _axis(z), radius: _wall * r * k);
        final beat = .75 + .25 * math.sin(clock * 20 + r * 30);
        void beam(Color x, double w) => c.drawArc(arc, _angle(from + .06),
            -(h.wide - .12) * _step, false, _s(x, w * k));
        beam(const Color(0xFFFF2D55).withAlpha((110 * light * beat).round()),
            20);
        beam(lit(const Color(0xFFFF4D6D)), 8);
        beam(lit(Colors.white), 2.5);
      }
      for (final l in [from + .06, to - .06]) {
        final a = _point(z, l), b = _point(z, l, _wall * .6);
        c.drawLine(a, b, _s(lit(Vint.ink), 17 * k));
        c.drawLine(a, b, _s(lit(const Color(0xFFD5DCEB)), 10 * k));
        c.drawCircle(b, 9 * k, _p(lit(const Color(0xFFFFC21A))));
      }
      return;
    }
    // A block: from the middle of the tunnel, only its front and its top
    // are seen.
    const low = _wall * .64;
    final far = z + 2.2;
    final body = h.slide ? const Color(0xFFB04DFF) : const Color(0xFFFF7A1A);
    final top = _piece(from + .05, to - .05, z, low, far, low);
    final front = _piece(from + .05, to - .05, z, _wall, z, low);
    c.drawPath(top, _p(lit(Color.lerp(body, Colors.white, .45)!)));
    c.drawPath(top, _s(lit(Vint.ink), 2.5 * k));
    c.drawPath(front, _p(lit(body)));
    // Stripes, as on anything one should not run into.
    c.save();
    c.clipPath(front);
    for (var i = 0; i < 4; i++) {
      final l = from + (i + .15) / 4 * h.wide;
      c.drawLine(_point(z, l, _wall * 1.05), _point(z, l + .3, _wall * .6),
          _s(lit(const Color(0xFF2A1230)), 13 * k));
    }
    c.restore();
    c.drawPath(front, _s(lit(Colors.white), 3.5 * k));
    if (h.slide) {
      // Its rail: where it goes and comes back.
      c.drawArc(
          Rect.fromCircle(center: _axis(z), radius: _wall * .99 * k),
          _angle(h.lane - .5),
          -2 * _step,
          false,
          _s(lit(const Color(0xFFE9C8FF)), 5 * k));
    }
  }

  /// A pod with its rider's face, standing on lane [l] with its head to the
  /// middle of the tunnel. A [ghost] is only that much there, from 0 to 1.
  void _drawPod(Canvas c, Look look, double l, double z,
      {double? ghost, double lean = 0}) {
    final at = _point(z, l, _wall * .8), k = _size(z);
    if (ghost != null) {
      c.saveLayer(Rect.fromCircle(center: at, radius: 90 * k),
          _p(Colors.white.withAlpha((150 * ghost).round())));
    } else {
      c.save();
    }
    c.translate(at.dx, at.dy);
    c.rotate(_angle(l) - math.pi / 2 + lean);
    c.scale(k);
    // The light it floats on.
    c.drawOval(
        const Rect.fromLTRB(-46, 24, 46, 42), _p(look.scooter.withAlpha(90)));
    c.drawOval(
        const Rect.fromLTRB(-30, 28, 30, 38), _p(Colors.white.withAlpha(150)));
    // Two engines behind.
    for (final d in const [-1.0, 1.0]) {
      final flame = 10 + 5 * math.sin(clock * 40 + d);
      c.drawOval(
          Rect.fromCenter(
              center: Offset(d * 41, 12), width: 20, height: 14 + flame),
          _p(const Color(0x9960E8FF)));
      c.drawCircle(Offset(d * 41, 12), 10, _p(const Color(0xFF39405F)));
      c.drawCircle(Offset(d * 41, 12), 10, _s(Vint.ink, 3));
      c.drawCircle(Offset(d * 41, 12), 5, _p(const Color(0xFFBFF6FF)));
    }
    final dome =
        Rect.fromCenter(center: const Offset(0, -12), width: 72, height: 66);
    c.drawOval(dome, _p(const Color(0xFF26345E)));
    c.save();
    c.clipPath(Path()..addOval(dome));
    c.translate(-31, -36);
    FaceIcon(look).paint(c, const Size(62, 48));
    c.restore();
    c.drawOval(dome, _p(const Color(0x2299E6FF)));
    c.drawOval(dome, _s(Vint.ink, 3));
    c.drawArc(dome.deflate(7), math.pi * 1.1, .8, false,
        _s(const Color(0xCCFFFFFF), 4));
    final hull = Path()
      ..moveTo(-44, 6)
      ..quadraticBezierTo(0, 22, 44, 6)
      ..quadraticBezierTo(38, 32, 0, 34)
      ..quadraticBezierTo(-38, 32, -44, 6)
      ..close();
    c.drawPath(hull, _p(look.scooter));
    c.drawPath(hull, _s(Vint.ink, 3));
    c.restore();
  }

  /// How far down the tunnel one of the others is drawn: always near the
  /// pod, just past it when level, a little further with more points.
  static double _ghostAt(Ghost g) =>
      _me + 1.6 + g.slot * .25 + g.gap(6, 2.4, 60);

  void _drawGhost(Canvas c, Ghost g) {
    final z = _ghostAt(g), pod = _pods[g.who.id];
    if (pod == null) return;
    // A little to one side, always the same one, so two in a lane show.
    final l = pod.lane + const [-.16, .16, -.05, .05][g.slot];
    // Fainter in the lane of this player, where they need to see ahead.
    final d = ((l - turned + ring / 2) % ring - ring / 2).abs();
    final clear = .35 + .65 * ((d - .3) / .7).clamp(0.0, 1.0);
    final there = g.seen * clear;
    _drawPod(c, g.who.look, l, z, ghost: there);
    // The name, upright, on the side of the middle of the tunnel.
    label(
        c,
        g.who.name,
        _point(z, l, _wall * .8 - 66),
        (16 * _size(z)).clamp(11.0, 16.0),
        Colors.white.withAlpha((220 * there).round()),
        font: 'Rubik',
        weight: FontWeight.w800,
        maxWidth: 110);
  }

  /// For the first seconds: two arrows round the tunnel, one each way.
  void _drawArrows(Canvas c) {
    final a = clock < 5 ? 1.0 : math.max(0.0, 6 - clock);
    if (a <= 0) return;
    final paint = _s(Colors.white.withAlpha((230 * a).round()), 7);
    final o = _axis(_me), r = _wall * .8 + 4 * math.sin(clock * 6);
    for (final d in const [-1.0, 1.0]) {
      final from = _angle(turned + d * .75), sweep = -d * _step * 1.1;
      c.drawArc(
          Rect.fromCircle(center: o, radius: r), from, sweep, false, paint);
      final tip = o + Offset.fromDirection(from + sweep, r);
      final along = from + sweep - d * math.pi / 2;
      for (final side in const [-2.5, 2.5]) {
        c.drawLine(tip, tip + Offset.fromDirection(along + side, 20), paint);
      }
    }
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    c.save();
    if (_since < .5) {
      final f = (.5 - _since) * 22;
      c.translate(math.sin(clock * 70) * f, math.cos(clock * 57) * f);
    }
    _drawTube(c);

    // From the furthest to the nearest, the pods among them.
    final all = <(double, void Function())>[
      for (final r in rows)
        if (r.at - gone + _me > 1.3 && r.at - gone + _me < _far)
          (
            r.at - gone + _me,
            () {
              for (final h in r.hazards) {
                _drawHazard(c, h, r.at - gone + _me);
              }
            }
          ),
      for (final g in ghosts.all) (_ghostAt(g), () => _drawGhost(c, g)),
      (
        _me,
        () {
          // It blinks and spins while it gets over a crash.
          final down = _since < _crashSeconds;
          if (down && _since > .5 && (clock * 12).floor().isOdd) return;
          _drawPod(c, ctx.look, turned, _me,
              lean: (turned - lane) * .35 +
                  (_since < .5 ? _since * 4 * math.pi : 0));
        }
      ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    for (final (_, paint) in all) {
      paint();
    }
    _drawArrows(c);
    c.restore();
    if (_since < .35) {
      c.drawRect(
          Rect.fromLTWH(0, 0, w, MiniGame.high),
          _p(const Color(0xFFFF2D55)
              .withAlpha(((.35 - _since) * 400).round())));
    }
  }
}
