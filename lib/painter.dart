import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'settings.dart';

class Palette {
  static const wine = Color(0xFF43102E);
  static const wineLight = Color(0xFF5E1A40);
  static const deep = Color(0xFF2B071C);
  static const cream = Color(0xFFFFF3E4);
  static const soft = Color(0xFFF3C3B4);
  static const aqua = Color(0xFF35E6CB);
  static const sun = Color(0xFFFFD27A);
  static const error = Color(0xFFA3172C);

  // The light panels below the road: menu, keyboard, results.
  static const panel = Color(0xFFFFF4EA);
  static const button = Color(0xFFFFDCCB);
  static const shadow = Color(0xFFE9A98F);
  static const line = Color(0xFFE58A5B); // the road's edge
  static const ink = Color(0xFF43102E);
  static const inkSoft = Color(0xFF9A5A6E);
}

class Look {
  const Look(this.id, this.fur, this.scooter, [this.vehicle = 'scooter']);
  final String id;
  final Color fur;
  final Color scooter; // the vehicle's colour, whatever the vehicle
  final String vehicle; // one of [vehicles]
}

/// What a player can ride. Only the looks differ, not the speed.
const vehicles = ['scooter', 'bike', 'skate'];

const fox = Look('fox', Color(0xFFFF7A2F), Color(0xFF0FA99A));
const rivalLooks = {
  'frog': Look('frog', Color(0xFF5FC36A), Color(0xFF3565C9)),
  'rabbit': Look('rabbit', Color(0xFFF4E4D4), Color(0xFFE2457D)),
  'owl': Look('owl', Color(0xFF9B6A48), Color(0xFFF0B429)),
};

/// Every animal a player can ride as, with its usual colours.
/// To add one, add it here and give it ears and a face in [drawRider].
const allLooks = {
  'fox': fox,
  ...rivalLooks,
  'cat': Look('cat', Color(0xFF8E8A9E), Color(0xFF7B4FD6)),
  'bear': Look('bear', Color(0xFF8B5A3C), Color(0xFF2E9E5B)),
  'panda': Look('panda', Color(0xFFF7F2EA), Color(0xFFE0483A)),
  'mouse': Look('mouse', Color(0xFFB7AFC4), Color(0xFFFF8FB1)),
};

/// Scooter colours to choose from.
const scooterColors = [
  Color(0xFF0FA99A),
  Color(0xFF3565C9),
  Color(0xFFE2457D),
  Color(0xFFF0B429),
  Color(0xFF7B4FD6),
  Color(0xFF2E9E5B),
  Color(0xFFE0483A),
  Color(0xFFFF8FB1),
  Color(0xFF26C6F0),
  Color(0xFF3B3B4F),
];

/// An animal with a chosen colour and vehicle; unknown ones become a frog
/// on a scooter.
Look lookOf(String animal, [int? color, String? vehicle]) {
  final base = allLooks[animal] ?? rivalLooks['frog']!;
  return Look(base.id, base.fur, color == null ? base.scooter : Color(color),
      vehicles.contains(vehicle) ? vehicle! : 'scooter');
}

/// How the player looks, from their settings.
Look playerLook(Settings s) => lookOf(s.animal, s.color, s.vehicle);

void _wheel(Canvas c, double x, double y, double r, double roll) {
  _oval(c, Palette.deep, x, y, r);
  _oval(c, const Color(0xFFE9D9CF), x, y, r * .53);
  final spokes = Path();
  for (var i = 0; i < 3; i++) {
    final a = roll + i * 2.09;
    spokes
      ..moveTo(x, y)
      ..lineTo(x + r * .53 * math.cos(a), y + r * .53 * math.sin(a));
  }
  _stroke(c, const Color(0xFF8C6B74), 2.5, spokes);
}

enum RideMood { normal, turbo, skid, rocket }

void _oval(Canvas c, Color color, double x, double y, double rx,
    [double? ry, double angle = 0]) {
  c.save();
  c.translate(x, y);
  c.rotate(angle);
  c.drawOval(
      Rect.fromCenter(
          center: Offset.zero, width: rx * 2, height: (ry ?? rx) * 2),
      Paint()..color = color);
  c.restore();
}

void _rect(Canvas c, Color color, double x, double y, double w, double h,
    [double r = 0]) {
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      Paint()..color = color);
}

void _fill(Canvas c, Color color, Path p) =>
    c.drawPath(p, Paint()..color = color);

void _stroke(Canvas c, Color color, double width, Path p) => c.drawPath(
    p,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round);

/// Draws one animal on its vehicle, facing right, with the wheels on [y].
void drawRider(Canvas c, Look o, double x, double y, double scale, double roll,
    double clock, RideMood mood) {
  c.save();
  c.translate(x, y);
  c.scale(scale);
  _oval(c, const Color(0x552B071C), -8, 2, 66, 7);

  if (mood == RideMood.turbo) {
    const flames = [Color(0xFFFF5A3C), Color(0xFFFFB03A), Color(0xFFFFF3B0)];
    for (var i = 0; i < 3; i++) {
      final l = 34 + 16 * math.sin(clock * 40 + i * 2);
      final q = 1 - i * .28;
      _fill(
          c,
          flames[i],
          Path()
            ..moveTo(-60, -30 - 8 * q)
            ..quadraticBezierTo(-60 - l * q, -32, -66 - l * 1.5 * q, -24)
            ..quadraticBezierTo(-60 - l * q, -18, -60, -22 + 4 * q)
            ..close());
    }
  }
  if (mood == RideMood.rocket) _rocket(c, clock);
  if (mood == RideMood.skid) c.rotate(math.sin(clock * 45) * .07);

  final ride = o.vehicle;
  if (ride == 'bike') {
    for (final wx in const [-46.0, 46.0]) {
      _wheel(c, wx, -24, 24, roll);
      _oval(c, Palette.deep, wx, -24, 3);
    }
  } else if (ride == 'skate') {
    for (final wx in const [-32.0, 32.0]) {
      _wheel(c, wx, -8, 8, roll);
    }
  } else {
    for (final wx in const [-38.0, 42.0]) {
      _wheel(c, wx, -16, 17, roll);
    }
  }

  c.translate(0, math.sin(clock * 13) * 1.2);
  if (ride == 'bike') {
    final frame = Path()
      ..moveTo(-46, -24)
      ..lineTo(-2, -24) // chain stay to the pedals
      ..lineTo(-18, -62) // seat tube
      ..close()
      ..moveTo(-2, -24)
      ..lineTo(32, -60) // down tube
      ..lineTo(-18, -62) // top tube
      ..moveTo(46, -24)
      ..lineTo(30, -72); // fork
    _stroke(c, o.scooter, 6, frame);
    _stroke(
        c,
        const Color(0xFFE9D9CF),
        5,
        Path()
          ..moveTo(30, -72)
          ..lineTo(20, -78));
    _rect(c, Palette.deep, -32, -68, 26, 7, 4); // saddle
    _oval(c, Palette.deep, -2, -24, 7); // chainring
  } else if (ride == 'skate') {
    _fill(
        c,
        o.scooter,
        Path()
          ..moveTo(-50, -24)
          ..quadraticBezierTo(-56, -14, -44, -14)
          ..lineTo(44, -14)
          ..quadraticBezierTo(56, -14, 50, -24)
          ..lineTo(44, -19)
          ..lineTo(-44, -19)
          ..close());
    _rect(c, const Color(0x552B071C), -44, -16, 88, 3);
  } else {
    _stroke(
        c,
        const Color(0xFFE9D9CF),
        6,
        Path()
          ..moveTo(42, -17)
          ..lineTo(27, -74)
          ..lineTo(15, -79));

    // Scooter
    final shell = Path()
      ..moveTo(-66, -30)
      ..quadraticBezierTo(-60, -56, -32, -55)
      ..lineTo(-6, -52)
      ..quadraticBezierTo(-2, -26, 12, -26)
      ..quadraticBezierTo(22, -28, 24, -66)
      ..lineTo(35, -66)
      ..quadraticBezierTo(46, -30, 30, -13)
      ..lineTo(-16, -13)
      ..quadraticBezierTo(-24, -36, -40, -36)
      ..quadraticBezierTo(-54, -36, -58, -22)
      ..close();
    _fill(c, o.scooter, shell);
    c.save();
    c.clipPath(shell);
    _rect(c, const Color(0x442B071C), -70, -27, 120, 20);
    _oval(c, const Color(0x55FFFFFF), -34, -52, 22, 3);
    c.restore();
    _rect(c, Palette.deep, -52, -62, 48, 9, 5);
    _oval(c, const Color(0xFFFFF3B0), 37, -62, 6, 7);
  }

  // Tail
  if (o.id == 'fox') {
    final w = math.sin(clock * 7) * 6;
    _fill(
        c,
        o.fur,
        Path()
          ..moveTo(-32, -62)
          ..quadraticBezierTo(-66, -58, -88, -84 + w)
          ..quadraticBezierTo(-70, -94 + w, -34, -76)
          ..close());
    _fill(
        c,
        Palette.cream,
        Path()
          ..moveTo(-88, -84 + w)
          ..quadraticBezierTo(-78, -91 + w, -68, -89 + w)
          ..quadraticBezierTo(-70, -78 + w, -75, -73 + w)
          ..close());
  } else if (o.id == 'rabbit') {
    _oval(c, Colors.white, -42, -68, 9);
  } else if (o.id == 'cat' || o.id == 'mouse') {
    final w = math.sin(clock * 6) * 5;
    _stroke(
        c,
        o.id == 'cat' ? o.fur : const Color(0xFFF2A0A8),
        o.id == 'cat' ? 7 : 3.5,
        Path()
          ..moveTo(-34, -64)
          ..quadraticBezierTo(-70, -60, -78, -90 + w)
          ..quadraticBezierTo(-82, -104 + w, -72, -106 + w));
  } else if (o.id == 'bear' || o.id == 'panda') {
    _oval(c, o.id == 'panda' ? Palette.deep : o.fur, -40, -66, 7);
  }

  // Body, leg and arm
  final limb = o.id == 'panda' ? Palette.deep : o.fur;
  _oval(c, o.fur, -20, -80, 17, 23, .18);
  _oval(c, const Color(0xAAFFF3E4), -11, -79, 8, 16, .18);
  if (ride == 'bike') {
    for (final back in const [true, false]) {
      final a = roll + (back ? math.pi : 0);
      final fx = -2 + 11 * math.cos(a), fy = -24 + 11 * math.sin(a);
      _stroke(
          c,
          back ? Color.lerp(limb, Palette.deep, .3)! : limb,
          11,
          Path()
            ..moveTo(-18, -63)
            ..lineTo((fx - 18) / 2 + 12, (fy - 63) / 2 - 6)
            ..lineTo(fx, fy));
      _rect(c, Palette.deep, fx - 6, fy - 4, 16, 8, 4);
    }
  } else if (ride == 'skate') {
    for (final (hx, fx) in const [(-24.0, -30.0), (-10.0, 16.0)]) {
      _stroke(
          c,
          limb,
          11,
          Path()
            ..moveTo(hx + 4, -62)
            ..lineTo((hx + fx) / 2 + 8, -42)
            ..lineTo(fx, -27));
      _rect(c, Palette.deep, fx - 8, -29, 20, 8, 4);
    }
  } else {
    _stroke(
        c,
        limb,
        12,
        Path()
          ..moveTo(-18, -63)
          ..lineTo(4, -56)
          ..lineTo(9, -34));
    _rect(c, Palette.deep, 2, -34, 21, 9, 4);
  }
  if (o.id == 'owl') {
    _fill(
        c,
        const Color(0xFF77492F),
        Path()
          ..moveTo(-34, -92)
          ..quadraticBezierTo(-48, -70, -36, -58)
          ..quadraticBezierTo(-22, -66, -22, -90)
          ..close());
  }
  _stroke(
      c,
      limb,
      9,
      ride == 'skate'
          ? (Path()
            ..moveTo(-14, -90)
            ..quadraticBezierTo(4, -88, 18, -100))
          : (Path()
            ..moveTo(-14, -90)
            ..quadraticBezierTo(0, -74, 16, -80)));

  // Scarf
  final f = math.sin(clock * 11) * 5;
  _fill(
      c,
      const Color(0xFFD92347),
      Path()
        ..moveTo(-14, -103)
        ..quadraticBezierTo(-40, -108 + f, -62, -98 - f)
        ..lineTo(-60, -88 - f)
        ..quadraticBezierTo(-38, -96 + f, -14, -94)
        ..close());
  _rect(c, const Color(0xFFF03C5D), -26, -105, 28, 10, 5);

  // Ears, then head
  const hy = -122.0;
  if (o.id == 'fox') {
    for (final far in const [true, false]) {
      final ex = far ? -26.0 : -6.0;
      _fill(
          c,
          far ? const Color(0xFFC9541A) : o.fur,
          Path()
            ..moveTo(ex - 2, hy - 10)
            ..lineTo(ex - 2, hy - 42)
            ..lineTo(ex + 18, hy - 16)
            ..close());
    }
  } else if (o.id == 'cat') {
    for (final far in const [true, false]) {
      final ex = far ? -28.0 : -6.0;
      final ear = Path()
        ..moveTo(ex - 4, hy - 12)
        ..lineTo(ex + 2, hy - 38)
        ..lineTo(ex + 16, hy - 16)
        ..close();
      _fill(c, far ? Color.lerp(o.fur, Palette.deep, .25)! : o.fur, ear);
      if (!far) {
        _fill(
            c,
            const Color(0xFFF2A0A8),
            Path()
              ..moveTo(ex + 1, hy - 15)
              ..lineTo(ex + 3, hy - 30)
              ..lineTo(ex + 11, hy - 17)
              ..close());
      }
    }
  } else if (o.id == 'bear' || o.id == 'panda' || o.id == 'mouse') {
    final mouse = o.id == 'mouse';
    final r = mouse ? 15.0 : 9.5;
    for (final ex in const [-26.0, -2.0]) {
      _oval(c, o.id == 'panda' ? Palette.deep : o.fur, ex,
          hy - 18 - (mouse ? 4 : 0), r);
      _oval(
          c,
          mouse
              ? const Color(0xFFF2A0A8)
              : o.id == 'panda'
                  ? const Color(0xFF4A2A3A)
                  : const Color(0xFF5E3A26),
          ex,
          hy - 18 - (mouse ? 4 : 0),
          r * .55);
    }
  } else if (o.id == 'rabbit') {
    for (final a in const [.95, .6]) {
      c.save();
      c.translate(-14, hy - 12);
      c.rotate(-a);
      _oval(c, a > .8 ? const Color(0xFFD9BFAE) : o.fur, 0, -24, 8, 26);
      _oval(c, const Color(0xFFF2A0A8), 1, -24, 3.5, 18);
      c.restore();
    }
  }
  _oval(c, o.fur, -8, hy, 24, 22);
  switch (o.id) {
    case 'fox':
      _fill(
          c,
          Palette.cream,
          Path()
            ..moveTo(0, hy + 2)
            ..quadraticBezierTo(24, hy, 36, hy + 10)
            ..quadraticBezierTo(14, hy + 24, -6, hy + 20)
            ..close());
      _oval(c, Palette.deep, 35, hy + 9, 4.5);
      break;
    case 'frog':
      _oval(c, o.fur, 8, hy - 18, 10);
      _oval(c, Colors.white, 10, hy - 18, 7);
      _oval(c, Palette.deep, 13, hy - 18, 3.6);
      _stroke(
          c,
          const Color(0xFF22663A),
          2.5,
          Path()
            ..moveTo(16, hy + 4)
            ..quadraticBezierTo(6, hy + 13, -8, hy + 8));
      break;
    case 'rabbit':
      _oval(c, Colors.white, 12, hy + 8, 11, 8);
      _oval(c, const Color(0xFFE2457D), 22, hy + 4, 3.5);
      break;
    case 'cat':
      _oval(c, const Color(0xFFE8E2EE), 20, hy + 8, 11, 8);
      _fill(
          c,
          const Color(0xFFE2457D),
          Path()
            ..moveTo(25, hy + 1)
            ..lineTo(33, hy + 1)
            ..lineTo(29, hy + 6)
            ..close());
      final whiskers = Path();
      for (final dy in const [-3.0, 3.0]) {
        whiskers
          ..moveTo(24, hy + 8)
          ..lineTo(44, hy + 8 + dy * 1.6);
      }
      _stroke(c, Palette.deep, 1.5, whiskers);
      break;
    case 'bear':
    case 'panda':
      _oval(c, o.id == 'bear' ? const Color(0xFFE2BE96) : Colors.white, 19,
          hy + 8, 13, 10);
      _oval(c, Palette.deep, 30, hy + 4, 5, 4);
      if (o.id == 'panda') _oval(c, Palette.deep, 7, hy - 5, 15, 13);
      break;
    case 'mouse':
      _fill(
          c,
          o.fur,
          Path()
            ..moveTo(4, hy - 4)
            ..quadraticBezierTo(30, hy, 36, hy + 8)
            ..quadraticBezierTo(18, hy + 18, 0, hy + 14)
            ..close());
      _oval(c, const Color(0xFFE2457D), 36, hy + 7, 4.5);
      break;
    case 'owl':
      _oval(c, const Color(0xFFECC9A0), 5, hy, 14, 15);
      _fill(
          c,
          const Color(0xFFFFB03A),
          Path()
            ..moveTo(14, hy)
            ..lineTo(28, hy + 7)
            ..lineTo(14, hy + 11)
            ..close());
      _fill(
          c,
          const Color(0xFF77492F),
          Path()
            ..moveTo(-28, hy - 8)
            ..lineTo(-34, hy - 34)
            ..lineTo(-10, hy - 20)
            ..close());
      break;
  }

  // Goggles
  _rect(c, Palette.deep, -32, hy - 9, 46, 7, 3);
  if (o.id != 'frog') {
    _oval(c, Palette.deep, 7, hy - 5, 11);
    _oval(c, const Color(0xFFAEF5EA), 8, hy - 5, 8);
    _oval(c, Palette.deep, 11, hy - 4, 3.6);
    _oval(c, Colors.white, 6, hy - 8, 2);
  }
  c.restore();
}

/// A red rocket strapped behind the rider, roaring.
void _rocket(Canvas c, double clock) {
  const flames = [Color(0xFFFF5A3C), Color(0xFFFFB03A), Color(0xFFFFF3B0)];
  for (var i = 0; i < 3; i++) {
    final l = 70 + 24 * math.sin(clock * 50 + i * 2);
    final q = 1 - i * .28;
    _fill(
        c,
        flames[i],
        Path()
          ..moveTo(-118, -100 - 14 * q)
          ..quadraticBezierTo(-118 - l * q, -104, -124 - l * 1.4 * q, -100)
          ..quadraticBezierTo(-118 - l * q, -94, -118, -100 + 14 * q)
          ..close());
  }
  const red = Color(0xFFE0483A);
  _fill(
      c,
      red,
      Path()
        ..moveTo(-120, -114)
        ..lineTo(-104, -128)
        ..lineTo(-104, -72)
        ..lineTo(-120, -86)
        ..close()); // fins
  _rect(c, Palette.cream, -120, -114, 78, 28, 12);
  _fill(
      c,
      red,
      Path()
        ..moveTo(-44, -114)
        ..quadraticBezierTo(-18, -110, -14, -100)
        ..quadraticBezierTo(-18, -90, -44, -86)
        ..close()); // nose
  _rect(c, red, -96, -114, 10, 28);
  _oval(c, const Color(0xFF26C6F0), -66, -100, 7);
  _oval(c, Palette.deep, -66, -100, 7);
  _oval(c, const Color(0xFFAEF5EA), -66, -100, 4.5);
}

/// The small picture on each rival button.
class RiderIcon extends CustomPainter {
  const RiderIcon(this.look);
  final Look look;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / 175, size.height / 168);
    canvas.translate(size.width / 2, size.height);
    canvas.scale(k);
    drawRider(canvas, look, 5, -8, .88, 0, .3, RideMood.normal);
  }

  @override
  bool shouldRepaint(RiderIcon oldDelegate) => oldDelegate.look != look;
}

/// The online circuit seen from above: an oval with a dot for each rider
/// and [label] (the lap) in the middle.
class CircuitMap extends CustomPainter {
  CircuitMap(this.riders, this.myId, this.label);
  final List<Rider> riders;
  final String myId;
  final String label;

  @override
  void paint(Canvas c, Size size) {
    final centre = size.center(Offset.zero);
    final rx = size.width / 2 - 14, ry = size.height / 2 - 14;
    // Clockwise from the line at the top.
    Offset at(double pos) {
      final a = -math.pi / 2 + 2 * math.pi * (pos % lapLength) / lapLength;
      return centre + Offset(rx * math.cos(a), ry * math.sin(a));
    }

    c.drawOval(
        Rect.fromCenter(center: centre, width: rx * 2, height: ry * 2),
        Paint()
          ..color = const Color(0x552B071C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12);
    _rect(c, Palette.cream, centre.dx - 2, centre.dy - ry - 8, 4, 16);
    final text = TextPainter(
      text: TextSpan(
          text: label,
          style: const TextStyle(
              fontFamily: 'Lilita', fontSize: 20, color: Palette.deep)),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(c, centre - Offset(text.width / 2, text.height / 2));
    // The player last, on top of the others.
    final order = [...riders]
      ..sort((a, b) => (a.id == myId ? 1 : 0) - (b.id == myId ? 1 : 0));
    for (final r in order) {
      final me = r.id == myId;
      final p = at(r.pos);
      c.drawCircle(
          p, me ? 11 : 8, Paint()..color = lookOf(r.look, r.color).scooter);
      c.drawCircle(
          p,
          me ? 11 : 8,
          Paint()
            ..color = me ? Palette.sun : Palette.deep
            ..style = PaintingStyle.stroke
            ..strokeWidth = me ? 4 : 3);
    }
  }

  @override
  bool shouldRepaint(CircuitMap old) => true;
}

/// The whole race scene.
class ScenePainter extends CustomPainter {
  ScenePainter(this.game) : super(repaint: game.frame);
  final Game game;

  static const _unit = 24.0; // pixels per letter of progress

  double _hash(num n) {
    final x = math.sin(n * 127.1 + 3) * 43758.5;
    return x - x.floorToDouble();
  }

  double _wave(double u) =>
      .55 + .3 * math.sin(u) + .15 * math.sin(u * 2.3 + 1);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final h = size.height.clamp(400.0, 560.0).toDouble();
    final k = size.height / h;
    final w = size.width / k;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(k);
    _scene(canvas, w, h);
    canvas.restore();
  }

  void _scene(Canvas c, double w, double h) {
    final menu = game.mode == Mode.menu;
    final clock = game.clock;
    final off = menu ? game.cruise : game.position * _unit;
    final gy = h - 92; // where the ground starts

    // Sky, sun, clouds
    final sky = Rect.fromLTWH(0, 0, w, h);
    c.drawRect(
        sky,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF705C), Color(0xFFFFD08A)],
            stops: [0, .78],
          ).createShader(sky));
    _oval(c, const Color(0xFFFFE3A1), w * .76, gy - 88, 92);
    _oval(c, const Color(0xFFFFF2C9), w * .76, gy - 88, 72);
    _each(off * .05 + clock * 3, 330, w, (x, i) {
      final y = 60 + _hash(i + 9) * 90;
      _rect(c, const Color(0xFFFFB693), x, y, 130, 16, 8);
      _rect(c, const Color(0xFFFFB693), x + 28, y - 13, 70, 20, 10);
    });

    // Hills and windmills
    _ridge(c, const Color(0xFFF0776F), gy - 34, 95, .006, off * .08, w, h);
    _ridge(c, const Color(0xFFCC4A68), gy - 10, 74, .009, off * .18, w, h);
    final mo = off * .3;
    _ridge(c, const Color(0xFF97305A), gy + 8, 58, .011, mo, w, h);
    _each(mo, 390, w, (x, i) {
      final y = gy + 12 - 58 * _wave((x + mo) * .011);
      _windmill(c, x, y, .95 + _hash(i + 4) * .3, clock * .8 + i);
    });

    // Trees
    _each(off * .6, 170, w, (x, i) {
      final s = .7 + _hash(i + 2) * .6;
      _rect(c, const Color(0xFF5A1635), x - 4 * s, gy - 30 * s, 8 * s, 36 * s);
      _oval(c, const Color(0xFF6D2048), x, gy - 46 * s, 30 * s, 24 * s);
      _oval(c, const Color(0xFF8A2E55), x + 9 * s, gy - 52 * s, 17 * s, 13 * s);
    });

    // Road
    _rect(c, const Color(0xFFE58A5B), 0, gy - 3, w, h - gy + 3);
    _rect(c, const Color(0xFF4B1C3C), 0, gy + 7, w, h - gy);
    _rect(c, Palette.cream, 0, gy + 7, w, 3);
    for (var x = -(off % 90); x < w; x += 90) {
      _rect(c, Palette.sun, x, gy + 38, 44, 4);
    }

    // Riders
    final px = math.min(w * .34, 300.0);
    final s = math.min(1.0, w / 560);
    if (game.online && !menu) {
      if (game.circuit) {
        // The line that closes each lap: the one behind and the one ahead.
        final lap = (game.position / lapLength).floorToDouble();
        for (final line in [lap, lap + 1]) {
          _gate(c, px + 75 + (line * lapLength - game.position) * _unit, gy + 6,
              w);
        }
      }
      _others(c, px, gy, w, s, clock);
    } else {
      if (!menu) {
        _gate(c, px + 75 - game.position * _unit, gy + 6, w);
        _gate(c, px + 75 + (game.length - game.position) * _unit, gy + 6, w);
      }
      _rival(c, px, gy, w, s, clock, menu);
    }
    if (!menu) {
      // Gift boxes still ahead, on the player's lane.
      for (var i = game.nextBox; i < game.nextBox + 4; i++) {
        final x = px + 75 + (boxAt(i) - game.position) * _unit;
        if (x > w + 60) break;
        if (x > -60) _box(c, x, gy + 44 + math.sin(clock * 4 + i) * 5, s);
      }
    }
    final mood = game.rocket > 0
        ? RideMood.rocket
        : game.turbo > 0
            ? RideMood.turbo
            : game.skid > 0
                ? RideMood.skid
                : RideMood.normal;
    drawRider(
        c, playerLook(game.settings), px, gy + 72, s, off / 16, clock, mood);
    if (game.shield > 0 && !menu) {
      // The shield: a bubble that wobbles.
      final r = 108 * s + math.sin(clock * 6) * 3;
      _oval(
          c, const Color(0x3335E6CB), px - 8 * s, gy + 72 - 78 * s, r * 1.1, r);
      c.drawOval(
          Rect.fromCenter(
              center: Offset(px - 8 * s, gy + 72 - 78 * s),
              width: r * 2.2,
              height: r * 2),
          Paint()
            ..color = const Color(0xAA35E6CB)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4);
    }

    // Grass in front
    _each(off * 1.35, 260, w, (x, i) {
      for (var n = 0; n < 5; n++) {
        final a = x + n * 9;
        _fill(
            c,
            Palette.deep,
            Path()
              ..moveTo(a, h)
              ..quadraticBezierTo(
                  a + 2, h - 14, a + (n - 2) * 5, h - 16 - _hash(i + n) * 12)
              ..quadraticBezierTo(a + 7, h - 12, a + 8, h)
              ..close());
      }
    });
  }

  /// The other players on the online road, in three lanes behind the fox.
  void _others(
      Canvas c, double px, double gy, double w, double s, double clock) {
    final lanes = [gy + 14, gy + 30, gy + 46];
    final on = <(Rider, double, double)>[];
    for (final r in game.others) {
      var gap = r.pos - game.position;
      if (game.circuit) {
        // On a loop, whoever is a lap ahead or behind rides next to you.
        gap = (gap + lapLength / 2) % lapLength - lapLength / 2;
      }
      final x = px + gap * _unit;
      if (x < -120 || x > w + 120) continue;
      final lane = r.id.codeUnits.fold<int>(7, (a, b) => a * 17 + b) % 3;
      on.add((r, x, lanes[lane]));
    }
    on.sort((a, b) => a.$3.compareTo(b.$3)); // back lane first
    for (final (r, x, y) in on) {
      final look = lookOf(r.look, r.color, r.vehicle);
      drawRider(c, look, x, y, .8 * s, r.pos * _unit / 16,
          clock + r.id.hashCode % 7, RideMood.normal);
    }
    for (final (r, x, y) in on) {
      _tag(c, r.name, x - 8 * s, y - 165 * .8 * s);
    }
  }

  void _tag(Canvas c, String name, double x, double y) {
    final text = TextPainter(
      text: TextSpan(
          text: name,
          style: const TextStyle(
              fontFamily: 'Rubik',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Palette.cream)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 140);
    _rect(c, const Color(0xCC2B071C), x - text.width / 2 - 8, y - 4,
        text.width + 16, text.height + 8, 9);
    text.paint(c, Offset(x - text.width / 2, y));
  }

  void _rival(Canvas c, double px, double gy, double w, double s, double clock,
      bool menu) {
    final rival = menu ? rivals[game.settings.rival] : game.rival;
    final look = rivalLooks[rival.id]!;
    final gap = menu
        ? (w * .36 + math.sin(clock * .7) * 16) / _unit
        : game.rivalPosition - game.position;
    final rx = px + gap * _unit;
    if (rx > -120 && rx < w + 120) {
      final roll = (menu ? game.cruise : game.rivalPosition * _unit) / 16;
      drawRider(
          c, look, rx, gy + 30, .88 * s, roll, clock + 1, RideMood.normal);
    } else {
      _marker(c, look.scooter, gap, gy - 60, w);
    }
  }

  /// A gift box with a question mark.
  void _box(Canvas c, double x, double y, double s) {
    final k = 44 * s;
    _oval(c, const Color(0x552B071C), x, y + k * .95, k * .5, k * .12);
    _rect(c, const Color(0xFFE58A2F), x - k / 2, y - k / 2 + 4, k, k, 9);
    _rect(c, Palette.sun, x - k / 2, y - k / 2, k, k, 9);
    _rect(c, const Color(0xFFE0483A), x - k * .09, y - k / 2, k * .18, k);
    final text = TextPainter(
      text: TextSpan(
          text: '?',
          style: TextStyle(
              fontFamily: 'Lilita', fontSize: k * .62, color: Palette.cream)),
      textDirection: TextDirection.ltr,
    )..layout();
    _oval(c, const Color(0xFFE0483A), x, y, k * .26);
    text.paint(c, Offset(x - text.width / 2, y - text.height / 2));
  }

  /// Repeats something along the road, the same way each time.
  void _each(double off, double gap, double w, void Function(double, int) f) {
    for (var i = (off / gap).floor() - 1; i * gap - off < w + gap; i++) {
      f(i * gap - off + _hash(i) * gap * .5, i);
    }
  }

  void _ridge(Canvas c, Color color, double base, double height, double freq,
      double off, double w, double h) {
    final p = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w + 20; x += 20) {
      p.lineTo(x, base - height * _wave((x + off) * freq));
    }
    p
      ..lineTo(w + 20, h)
      ..close();
    _fill(c, color, p);
  }

  void _windmill(Canvas c, double x, double y, double s, double angle) {
    const roof = Color(0xFF7C2145);
    c.save();
    c.translate(x, y);
    c.scale(s);
    _fill(
        c,
        const Color(0xFFFFE9D2),
        Path()
          ..moveTo(-20, 0)
          ..lineTo(-15, -62)
          ..lineTo(15, -62)
          ..lineTo(20, 0)
          ..close());
    _fill(
        c,
        const Color(0xFFD98A86),
        Path()
          ..moveTo(-20, 0)
          ..lineTo(-15, -62)
          ..lineTo(-4, -62)
          ..lineTo(-6, 0)
          ..close());
    _fill(
        c,
        roof,
        Path()
          ..moveTo(-19, -60)
          ..lineTo(0, -86)
          ..lineTo(19, -60)
          ..close());
    _rect(c, roof, 1, -19, 9, 19, 4);
    _oval(c, roof, 5, -42, 3);
    c.translate(4, -66);
    c.rotate(angle);
    for (var i = 0; i < 4; i++) {
      c.rotate(math.pi / 2);
      _rect(c, const Color(0xFF5A1635), -1.2, 0, 2.4, 50);
      _rect(c, Palette.cream, 1.2, 10, 10, 38);
    }
    c.restore();
  }

  void _gate(Canvas c, double x, double gy, double w) {
    if (x < -200 || x > w + 200) return;
    _rect(c, Palette.wine, x - 4, gy - 190, 9, 190);
    for (var r = 0; r < 2; r++) {
      for (var i = 0; i < 8; i++) {
        _rect(c, (i + r).isOdd ? Palette.cream : Palette.deep, x - 60 + i * 15,
            gy - 190 + r * 15, 15, 15);
      }
    }
    for (var i = 0; i < 7; i++) {
      _rect(c, i.isOdd ? Palette.cream : Palette.deep, x - 5, gy + i * 13, 12,
          13);
    }
  }

  /// Shows how far away the rival is when it is off the screen.
  void _marker(Canvas c, Color color, double gap, double y, double w) {
    final right = gap > 0;
    final q = right ? 1.0 : -1.0;
    final x = right ? w - 20 : 20.0;
    _oval(c, color, x - q * 22, y, 24);
    _fill(
        c,
        color,
        Path()
          ..moveTo(x - q * 4, y - 16)
          ..lineTo(x + q * 16, y)
          ..lineTo(x - q * 4, y + 16)
          ..close());
    final text = TextPainter(
      text: TextSpan(
          text: '${gap.abs().round()}',
          style: const TextStyle(
              fontFamily: 'Rubik',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white)),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(c, Offset(x - q * 22 - text.width / 2, y - text.height / 2));
  }

  @override
  bool shouldRepaint(ScenePainter oldDelegate) => oldDelegate.game != game;
}
