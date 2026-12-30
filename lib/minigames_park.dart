// Park the car: a car park seen from above, one free bay lit in green, and
// a car to steer into it and stop, straight.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const parkStrings = <String, Map<String, String>>{
  'ca': {
    'm_park': 'Aparca el cotxe',
    'h_park':
        "Porta el cotxe fins a la plaça verda i atura'l ben recte. Els petits: el cotxe va cap on apunta la fletxa, i la mateixa fletxa un altre cop el fa córrer. Els grans: ↑ puja de marxa, ↓ baixa i fa marxa enrere, ← → gira. ESPAI frena.",
    'parkkeys': '↑ més marxa · ↓ menys / enrere · ← → gira · ESPAI frena',
    'parkeasy':
        'El cotxe va cap on apunta la fletxa · la mateixa fletxa un altre cop: més de pressa · ESPAI frena',
    'parked': 'Aparcat!',
    'straighten': 'Posa-el recte!',
    'crash': 'Compte!',
  },
  'es': {
    'm_park': 'Aparca el coche',
    'h_park':
        'Lleva el coche hasta la plaza verde y páralo bien recto. Los pequeños: el coche va hacia donde apunta la flecha, y la misma flecha otra vez lo hace correr. Los mayores: ↑ sube de marcha, ↓ baja y da marcha atrás, ← → gira. ESPACIO frena.',
    'parkkeys': '↑ más marcha · ↓ menos / atrás · ← → gira · ESPACIO frena',
    'parkeasy':
        'El coche va hacia donde apunta la flecha · la misma flecha otra vez: más deprisa · ESPACIO frena',
    'parked': '¡Aparcado!',
    'straighten': '¡Ponlo recto!',
    'crash': '¡Cuidado!',
  },
  'en': {
    'm_park': 'Park the car',
    'h_park':
        'Drive the car to the green bay and stop it nice and straight. The younger ones: the car goes where the arrow points, and the same arrow again makes it run. The older ones: ↑ gear up, ↓ down and reverse, ← → turn. SPACE stops.',
    'parkkeys': '↑ gear up · ↓ down / reverse · ← → turn · SPACE stops',
    'parkeasy':
        'The car goes where the arrow points · the same arrow again: faster · SPACE stops',
    'parked': 'Parked!',
    'straighten': 'Straighten it!',
    'crash': 'Careful!',
  },
};

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A car from above, its nose pointing up, about 34 by 58.
void paintCarTop(Canvas c, Color colour, {bool lights = false}) {
  for (final x in [-18.0, 18.0]) {
    for (final y in [-18.0, 18.0]) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(x, y), width: 7, height: 14),
              const Radius.circular(3)),
          _p(Vint.ink));
    }
  }
  final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 34, height: 58),
      const Radius.circular(10));
  c.drawRRect(body, _p(colour));
  c.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, -16, 24, 12), const Radius.circular(4)),
      _p(const Color(0xFFBFE3F5)));
  c.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, 10, 24, 9), const Radius.circular(4)),
      _p(const Color(0xFF9CC7DE)));
  c.drawRect(const Rect.fromLTWH(-12, -2, 24, 10),
      _p(Color.lerp(colour, Colors.white, .25)!));
  c.drawRRect(body, _s(Vint.ink, 2.5));
  for (final x in [-11.0, 11.0]) {
    c.drawCircle(Offset(x, -26), 3.5,
        _p(lights ? const Color(0xFFFFF3B0) : const Color(0xFFE9ECF0)));
    c.drawCircle(Offset(x, 27), 3, _p(const Color(0xFFD12F2F)));
  }
}

/// Park the car.
class ParkMini extends MiniGame {
  ParkMini(super.seed, super.ctx);

  static const bayW = 62.0, bayH = 96.0;

  /// The speeds of the gearbox, from reverse to the fastest.
  List<double> get _gears =>
      // At 13 a gearbox with three paces forward. The younger ones have
      // two: an easy one, and a quick one for crossing the car park.
      ctx.older ? const [-70, 0, 70, 140, 220] : const [-45, 0, 110, 210];

  /// For the younger ones the car simply goes where the arrow points:
  /// this is the way it has been told to face.
  double _aim = 0;

  double x = 0, y = 0, heading = 0; // 0 is nose up; it turns clockwise
  int gear = 1;
  double _shown = 0; // the speed as it is driven, catching up with the gear
  int target = 0; // which bay, counted along the top row then the bottom
  List<bool> full = [];
  final _colours = <Color>[];

  /// How far each parked car has been shoved out of its place: a little
  /// give, so a touch is a nudge and not a wall.
  List<Offset> _nudge = [];
  static const _give = 10.0;
  int parked = 0, bumps = 0;
  double _since = 0, _done = 0, _bump = 0;
  double _w = 0;
  int _cols = 0;

  static const _paints = [
    Color(0xFFE0483A),
    Color(0xFF3565C9),
    Color(0xFFF0B429),
    Color(0xFF7B4FD6),
    Color(0xFF8D9AA5),
    Color(0xFFFF8F3F),
  ];

  /// Where bay number [i] is on the sheet.
  Rect bay(int i) {
    final row = i ~/ _cols, col = i % _cols;
    final left = (_w - _cols * bayW) / 2;
    return Rect.fromLTWH(left + col * bayW,
        row == 0 ? 34 : MiniGame.high - 34 - bayH, bayW, bayH);
  }

  void _lay(double w) {
    _w = w;
    _cols = math.max(3, ((w - 60) / bayW).floor());
    final n = _cols * 2;
    full = List.filled(n, true);
    _nudge = List.filled(n, Offset.zero);
    _colours
      ..clear()
      ..addAll(
          [for (var i = 0; i < n; i++) _paints[rnd.nextInt(_paints.length)]]);
    // One free bay to aim for and, for the younger ones, the ones next to
    // it free as well, to make room.
    target = rnd.nextInt(n);
    full[target] = false;
    if (!ctx.older) {
      for (final d in [-1, 1]) {
        final i = target + d;
        if (i >= 0 &&
            i < n &&
            i ~/ _cols == target ~/ _cols &&
            rnd.nextBool()) {
          full[i] = false;
        }
      }
    }
    for (var i = 0; i < n; i++) {
      if (i != target && rnd.nextDouble() < .18) full[i] = false;
    }
    x = w / 2;
    y = MiniGame.high / 2;
    heading = rnd.nextBool() ? math.pi / 2 : -math.pi / 2;
    gear = 1;
    _aim = heading;
    _shown = 0;
    _since = 0;
  }

  /// How far the car's angle is from standing straight in a bay.
  double get tilt {
    final a = heading % math.pi;
    return math.min(a, math.pi - a);
  }

  static const _near = 24.0;
  bool get inBay =>
      _cols > 0 && (bay(target).center - Offset(x, y)).distance < _near;
  bool get straight => tilt < .4;

  /// Whether the car, at [px], [py] and turned to [hd], touches a kerb or a
  /// parked car. The car is tested as its real outline, a little smaller to
  /// be kind, and the parked cars as theirs, not the whole bay.
  bool _hits(double px, double py, [double? hd]) =>
      _touch(px, py, hd) != -1;

  /// What the car would touch there: -1 nothing, -2 a kerb, or the number
  /// of the bay whose parked car it is.
  int _touch(double px, double py, [double? hd]) {
    final a = hd ?? heading;
    final s = math.sin(a), co = math.cos(a);
    const hw = 15.0, hh = 26.0;
    // The car's corners and the middle of each side.
    final pts = <Offset>[
      for (final u in [-hw, 0.0, hw])
        for (final v in [-hh, 0.0, hh])
          if (u != 0 || v != 0) Offset(px + u * co - v * s, py + u * s + v * co),
    ];
    for (final p in pts) {
      if (p.dx < 12 ||
          p.dx > _w - 12 ||
          p.dy < 12 ||
          p.dy > MiniGame.high - 12) {
        return -2;
      }
    }
    for (var i = 0; i < full.length; i++) {
      if (!full[i]) continue;
      final other = Rect.fromCenter(
          center: bay(i).center + _nudge[i], width: 36, height: 60);
      if (pts.any(other.contains)) return i;
      // And the parked car's corners poking into ours.
      for (final q in [
        other.topLeft,
        other.topRight,
        other.bottomLeft,
        other.bottomRight,
        other.centerLeft,
        other.centerRight,
      ]) {
        final dx = q.dx - px, dy = q.dy - py;
        final u = dx * co + dy * s, v = -dx * s + dy * co;
        if (u.abs() < hw && v.abs() < hh) return i;
      }
    }
    return -1;
  }

  @override
  void update(double dt) {
    if (_cols == 0) return;
    _bump = math.max(0, _bump - dt);
    if (_done > 0) {
      _done -= dt;
      if (_done <= 0) _lay(_w);
      return;
    }
    _since += dt;
    if (!ctx.older) {
      // It swings round to where the arrow points, the short way.
      var d = (_aim - heading) % (2 * math.pi);
      if (d > math.pi) d -= 2 * math.pi;
      if (d.abs() > .001) {
        final by = d.abs() < dt * 7 ? d : d.sign * dt * 7;
        if (!_hits(x, y, heading + by) || _hits(x, y)) heading += by;
      }
    }
    // Quick on the pedal: the car is at its gear's speed almost at once.
    _shown += (_gears[gear] - _shown) * math.min(1.0, dt * 16);
    final nx = x + math.sin(heading) * _shown * dt;
    final ny = y - math.cos(heading) * _shown * dt;
    final stuck = _hits(x, y);
    var hit = _shown.abs() > 2 && !stuck ? _touch(nx, ny) : -1;
    if (hit >= 0 && _nudge[hit].distance < _give) {
      // A parked car gives a little: it is shoved along, and ours slows.
      final push = Offset(nx - x, ny - y) * 1.2;
      _nudge[hit] += push;
      _shown *= .82;
      if (_bump <= 0) add(-1);
      _bump = .15;
      if (!_hits(nx, ny)) hit = -1;
    }
    if (hit != -1) {
      // A bump: it stops and rolls back a touch, so it is never left
      // wedged against what it hit.
      final back = _shown > 0 ? -4.0 : 4.0;
      final bx = x + math.sin(heading) * back, by = y - math.cos(heading) * back;
      if (!_hits(bx, by)) {
        x = bx;
        y = by;
      }
      gear = 1;
      _shown = 0;
      bumps++;
      _bump = .5;
      add(-4);
    } else {
      // Moving freely, or getting out of a corner it was already in.
      x = nx;
      y = ny;
    }
    // A helping hand once the car is inside the green bay: it drifts to the
    // middle and straightens itself as it goes slowly.
    final b = bay(target);
    if (!ctx.older && b.contains(Offset(x, y))) {
      // In the bay it stands the bay's way and stops by itself.
      _aim = (heading / math.pi).roundToDouble() * math.pi;
      if ((b.center.dy - y).abs() < 16) gear = 1;
    }
    if (b.contains(Offset(x, y)) && (_shown.abs() < 80 || !ctx.older)) {
      final pull = math.min(1.0, dt * 2.5);
      final nx2 = x + (b.center.dx - x) * pull;
      if (!_hits(nx2, y)) x = nx2;
      final goal = (heading / math.pi).roundToDouble() * math.pi;
      final nh = heading + (goal - heading) * math.min(1.0, dt * 2);
      if (!_hits(x, y, nh)) heading = nh;
      if (gear == 1) {
        final ny2 = y + (b.center.dy - y) * pull;
        if (!_hits(x, ny2)) y = ny2;
      }
    }
    if (gear == 1 && _shown.abs() < 8 && inBay && straight) {
      parked++;
      // More for the middle of the bay, for standing straight and for speed.
      final near = 1 - (b.center - Offset(x, y)).distance / _near;
      add(50 +
          (25 * near).round() +
          (15 * (1 - tilt / .4)).round() +
          math.max(0, 30 - _since * 2).round());
      _done = .9;
    }
  }

  @override
  void key(String k) {
    if (_done > 0 || _cols == 0) return;
    // A press is a notch of the wheel, or a gear up or down.
    final turn = ctx.older ? math.pi / 16 : math.pi / 12;
    // A turn that would push the car into another one is not made.
    void steer(double by) {
      if (!_hits(x, y, heading + by) || _hits(x, y)) {
        heading += by;
      } else {
        _bump = .3;
      }
    }

    if (!ctx.older) {
      final to = switch (k) {
        'up' => 0.0,
        'right' => math.pi / 2,
        'down' => math.pi,
        'left' => -math.pi / 2,
        _ => null,
      };
      if (to != null) {
        // The same arrow again while it is going: faster.
        final same = math.cos(to - _aim) > .99;
        gear = same && gear >= 2 ? 3 : 2;
        _aim = to;
      } else if (k == ' ') {
        gear = 1;
      }
      return;
    }
    switch (k) {
      case 'left':
        steer(-turn);
      case 'right':
        steer(turn);
      case 'up':
        gear = math.min(_gears.length - 1, gear + 1);
      case 'down':
        gear = math.max(0, gear - 1);
      case ' ':
        gear = 1;
    }
  }

  @override
  void draw(Canvas c, double w) {
    if (w != _w || _cols == 0) _lay(w);
    const h = MiniGame.high;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(const Color(0xFF5B5F68)));
    // Kerbs round the car park, and the lane's arrows.
    c.drawRect(
        Rect.fromLTWH(0, 0, w, h).deflate(6), _s(const Color(0xFFE9D8B4), 8));
    for (var ax = 90.0; ax < w - 60; ax += 190) {
      final at = Offset(ax, h / 2);
      c.drawPath(
          Path()
            ..moveTo(at.dx - 26, at.dy)
            ..lineTo(at.dx + 22, at.dy)
            ..moveTo(at.dx + 8, at.dy - 11)
            ..lineTo(at.dx + 22, at.dy)
            ..lineTo(at.dx + 8, at.dy + 11),
          _s(const Color(0x33FFFFFF), 6));
    }
    for (var i = 0; i < full.length; i++) {
      final b = bay(i);
      final here = i == target;
      if (here) {
        // The one to park in: green, and beating.
        final ok = inBay && straight;
        c.drawRect(
            b.deflate(4),
            _p((ok ? const Color(0xFF7BE08A) : const Color(0xFF3FAE5A))
                .withAlpha(120 + (60 * math.sin(clock * 5)).round())));
        label(c, 'P', b.center, 44, Colors.white.withAlpha(200));
      }
      c.drawLine(b.topLeft, b.bottomLeft, _s(Colors.white, 3));
      c.drawLine(b.topRight, b.bottomRight, _s(Colors.white, 3));
      final back = i < _cols ? b.top : b.bottom;
      c.drawLine(
          Offset(b.left, back), Offset(b.right, back), _s(Colors.white, 3));
      if (full[i]) {
        c.save();
        c.translate(b.center.dx + _nudge[i].dx, b.center.dy + _nudge[i].dy);
        if (i >= _cols) c.rotate(math.pi);
        c.rotate(_nudge[i].dx * .02);
        paintCarTop(c, _colours[i]);
        c.restore();
      }
    }
    // The player's car, with its lights on.
    final shake = _bump > 0 ? math.sin(clock * 50) * 3 * _bump : 0.0;
    c.save();
    c.translate(x + shake, y);
    c.rotate(heading);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-15, -26, 34, 58), const Radius.circular(10)),
        _p(const Color(0x55000000)));
    paintCarTop(c, ctx.look.scooter, lights: true);
    c.restore();

    // The gear it is in, and a word when there is one to say.
    final box = Rect.fromLTWH(12, h / 2 - 24, 70, 48);
    card(c, box, Vint.paperLight, radius: 12, edge: 2.5, drop: 3);
    label(c, gear == 0 ? 'R' : '${gear - 1}', box.center, 30,
        gear == 0 ? Vint.red : Vint.ink);
    final say = _done > 0
        ? 'parked'
        : _bump > 0
            ? 'crash'
            : inBay && !straight
                ? 'straighten'
                : clock < 9
                    ? (ctx.older ? 'parkkeys' : 'parkeasy')
                    : '';
    if (say.isNotEmpty) {
      final text = (parkStrings[ctx.lang] ?? parkStrings['ca']!)[say] ?? say;
      final tag = Rect.fromCenter(
          center: Offset(w / 2, h / 2 - 62),
          width: math.min(w - 120, 560),
          height: 34);
      card(
          c, tag, _done > 0 ? const Color(0xFF3FAE5A) : const Color(0xE6FBF1DA),
          radius: 17, edge: 2, drop: 3);
      label(c, text, tag.center, say.startsWith('park') && say != 'parked' ? 16 : 22,
          _done > 0 ? Colors.white : (_bump > 0 ? Vint.red : Vint.ink),
          font: say.startsWith('park') && say != 'parked' ? 'Rubik' : 'Lilita',
          weight: FontWeight.w800,
          maxWidth: tag.width - 16);
    }
  }
}
