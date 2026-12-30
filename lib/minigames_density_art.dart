// How each material of the balance looks: every one has a shape of its own,
// the thing it is usually seen as. A bale of straw, a wine cork, a log, a
// boulder, an anvil, a fishing sinker and a gold bar.
//
// The shapes are drawn around their foot (0, 0), with y going up as
// negative, in units of the side of a cube with the same volume: so two
// pieces that take up the same room look it, whatever their shape.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'minigames.dart' show Vint;

/// How wide and how tall each shape is, for a cube of side 1.
const shapeSize = <String, Size>{
  'straw': Size(1.25, 1.12),
  'cork': Size(1, 1.36),
  'wood': Size(1.75, .95),
  'stone': Size(1.4, 1.06),
  'iron': Size(2, 1.15),
  'lead': Size(1.14, 1.6),
  'gold': Size(2.1, .85),
};

/// Where on the shape its kilos can be written.
const shapeTag = <String, Offset>{
  'straw': Offset(-.135, -.56),
  'cork': Offset(0, -.6),
  'wood': Offset(.2, -.46),
  'stone': Offset(.02, -.5),
  'iron': Offset(.02, -.5),
  'lead': Offset(0, -.52),
  'gold': Offset(-.1, -.26),
};

final _kept = <(String, int), ui.Picture>{};

/// A piece of [id] standing on [foot], with the volume of a cube of side
/// [s]. The drawing is made once for each size and kept.
void paintMaterial(Canvas c, String id, Offset foot, double s) {
  final key = (id, (s * 2).round());
  if (_kept.length > 200) {
    for (final p in _kept.values) {
      p.dispose();
    }
    _kept.clear();
  }
  final pic = _kept.putIfAbsent(key, () {
    final rec = ui.PictureRecorder();
    final k = Canvas(rec)..scale(s);
    _Shape(k, s).draw(id);
    return rec.endRecording();
  });
  c.save();
  c.translate(foot.dx, foot.dy);
  c.drawPicture(pic);
  c.restore();
}

class _Shape {
  _Shape(this.c, this.s);
  final Canvas c;

  /// Pixels to a unit: small pieces get fewer marks and no thinner edges.
  final double s;
  final r = math.Random(7);

  double px(double w) => w / s;
  double get edge => (s * .035).clamp(1.3, 2.4) / s;
  int many(double perPixel) => (s * perPixel).round();

  Paint fill(Color col) => Paint()..color = col;
  Paint line(Color col, double w) => Paint()
    ..color = col
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint shade(Offset a, Offset b, List<Color> cols, List<double> stops) =>
      Paint()..shader = ui.Gradient.linear(a, b, cols, stops);
  Path poly(List<Offset> p) => Path()..addPolygon(p, true);
  void ink(Path p) => c.drawPath(p, line(Vint.ink, edge));

  void draw(String id) => switch (id) {
        'straw' => _straw(),
        'cork' => _cork(),
        'wood' => _wood(),
        'stone' => _stone(),
        'iron' => _iron(),
        'lead' => _lead(),
        _ => _gold(),
      };

  /// A round bale, seen a little from the side: the straw rolled up in a
  /// spiral, and two cords round it.
  void _straw() {
    final face = Rect.fromLTRB(-.625, -1.12, .355, 0);
    final back = face.shift(const Offset(.27, 0));
    final body = Path()
      ..addOval(back)
      ..addRect(Rect.fromLTRB(
          face.center.dx, face.top, back.center.dx, face.bottom));
    // Loose stalks sticking out all round.
    for (var i = 0; i < 26; i++) {
      final a = r.nextDouble() * 2 * math.pi;
      final at = (i.isEven ? face : back).center +
          Offset(math.cos(a) * .47, math.sin(a) * .54);
      if (at.dy > -.06) continue;
      final b = a + (r.nextDouble() - .5) * 1.6;
      c.drawLine(at, at + Offset(math.cos(b), math.sin(b)) * .09,
          line(const Color(0xFFC79A35), px(1.4)));
    }
    ink(body);
    c.drawPath(
        body,
        shade(const Offset(0, -1.12), Offset.zero, const [
          Color(0xFFF6DC83),
          Color(0xFFDDB04A),
          Color(0xFF9A6E22)
        ], const [
          0,
          .5,
          1
        ]));
    c.save();
    c.clipPath(body);
    for (var i = 0; i < many(.9); i++) {
      final a = -math.pi / 2 + r.nextDouble() * math.pi;
      final x = .135 + math.cos(a) * .49 - r.nextDouble() * .27;
      final y = -.56 + math.sin(a) * .56;
      c.drawLine(
          Offset(x, y),
          Offset(x + .1, y + (r.nextDouble() - .5) * .05),
          line(
              i.isEven ? const Color(0x99FFF0B0) : const Color(0x88805A1C),
              px(1.1)));
    }
    for (final dx in const [.09, .19]) {
      c.drawArc(face.shift(Offset(dx, 0)), -math.pi / 2, math.pi, false,
          line(const Color(0xFF8A3F22), px(1.8)));
    }
    c.restore();
    // The rolled face.
    c.drawOval(
        face,
        Paint()
          ..shader = ui.Gradient.radial(
              face.center,
              .56,
              const [Color(0xFFD9A941), Color(0xFFF7E091), Color(0xFFE3B955)],
              const [0, .6, 1]));
    c.save();
    c.clipPath(Path()..addOval(face));
    for (var i = 0; i < many(2.2); i++) {
      final a = r.nextDouble() * 2 * math.pi;
      final d = math.sqrt(r.nextDouble());
      Offset on(double a, double d) =>
          face.center + Offset(math.cos(a) * d * .49, math.sin(a) * d * .56);
      c.drawLine(
          on(a, d),
          on(a + .1 / (d + .15), d + (r.nextDouble() - .5) * .08),
          line(
              const [Color(0x99FFF6C8), Color(0x99A9772A), Color(0x77C08F35)][
                  i % 3],
              px(1.1)));
    }
    final spiral = Path();
    for (var i = 0; i <= 130; i++) {
      final a = i / 130 * 2 * math.pi * 4.2, d = .06 + i / 130 * .9;
      final p =
          face.center + Offset(math.cos(a) * d * .49, math.sin(a) * d * .56);
      i == 0 ? spiral.moveTo(p.dx, p.dy) : spiral.lineTo(p.dx, p.dy);
    }
    c.drawPath(spiral, line(const Color(0xBB8A5E1E), px(1.5)));
    c.restore();
    c.drawOval(face, line(const Color(0xFF6E4A17), edge * .8));
  }

  /// A wine cork, standing up.
  void _cork() {
    const top = -1.2, ry = .15;
    final body = Path()
      ..moveTo(-.46, top)
      ..lineTo(-.5, -.13)
      ..arcToPoint(const Offset(.5, -.13),
          radius: const Radius.elliptical(.5, .13), clockwise: false)
      ..lineTo(.46, top)
      ..close();
    c.drawPath(
        body,
        shade(const Offset(-.5, 0), const Offset(.5, 0), const [
          Color(0xFFC08E5C),
          Color(0xFFE8C294),
          Color(0xFFCF9F6C),
          Color(0xFF8F623A)
        ], const [
          0,
          .3,
          .65,
          1
        ]));
    c.save();
    c.clipPath(body);
    for (var i = 0; i < math.max(10, many(.7)); i++) {
      final at =
          Offset(r.nextDouble() - .5, -1.2 + r.nextDouble() * 1.2);
      final wide = .02 + r.nextDouble() * .07;
      c.drawOval(
          Rect.fromCenter(
              center: at, width: wide, height: .02 + r.nextDouble() * .035),
          fill(i % 4 == 0 ? const Color(0x88FFE6C2) : const Color(0x99683F1E)));
    }
    // The long cracks a cork has.
    for (var i = 0; i < 4; i++) {
      final x = -.36 + i * .23, y = -1 + r.nextDouble() * .5;
      c.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + .05, y + .12, x - .01, y + .3),
          line(const Color(0x99593314), px(1.4)));
    }
    c.restore();
    ink(body);
    final lid =
        Rect.fromCenter(center: const Offset(0, top), width: .92, height: ry * 2);
    c.drawOval(lid, fill(const Color(0xFFF0D0A6)));
    c.save();
    c.clipPath(Path()..addOval(lid));
    for (var i = 0; i < 12; i++) {
      c.drawOval(
          Rect.fromCenter(
              center: Offset((r.nextDouble() - .5) * .8,
                  top + (r.nextDouble() - .5) * .24),
              width: .05,
              height: .02),
          fill(const Color(0x88805028)));
    }
    c.restore();
    c.drawOval(lid, line(Vint.ink, edge));
  }

  /// A log lying down: bark outside, the rings of its years at the end.
  void _wood() {
    final face = Rect.fromLTRB(-.875, -.95, -.315, 0);
    final body = Path()
      ..moveTo(face.center.dx, -.95)
      ..lineTo(.68, -.91)
      ..arcToPoint(const Offset(.68, -.03),
          radius: const Radius.elliptical(.195, .44))
      ..lineTo(face.center.dx, 0)
      ..close();
    c.drawPath(
        body,
        shade(const Offset(0, -.95), Offset.zero, const [
          Color(0xFF8E6238),
          Color(0xFFA87748),
          Color(0xFF6B4524),
          Color(0xFF3F2712)
        ], const [
          0,
          .25,
          .65,
          1
        ]));
    c.save();
    c.clipPath(body);
    // Bark: long broken furrows, darker and lighter.
    for (var i = 0; i < math.max(12, many(.8)); i++) {
      final x = -.6 + r.nextDouble() * 1.4, y = -.95 + r.nextDouble() * .95;
      final far = .12 + r.nextDouble() * .3;
      c.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + far / 2, y + (r.nextDouble() - .5) * .09,
                x + far, y + (r.nextDouble() - .5) * .03),
          line(i % 3 == 0 ? const Color(0x88D2A06A) : const Color(0xAA3A2210),
              px(i % 3 == 0 ? 1.1 : 1.6)));
    }
    // A knot where a branch was.
    final knot = Rect.fromCenter(
        center: const Offset(.5, -.6), width: .2, height: .16);
    c.drawOval(knot, fill(const Color(0xFF4A2C14)));
    c.drawOval(knot.deflate(.035), fill(const Color(0xFFC08A52)));
    c.restore();
    ink(body);
    c.drawOval(face, fill(const Color(0xFF5B3819)));
    final cut = face.deflate(.05);
    c.drawOval(
        cut,
        Paint()
          ..shader = ui.Gradient.radial(cut.center, .43, const [
            Color(0xFFC98B4B),
            Color(0xFFEBC286),
            Color(0xFFF3D5A0)
          ], const [
            0,
            .55,
            1
          ]));
    final rings = s > 34 ? 5 : 3;
    for (var i = 1; i <= rings; i++) {
      final f = i / (rings + 1);
      c.drawOval(
          Rect.fromCenter(
              center: cut.center + Offset(.015 * (1 - f), .03 * (1 - f)),
              width: cut.width * f,
              height: cut.height * f),
          line(const Color(0xBB9A6230), px(1.2)));
    }
    c.drawLine(cut.center, cut.center + const Offset(.13, -.27),
        line(const Color(0xAA6E431D), px(1.4)));
    c.drawOval(face, line(Vint.ink, edge));
  }

  /// A boulder with its flat faces, each catching the light its own way.
  void _stone() {
    const o = [
      Offset(-.62, 0),
      Offset(-.7, -.36),
      Offset(-.48, -.78),
      Offset(-.12, -1.06),
      Offset(.32, -.98),
      Offset(.62, -.62),
      Offset(.7, -.24),
      Offset(.54, 0),
    ];
    const a = Offset(-.2, -.66), b = Offset(.22, -.56), d = Offset(-.06, -.2);
    final all = poly(o);
    c.drawPath(all, fill(const Color(0xFF8E949B)));
    void facet(List<Offset> p, int col) => c.drawPath(poly(p), fill(Color(col)));
    facet([o[2], o[3], a], 0xFFD5D8D8);
    facet([o[3], o[4], b, a], 0xFFC3C7C9);
    facet([o[4], o[5], b], 0xFFA0A5AA);
    facet([o[1], o[2], a, d], 0xFFB2B6B9);
    facet([a, b, d], 0xFFA7ACB0);
    facet([b, o[5], o[6], o[7]], 0xFF747A82);
    facet([o[0], o[1], d], 0xFF8D9399);
    facet([d, b, o[7], o[0]], 0xFF7F858C);
    c.save();
    c.clipPath(all);
    for (var i = 0; i < math.max(14, many(1.4)); i++) {
      c.drawCircle(
          Offset(-.7 + r.nextDouble() * 1.4, -r.nextDouble() * 1.06),
          px(.6 + r.nextDouble() * .9),
          fill(const [Color(0x88454B52), Color(0x99F2F2EC), Color(0x66785F4A)][
              i % 3]));
    }
    c.drawPath(
        Path()
          ..moveTo(.34, -.97)
          ..lineTo(.38, -.8)
          ..lineTo(.3, -.7)
          ..lineTo(.4, -.52),
        line(const Color(0xCC4B5058), px(1.4)));
    c.restore();
    ink(all);
  }

  /// A smith's anvil.
  void _iron() {
    final p = Path()
      ..moveTo(-1, -1.02)
      ..quadraticBezierTo(-.78, -1.12, -.42, -1.15)
      ..lineTo(1, -1.15)
      ..lineTo(1, -.88)
      ..quadraticBezierTo(.5, -.8, .36, -.58)
      ..quadraticBezierTo(.32, -.36, .66, -.2)
      ..lineTo(.66, 0)
      ..lineTo(-.62, 0)
      ..lineTo(-.62, -.2)
      ..quadraticBezierTo(-.28, -.36, -.32, -.58)
      ..quadraticBezierTo(-.44, -.84, -1, -1.02)
      ..close();
    c.drawPath(
        p,
        shade(const Offset(-.3, -1.15), const Offset(.2, 0), const [
          Color(0xFFA9B4C0),
          Color(0xFF66717E),
          Color(0xFF3E4652),
          Color(0xFF5C6673)
        ], const [
          0,
          .35,
          .7,
          1
        ]));
    c.save();
    c.clipPath(p);
    // The face, worn bright by the hammer, and the light on the waist.
    c.drawRect(const Rect.fromLTRB(-.42, -1.15, 1, -1.04),
        fill(const Color(0xFFDDE4EA)));
    c.drawLine(const Offset(-.42, -1.1), const Offset(-.42, -.86),
        line(const Color(0x88303640), px(1.2)));
    c.drawRect(const Rect.fromLTRB(-.62, -.2, .66, -.15),
        fill(const Color(0x99C6D0DA)));
    c.drawPath(
        Path()
          ..moveTo(-.2, -.8)
          ..quadraticBezierTo(-.12, -.5, -.24, -.3),
        line(const Color(0x77FFFFFF), .07));
    for (var i = 0; i < many(.7); i++) {
      c.drawCircle(Offset(-.6 + r.nextDouble() * 1.4, -r.nextDouble()),
          px(.8), fill(const Color(0x55A35A32)));
    }
    c.restore();
    ink(p);
  }

  /// A lead sinker, as fishermen use: a dull, heavy drop with its ring.
  void _lead() {
    c.drawCircle(const Offset(0, -1.46), .1,
        line(Vint.ink, .06 + edge * 1.6));
    c.drawCircle(const Offset(0, -1.46), .1, line(const Color(0xFFB9BDC9), .06));
    final p = Path()
      ..moveTo(-.12, -1.36)
      ..cubicTo(-.16, -1.05, -.57, -.9, -.57, -.48)
      ..cubicTo(-.57, -.18, -.42, 0, -.26, 0)
      ..lineTo(.26, 0)
      ..cubicTo(.42, 0, .57, -.18, .57, -.48)
      ..cubicTo(.57, -.9, .16, -1.05, .12, -1.36)
      ..close();
    c.drawPath(
        p,
        Paint()
          ..shader = ui.Gradient.radial(
              const Offset(-.2, -.66),
              .95,
              const [Color(0xFFA5A9BC), Color(0xFF666B82), Color(0xFF33374A)],
              const [0, .45, 1]));
    c.save();
    c.clipPath(p);
    for (var i = 0; i < 6; i++) {
      final at = Offset(-.35 + r.nextDouble() * .7, -.2 - r.nextDouble() * .7);
      c.drawLine(at, at + const Offset(.12, .05),
          line(const Color(0x66222638), px(1.1)));
    }
    // The seam the mould leaves.
    c.drawArc(const Rect.fromLTRB(-.57, -.62, .57, -.36), 0, math.pi, false,
        line(const Color(0x66222638), px(1.2)));
    c.restore();
    c.drawOval(
        Rect.fromCenter(
            center: const Offset(-.24, -.72), width: .14, height: .26),
        fill(const Color(0x66FFFFFF)));
    ink(p);
  }

  /// A gold bar, polished, with its stamp.
  void _gold() {
    const a = Offset(-1.05, 0), b = Offset(.84, 0);
    const d = Offset(.7, -.52), e = Offset(-.91, -.52);
    const f = Offset(-.68, -.85), g = Offset(.9, -.85), h = Offset(1.05, -.32);
    final front = poly(const [a, b, d, e]);
    c.drawPath(
        poly(const [b, h, g, d]),
        shade(d, h, const [Color(0xFFC07F12), Color(0xFF8F5A08)], const [0, 1]));
    c.drawPath(
        poly(const [e, d, g, f]),
        shade(f, d, const [
          Color(0xFFFFE98F),
          Color(0xFFFFFBDD),
          Color(0xFFFFD84F)
        ], const [
          0,
          .4,
          1
        ]));
    c.drawPath(
        front,
        shade(a + const Offset(0, -.5), b, const [
          Color(0xFFFFD34A),
          Color(0xFFF0A91E),
          Color(0xFFFFDF70),
          Color(0xFFD98F12)
        ], const [
          0,
          .4,
          .55,
          1
        ]));
    c.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTRB(-.55, -.4, .35, -.12),
            const Radius.circular(.08)),
        line(const Color(0xAA9A5F08), px(1.2)));
    for (final p in const [
      [e, d],
      [d, g],
      [d, b]
    ]) {
      c.drawLine(p[0], p[1], line(const Color(0xCCFFF6C4), px(1.2)));
    }
    ink(poly(const [a, b, h, g, f, e]));
    // A glint on the corner.
    const at = Offset(-.62, -.78);
    final glint = Path();
    for (var i = 0; i < 8; i++) {
      final z = i * math.pi / 4, q = i.isEven ? .26 : .05;
      final o = at + Offset(math.cos(z), math.sin(z)) * q;
      i == 0 ? glint.moveTo(o.dx, o.dy) : glint.lineTo(o.dx, o.dy);
    }
    c.drawPath(glint..close(), fill(Colors.white));
  }
}
