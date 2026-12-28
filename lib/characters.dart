part of 'painter.dart';

/// The way a character is painted, to match the minigame it appears in.
enum CharStyle {
  classic, // the rally: flat and clean
  vintage, // the old board game: faded paints and brown ink
  asia, // woodblock print: quiet colours and a brush line
  inca, // Andean weaving: warm wools and a striped scarf
  naive, // a village painter's: bright, with dots
}

/// The characters that are things and not animals, like the pieces of an
/// old board game. They share the animals' body, seat and eye line.
const objectLooks = {
  'hat': Look('hat', Color(0xFF4A4560), Color(0xFFE0483A)),
  'boot': Look('boot', Color(0xFFB9763F), Color(0xFF3565C9)),
  'teapot': Look('teapot', Color(0xFF6FA8DC), Color(0xFFF0B429)),
  'robot': Look('robot', Color(0xFFA9B8C2), Color(0xFFE2457D)),
  'cactus': Look('cactus', Color(0xFF4FA36A), Color(0xFFFF8FB1)),
  'train': Look('train', Color(0xFFD0493B), Color(0xFF2E9E5B)),
};

/// How each style mixes its colours and draws its lines.
class _Brush {
  const _Brush(this.ink, this.wash, this.mix, this.saturation, this.line,
      this.scarf, this.trim);
  final Color ink; // outlines, and whatever was nearly black
  final Color wash; // the tint that everything leans to
  final double mix; // how much it leans, 0 to 1
  final double saturation; // 1 keeps the colours as they are
  final double line; // the outline's width
  final Color scarf, trim;
}

const _brushes = {
  CharStyle.vintage: _Brush(Color(0xFF3B2A20), Color(0xFFD9B98A), .24, .72, 3.2,
      Color(0xFFB5442E), Color(0xFFD9A441)),
  CharStyle.asia: _Brush(Color(0xFF231F20), Color(0xFFF5E9CF), .2, .62, 2.6,
      Color(0xFF1F3A5F), Color(0xFFF5E9CF)),
  CharStyle.inca: _Brush(Color(0xFF2A1712), Color(0xFFC9692A), .16, 1.05, 3.6,
      Color(0xFF8E2352), Color(0xFFF0B42A)),
  CharStyle.naive: _Brush(Color(0xFF26303F), Color(0xFFFFCF33), .06, 1.25, 2.2,
      Color(0xFFEE6A9A), Color(0xFFFFFBF0)),
};

CharStyle _style = CharStyle.classic;
bool _inking = false; // drawing the outline, which goes under the colours
final _tones = {for (final s in CharStyle.values) s: <int, Color>{}};

/// A colour as the current style would paint it.
Color _tone(Color color) {
  final b = _brushes[_style];
  if (b == null) return color;
  if (_inking) return b.ink;
  return _tones[_style]!.putIfAbsent(color.toARGB32(), () {
    if (color.computeLuminance() < .02) return b.ink.withValues(alpha: color.a);
    final h = HSLColor.fromColor(color);
    final s = h.withSaturation((h.saturation * b.saturation).clamp(0.0, 1.0));
    return Color.lerp(s.toColor(), b.wash.withValues(alpha: color.a), b.mix)!;
  });
}

/// Draws one character on its vehicle, facing right, with the wheels on [y].
void drawRider(Canvas c, Look o, double x, double y, double scale, double roll,
    double clock, RideMood mood,
    {CharStyle style = CharStyle.classic}) {
  final before = _style;
  _style = style;
  try {
    final b = _brushes[style];
    if (b != null) {
      c.save();
      c.translate(x, y);
      c.scale(scale);
      c.drawOval(
          Rect.fromCenter(center: const Offset(-8, 2), width: 132, height: 14),
          Paint()..color = b.ink.withAlpha(70));
      c.restore();
      _inking = true;
      // A brush presses harder on one side.
      final slip = style == CharStyle.asia ? 1.6 * scale : 0.0;
      _paintRider(c, o, x + slip, y + slip, scale, roll, clock, mood);
      _inking = false;
    }
    _paintRider(c, o, x, y, scale, roll, clock, mood);
  } finally {
    _style = before;
    _inking = false;
  }
}

/// The scarf: each style weaves its own.
void _scarf(Canvas c, double flutter) {
  final f = flutter;
  final b = _brushes[_style];
  final tail = Path()
    ..moveTo(-14, -103)
    ..quadraticBezierTo(-40, -108 + f, -62, -98 - f)
    ..lineTo(-60, -88 - f)
    ..quadraticBezierTo(-38, -96 + f, -14, -94)
    ..close();
  if (b == null || _inking) {
    _fill(c, const Color(0xFFD92347), tail);
    _rect(c, const Color(0xFFF03C5D), -26, -105, 28, 10, 5);
    return;
  }
  final cloth = Paint()..color = b.scarf;
  final trim = Paint()..color = b.trim;
  c.drawPath(tail, cloth);
  c.save();
  c.clipPath(tail);
  for (var i = 0; i < 4; i++) {
    final x = -24.0 - i * 10;
    final y = -98 + (i / 3) * (5 - f);
    switch (_style) {
      case CharStyle.inca: // woven stripes
        c.drawRect(Rect.fromLTWH(x, -118, 4, 40),
            Paint()..color = i.isEven ? b.trim : const Color(0xFF1C8C84));
      case CharStyle.asia: // small waves
        c.drawCircle(
            Offset(x, y + 3),
            4,
            Paint()
              ..color = b.trim
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6);
      case CharStyle.naive: // dots
        c.drawCircle(Offset(x, y), 2.4, trim);
      default: // one printed border
        if (i == 3) c.drawRect(Rect.fromLTWH(x - 2, -118, 4, 40), trim);
    }
  }
  c.restore();
  c.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-26, -105, 28, 10), const Radius.circular(5)),
      cloth);
}

/// Dots on the coat, in the naive style only.
void _coat(Canvas c) {
  if (_style != CharStyle.naive || _inking) return;
  final p = Paint()..color = const Color(0xFFFFFBF0);
  for (final at in const [
    Offset(-31, -84),
    Offset(-27, -73),
    Offset(-25, -91)
  ]) {
    c.drawCircle(at, 2.2, p);
  }
}

/// The head of a thing. The goggles go on afterwards, across (-32..14,
/// [hy] - 9), so every head must be solid there.
void _objectHead(Canvas c, Look o, double hy, double clock) {
  final dark = Color.lerp(o.fur, Palette.deep, .35)!;
  final pale = Color.lerp(o.fur, Colors.white, .45)!;
  switch (o.id) {
    case 'hat':
      _fill(
          c,
          o.fur,
          Path()
            ..moveTo(-31, hy + 16)
            ..quadraticBezierTo(-27, hy - 16, -35, hy - 44)
            ..lineTo(19, hy - 44)
            ..quadraticBezierTo(11, hy - 16, 15, hy + 16)
            ..close());
      _oval(c, dark, -8, hy - 44, 27, 5);
      _rect(c, const Color(0xFFE0483A), -30, hy + 4, 44, 9);
      _oval(c, o.fur, -8, hy + 16, 40, 6.5);
      _oval(c, pale, -24, hy - 26, 3, 10);
    case 'boot':
      _fill(
          c,
          o.fur,
          Path()
            ..moveTo(-33, hy + 18)
            ..lineTo(-31, hy - 40)
            ..lineTo(15, hy - 40)
            ..lineTo(16, hy - 4)
            ..quadraticBezierTo(42, hy - 4, 42, hy + 18)
            ..close());
      _rect(c, Palette.deep, -36, hy + 16, 80, 7, 3); // sole
      _rect(c, dark, -34, hy - 45, 52, 11, 5); // cuff
      _stroke(
          c,
          Palette.cream,
          3,
          Path()
            ..moveTo(4, hy - 28)
            ..lineTo(15, hy - 24)
            ..moveTo(4, hy - 20)
            ..lineTo(15, hy - 16)
            ..moveTo(18, hy + 6)
            ..lineTo(24, hy - 1));
    case 'teapot':
      _stroke(
          c,
          dark,
          7,
          Path()
            ..moveTo(-28, hy - 14)
            ..quadraticBezierTo(-56, hy - 18, -50, hy + 2)
            ..quadraticBezierTo(-46, hy + 12, -30, hy + 10));
      _fill(
          c,
          o.fur,
          Path()
            ..moveTo(12, hy + 14)
            ..quadraticBezierTo(32, hy + 10, 34, hy - 18)
            ..lineTo(46, hy - 20)
            ..quadraticBezierTo(42, hy + 4, 16, hy - 6)
            ..close());
      _oval(c, o.fur, -8, hy, 29, 23);
      _oval(c, dark, -8, hy - 21, 16, 5);
      _oval(c, o.fur, -8, hy - 25, 13, 5);
      _oval(c, const Color(0xFFF0B429), -8, hy - 33, 5);
      _oval(c, pale, -16, hy + 11, 10, 4);
    case 'robot':
      _stroke(
          c,
          dark,
          4,
          Path()
            ..moveTo(-8, hy - 24)
            ..lineTo(-8, hy - 40));
      _oval(
          c,
          math.sin(clock * 6) > 0
              ? const Color(0xFFFFB03A)
              : const Color(0xFFFF5A3C),
          -8,
          hy - 42,
          5.5);
      _rect(c, dark, -40, hy - 9, 10, 18, 4);
      _rect(c, o.fur, -35, hy - 25, 56, 46, 9);
      _rect(c, pale, -29, hy - 21, 44, 5, 2.5);
      _rect(c, Palette.deep, -6, hy + 9, 24, 8, 3);
      for (final x in const [-1.0, 5.0, 11.0]) {
        _rect(c, Palette.cream, x, hy + 10.5, 3, 5);
      }
    case 'cactus':
      _stroke(
          c,
          dark,
          12,
          Path()
            ..moveTo(-28, hy + 6)
            ..quadraticBezierTo(-48, hy + 8, -47, hy - 14));
      _stroke(
          c,
          o.fur,
          11,
          Path()
            ..moveTo(12, hy + 10)
            ..quadraticBezierTo(38, hy + 12, 36, hy - 12));
      _rect(c, o.fur, -33, hy - 42, 50, 64, 24);
      _stroke(
          c,
          dark,
          2,
          Path()
            ..moveTo(-20, hy - 32)
            ..lineTo(-20, hy - 14)
            ..moveTo(-6, hy - 34)
            ..lineTo(-6, hy - 18)
            ..moveTo(-20, hy + 4)
            ..lineTo(-20, hy + 14)
            ..moveTo(-6, hy + 8)
            ..lineTo(-6, hy + 16));
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * .4;
        _oval(c, const Color(0xFFFF8FB1), -8 + 6 * math.cos(a),
            hy - 43 + 6 * math.sin(a), 5);
      }
      _oval(c, const Color(0xFFFFD27A), -8, hy - 43, 4);
    case 'train':
      final puff = (clock * .8) % 1;
      if (!_inking) {
        _oval(c, Color.fromRGBO(255, 243, 228, (1 - puff) * .8), 13 - puff * 16,
            hy - 44 - puff * 9, 4 + puff * 5);
      }
      _fill(
          c,
          Palette.deep,
          Path()
            ..moveTo(9, hy - 18)
            ..lineTo(5, hy - 40)
            ..lineTo(23, hy - 40)
            ..lineTo(19, hy - 18)
            ..close());
      _rect(c, o.fur, -20, hy - 21, 50, 41, 9); // boiler
      _rect(c, dark, -38, hy - 36, 24, 57, 4); // cab
      _rect(c, Palette.cream, -33, hy - 29, 14, 13, 3);
      _rect(c, Palette.deep, -42, hy - 41, 34, 7, 3.5);
      _oval(c, Palette.deep, 30, hy, 5.5, 18);
      _oval(c, const Color(0xFFFFD27A), 33, hy - 7, 5);
      _rect(c, const Color(0xFFF0B429), -14, hy + 11, 42, 4);
  }
}
