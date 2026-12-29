// What Battleships is painted with: the steel board, the water, the ships
// seen from above, fire, splashes and the keys of the coordinates lesson.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

/// The two colours that teach the coordinates everywhere in the game: one
/// for the letter and its column, one for the number and its row.
class SeaInk {
  static const column = Color(0xFFF2B93B);
  static const row = Color(0xFF6FD3EA);
  static const steel = Color(0xFF55616C);
  static const steelLight = Color(0xFF8D9AA5);
  static const steelDark = Color(0xFF2E363E);
  static const radar = Color(0xFF5FE3C0);
  static const flame = Color(0xFFE2542B);
  static const glow = Color(0xFFF6C445);
}

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

double _hash(num i) {
  final x = math.sin(i * 127.1 + 31.7) * 43758.5453;
  return x - x.floorToDouble();
}

/// A ship on the board: its first square, how many it takes and which way
/// it lies.
typedef Hull = ({int at, int len, bool flat});

/// The ships in [cells], a board of [n] by [n] squares written row by row,
/// where [part] says which letters are a piece of ship. Ships never touch,
/// so every run of pieces is one ship.
List<Hull> hullsIn(String cells, int n, bool Function(String) part) {
  final out = <Hull>[];
  if (cells.length != n * n) return out;
  final seen = <int>{};
  for (var i = 0; i < n * n; i++) {
    if (seen.contains(i) || !part(cells[i])) continue;
    final flat = i % n + 1 < n && part(cells[i + 1]);
    final step = flat ? 1 : n;
    var len = 1;
    for (var j = i + step;
        j < n * n && (!flat || j ~/ n == i ~/ n) && part(cells[j]);
        j += step) {
      seen.add(j);
      len++;
    }
    out.add((at: i, len: len, flat: flat));
  }
  return out;
}

/// The steel frame round a board, with rivets. [left] and [top] are the
/// wider bands where the numbers and the letters go.
void paintSeaFrame(Canvas c, Rect r, {double left = 8, double top = 8}) {
  final out =
      Rect.fromLTRB(r.left - left, r.top - top, r.right + 8, r.bottom + 8);
  final rr = RRect.fromRectAndRadius(out, const Radius.circular(9));
  c.drawRRect(rr.shift(const Offset(0, 5)), Paint()..color = Vint.ink);
  c.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF6C7884), SeaInk.steel, Color(0xFF434D57)])
            .createShader(out));
  c.drawRRect(rr.deflate(2.5), _line(const Color(0x55FFFFFF), 1.2));
  c.drawRRect(rr, _line(Vint.ink, 3));
  // Rivets in the corners and along the plain sides.
  void rivet(Offset at) {
    c.drawCircle(at, 2.4, Paint()..color = SeaInk.steelDark);
    c.drawCircle(at - const Offset(.6, .6), 1.1,
        Paint()..color = const Color(0x99FFFFFF));
  }

  for (final x in [out.left + 5, out.right - 4]) {
    for (final y in [out.top + 5, out.bottom - 4]) {
      rivet(Offset(x, y));
    }
  }
  for (var x = r.left + 30; x < r.right - 10; x += 44) {
    rivet(Offset(x, out.bottom - 4));
  }
  for (var y = r.top + 30; y < r.bottom - 10; y += 44) {
    rivet(Offset(out.right - 4, y));
  }
  c.drawRect(r.inflate(1.5), Paint()..color = Vint.ink);
}

/// The water of a board of [n] squares at time [t]. The enemy's is seen on
/// a [radar]: dark, with a beam going round. Ours is open sea.
void paintWater(Canvas c, Rect r, int n, double t, {bool radar = false}) {
  final cell = r.width / n;
  c.save();
  c.clipRect(r);
  c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: radar
                    ? const [Color(0xFF123347), Color(0xFF0C2536)]
                    : const [Color(0xFF5B9CBC), Color(0xFF3B7797)])
            .createShader(r));
  // Little waves that drift along, one or two in each square.
  final wave = _line(
      radar ? const Color(0x2E8FD8F0) : const Color(0x55FFFFFF), cell * .045);
  for (var i = 0; i < n * n; i++) {
    final drift = math.sin(t * .9 + i * 1.7) * cell * .1;
    final x = r.left + (i % n + .22 + _hash(i) * .3) * cell + drift;
    final y = r.top + (i ~/ n + .3 + _hash(i + 50) * .45) * cell;
    final len = cell * (.2 + _hash(i + 9) * .16);
    c.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + len * .25, y - cell * .07, x + len * .5, y)
          ..quadraticBezierTo(x + len * .75, y + cell * .07, x + len, y),
        wave);
  }
  if (radar) {
    // Rings and a beam, like the screen of a ship's bridge.
    final ring = _line(SeaInk.radar.withAlpha(34), 1.2);
    for (var k = 1; k <= 3; k++) {
      c.drawCircle(r.center, r.width * .19 * k, ring);
    }
    c.drawRect(
        r,
        Paint()
          ..shader = SweepGradient(colors: [
            SeaInk.radar.withAlpha(0),
            SeaInk.radar.withAlpha(0),
            SeaInk.radar.withAlpha(70)
          ], stops: const [
            0,
            .8,
            1
          ], transform: GradientRotation(t * .9))
              .createShader(r));
  }
  final grid =
      _line(radar ? SeaInk.radar.withAlpha(95) : const Color(0x66FFFFFF), 1.1);
  for (var i = 1; i < n; i++) {
    c.drawLine(r.topLeft + Offset(i * cell, 0),
        r.bottomLeft + Offset(i * cell, 0), grid);
    c.drawLine(r.topLeft + Offset(0, i * cell),
        r.topRight + Offset(0, i * cell), grid);
  }
  c.restore();
}

/// A warship seen from above, lying on the squares that [r] covers: a
/// pointed bow, gun turrets fore and aft and the bridge in between.
void paintShip(Canvas c, Rect r, bool flat, {bool sunk = false}) {
  final long = flat ? r.width : r.height, w = flat ? r.height : r.width;
  final len = (long / w).round();
  c.save();
  c.translate(r.center.dx, r.center.dy);
  if (!flat) c.rotate(math.pi / 2);
  final a = long / 2 - w * .1, h = w * .31;
  final hull = Path()
    ..moveTo(-a + h * .5, -h)
    ..lineTo(a - w * .62, -h)
    ..quadraticBezierTo(a - w * .12, -h * .85, a, 0)
    ..quadraticBezierTo(a - w * .12, h * .85, a - w * .62, h)
    ..lineTo(-a + h * .5, h)
    ..quadraticBezierTo(-a, h, -a, 0)
    ..quadraticBezierTo(-a, -h, -a + h * .5, -h)
    ..close();
  // Its shadow on the water first.
  c.drawPath(hull.shift(Offset(w * .05, w * .07)),
      Paint()..color = const Color(0x55071A26));
  c.drawPath(
      hull,
      Paint()
        ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: sunk
                    ? const [Color(0xFF8B7B72), Color(0xFF5E504A)]
                    : const [Color(0xFFB4BEC6), Color(0xFF7D8993)])
            .createShader(Rect.fromLTRB(-a, -h, a, h)));
  c.drawPath(hull, _line(Vint.ink, math.max(1.5, w * .055)));
  // The deck, a lighter plank down the middle.
  final deck = sunk ? const Color(0xFF5A5F66) : const Color(0xFFD3D9DE);
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTRB(-a + h * .7, -h * .42, a - w * .6, h * .42),
          Radius.circular(h * .4)),
      Paint()..color = deck.withAlpha(150));
  final dark = Paint()
    ..color = sunk ? const Color(0xFF24272B) : SeaInk.steelDark;
  final edge = _line(Vint.ink, math.max(1, w * .035));
  for (var k = 0; k < len; k++) {
    final x = -long / 2 + (k + .5) * w;
    final aft = k == 0, fore = k == len - 1;
    if (aft || (fore && len > 2)) {
      // A turret, its two guns pointing out to sea.
      final dir = aft ? -1.0 : 1.0, tx = x - dir * w * .08;
      for (final dy in [-w * .055, w * .055]) {
        c.drawLine(Offset(tx, dy), Offset(tx + dir * w * .3, dy),
            _line(Vint.ink, math.max(1.5, w * .06)));
      }
      c.drawCircle(Offset(tx, 0), w * .15, dark);
      c.drawCircle(Offset(tx, 0), w * .15, edge);
    } else {
      // The bridge, with its funnel.
      final b =
          Rect.fromCenter(center: Offset(x, 0), width: w * .5, height: w * .36);
      final br = RRect.fromRectAndRadius(b, Radius.circular(w * .06));
      c.drawRRect(
          br,
          Paint()
            ..color = sunk ? const Color(0xFF3D4147) : const Color(0xFFE6EAED));
      c.drawRRect(br, edge);
      c.drawCircle(Offset(x - w * .06, 0), w * .085, dark);
      c.drawLine(Offset(x + w * .12, -w * .1), Offset(x + w * .12, w * .1),
          _line(SeaInk.row.withAlpha(sunk ? 60 : 220), w * .05));
    }
  }
  c.restore();
}

/// A square on fire: a glow on the water, three tongues of flame that lick
/// and lean each at its own pace, sparks that fly up and smoke that drifts
/// away.
void paintFire(Canvas c, Offset at, double s, double t, int i) {
  // The light it throws on what is around it.
  final pulse = .8 + .2 * math.sin(t * 6 + i);
  c.drawCircle(
      at,
      s * .62,
      Paint()
        ..shader = RadialGradient(colors: [
          SeaInk.glow.withAlpha((120 * pulse).round()),
          SeaInk.flame.withAlpha(0)
        ]).createShader(Rect.fromCircle(center: at, radius: s * .62)));
  // Smoke, thinning as it rises.
  for (var k = 0; k < 4; k++) {
    final p = (t * .45 + k / 4 + i * .37) % 1.0;
    c.drawCircle(
        at +
            Offset(
                s *
                    (.1 * math.sin(k * 2.1 + i) +
                        p * .34 +
                        .05 * math.sin(t * 2 + k)),
                -s * (.2 + p * .85)),
        s * (.09 + p * .17),
        Paint()
          ..color = const Color(0xFF22262B).withAlpha((120 * (1 - p)).round()));
  }
  // A tongue of flame: a teardrop whose tip leans to one side.
  Path tongue(double x, double wide, double high, double lean) {
    final base = at + Offset(s * x, s * .3);
    final tip = base + Offset(s * lean, -s * high);
    return Path()
      ..moveTo(base.dx - s * wide, base.dy)
      ..quadraticBezierTo(
          base.dx - s * wide * 1.3, base.dy - s * high * .45, tip.dx, tip.dy)
      ..quadraticBezierTo(base.dx + s * wide * 1.3, base.dy - s * high * .45,
          base.dx + s * wide, base.dy)
      ..quadraticBezierTo(
          base.dx, base.dy + s * wide * .7, base.dx - s * wide, base.dy);
  }

  double lick(double pace, double phase) =>
      math.sin(t * pace + i * 1.3 + phase);
  // Red outside, orange inside it, a bright heart: and two small ones at
  // the sides that come and go.
  final big = tongue(0, .27, .78 + lick(9, 0) * .08, lick(5, 1) * .09);
  c.drawPath(big, Paint()..color = const Color(0xFFC9321F));
  c.drawPath(tongue(-.17, .13, .42 + lick(11, 2) * .1, -.05 + lick(7, 3) * .05),
      Paint()..color = SeaInk.flame);
  c.drawPath(tongue(.18, .12, .36 + lick(13, 4) * .1, .05 + lick(6, 5) * .05),
      Paint()..color = SeaInk.flame);
  c.drawPath(tongue(0, .19, .56 + lick(10, 6) * .08, lick(5, 1) * .07),
      Paint()..color = const Color(0xFFF28C28));
  c.drawPath(tongue(.01, .1, .32 + lick(12, 7) * .06, lick(5, 1) * .04),
      Paint()..color = SeaInk.glow);
  c.drawPath(big, _line(const Color(0x993B2A20), math.max(1, s * .03)));
  // Sparks.
  for (var k = 0; k < 3; k++) {
    final p = (t * (.9 + k * .23) + k * .4 + i * .19) % 1.0;
    c.drawCircle(
        at +
            Offset(
                s * (.22 * math.sin(k * 3.1 + i + p * 4)), -s * (.3 + p * .7)),
        s * .028 * (1 - p) + .6,
        Paint()..color = SeaInk.glow.withAlpha((255 * (1 - p)).round()));
  }
}

/// A shot that found only water: a small blue cross, nothing more.
void paintMiss(Canvas c, Offset at, double s, {bool radar = true}) {
  final d = s * .15;
  final p = _line(const Color(0xFF6FB6DC), math.max(1.5, s * .07));
  c.drawLine(at - Offset(d, d), at + Offset(d, d), p);
  c.drawLine(at - Offset(d, -d), at + Offset(d, -d), p);
}

/// A shot still in the air: sights closing in on its square.
void paintAim(Canvas c, Offset at, double s, double t,
    {Color color = Colors.white}) {
  final r = s * (.3 + .05 * math.sin(t * 7));
  final p = _line(color, math.max(1.5, s * .06));
  c.drawCircle(at, r, p);
  for (var k = 0; k < 4; k++) {
    final d = Offset(math.cos(k * math.pi / 2), math.sin(k * math.pi / 2));
    c.drawLine(at + d * r * .55, at + d * r * 1.4, p);
  }
}

/// What a shot does where it lands. [age] goes from 0 to 1.
void paintImpact(Canvas c, Offset at, double s, double age, bool hit) {
  final fade = (1 - age).clamp(0.0, 1.0);
  if (hit) {
    final r = s * (.3 + age * .9);
    c.drawPath(starPath(at, r),
        Paint()..color = SeaInk.flame.withAlpha((230 * fade).round()));
    c.drawPath(starPath(at, r * .6),
        Paint()..color = SeaInk.glow.withAlpha((255 * fade).round()));
    for (var k = 0; k < 8; k++) {
      final a = k * math.pi / 4 + .3;
      final d = Offset(math.cos(a), math.sin(a));
      c.drawLine(at + d * s * (.4 + age * .7), at + d * s * (.55 + age * 1.1),
          _line(SeaInk.glow.withAlpha((255 * fade).round()), s * .07));
    }
  } else {
    for (var k = 0; k < 2; k++) {
      final p = (age - k * .25).clamp(0.0, 1.0);
      if (p <= 0) continue;
      c.drawCircle(at, s * (.2 + p * .8),
          _line(Colors.white.withAlpha((230 * (1 - p)).round()), s * .08));
    }
    // Drops thrown up, that fall back.
    for (var k = 0; k < 7; k++) {
      final a = -math.pi / 2 + (k - 3) * .38;
      final out = s * age * .8;
      final drop = at +
          Offset(math.cos(a) * out, math.sin(a) * out + s * age * age * .9);
      c.drawCircle(drop, s * .07 * fade + .5,
          Paint()..color = Colors.white.withAlpha((240 * fade).round()));
    }
  }
}

/// A ship from the side, [len] squares long, for the list of the fleet.
void paintSilhouette(Canvas c, Offset at, double unit, int len,
    {bool sunk = false}) {
  final w = unit * len, h = unit * .42;
  final color = sunk ? Vint.inkSoft.withAlpha(110) : Vint.ink;
  final hull = Path()
    ..moveTo(at.dx, at.dy)
    ..lineTo(at.dx + w, at.dy - h * .25)
    ..lineTo(at.dx + w - h * .9, at.dy + h)
    ..lineTo(at.dx + h * .5, at.dy + h)
    ..close();
  c.drawPath(hull, Paint()..color = color);
  final p = Paint()..color = color;
  // The bridge and a gun at each end.
  c.drawRect(
      Rect.fromLTWH(at.dx + w * .4, at.dy - h * 1.1, w * .2, h * 1.15), p);
  c.drawRect(
      Rect.fromLTWH(at.dx + w * .46, at.dy - h * 1.9, w * .05, h * .9), p);
  if (len > 2) {
    c.drawRect(
        Rect.fromLTWH(at.dx + w * .16, at.dy - h * .55, w * .12, h * .6), p);
    c.drawLine(Offset(at.dx + w * .2, at.dy - h * .35),
        Offset(at.dx + w * .04, at.dy - h * .6), _line(color, h * .22));
  }
  c.drawRect(Rect.fromLTWH(at.dx + w * .7, at.dy - h * .6, w * .12, h * .6), p);
  c.drawLine(Offset(at.dx + w * .78, at.dy - h * .4),
      Offset(at.dx + w * .96, at.dy - h * .7), _line(color, h * .22));
  if (sunk) {
    c.drawLine(Offset(at.dx - 2, at.dy + h * 1.1),
        Offset(at.dx + w + 2, at.dy - h * 1.4), _line(Vint.red, 2.6));
  }
}

/// A key of the keyboard with [text] on it, in the colour of what it
/// chooses. [down] is how far it is pressed, from 0 to 1.
void paintKey(Canvas c, Offset at, double size, String text, Color color,
    {double down = 0, bool dim = false}) {
  final r = Rect.fromCenter(center: at, width: size, height: size);
  final rr = RRect.fromRectAndRadius(r, Radius.circular(size * .2));
  final lift = size * .13 * (1 - down);
  c.drawRRect(rr.shift(Offset(0, size * .13)), Paint()..color = Vint.ink);
  final top = rr.shift(Offset(0, size * .13 - lift));
  c.drawRRect(top, Paint()..color = dim ? Vint.paperDark : color);
  c.drawRRect(top.deflate(size * .09),
      Paint()..color = Colors.white.withAlpha(dim ? 40 : 70));
  c.drawRRect(top, _line(Vint.ink, 3));
  label(c, text, at + Offset(0, size * .13 - lift), size * .58,
      dim ? Vint.inkSoft : Vint.ink);
}

/// One of the two little screens of the cannon, with what has been typed.
void paintReadout(Canvas c, Rect r, String text, Color color,
    {bool active = false, double t = 0}) {
  final rr = RRect.fromRectAndRadius(r, const Radius.circular(8));
  c.drawRRect(rr, Paint()..color = const Color(0xFF0E2330));
  c.drawRRect(rr, _line(active ? color : SeaInk.steelDark, active ? 4 : 3));
  if (text.isNotEmpty) {
    label(c, text, r.center + const Offset(0, 1), r.height * .7, color);
  } else if (active && (t * 2).floor().isEven) {
    c.drawLine(
        Offset(r.center.dx - r.width * .2, r.bottom - r.height * .22),
        Offset(r.center.dx + r.width * .2, r.bottom - r.height * .22),
        _line(color, 4));
  }
}
