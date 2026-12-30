// A little drawing for each minigame, to tell at a glance what comes next:
// on the squares of the board, on the die's cards and beside the titles.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';

const _ink = Vint.ink;
const _red = Color(0xFFE0523A);
const _blue = Color(0xFF3F8FD0);
const _green = Color(0xFF5DB054);
const _yellow = Color(0xFFFFC93C);
const _orange = Color(0xFFF58A33);
const _purple = Color(0xFF9A63C9);
const _pink = Color(0xFFF08DB4);
const _cream = Color(0xFFFFF6E0);
const _wood = Color(0xFFB9803F);
const _grey = Color(0xFFB9C4CE);
const _night = Color(0xFF2C3A63);

/// Pens for a box from -1 to 1: shapes come with an ink edge.
class _Pen {
  _Pen(this.c);
  final Canvas c;

  static const edge = .09;

  Paint _stroke(Color colour, double w) => Paint()
    ..color = colour
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void shape(Path p, Color colour, {double line = edge}) {
    c.drawPath(p, Paint()..color = colour);
    if (line > 0) c.drawPath(p, _stroke(_ink, line));
  }

  void disc(double x, double y, double r, Color colour, {double line = edge}) =>
      shape(
          Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
          colour,
          line: line);

  void oval(double x, double y, double w, double h, Color colour,
          {double line = edge}) =>
      shape(
          Path()
            ..addOval(
                Rect.fromCenter(center: Offset(x, y), width: w, height: h)),
          colour,
          line: line);

  void box(double l, double t, double r, double b, Color colour,
          {double round = .08, double line = edge}) =>
      shape(
          Path()
            ..addRRect(RRect.fromRectAndRadius(
                Rect.fromLTRB(l, t, r, b), Radius.circular(round))),
          colour,
          line: line);

  void poly(List<Offset> at, Color colour, {double line = edge}) =>
      shape(Path()..addPolygon(at, true), colour, line: line);

  void line(List<Offset> at, Color colour, [double w = edge]) =>
      c.drawPath(Path()..addPolygon(at, false), _stroke(colour, w));

  void curve(Path p, Color colour, [double w = edge]) =>
      c.drawPath(p, _stroke(colour, w));

  void star(double x, double y, double r, Color colour, {double line = edge}) =>
      shape(starPath(Offset(x, y), r), colour, line: line);

  /// Letters are laid out big and drawn small: tiny sizes come out badly.
  void text(String s, double x, double y, double size, Color colour) {
    c.save();
    c.translate(x, y);
    c.scale(.01);
    label(c, s, Offset.zero, size * 100, colour);
    c.restore();
  }

  void turned(double x, double y, double angle, void Function() draw) {
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    draw();
    c.restore();
  }

  /// A letter on a tile, tilted.
  void tile(String s, double x, double y, double half, Color colour,
          [double tilt = 0]) =>
      turned(x, y, tilt, () {
        box(-half, -half, half, half, colour, round: half * .3);
        text(s, 0, 0, half * 1.4, _ink);
      });

  void drop(double x, double y, double r, Color colour) => shape(
      Path()
        ..moveTo(x, y - r * 1.7)
        ..cubicTo(x + r * .4, y - r, x + r, y - r * .5, x + r, y + r * .1)
        ..arcToPoint(Offset(x - r, y + r * .1), radius: Radius.circular(r))
        ..cubicTo(x - r, y - r * .5, x - r * .4, y - r, x, y - r * 1.7)
        ..close(),
      colour);
}

/// The icon of minigame [id], in a box from -1 to 1 around (0, 0).
void drawMiniIcon(Canvas c, String id) {
  final p = _Pen(c);
  switch (id) {
    case 'rally': // a key on wheels
      for (final y in const [-.45, -.1, .25]) {
        p.line([Offset(-.98, y), Offset(-.72, y)], _ink, .09);
      }
      p.box(-.55, -.8, .85, .5, _grey, round: .2);
      p.box(-.38, -.7, .68, .25, _cream, round: .16, line: .06);
      p.text('A', .15, -.22, .8, _red);
      for (final x in const [-.2, .5]) {
        p.disc(x, .62, .27, _ink, line: 0);
        p.disc(x, .62, .11, _yellow, line: 0);
      }
    case 'maths': // the four signs
      for (final (s, x, y, colour) in const [
        ('+', -.45, -.45, _yellow),
        ('−', .45, -.45, _green),
        ('×', -.45, .45, _blue),
        ('÷', .45, .45, _red),
      ]) {
        p.box(x - .42, y - .42, x + .42, y + .42, colour, round: .14);
        p.text(s, x, y, .72, Colors.white);
      }
    case 'rain': // a cloud that rains letters
      p.shape(
          Path()
            ..moveTo(-.6, .02)
            ..arcToPoint(const Offset(-.55, -.5),
                radius: const Radius.circular(.27))
            ..arcToPoint(const Offset(.25, -.62),
                radius: const Radius.circular(.42))
            ..arcToPoint(const Offset(.62, .02),
                radius: const Radius.circular(.34))
            ..close(),
          Colors.white);
      p.text('A', -.5, .42, .55, _red);
      p.text('S', .02, .7, .55, _blue);
      p.text('F', .52, .4, .55, _green);
    case 'jump': // over the log
      p.curve(
          Path()
            ..moveTo(-.85, .4)
            ..quadraticBezierTo(-.1, -1.5, .68, -.1),
          _red,
          .15);
      p.poly(const [Offset(.9, .2), Offset(.34, -.02), Offset(.86, -.36)],
          _red,
          line: 0);
      p.box(-.5, .22, .42, .8, _wood, round: .25);
      p.oval(.36, .51, .36, .58, const Color(0xFFF0D09A));
      p.oval(.36, .51, .14, .26, const Color(0xFFF0D09A), line: .05);
    case 'dodge': // fire and the drop that puts it out
      p.shape(
          Path()
            ..moveTo(-.2, .85)
            ..cubicTo(-.95, .8, -1, .1, -.6, -.25)
            ..cubicTo(-.55, 0, -.45, .05, -.38, .02)
            ..cubicTo(-.5, -.45, -.2, -.75, .1, -.95)
            ..cubicTo(.05, -.5, .55, -.3, .5, .3)
            ..cubicTo(.48, .65, .2, .85, -.2, .85)
            ..close(),
          _orange);
      p.shape(
          Path()
            ..moveTo(-.18, .8)
            ..cubicTo(-.6, .7, -.5, .25, -.1, -.1)
            ..cubicTo(-.1, .2, .25, .3, .2, .55)
            ..cubicTo(.15, .75, 0, .8, -.18, .8)
            ..close(),
          _yellow,
          line: 0);
      p.drop(.58, .5, .32, _blue);
    case 'anagram': // letters in a muddle
      p.tile('B', -.5, -.35, .4, _yellow, -.3);
      p.tile('C', .45, -.42, .4, _pink, .25);
      p.tile('A', .02, .46, .42, _green, -.08);
    case 'quiz':
      p.shape(
          Path.combine(
              PathOperation.union,
              Path()
                ..addRRect(RRect.fromRectAndRadius(
                    const Rect.fromLTRB(-.88, -.85, .88, .48),
                    const Radius.circular(.36))),
              Path()
                ..addPolygon(const [
                  Offset(-.5, .3), Offset(-.55, .92), Offset(-.02, .3) //
                ], true)),
          _purple);
      p.text('?', 0, -.18, 1.25, Colors.white);
    case 'count': // how many stars were there?
      p.box(-.9, -.85, .9, .85, _night, round: .2);
      p.star(-.45, -.35, .32, _yellow, line: .05);
      p.star(.35, -.45, .26, _yellow, line: .05);
      p.star(-.4, .42, .27, _yellow, line: .05);
      p.text('?', .38, .32, .95, Colors.white);
    case 'ink': // a lantern of every colour
      p.line(const [Offset(0, -.98), Offset(0, -.7)], _ink);
      final lamp = Path()
        ..addOval(Rect.fromCenter(
            center: Offset.zero, width: 1.6, height: 1.24));
      c.save();
      c.clipPath(lamp);
      for (final (i, colour) in const [_red, _yellow, _green, _blue].indexed) {
        c.drawRect(Rect.fromLTWH(-.8 + i * .4, -.8, .41, 1.6),
            Paint()..color = colour);
      }
      c.restore();
      p.curve(lamp, _ink);
      p.oval(0, 0, .8, 1.24, const Color(0x00FFFFFF), line: .05);
      p.box(-.34, -.76, .34, -.56, _ink, line: 0);
      p.box(-.34, .56, .34, .76, _ink, line: 0);
      p.line(const [Offset(0, .76), Offset(0, .98)], _red, .1);
    case 'maze': // the way to the sun
      p.box(-.9, -.9, .9, .9, const Color(0xFFE8C98C), round: .1);
      p.line(const [
        Offset(-.5, -.88), Offset(-.5, .4), Offset(.0, .4), //
      ], _ink, .12);
      p.line(const [
        Offset(-.1, -.5), Offset(-.1, 0), Offset(.45, 0), Offset(.45, .5), //
      ], _ink, .12);
      p.line(const [Offset(-.1, -.5), Offset(.3, -.5)], _ink, .12);
      p.line(const [Offset(-.5, .88), Offset(-.5, .7)], _ink, .12);
      for (var i = 0; i < 8; i++) {
        final d = Offset.fromDirection(i * math.pi / 4);
        p.line([
          const Offset(.6, -.55) + d * .24,
          const Offset(.6, -.55) + d * .33
        ], _orange, .07);
      }
      p.disc(.6, -.55, .19, _yellow, line: .05);
      p.disc(-.7, -.65, .11, _red, line: 0);
    case 'snake':
      final body = Path()
        ..moveTo(-.8, .7)
        ..lineTo(.35, .7)
        ..quadraticBezierTo(.75, .7, .75, .38)
        ..quadraticBezierTo(.75, .06, .35, .06)
        ..lineTo(-.3, .06)
        ..quadraticBezierTo(-.68, .06, -.68, -.26)
        ..quadraticBezierTo(-.68, -.58, -.3, -.58)
        ..lineTo(.1, -.58);
      p.curve(body, _ink, .42);
      p.curve(body, _green, .27);
      p.line(const [Offset(.5, -.58), Offset(.85, -.58)], _red, .07);
      p.oval(.2, -.58, .62, .5, _green);
      p.disc(.26, -.66, .07, _ink, line: 0);
    case 'tower':
    case 'ttower':
      final team = id == 'ttower';
      for (final (i, half) in const [.62, .48, .34].indexed) {
        final y = .85 - i * .56;
        p.box(-half * .7, y - .34, half * .7, y, _cream, round: .02);
        p.box(-.1, y - .24, .1, y, _ink, round: .02, line: 0);
        final colour = team && i.isOdd ? _blue : _red;
        p.shape(
            Path()
              ..moveTo(-half * 1.45, y - .4)
              ..quadraticBezierTo(-half * .8, y - .34, -half * .55, y - .58)
              ..lineTo(half * .55, y - .58)
              ..quadraticBezierTo(half * .8, y - .34, half * 1.45, y - .4)
              ..lineTo(half * 1.1, y - .28)
              ..lineTo(-half * 1.1, y - .28)
              ..close(),
            colour);
      }
      if (team) {
        p.disc(-.76, -.6, .19, _red);
        p.disc(.76, -.6, .19, _blue);
      }
    case 'pairs': // two cards alike
      for (final (x, tilt) in const [(-.36, -.2), (.36, .16)]) {
        p.turned(x, 0, tilt, () {
          p.box(-.42, -.66, .42, .66, _cream, round: .12);
          p.shape(
              Path()
                ..moveTo(0, .3)
                ..cubicTo(-.55, -.05, -.28, -.42, 0, -.14)
                ..cubicTo(.28, -.42, .55, -.05, 0, .3)
                ..close(),
              _red,
              line: 0);
        });
      }
    case 'gap': // a word with a hole in it
      p.tile('S', -.66, .1, .3, _yellow);
      p.tile('L', .66, .1, .3, _yellow);
      p.box(-.3, -.2, .3, .4, const Color(0x55FFFFFF), round: .09, line: .05);
      p.text('?', 0, .1, .5, _red);
      p.line(const [Offset(0, -.85), Offset(0, -.45)], _red, .11);
      p.poly(const [Offset(-.2, -.52), Offset(.2, -.52), Offset(0, -.27)],
          _red,
          line: 0);
      p.line(const [Offset(-.9, .68), Offset(.9, .68)], _ink, .08);
    case 'friend': // a face under the glass
      p.line(const [Offset(.4, .4), Offset(.84, .84)], _ink, .34);
      p.line(const [Offset(.44, .44), Offset(.84, .84)], _wood, .18);
      p.disc(-.15, -.15, .7, _ink, line: 0);
      p.disc(-.15, -.15, .56, const Color(0xFFCDEBFA), line: 0);
      p.disc(-.15, -.1, .38, const Color(0xFFFFCF9E), line: .06);
      p.disc(-.28, -.15, .055, _ink, line: 0);
      p.disc(-.02, -.15, .055, _ink, line: 0);
      p.curve(
          Path()
            ..moveTo(-.3, .03)
            ..quadraticBezierTo(-.15, .19, 0, .03),
          _ink,
          .06);
    case 'stop': // a stopwatch
      p.box(-.14, -.98, .14, -.66, _grey);
      p.line(const [Offset(.58, -.6), Offset(.72, -.74)], _ink, .2);
      p.disc(0, .12, .78, _red);
      p.disc(0, .12, .57, _cream, line: .06);
      p.shape(
          Path()
            ..moveTo(0, .12)
            ..lineTo(0, -.33)
            ..arcToPoint(const Offset(.45, .12),
                radius: const Radius.circular(.45))
            ..close(),
          _yellow,
          line: 0);
      p.line(const [Offset(0, -.28), Offset(0, .12), Offset(.34, .12)], _ink);
    case 'sea': // a ship in someone's sights
      p.box(-.12, -.5, .26, -.05, _grey);
      p.box(.02, -.86, .2, -.5, _red);
      p.box(-.45, -.18, .5, .14, _cream);
      p.poly(const [
        Offset(-.95, .08), Offset(.95, .08), Offset(.62, .62), //
        Offset(-.66, .62)
      ], _red);
      for (final (i, x) in const [-.4, 0.0, .4].indexed) {
        p.disc(x, .32, .08, i == 1 ? _yellow : _cream, line: .05);
      }
      final wave = Path()..moveTo(-.98, .68);
      for (var i = 0; i < 4; i++) {
        wave.relativeQuadraticBezierTo(.12, -.2, .245, 0);
        wave.relativeQuadraticBezierTo(.12, .2, .245, 0);
      }
      c.save();
      c.clipRect(const Rect.fromLTRB(-1, .4, 1, 1));
      p.curve(wave, _ink, .32);
      p.curve(wave, _blue, .2);
      c.restore();
    case 'draw': // a pencil and what it has drawn
      p.curve(
          Path()
            ..moveTo(-.9, .72)
            ..cubicTo(-.5, .2, -.35, 1.1, .05, .7)
            ..cubicTo(.3, .45, .5, .95, .88, .66),
          _blue,
          .14);
      p.turned(.1, -.15, math.pi / 4, () {
        p.box(-.2, -.95, .2, -.68, _pink, round: .08);
        p.box(-.2, -.7, .2, .3, _yellow, round: 0);
        p.line(const [Offset(0, -.6), Offset(0, .22)], _orange, .08);
        p.poly(const [Offset(-.2, .3), Offset(.2, .3), Offset(0, .72)],
            const Color(0xFFF6D9AE));
        p.poly(const [Offset(-.07, .57), Offset(.07, .57), Offset(0, .72)],
            _ink,
            line: .02);
      });
    case 'wall': // the blocks
      for (final (x, y, colour) in const [
        (0, 0, _purple), (0, 1, _purple), (1, 1, _purple), //
        (0, 2, _red), (1, 2, _red), (2, 2, _green), (3, 2, _green), //
        (0, 3, _red), (1, 3, _red), (2, 3, _blue), (3, 3, _green),
      ]) {
        final l = -.88 + x * .44, t = -.88 + y * .44;
        p.box(l, t, l + .44, t + .44, colour, round: .05, line: .07);
      }
      p.box(.22, -.8, .66, -.36, _blue, round: .05, line: .07);
    case 'course': // a hurdle and a pendulum
      p.line(const [Offset(-.35, -.98), Offset(.42, -.42)], _ink, .09);
      p.disc(.5, -.36, .29, _grey);
      p.line(const [Offset(-.62, .2), Offset(-.62, .9)], _ink, .16);
      p.line(const [Offset(.62, .2), Offset(.62, .9)], _ink, .16);
      final bar = RRect.fromRectAndRadius(
          const Rect.fromLTRB(-.9, .12, .9, .5), const Radius.circular(.08));
      p.shape(Path()..addRRect(bar), Colors.white);
      c.save();
      c.clipRRect(bar);
      for (var x = -1.0; x < 1; x += .5) {
        p.poly([
          Offset(x, .55), Offset(x + .25, .55), //
          Offset(x + .45, .07), Offset(x + .2, .07)
        ], _red, line: 0);
      }
      c.restore();
      p.curve(Path()..addRRect(bar), _ink);
    case 'labels': // a flower and the names to put to it
      p.line(const [Offset(-.42, -.1), Offset(-.42, .9)], _green, .13);
      p.oval(-.2, .52, .4, .2, _green, line: .05);
      for (var i = 0; i < 6; i++) {
        final d = Offset.fromDirection(i * math.pi / 3);
        p.disc(-.42 + d.dx * .27, -.42 + d.dy * .27, .2, _pink, line: .05);
      }
      p.disc(-.42, -.42, .18, _yellow, line: .05);
      for (final (y, from) in const [(-.55, -.1), (.1, -.38), (.62, -.05)]) {
        p.line([Offset(from, y), Offset(.25, y)], _ink, .05);
        p.box(.22, y - .17, .95, y + .17, Colors.white, line: .06);
      }
    case 'cans': // a tin in the sights
      p.box(-.45, -.62, .45, .7, _red, round: .1);
      p.box(-.45, -.22, .45, .3, _cream, round: 0, line: .06);
      p.oval(0, -.62, .9, .28, _grey);
      p.disc(0, .04, .72, const Color(0x00FFFFFF), line: .08);
      for (final d in const [
        Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0) //
      ]) {
        p.line([
          const Offset(0, .04) + d * .3,
          const Offset(0, .04) + d * .92
        ], _ink, .08);
      }
      p.disc(0, .04, .08, _red, line: 0);
    case 'feather':
      p.turned(0, 0, .65, () {
        p.shape(
            Path()
              ..moveTo(0, -1)
              ..cubicTo(.55, -.6, .5, .1, .08, .55)
              ..lineTo(-.08, .55)
              ..cubicTo(-.5, .1, -.55, -.6, 0, -1)
              ..close(),
            const Color(0xFF8FD0F0));
        p.line(const [Offset(0, -.7), Offset(0, 1)], _ink, .07);
        for (final y in const [-.4, -.1, .2]) {
          p.line([Offset(-.27, y - .14), Offset(0, y + .06), Offset(.27, y - .14)],
              Colors.white, .06);
        }
      });
      for (final y in const [.5, .75]) {
        p.line([Offset(.35, y), Offset(.85, y)], _ink, .07);
      }
    case 'water': // the bucket, pouring
      p.turned(-.2, -.25, .5, () {
        p.curve(
            Path()
              ..addArc(
                  Rect.fromCircle(center: const Offset(0, -.4), radius: .5),
                  math.pi,
                  math.pi),
            _ink,
            .08);
        p.poly(const [
          Offset(-.55, -.4), Offset(.55, -.4), Offset(.38, .5), //
          Offset(-.38, .5)
        ], _grey);
        p.oval(0, -.4, 1.1, .3, _blue);
      });
      p.shape(
          Path()
            ..moveTo(.42, -.36)
            ..quadraticBezierTo(.8, -.2, .74, .62)
            ..lineTo(.46, .62)
            ..quadraticBezierTo(.5, .05, .32, -.2)
            ..close(),
          _blue);
      p.oval(.4, .78, 1.1, .3, _blue);
    case 'park': // a car and its sign
      p.box(.3, -.95, .95, -.3, _blue, round: .12);
      p.text('P', .62, -.62, .6, Colors.white);
      p.line(const [Offset(.62, -.28), Offset(.62, .2)], _ink, .1);
      p.shape(
          Path()
            ..moveTo(-.95, .6)
            ..lineTo(-.95, .22)
            ..lineTo(-.65, .12)
            ..lineTo(-.45, -.28)
            ..lineTo(.2, -.28)
            ..lineTo(.45, .12)
            ..lineTo(.9, .25)
            ..lineTo(.9, .6)
            ..close(),
          _red);
      p.poly(const [
        Offset(-.48, .1), Offset(-.35, -.14), Offset(.12, -.14), //
        Offset(.28, .1)
      ], const Color(0xFFCDEBFA), line: .06);
      for (final x in const [-.5, .45]) {
        p.disc(x, .62, .23, _ink, line: 0);
        p.disc(x, .62, .09, _grey, line: 0);
      }
    case 'smash': // a hammer and the blow
      final burst = Path()
        ..addPolygon([
          for (var i = 0; i < 16; i++)
            const Offset(-.35, .42) +
                Offset.fromDirection(
                    i * math.pi / 8 + .2, i.isEven ? .56 : .3)
        ], true);
      p.shape(burst, _yellow);
      p.turned(.12, -.02, .75, () {
        p.box(-.1, -.2, .1, 1, _wood, round: .06);
        p.box(-.55, -.62, .55, -.12, _grey, round: .1);
        p.box(-.55, -.62, -.36, -.12, _red, round: .06);
      });
    case 'density': // the scales
      p.box(-.45, .72, .45, .92, _wood);
      p.line(const [Offset(0, -.7), Offset(0, .75)], _ink, .2);
      p.line(const [Offset(0, -.7), Offset(0, .72)], _wood, .1);
      p.line(const [Offset(-.68, -.35), Offset(.68, -.75)], _ink, .14);
      for (final (x, y, colour) in const [
        (-.62, .3, _grey),
        (.62, -.1, _yellow)
      ]) {
        final top = x < 0 ? -.34 : -.73;
        p.line([Offset(x - .3, y), Offset(x, top), Offset(x + .3, y)], _ink,
            .05);
        x < 0
            ? p.box(x - .17, y - .32, x + .17, y, colour, line: .06)
            : p.disc(x, y - .16, .17, colour, line: .06);
        p.shape(
            Path()
              ..moveTo(x - .36, y)
              ..lineTo(x + .36, y)
              ..arcToPoint(Offset(x - .36, y),
                  radius: const Radius.elliptical(.36, .26))
              ..close(),
            _orange,
            line: .07);
      }
      p.disc(0, -.6, .11, _red, line: .05);
    case 'wires': // the bulb and its two cables
      for (final x in const [-1.0, 1.0]) {
        final cable = Path()
          ..moveTo(x * .98, .3)
          ..cubicTo(x * .6, .3, x * .7, .74, x * .15, .74);
        p.curve(cable, _ink, .24);
        p.curve(cable, x < 0 ? _red : _blue, .12);
      }
      for (var i = 0; i < 5; i++) {
        final d = Offset.fromDirection(math.pi * (1 + i / 4));
        p.line([
          const Offset(0, -.22) + d * .68,
          const Offset(0, -.22) + d * .82
        ], _orange, .08);
      }
      p.shape(
          Path()
            ..moveTo(-.2, .5)
            ..cubicTo(-.2, .25, -.52, .15, -.52, -.2)
            ..arcToPoint(const Offset(.52, -.2),
                radius: const Radius.circular(.52))
            ..cubicTo(.52, .15, .2, .25, .2, .5)
            ..close(),
          _yellow);
      p.line(const [
        Offset(-.1, .45), Offset(-.2, -.1), Offset(-.07, .06), //
        Offset(0, -.12), Offset(.07, .06), Offset(.2, -.1), Offset(.1, .45)
      ], _red, .06);
      p.box(-.2, .5, .2, .92, _grey);
    case 'paints': // a palette
      p.shape(
          Path()
            ..moveTo(.1, .8)
            ..cubicTo(-1.1, .95, -1.2, -.8, .1, -.8)
            ..cubicTo(1.1, -.8, 1.15, .3, .55, .28)
            ..cubicTo(.1, .26, .55, .72, .1, .8)
            ..close(),
          const Color(0xFFE9C18A));
      for (final (x, y, colour) in const [
        (-.48, -.2, _red),
        (-.05, -.5, _yellow),
        (.45, -.4, _blue),
        (-.45, .32, _green),
      ]) {
        p.disc(x, y, .18, colour, line: .05);
      }
    case 'tunnel': // down the rings
      for (final (r, colour) in const [
        (.92, _purple),
        (.7, _pink),
        (.49, _orange),
        (.3, _yellow),
      ]) {
        p.disc(0, 0, r, colour, line: .07);
      }
      p.disc(0, 0, .13, _night, line: 0);
      p.poly(const [
        Offset(0, .3), Offset(.3, .88), Offset(0, .72), Offset(-.3, .88) //
      ], Colors.white);
    default:
      p.disc(0, 0, .85, _yellow);
      p.text('?', 0, 0, 1.2, _ink);
  }
}

class _MiniIconPainter extends CustomPainter {
  const _MiniIconPainter(this.id);
  final String id;

  @override
  void paint(Canvas c, Size size) {
    final s = size.shortestSide;
    c.translate(size.width / 2, size.height / 2);
    final tile = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: s, height: s),
        Radius.circular(s * .22));
    c.drawRRect(tile, Paint()..color = const Color(0xFFF6E7C6));
    c.drawRRect(
        tile.deflate(s * .02),
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .04);
    c.scale(s * .39);
    drawMiniIcon(c, id);
  }

  @override
  bool shouldRepaint(_MiniIconPainter old) => old.id != id;
}

/// The icon of minigame [id] on a little tile, [size] wide.
class MiniIcon extends StatelessWidget {
  const MiniIcon(this.id, this.size, {super.key});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: CustomPaint(
          size: Size.square(size), painter: _MiniIconPainter(id)));
}
