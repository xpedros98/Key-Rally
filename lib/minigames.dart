import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'hands.dart';
import 'lessons.dart';
import 'minigames_extra.dart';
import 'minigames_air.dart';
import 'minigames_labels.dart';
import 'minigames_group.dart';
import 'minigames_live.dart';
import 'minigames_density.dart';
import 'minigames_paints.dart';
import 'minigames_park.dart';
import 'minigames_smash.dart';
import 'minigames_tunnel.dart';
import 'minigames_water.dart';
import 'minigames_wires.dart';
import 'ghosts.dart';
import 'painter.dart';
import 'quiz_bank.dart';
import 'settings.dart';
import 'strings.dart';
import 'words.dart';

/// The colours of an old board game: paper, ink and a few faded paints.
class Vint {
  static const paper = Color(0xFFF3E3C3);
  static const paperDark = Color(0xFFE4CC9C);
  static const paperLight = Color(0xFFFBF1DA);
  static const ink = Color(0xFF3B2A20);
  static const inkSoft = Color(0xFF8A6F58);
  static const red = Color(0xFFB5442E);
  static const blue = Color(0xFF2F5F7F);
  static const mustard = Color(0xFFD9A441);
  static const green = Color(0xFF6B8E4E);
  static const board = Color(0xFF34513F); // a blackboard

  /// The two teams.
  static const teams = [red, blue];
}

/// Text centred on [at].
void label(Canvas c, String s, Offset at, double size, Color color,
    {String font = 'Lilita', double? maxWidth, FontWeight? weight}) {
  final tp = TextPainter(
    text: TextSpan(
        text: s,
        style: TextStyle(
            fontFamily: font,
            fontSize: size,
            color: color,
            fontWeight: weight,
            height: 1.1)),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout(maxWidth: maxWidth ?? double.infinity);
  tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
}

double _hash(num n) {
  final x = math.sin(n * 127.1 + 3) * 43758.5;
  return x - x.floorToDouble();
}

/// Old paper: a warm sheet, darker at the edges, with a few specks.
void paintPaper(Canvas c, Size s) {
  final r = Offset.zero & s;
  c.drawRect(r, Paint()..color = Vint.paper);
  c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          radius: .95,
          colors: [
            Vint.paperLight.withAlpha(150),
            Vint.paper.withAlpha(0),
            const Color(0x55A9824F),
          ],
          stops: const [0, .6, 1],
        ).createShader(r));
  final speck = Paint()..color = const Color(0x1F6B4A2A);
  for (var i = 0; i < 70; i++) {
    c.drawCircle(Offset(_hash(i) * s.width, _hash(i + 200) * s.height),
        .6 + _hash(i + 400) * 1.6, speck);
  }
}

/// A card with an ink edge and a hard shadow, like a printed label.
void card(Canvas c, Rect r, Color fill,
    {double radius = 12, double edge = 3, double drop = 5}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  if (drop > 0)
    c.drawRRect(rr.shift(Offset(0, drop)), Paint()..color = Vint.ink);
  c.drawRRect(rr, Paint()..color = fill);
  c.drawRRect(
      rr,
      Paint()
        ..color = Vint.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = edge);
}

Path starPath(Offset at, double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final d = i.isEven ? r : r * .45;
    final o = at + Offset(math.cos(a), math.sin(a)) * d;
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Someone else playing the same minigame right now, and how many points
/// [ahead] of this player they are (behind, if negative).
typedef Rival = ({
  String id,
  String name,
  Look look,
  int team,
  int ahead,
  int? show
});

/// What a minigame needs to know about its player.
class MiniCtx {
  MiniCtx(
      {this.lang = 'ca',
      this.animal = 'fox',
      this.color,
      this.vehicle = 'scooter',
      this.age = 9,
      this.friends = const [],
      this.rivals,
      String Function(String)? t})
      : t = t ?? ((k) => k);
  final String lang;
  final String animal;
  final int? color;
  final String vehicle;

  /// The others in the room, for the games about them.
  final List<({String name, Look look})> friends;

  /// Where the others are in this round, asked for now and then: for the
  /// games that show them alongside. Null when playing alone.
  final List<Rival> Function()? rivals;

  /// Who the game is for: 9-year-olds or 13-year-olds. Every minigame has
  /// an easier and a harder level.
  final int age;
  bool get older => age >= 13;
  final String Function(String key) t;
  Look get look => lookOf(animal, color, vehicle);
}

/// A minigame: each player plays it alone, on their own screen, and their
/// points go to the team. The same [seed] gives everyone the same game.
abstract class MiniGame {
  MiniGame(int seed, this.ctx) : rnd = math.Random(seed);
  final math.Random rnd;
  final MiniCtx ctx;

  int score = 0;
  double clock = 0;

  /// A small number the others may see of this game as it goes, sent along
  /// with the points: how tall the pagoda stands, say. None for most games.
  int? get show => null;

  /// This player has done all there was to do: in the games that have an
  /// end, the first to get there ends it for everyone.
  bool get finished => false;
  String _pop = '';
  double _popTime = 0;
  bool _popGood = true;

  /// The drawing is laid out 450 high; the width follows the screen.
  static const high = 450.0;

  void tick(double dt) {
    clock += dt;
    _popTime = math.max(0, _popTime - dt);
    _mouseNote = math.max(0, _mouseNote - dt);
    update(dt);
  }

  void update(double dt);
  void key(String k);

  /// The mouse, on the same sheet as [draw]: 'down', 'move' with the button
  /// down, 'up', or 'hover'.
  void pointer(String kind, Offset at) {}

  /// Whether the arrow of the mouse is hidden over the game: for one that
  /// draws its own sights and does not let them go everywhere.
  bool get hidesMouse => false;

  double _scale = 1;

  /// The mouse at [at] on the screen area that [paint] fills.
  void touch(String kind, Offset at) {
    if (!usesMouse && kind == 'down') {
      // A click in a game for the keyboard: say so straight away.
      mouseHint();
    }
    pointer(kind, at / _scale);
  }

  /// Covers the whole game for a second to say that this is played on the
  /// keyboard. Games where the mouse does one small thing call it for a
  /// click elsewhere. More clicks meanwhile do not make it last longer.
  void mouseHint() {
    if (_mouseNote <= 0) _mouseNote = _mouseLong;
  }

  static const _mouseLong = 1.0;

  /// Whether the mouse does anything in this game. [makeMini] sets it from
  /// [mouseGames]; in the others, whoever keeps clicking is told to use
  /// the keyboard.
  bool usesMouse = true;
  double _mouseNote = 0;

  /// Draws on a sheet [w] wide and [high] tall.
  void draw(Canvas c, double w);

  void add(int points) {
    score = math.max(0, score + points);
    _pop = points >= 0 ? '+$points' : '−${-points}';
    _popGood = points >= 0;
    _popTime = .8;
  }

  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final k = _scale = size.height / high;
    final w = size.width / k;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);
    draw(c, w);
    if (_mouseNote > 0) _keyboardSign(c, w);
    if (_popTime > 0) {
      final f = 1 - _popTime / .8;
      final a = (255 * (1 - f * f)).round();
      final at = Offset(w - 74, 64 - f * 20);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: at, width: 104, height: 46),
              const Radius.circular(23)),
          Paint()
            ..color =
                (_popGood ? const Color(0xFF2F7D3B) : const Color(0xFFB3261E))
                    .withAlpha(a));
      label(c, _pop, at, 30, Colors.white.withAlpha(a));
    }
    c.restore();
  }

  /// Nothing else to be seen: a mouse crossed out, a big keyboard whose
  /// keys go down, and what to do.
  void _keyboardSign(Canvas c, double w) {
    final gone = _mouseLong - _mouseNote;
    final a = math.min(1.0, math.min(gone / .08, _mouseNote / .15));
    c.saveLayer(Rect.fromLTWH(0, 0, w, high),
        Paint()..color = Colors.white.withAlpha((255 * a).round()));
    c.drawRect(Rect.fromLTWH(0, 0, w, high), Paint()..color = Vint.red);
    // It comes in a little too big and settles.
    final pop = 1 + .25 * math.pow(1 - math.min(1.0, gone / .2), 2);
    final fit = math.min(1.0, w / 620);
    c.save();
    c.translate(w / 2, 170);
    c.scale(pop * fit);
    Paint line(Color colour, double wide) => Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round;
    // The mouse, crossed out.
    const at = Offset(-205, 0);
    final mouse = RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: 84, height: 124),
        const Radius.circular(42));
    c.drawRRect(mouse, Paint()..color = Vint.paperLight);
    c.drawRRect(mouse, line(Vint.ink, 5));
    c.drawLine(at + const Offset(-42, -12), at + const Offset(42, -12),
        line(Vint.ink, 4));
    c.drawLine(at + const Offset(0, -62), at + const Offset(0, -12),
        line(Vint.ink, 4));
    for (final (colour, wide) in const [(Vint.ink, 24.0), (Vint.mustard, 14.0)]) {
      for (final d in const [Offset(66, 66), Offset(66, -66)]) {
        c.drawLine(at - d, at + d, line(colour, wide));
      }
    }
    // The keyboard, with a wave of keys going down.
    card(c, const Rect.fromLTWH(-95, -82, 370, 164), Vint.paperDark,
        radius: 20, edge: 5, drop: 8);
    void key(Rect r, int i) {
      final down = math.max(0.0, math.sin(gone * 16 - i * .7));
      card(c, r.translate(0, down * 4),
          Color.lerp(Vint.paperLight, Vint.mustard, down)!,
          radius: 7, edge: 3, drop: 5 - down * 4);
    }

    for (var row = 0; row < 3; row++) {
      for (var i = 0; i < 8; i++) {
        key(Rect.fromLTWH(-80 + i * 43 + row * 6, -68 + row * 35, 34, 25),
            i + row);
      }
    }
    key(const Rect.fromLTWH(-10, 38, 200, 25), 4);
    c.restore();
    label(c, ctx.t('usekeys'), Offset(w / 2, 330), 44 * fit, Vint.paperLight,
        maxWidth: w - 40);
    c.restore();
  }
}

/// Every minigame, by its name in the texts (m_name and h_name).
final Map<String, MiniGame Function(int seed, MiniCtx ctx)> minis = {
  'rally': RallyMini.new,
  'maths': MathsMini.new,
  'rain': RainMini.new,
  'jump': JumpMini.new,
  'dodge': DodgeMini.new,
  'anagram': AnagramMini.new,
  'quiz': QuizMini.new,
  ...extraMinis,
  ...groupMinis,
  ...liveMinis,
  'labels': LabelsMini.new,
  ...airMinis,
  ...waterMinis,
  'park': ParkMini.new,
  'smash': SmashMini.new,
  'density': DensityMini.new,
  'wires': WiresMini.new,
  'paints': PaintsMini.new,
  'tunnel': TunnelMini.new,
};

/// A sum and its answer: the tables and small numbers for the younger ones,
/// two-digit sums, bigger tables and exact divisions for the older.
(String, String) sumFor(math.Random r, bool older) {
  if (!older) return mathProblem(r, 3);
  switch (r.nextInt(4)) {
    case 0:
      final a = 12 + r.nextInt(88), b = 12 + r.nextInt(88);
      return ('${a + b}', '$a + $b');
    case 1:
      final a = 30 + r.nextInt(170), b = 11 + r.nextInt(a - 20);
      return ('${a - b}', '$a − $b');
    case 2:
      final a = 3 + r.nextInt(10), b = 6 + r.nextInt(10);
      return ('${a * b}', '$a × $b');
    default:
      final b = 3 + r.nextInt(10), q = 4 + r.nextInt(12);
      return ('$q', '${b * q} ÷ $b');
  }
}

MiniGame makeMini(String id, int seed, MiniCtx ctx) =>
    (minis[id] ?? MathsMini.new)(seed, ctx)
      ..usesMouse = mouseGames.contains(id);

/// The minigames where the mouse is used for something. All the others
/// are played on the keyboard alone, and most are there to practise it.
const mouseGames = {
  'friend', 'stop', 'sea', 'draw', //
  'snake', 'labels', 'cans', 'feather', 'water', 'smash', 'density', //
  'wires', 'paints',
};

/// 1. The typing race: every right letter moves you along the road.
class RallyMini extends MiniGame {
  RallyMini(super.seed, super.ctx) {
    final s = Settings(uiLang: ctx.lang)
      ..wordLang = wordLists.containsKey(ctx.lang) ? ctx.lang : 'ca'
      ..wordLength = ctx.older ? 0 : 4
      ..animal = ctx.animal
      ..color = ctx.color
      ..vehicle = ctx.vehicle;
    game = Game(s, random: rnd)
      ..startOnline()
      ..tick(3.1); // the countdown already happened
  }

  late final Game game;

  @override
  void update(double dt) {
    game.tick(dt);
    score = (game.target * 6).round();
  }

  @override
  void key(String k) => game.press(k);

  @override
  void paint(Canvas c, Size size) {
    ScenePainter(game).paint(c, size);
    super.paint(c, size);
  }

  @override
  void draw(Canvas c, double w) {
    final word = game.word, i = game.index;
    final tp = TextPainter(
      text: TextSpan(
          style: const TextStyle(
              fontFamily: 'Rubik', fontSize: 46, fontWeight: FontWeight.w800),
          children: [
            TextSpan(
                text: word.substring(0, i),
                style: const TextStyle(color: Color(0xFFB9A48C))),
            if (i < word.length)
              TextSpan(
                  text: word[i],
                  style: const TextStyle(
                      color: Vint.red, decoration: TextDecoration.underline)),
            if (i < word.length)
              TextSpan(
                  text: word.substring(i + 1),
                  style: const TextStyle(color: Vint.ink)),
          ]),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = Rect.fromCenter(
        center: Offset(w / 2, 150), width: tp.width + 70, height: 84);
    tileSign(c, box);
    tp.paint(c, box.center - Offset(tp.width / 2, tp.height / 2));
    label(c, game.nextWord, Offset(w / 2, 228), 22, Palette.cream,
        font: 'Rubik', weight: FontWeight.w600);
    if (game.turboReady) {
      label(c, ctx.t('turbokey'), Offset(w / 2, 262), 24, Palette.sun);
    } else if (game.flashTime > 0 && game.flash.isNotEmpty) {
      label(c, strings[ctx.lang]?[game.flash] ?? '', Offset(w / 2, 262), 24,
          Palette.sun);
    }
  }
}

/// 2. A path of stones: each one is an operation on the result of the one
/// before, and a right answer hops the pawn on to it.
class MathsMini extends MiniGame {
  MathsMini(super.seed, super.ctx) {
    _next();
  }

  /// The path: every stone is an operation on the number the stone before
  /// left. The same seed lays the same path for everyone.
  final steps = <({String op, int to})>[];
  late final int start = ctx.older ? 10 + rnd.nextInt(20) : 2 + rnd.nextInt(8);

  /// The stone the player stands on, and where the pawn is drawn on its
  /// way there.
  int pos = 0;
  double shown = 0;

  String typed = '';
  int streak = 0, fails = 0;
  double shake = 0, wait = 0;

  /// Every fifth stone is golden and counts double.
  static bool golden(int stone) => stone > 0 && stone % 5 == 0;

  int valueAt(int stone) => stone == 0 ? start : steps[stone - 1].to;
  int get value => valueAt(pos);

  /// What is being asked right now, and what has to be typed.
  String get question => '$value ${steps[pos].op}';
  String get answer => '${steps[pos].to}';

  void _next() {
    while (steps.length < pos + 16) {
      _grow();
    }
    typed = '';
    fails = 0;
    wait = 0;
  }

  /// One more stone: sums and subtractions at first, tables and exact
  /// divisions from the fourth on, always inside what the age can handle.
  void _grow() {
    final n = steps.length;
    final v = valueAt(n);
    final before = n == 0 ? -1 : valueAt(n - 1);
    final top = ctx.older ? 200 : 50;
    final big = ctx.older ? 30 : 10;
    final table = ctx.older ? 9 : 5;
    final kinds = <List<({String op, int to})>>[
      [
        for (var a = 2; a <= big; a++)
          if (v + a <= top) (op: '+ $a', to: v + a)
      ],
      [
        for (var a = 2; a <= big; a++)
          if (v - a >= 1) (op: '− $a', to: v - a)
      ],
      if (n >= 3) ...[
        [
          for (var m = 2; m <= table; m++)
            if (v * m <= top) (op: '× $m', to: v * m)
        ],
        [
          for (var d = 2; d <= table; d++)
            if (v % d == 0 && v ~/ d >= 2) (op: '÷ $d', to: v ~/ d)
        ],
      ],
    ]
        .map((k) => k.where((s) => s.to != before).toList())
        .where((k) => k.isNotEmpty)
        .toList();
    final kind = kinds[rnd.nextInt(kinds.length)];
    steps.add(kind[rnd.nextInt(kind.length)]);
  }

  @override
  void update(double dt) {
    shake = math.max(0, shake - dt);
    wait += dt;
    shown += (pos - shown) * math.min(1, dt * 9);
  }

  @override
  void key(String k) {
    if (k == 'back') {
      if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
      return;
    }
    if (!RegExp(r'^[0-9]$').hasMatch(k)) return;
    final answer = '${steps[pos].to}';
    typed += k;
    if (!answer.startsWith(typed)) {
      // A wrong digit shows at once, without saying how long the answer is.
      streak = 0;
      fails++;
      shake = .4;
      typed = '';
      add(-5);
      return;
    }
    if (typed != answer) return;
    pos++;
    if (fails >= 2) {
      add(10); // the answer was on show
    } else {
      streak++;
      final quick = math.max(0, (20 - wait * 4).round());
      add((30 + quick + math.min(streak, 5) * 4) * (golden(pos) ? 2 : 1));
    }
    _next();
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('maths', c, w);
    final dx = shake > 0 ? math.sin(clock * 70) * 8 : 0.0;
    final step = steps[pos];
    // After two misses the answer shows faintly, to copy and move on.
    final hint = fails >= 2 && typed.isEmpty;
    if (streak > 1) {
      final tag =
          Rect.fromCenter(center: Offset(w - 110, 34), width: 190, height: 40);
      card(c, tag, Art.papyrus, radius: 20, edge: 3, drop: 3);
      label(c, '${ctx.t('streak')} ×$streak', tag.center, 24, Art.kohl);
    }

    // The path of big stones, winding up and down the whole screen and
    // sliding under the pawn. No sheet: the sum is on the stones.
    // (Closer together on a narrow screen, so the next stone is in sight.)
    final gap = math.min(172.0, w * .42);
    Offset at(num i) => Offset(w * .26 + (i - shown) * gap,
        258 + math.sin(i * 1.15) * 108 + math.sin(i * .43) * 18);
    final first = math.max(0, shown.floor() - 3);
    final last = math.min(steps.length, first + (w / gap).ceil() + 5);
    // A smooth curve through the stones, from midpoint to midpoint.
    final cord = Path()..moveTo(at(first).dx, at(first).dy);
    for (var i = first + 1; i <= last; i++) {
      final m = Offset.lerp(at(i - 1), at(i), .5)!;
      cord.quadraticBezierTo(at(i - 1).dx, at(i - 1).dy, m.dx, m.dy);
    }
    cord.lineTo(at(last).dx, at(last).dy);
    c.drawPath(
        cord,
        Paint()
          ..color = Art.kohl.withAlpha(90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    c.drawPath(
        cord,
        Paint()
          ..color = Art.reed
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    for (var i = first; i <= last; i++) {
      final o = at(i) + (i == pos + 1 ? Offset(dx, 0) : Offset.zero);
      final gold = golden(i), done = i < pos, next = i == pos + 1;
      final here = i == pos;
      // The stone the player is on stands out: bigger, in a ring of light.
      final grow = here
          ? 1.15
          : next
              ? 1.2 + math.sin(clock * 6) * .04
              : 1.0;
      if (here) {
        final glow = Rect.fromCenter(center: o, width: 210, height: 150);
        c.drawOval(
            glow,
            Paint()
              ..shader = RadialGradient(colors: [
                const Color(0xFFF2B632).withAlpha(200),
                const Color(0x00F2B632)
              ], stops: const [
                .55,
                1
              ]).createShader(glow));
      }
      final oval =
          Rect.fromCenter(center: o, width: 128 * grow, height: 86 * grow);
      c.drawOval(oval.shift(const Offset(0, 6)), Paint()..color = Art.kohl);
      c.drawOval(
          oval,
          Paint()
            ..color = done
                ? const Color(0xFFD3B77E)
                : here
                    ? Colors.white
                    : (gold ? const Color(0xFFF2B632) : Art.papyrus));
      c.drawOval(
          oval,
          Paint()
            ..color = next || here ? Art.lapis : Art.kohl
            ..style = PaintingStyle.stroke
            ..strokeWidth = here
                ? 6
                : next
                    ? 5
                    : 3);
      // The number it left; on the next one, what is being typed: that is
      // the answer to work out. Further on, only the operations to come.
      label(
          c,
          i <= pos
              ? '${valueAt(i)}'
              : next
                  ? (hint ? '${step.to}' : '${typed}_')
                  : steps[i - 1].op,
          o,
          here
              ? 46
              : next
                  ? 46
                  : 30,
          done
              ? Art.reed
              : next
                  ? (shake > 0 ? Art.brick : (hint ? Art.reed : Art.lapis))
                  : (i > pos + 1 ? Art.reed : Art.kohl));
      if (next) {
        // The operation, on the way from this stone to the next, set off
        // the path towards the middle of the screen so it hides nothing.
        final from = at(pos), to = at(i);
        final mid = Offset.lerp(from, to, .5)!;
        final d = to - from;
        var side = Offset(-d.dy, d.dx) / math.max(1.0, d.distance);
        if ((side.dy > 0) != (mid.dy < 258)) side = -side;
        final spot = mid + side * 62;
        final tag = Rect.fromCenter(center: spot, width: 104, height: 50);
        card(c, tag, Art.lapis, radius: 25, edge: 3, drop: 3);
        label(c, step.op, spot, 32, Colors.white);
      }
      if (gold && !done) {
        c.drawPath(starPath(o - Offset(0, 52 * grow), 13),
            Paint()..color = const Color(0xFFF2B632));
        c.drawPath(
            starPath(o - Offset(0, 52 * grow), 13),
            Paint()
              ..color = Art.kohl
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
    }

    // The player's own character hops from stone to stone.
    final hop = math.sin(math.pi * (pos - shown).clamp(0.0, 1.0)) * 34;
    final foot = at(shown) - Offset(0, 26 + hop);
    drawRider(
        c, ctx.look, foot.dx, foot.dy, .52, shown * 6, clock, RideMood.normal);
  }
}

/// 3. Letters fall from the sky: press each one before it lands.
class RainMini extends MiniGame {
  RainMini(super.seed, super.ctx);

  static const _ground = 405.0;
  final drops = <({String ch, double x, double y, double v})>[];
  final pops = <({double x, double y, double t, bool good})>[];

  /// Seconds at the start with no rain: time to put the fingers in place.
  static const lesson = 5.5;
  double _wait = lesson;

  /// The letters that fall come in a few at a time, with the fingers that
  /// rest on them first: every so many seconds another pair joins in.
  static const _steps = ['fj', 'dk', 'sl', 'a', 'ei', 'ru', 'gh', 'ot', 'nm'];
  double get _every => ctx.older ? 9 : 14;
  int get _open =>
      (1 + (ctx.older ? 2 : 0) + math.max(0, clock - lesson) ~/ _every)
          .clamp(1, _steps.length);

  /// The letters in play now, and the ones that have just come in.
  String get letters => _steps.take(_open).join();
  String get fresh =>
      (math.max(0, clock - lesson) % _every) < 4 && _open > 1 && clock > lesson
          ? _steps[_open - 1]
          : '';

  /// How full of water the screen is, 0 to 1: every letter that lands adds
  /// to the pool, so the next ones have less far to fall.
  double water = 0;
  double _shown = 0; // the level as drawn, catching up smoothly
  double _drain = 0; // seconds left of the plug being out

  /// The drops a landing throws up: where, how fast, and since when.
  final spray = <({double x, double y, double vx, double vy, double t})>[];

  /// The pool never covers more than this much of the screen: then the
  /// plug comes out.
  static const _brim = .78, _deep = 330.0;

  /// Where the surface of the pool is.
  double get surface => _ground - _shown * _deep;

  void _splash(double x, double y, int n, double power) {
    for (var i = 0; i < n; i++) {
      final a = -math.pi * (.15 + .7 * rnd.nextDouble());
      final v = power * (.5 + rnd.nextDouble() * .7);
      spray.add((
        x: x,
        y: y,
        vx: math.cos(a) * v * .012,
        vy: math.sin(a) * v,
        t: clock,
      ));
    }
  }

  @override
  void update(double dt) {
    _shown += (water - _shown) * math.min(1.0, dt * 4);
    if (_drain > 0) {
      // The plug is out: the pool empties in a couple of seconds.
      _drain -= dt;
      water = math.max(0, water - dt * .5);
    }
    _wait -= dt;
    if (_wait <= 0) {
      _wait = math.max(.42, 1.15 - clock * .006) * (.7 + rnd.nextDouble() * .6);
      drops.add((
        ch: letters[rnd.nextInt(letters.length)],
        x: .06 + rnd.nextDouble() * .88,
        y: -20.0,
        v: (55 + math.min(70.0, clock * .5) + rnd.nextDouble() * 25) *
            (ctx.older ? 1.35 : 1),
      ));
    }
    final top = _ground - water * _deep;
    for (var i = drops.length - 1; i >= 0; i--) {
      final d = drops[i];
      final y = d.y + d.v * dt;
      if (y >= top) {
        drops.removeAt(i);
        pops.add((x: d.x, y: top, t: clock, good: false));
        _splash(d.x, top, 9, 210);
        water = math.min(1, water + (ctx.older ? .05 : .04));
        if (water >= _brim && _drain <= 0) _drain = 2.2;
        add(-5);
      } else {
        drops[i] = (ch: d.ch, x: d.x, y: y, v: d.v);
      }
    }
    pops.removeWhere((p) => clock - p.t > .7);
    spray.removeWhere((p) => clock - p.t > .9);
  }

  @override
  void key(String k) {
    if (!RegExp(r'^[a-z]$').hasMatch(k)) return;
    var best = -1;
    for (var i = 0; i < drops.length; i++) {
      if (drops[i].ch == k && (best < 0 || drops[i].y > drops[best].y)) {
        best = i;
      }
    }
    if (best < 0) {
      add(-3);
      return;
    }
    final d = drops.removeAt(best);
    pops.add((x: d.x, y: d.y, t: clock, good: true));
    _splash(d.x, d.y, 5, 120);
    add(10);
  }

  /// A bank of storm clouds along the top: dark bellies, pale tops, and
  /// they drift a little.
  void _clouds(Canvas c, double w) {
    for (var layer = 0; layer < 3; layer++) {
      final fill = Paint()
        ..color = const [
          Color(0xFF16294A),
          Color(0xFF3F5E86),
          Color(0xFFDDE6EE)
        ][layer];
      final drift = math.sin(clock * .25 + layer) * (10.0 + layer * 6);
      for (var i = -1; i * 58.0 < w + 80; i++) {
        final h = (math.sin(i * 12.9898 + layer * 4.1) * 43758.5).abs() % 1;
        final x = i * 58.0 + drift + layer * 19;
        final y = 6.0 - layer * 9 + h * 16;
        final r = 34.0 - layer * 5 + h * 12;
        c.drawCircle(Offset(x, y), r, fill);
      }
    }
    // A glint of light on the edge of the nearest ones.
    for (var i = 0; i * 116.0 < w + 80; i++) {
      c.drawArc(
          Rect.fromCircle(
              center: Offset(i * 116.0 + math.sin(clock * .25 + 2) * 22, -2),
              radius: 26),
          .5,
          1.4,
          false,
          Paint()
            ..color = const Color(0x99FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 3);
    }
  }

  /// The pool: clear water with a rolling surface, darker below.
  void _pool(Canvas c, double w) {
    if (_shown < .005) return;
    final top = surface;
    final wave = Path()..moveTo(0, MiniGame.high);
    for (var x = 0.0; x <= w + 10; x += 10) {
      wave.lineTo(
          x,
          top +
              math.sin(x * .03 + clock * 2.4) * 4 +
              math.sin(x * .071 - clock * 1.7) * 2);
    }
    wave
      ..lineTo(w + 10, MiniGame.high)
      ..close();
    final all = Rect.fromLTRB(0, top - 8, w, MiniGame.high);
    c.drawPath(
        wave,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xB36FC3E8), Color(0xD92F6FA8), Color(0xF01B3F73)],
          ).createShader(all));
    // The light on the surface, and bubbles going up.
    final shine = Path();
    for (var x = 0.0; x <= w + 10; x += 10) {
      final y = top +
          math.sin(x * .03 + clock * 2.4) * 4 +
          math.sin(x * .071 - clock * 1.7) * 2;
      x == 0 ? shine.moveTo(x, y) : shine.lineTo(x, y);
    }
    c.drawPath(
        shine,
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    final deep = MiniGame.high - top;
    for (var i = 0; i < 14; i++) {
      final h = (math.sin(i * 78.233) * 43758.5).abs() % 1;
      final up = (clock * (18 + h * 20) + i * 53) % math.max(1.0, deep);
      c.drawCircle(
          Offset(h * w + math.sin(clock * 2 + i) * 5, MiniGame.high - up),
          2 + h * 3,
          Paint()
            ..color = const Color(0x66FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('rain', c, w);
    for (final d in drops) {
      final at = Offset(d.x * w, d.y);
      // A drop: round below, pointed above.
      final p = Path()
        ..moveTo(at.dx, at.dy - 34)
        ..quadraticBezierTo(at.dx + 26, at.dy - 4, at.dx + 22, at.dy + 6)
        ..arcToPoint(Offset(at.dx - 22, at.dy + 6),
            radius: const Radius.circular(22))
        ..quadraticBezierTo(at.dx - 26, at.dy - 4, at.dx, at.dy - 34)
        ..close();
      c.drawPath(p.shift(const Offset(0, 4)), Paint()..color = Art.ink);
      c.drawPath(p, Paint()..color = Art.washi);
      c.drawPath(
          p,
          Paint()
            ..color = Art.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
      label(c, d.ch.toUpperCase(), at + const Offset(0, 4), 28, Art.indigo);
    }
    _pool(c, w);
    // The drops come out of the clouds, so the clouds go over them.
    _clouds(c, w);
    for (final p in pops) {
      final f = (clock - p.t) / .7;
      if (p.good) {
        c.drawCircle(
            Offset(p.x * w, p.y),
            16 + f * 30,
            Paint()
              ..color = Art.washi.withAlpha((200 * (1 - f)).round())
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5);
      } else {
        // Rings that widen on the water where it fell.
        for (final k in [1.0, .55]) {
          c.drawOval(
              Rect.fromCenter(
                  center: Offset(p.x * w, p.y + 2),
                  width: (20 + f * 150) * k,
                  height: (5 + f * 22) * k),
              Paint()
                ..color =
                    const Color(0xFFFFFFFF).withAlpha((220 * (1 - f)).round())
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3);
        }
      }
    }
    for (final p in spray) {
      final t = clock - p.t;
      final at = Offset((p.x + p.vx * t) * w, p.y + p.vy * t + 520 * t * t);
      c.drawCircle(
          at,
          4.5 * (1 - t / .9) + 1.5,
          Paint()
            ..color = const Color(0xFFBFE6F7)
                .withAlpha((255 * (1 - t / .9)).round().clamp(0, 255)));
    }
    // The hands on the keyboard: big while there is no rain yet, then small
    // in a corner, with the letters in play in their fingers' colours.
    final first = clock < lesson;
    final gw = first ? math.min(w - 60, 520.0) : math.min(w * .3, 250.0);
    final gh = gw * 6.3 / 10.6;
    final at = first ? Offset((w - gw) / 2, 150) : Offset(w - gw - 10, 8);
    if (first) {
      card(c, Rect.fromLTWH(at.dx - 20, 70, gw + 40, gh + 100),
          const Color(0xF2FBF1DA),
          radius: 18);
      label(c, ctx.t('rainhow'), Offset(w / 2, 108), 24, Vint.ink,
          maxWidth: gw + 20);
    } else {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(at.dx - 6, at.dy - 4, gw + 12, gh + 8),
              const Radius.circular(10)),
          Paint()..color = const Color(0xCCFBF1DA));
    }
    c.save();
    c.translate(at.dx, at.dy);
    HandGuide(
            spanish: ctx.lang != 'en',
            active: letters.split('').toSet(),
            fresh: first ? 'fj' : fresh)
        .paint(c, Size(gw, gh));
    c.restore();
    if (!first && fresh.isNotEmpty) {
      label(c, '${ctx.t('rainnew')} ${fresh.toUpperCase().split('').join(' ')}',
          Offset(at.dx + gw / 2, at.dy + gh + 22), 20, Vint.red);
    }
  }
}

/// What comes along the path in the jumping game.
enum JumpKind { log, stack, pond, platform, bird, star }

class JumpThing {
  JumpThing(this.kind, this.x, this.w, this.h,
      {this.up = 0, this.look = 0, this.fly = 150});
  final JumpKind kind;
  double x; // its left edge on the sheet
  final double w, h;

  /// How far above the ground its underside is.
  final double up;

  /// Which bird it is (0 blue, 1 a swallow, 2 a canary, 3 an owl), and how
  /// fast it flies towards the rider, on top of the path going by.
  final int look;
  final double fly;
  bool hit = false, taken = false, passed = false;
  double tip = 0; // how far a log that was hit has gone over, 0 to 1

  /// A log the rider came down onto, or a bird that has been used to jump
  /// off: it no longer knocks anybody.
  bool brushed = false;
}

/// How the rider came off: over a log, into a pond, or knocked back by a
/// bird.
enum JumpFall { none, trip, splash, knock }

class _Bit {
  _Bit(this.at, this.v, this.color, this.size, this.life);
  Offset at, v;
  final Color color;
  final double size;
  double life;
}

/// 4. Jump the logs. Hanging planks come along three lanes in the air,
/// one a jump above the other, to climb and ride along. The older ones
/// also get stacks of logs, ponds and birds on every lane.
class JumpMini extends MiniGame {
  JumpMini(super.seed, super.ctx);

  static const _floor = 372.0, _me = 150.0;
  static const _tall = 72.0, _low = 40.0; // the rider, up and ducking
  static const fallSeconds = 1.25;

  final things = <JumpThing>[];
  final _bits = <_Bit>[];
  final _fx = math.Random(4);
  double y = 0, vy = 0; // height above the ground
  double support = 0; // the height of whatever is underfoot
  double travelled = 0, _gap = 500;

  /// The lanes in the air, one a jump above the other: planks come along
  /// each of them all the time, so there is always a way up. How high each
  /// lane is, and how far off its next plank.
  static const lanes = [74.0, 148.0, 222.0];
  final _laneGap = [260.0, 520.0, 860.0];
  double _points = 0;
  double duck = 0;
  double _landed = 9; // seconds since the wheels last came down

  /// The others, riding along as ghosts.
  final ghosts = Ghosts();

  /// Off the scooter: which way, and for how long now.
  JumpFall fall = JumpFall.none;
  double fallTime = 0;

  /// Seconds the rider is off balance: still falling or getting up.
  double get stumble => fall == JumpFall.none ? 0 : fallSeconds - fallTime;

  bool get grounded => y <= support + .01 && vy <= 0;

  double get speed => ctx.older
      ? math.min(600, 320 + clock * 3)
      : math.min(520, 250 + clock * 2.4);

  /// How fast the path really goes by: a fall all but stops it, and then
  /// it picks up again.
  double get pace {
    if (fall == JumpFall.none) return speed;
    final f = fallTime / fallSeconds;
    final k = fall == JumpFall.splash
        ? .3
        : f < .3
            ? 1 - f * 2
            : f < .8
                ? .12
                : .12 + (f - .8) * 3;
    return speed * k;
  }

  void _crash(JumpFall how, Color chips) {
    fall = how;
    fallTime = 0;
    duck = 0;
    vy = 0;
    _points = math.max(0, _points - 30);
    add(-30);
    final water = how == JumpFall.splash;
    for (var i = 0; i < (water ? 22 : 12); i++) {
      final a = -math.pi * (.15 + _fx.nextDouble() * .7);
      final v = (water ? 170 : 120) + _fx.nextDouble() * 200;
      _bits.add(_Bit(
          Offset(_me + 20, _floor - (water ? 4 : 24)),
          Offset(math.cos(a) * v + 60, math.sin(a) * v),
          chips,
          2.5 + _fx.nextDouble() * 3.5,
          .5 + _fx.nextDouble() * .5));
    }
  }

  /// Up again off the back of a bird, among a few feathers.
  void _bounce(JumpThing bird) {
    vy = 540;
    duck = 0;
    _points += 15;
    add(15);
    for (var i = 0; i < 8; i++) {
      _bits.add(_Bit(
          Offset(_me + _fx.nextDouble() * 30 - 15, _floor - bird.up - bird.h),
          Offset(_fx.nextDouble() * 220 - 110, -30 - _fx.nextDouble() * 130),
          const Color(0xFFF4F0FF),
          2.5 + _fx.nextDouble() * 2.5,
          .4 + _fx.nextDouble() * .4));
    }
  }

  void _dust(double x, int n) {
    for (var i = 0; i < n; i++) {
      _bits.add(_Bit(
          Offset(x + _fx.nextDouble() * 30 - 15, _floor - 3),
          Offset(-40 - _fx.nextDouble() * 90, -20 - _fx.nextDouble() * 50),
          const Color(0xFFE9D8B4),
          4 + _fx.nextDouble() * 5,
          .35 + _fx.nextDouble() * .3));
    }
  }

  /// What comes next along the path.
  void _spawn() {
    const x = 1100.0;
    var long = 0.0;
    if (!ctx.older) {
      // The younger ones: logs, and a canary that flies high, to be let
      // by without jumping.
      final easy = rnd.nextDouble();
      if (easy < .6 || clock < 5) {
        things.add(JumpThing(JumpKind.log, x, 30, 30 + rnd.nextDouble() * 22));
      } else {
        things.add(
            JumpThing(JumpKind.bird, x, 36, 22, up: 118, look: 2, fly: 110));
      }
      _gap = long + speed * (.85 + rnd.nextDouble() * .9);
      return;
    }
    final roll = rnd.nextDouble();
    // Whether the lowest lane has a plank where this would begin.
    final planked = things.any((t) =>
        t.kind == JumpKind.platform && t.up == lanes[0] && t.x + t.w > x - 70);
    if (roll < .22) {
      things.add(JumpThing(JumpKind.log, x, 30, 30 + rnd.nextDouble() * 22));
    } else if (roll < .33) {
      things.add(JumpThing(JumpKind.stack, x, 34, 66));
    } else if (roll < .45 || (roll < .58 && planked)) {
      long = 95 + rnd.nextDouble() * 40;
      things.add(JumpThing(JumpKind.pond, x, long, 0));
    } else if (roll < .58) {
      // A plank over a long pond, with stars along it: the lowest lane
      // leaves room for it.
      long = 250 + rnd.nextDouble() * 110;
      things.add(JumpThing(JumpKind.pond, x + 45, long - 80, 0));
      things.add(JumpThing(JumpKind.platform, x, long, 14, up: lanes[0]));
      for (var sx = 60.0; sx < long - 40; sx += 70) {
        things.add(JumpThing(JumpKind.star, x + sx, 26, 26, up: lanes[0] + 58));
      }
      _laneGap[0] = math.max(_laneGap[0], long + 120);
    } else {
      // A bird, and no two kinds fly alike: the blue one at head height,
      // the swallow low and fast, the canary high (do not jump!), the owl
      // big and slow. They fly along any lane, the ground most of all.
      final base = const [0.0, 0.0, 74.0, 148.0, 222.0][rnd.nextInt(5)];
      final look = rnd.nextInt(4);
      // Now and then two of a kind, one behind the other (never the owl,
      // too slow to duck under twice).
      if (look != 3 && rnd.nextDouble() < .4) {
        final (w, h, up, fly) = const [
          (40.0, 26.0, 46.0, 150.0),
          (34.0, 20.0, 44.0, 330.0),
          (36.0, 22.0, 118.0, 110.0),
        ][look];
        things.add(JumpThing(JumpKind.bird, x + w + 50, w, h,
            up: base + up, look: look, fly: fly));
      }
      switch (look) {
        case 1:
          things.add(JumpThing(JumpKind.bird, x, 34, 20,
              up: base + 44, look: 1, fly: 330));
        case 2:
          things.add(JumpThing(JumpKind.bird, x, 36, 22,
              up: base + 118, look: 2, fly: 110));
        case 3:
          things.add(JumpThing(JumpKind.bird, x, 54, 36,
              up: base + 40, look: 3, fly: 50));
        default:
          things.add(JumpThing(JumpKind.bird, x, 40, 26, up: base + 46));
      }
    }
    _gap = long + speed * (.85 + rnd.nextDouble() * .9);
  }

  /// The next plank of lane [l], with stars on it: always on the top
  /// lane, often on the middle one, now and then on the lowest.
  void _plank(int l) {
    const x = 1100.0;
    // Some have a log on them to jump, and those are longer: there is room
    // to land before it.
    final logged = clock > 4 && rnd.nextDouble() < (ctx.older ? .5 : .35);
    final wide = 170 + rnd.nextDouble() * 170 + (logged ? 90 : 0);
    things.add(JumpThing(JumpKind.platform, x, wide, 14, up: lanes[l]));
    if (logged) {
      things.add(JumpThing(
          JumpKind.log, x + wide * (.55 + rnd.nextDouble() * .2), 26,
          24 + rnd.nextDouble() * 14,
          up: lanes[l]));
    }
    // And birds that fly along over the planks. The younger ones cannot
    // duck, so theirs only fly over the top lane: any lower and they would
    // be in the face of whoever rides one plank up.
    if (!logged && // no jumping and ducking at once
        clock > 5 &&
        rnd.nextDouble() < (ctx.older ? .22 : const [0.0, 0.0, .6][l])) {
      final low = ctx.older && rnd.nextBool();
      things.add(low
          ? JumpThing(JumpKind.bird, x + wide, 40, 26, up: lanes[l] + 46)
          : JumpThing(JumpKind.bird, x + wide, 36, 22,
              up: lanes[l] + 118, look: 2, fly: 110));
    }
    if (rnd.nextDouble() < const [.25, .6, 1.0][l]) {
      for (var sx = 45.0; sx < wide - 30; sx += l == 2 ? 62 : 96) {
        things.add(JumpThing(JumpKind.star, x + sx, 26, 26, up: lanes[l] + 58));
      }
    }
    _laneGap[l] = wide + 90 + rnd.nextDouble() * (200 + l * 130);
  }

  @override
  void update(double dt) {
    final v = pace;
    if (fall != JumpFall.none) {
      fallTime += dt;
      if (fallTime >= fallSeconds) fall = JumpFall.none;
      if (fall == JumpFall.trip && fallTime > .45 && fallTime < .9) {
        if (_fx.nextDouble() < dt * 30) _dust(_me + 50, 1); // sliding along
      }
    }
    duck = math.max(0, duck - dt);
    _landed += dt;
    ghosts.tick(dt, ctx.rivals);
    travelled += v * dt;
    _points += v * dt / 25;

    // What is underfoot: a plank, if the rider came down onto it.
    final before = y;
    support = 0;
    for (final t in things) {
      if (t.kind != JumpKind.platform) continue;
      if (_me > t.x - 12 &&
          _me < t.x + t.w + 12 &&
          before >= t.up - 1 &&
          t.up > support) {
        support = t.up;
      }
    }
    final wasUp = y > support + .01;
    vy -= 1500 * dt;
    y += vy * dt;
    if (y <= support) {
      y = support;
      vy = 0;
      if (wasUp) {
        _landed = 0;
        if (support == 0) _dust(_me, 4);
      }
    }

    _gap -= v * dt;
    if (_gap <= 0) _spawn();
    for (var l = 0; l < lanes.length; l++) {
      _laneGap[l] -= v * dt;
      if (_laneGap[l] <= 0) _plank(l);
    }

    final safe = fall != JumpFall.none;
    final tall = duck > 0 ? _low : _tall;
    for (final t in things) {
      t.x -= (v + (t.kind == JumpKind.bird ? t.fly : 0)) * dt;
      if ((t.hit || (t.brushed && t.kind == JumpKind.bird)) && t.tip < 1) t.tip = math.min(1, t.tip + dt * 4);
      final over = t.x < _me + 30 && t.x + t.w > _me - 30;
      switch (t.kind) {
        case JumpKind.log:
        case JumpKind.stack:
          // Coming down onto a log does nothing: only riding or jumping
          // up into it trips.
          // The same for a log reached just after landing.
          if (over && ((wasUp && vy <= 0) || _landed < .3)) t.brushed = true;
          // One on a plank is only in the way of whoever rides along that
          // plank, not of who goes by below or jumps up through it.
          final level = t.up == 0 ? y < t.h - 8 : (y - t.up).abs() < .5;
          if (!safe && !t.hit && !t.brushed && over && level) {
            t.hit = true;
            _crash(JumpFall.trip, const Color(0xFFB97B45));
          } else if (!t.hit && !t.passed && t.x + t.w < _me - 30) {
            t.passed = true;
            if (y >= t.up) _points += t.kind == JumpKind.stack ? 16 : 10;
          }
        case JumpKind.pond:
          if (!safe &&
              !t.hit &&
              y <= 0 &&
              _me > t.x + 14 &&
              _me < t.x + t.w - 14) {
            t.hit = true;
            _crash(JumpFall.splash, const Color(0xFFBFE6F2));
          } else if (!t.hit && !t.passed && t.x + t.w < _me - 30) {
            t.passed = true;
            _points += 12;
          }
        case JumpKind.bird:
          // Coming down on a bird from above sends the rider up again, and
          // the bird flies on. Only into its front or its belly does it
          // knock.
          if (!safe &&
              !t.hit &&
              !t.brushed &&
              over &&
              wasUp &&
              vy <= 0 &&
              before >= t.up &&
              y <= t.up + t.h) {
            t.brushed = t.passed = true;
            _bounce(t);
          } else if (!safe &&
              !t.hit &&
              !t.brushed &&
              over &&
              y < t.up + t.h / 2 &&
              y + tall > t.up) {
            t.hit = true;
            _crash(JumpFall.knock, const Color(0xFFF4F0FF));
          } else if (!t.hit && !t.passed && t.x + t.w < _me - 30) {
            t.passed = true;
            _points += 14;
          }
        case JumpKind.star:
          if (!t.taken && over && (y + tall / 2 - t.up).abs() < 48) {
            t.taken = true;
            _points += 20;
            add(20);
          }
        case JumpKind.platform:
          break;
      }
    }
    things.removeWhere((t) => t.x + t.w < -80);

    for (final b in _bits) {
      b.life -= dt;
      b.v += Offset(0, 620 * dt);
      b.at += b.v * dt - Offset(v * dt * .4, 0);
    }
    _bits.removeWhere((b) => b.life <= 0);
    score = _points.round();
  }

  @override
  void key(String k) {
    if (fall != JumpFall.none) return;
    if (k == ' ' || k == 'up') {
      if (grounded) {
        vy = 560;
        duck = 0;
      }
    } else if (k == 'down' && ctx.older) {
      // On the ground it ducks; in the air it comes down at once.
      if (grounded) {
        duck = .6;
      } else {
        vy = math.min(vy, -620);
      }
    }
  }

  // ---- the picture

  static Paint _p(Color c) => Paint()..color = c;
  static Paint _s(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  void _thing(Canvas c, JumpThing t) {
    switch (t.kind) {
      case JumpKind.log:
      case JumpKind.stack:
        // A log that was hit goes over, the way it was pushed.
        c.save();
        c.translate(t.x + t.w, _floor - t.up);
        c.rotate(Curves.easeOut.transform(t.tip) * math.pi / 2);
        final n = t.kind == JumpKind.stack ? 2 : 1;
        for (var i = 0; i < n; i++) {
          naiveLog(
              c,
              Rect.fromLTWH(-t.w + (i == 1 ? t.tip * 8 : 0),
                  -t.h / n * (i + 1) + (i == 1 ? 3 : 0), t.w, t.h / n),
              false);
        }
        c.restore();
      case JumpKind.pond:
        final r = Rect.fromLTWH(t.x, _floor - 7, t.w, 24);
        c.drawOval(r.inflate(4), _p(const Color(0xFF6B8E4E)));
        c.drawOval(r, _p(const Color(0xFF3B7C96)));
        c.drawOval(r.deflate(3), _p(const Color(0xFF5DA9C4)));
        for (var i = 0; i < 3; i++) {
          final x =
              r.left + r.width * (.25 + i * .25) + math.sin(clock * 2 + i) * 4;
          c.drawArc(
              Rect.fromCenter(
                  center: Offset(x, r.center.dy), width: 22, height: 7),
              math.pi,
              math.pi,
              false,
              _s(const Color(0xAAFFFFFF), 1.6));
        }
        for (final x in [r.left + 4, r.right - 6]) {
          for (var i = 0; i < 3; i++) {
            c.drawLine(
                Offset(x + i * 4, _floor + 4),
                Offset(x + i * 4 + math.sin(clock * 1.5 + i) * 2,
                    _floor - 16 - i * 5),
                _s(const Color(0xFF3F7D45), 2.2));
          }
        }
      case JumpKind.platform:
        final top = _floor - t.up;
        for (final x in [t.x + 14, t.x + t.w - 14]) {
          c.drawLine(
              Offset(x, top), Offset(x, -10), _s(const Color(0x77B98B4E), 2.5));
        }
        final r = RRect.fromRectAndRadius(
            Rect.fromLTWH(t.x, top, t.w, t.h), const Radius.circular(5));
        c.drawRRect(r.shift(const Offset(0, 4)), _p(const Color(0x55203A1C)));
        c.drawRRect(r, _p(const Color(0xFF9A6430)));
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(t.x, top, t.w, 5), const Radius.circular(5)),
            _p(const Color(0xFFD9A35B)));
        for (var x = t.x + 40; x < t.x + t.w - 10; x += 46) {
          c.drawLine(Offset(x, top + 1), Offset(x, top + t.h - 1),
              _s(const Color(0x66503C28), 1.5));
        }
        c.drawRRect(r, _s(Vint.ink, 2));
      case JumpKind.bird:
        final at = Offset(t.x + t.w / 2,
            _floor -
                t.up -
                t.h / 2 +
                math.sin(clock * 5 + t.w) * 3 +
                // It sinks for a moment under whoever jumps off it.
                (t.hit ? 0 : math.sin(t.tip * math.pi) * 18));
        final flap = math.sin(clock * (t.look == 3 ? 9 : 16)) * 13;
        final (body, wing, belly) = const [
          (Color(0xFF4C93B8), Color(0xFF2F5F7F), Color(0xFFF4F0FF)),
          (Color(0xFFD9412F), Color(0xFF8E2A20), Color(0xFFFFE9DC)),
          (Color(0xFFF2C14B), Color(0xFFC98F1E), Color(0xFFFFF6D0)),
          (Color(0xFF8A6A4A), Color(0xFF5B432C), Color(0xFFE9D8B4)),
        ][t.look.clamp(0, 3)];
        c.save();
        c.translate(at.dx, at.dy);
        if (t.hit) c.rotate(t.tip * 2.4);
        c.scale(t.w / 40, t.h / 26);
        c.drawPath(
            Path()
              ..moveTo(4, -2)
              ..lineTo(18, -4 - flap)
              ..lineTo(-6, -2)
              ..close(),
            _p(wing));
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 38, height: 20),
            _p(body));
        c.drawOval(
            Rect.fromCenter(center: const Offset(-2, 4), width: 24, height: 10),
            _p(belly));
        if (t.look == 3) {
          // The owl's ears and its big eyes.
          for (final ex in const [-15.0, -7.0]) {
            c.drawPath(
                Path()
                  ..moveTo(ex - 3, -8)
                  ..lineTo(ex, -15)
                  ..lineTo(ex + 3, -8)
                  ..close(),
                _p(wing));
            c.drawCircle(Offset(ex, -3), 4.2, _p(const Color(0xFFFFE08A)));
          }
        }
        c.drawPath(
            Path()
              ..moveTo(-18, -2)
              ..lineTo(-29, 2)
              ..lineTo(-18, 5)
              ..close(),
            _p(const Color(0xFFF2A33C)));
        c.drawPath(
            Path()
              ..moveTo(16, 0)
              ..lineTo(30, -7)
              ..lineTo(30, 6)
              ..close(),
            _p(wing));
        c.drawCircle(const Offset(-11, -3), 3.2, _p(Colors.white));
        c.drawCircle(const Offset(-12, -3), 1.6, _p(Vint.ink));
        c.restore();
      case JumpKind.star:
        if (t.taken) return;
        final at = Offset(
            t.x + t.w / 2, _floor - t.up + math.sin(clock * 4 + t.x * .02) * 4);
        c.drawPath(starPath(at, 15), _p(const Color(0xFFB9791F)));
        c.drawPath(
            starPath(at - const Offset(0, 2), 13), _p(const Color(0xFFF2C14B)));
    }
  }

  /// Where the rider is and how it is turned, standing or mid-fall:
  /// (forward, up, angle, squash).
  (double, double, double, double) get _pose {
    final t = fallTime;
    double arc(double from, double to, double high) {
      final f = ((t - from) / (to - from)).clamp(0.0, 1.0);
      return math.sin(f * math.pi) * high;
    }

    double ease(double from, double to) =>
        Curves.easeInOut.transform(((t - from) / (to - from)).clamp(0.0, 1.0));
    switch (fall) {
      case JumpFall.trip:
        // Pitched over the log, down on its face, a bounce, a slide, and
        // back onto the wheels.
        final down = ease(0, .38), up = ease(.9, 1.2);
        return (
          56 * down - 56 * up,
          arc(0, .38, 44) + arc(.38, .6, 13) + arc(.9, 1.2, 16),
          1.62 * down - 1.62 * up + arc(.38, .6, -.16),
          1
        );
      case JumpFall.knock:
        // Thrown onto its back by the bird, then up again.
        final down = ease(0, .4), up = ease(.85, 1.2);
        return (
          -34 * down + 34 * up,
          arc(0, .4, 30) + arc(.4, .58, 9) + arc(.85, 1.2, 14),
          -1.5 * down + 1.5 * up,
          1
        );
      case JumpFall.splash:
        // Wading through: low in the water and rocking.
        final f = t / fallSeconds;
        final deep = math.sin(f.clamp(0.0, 1.0) * math.pi);
        return (0, -12 * deep, math.sin(t * 16) * .13 * deep, 1);
      case JumpFall.none:
        // Wheels just down: it gives a little. Going up: it stretches.
        final give =
            _landed < .16 ? math.sin(_landed / .16 * math.pi) * .13 : 0;
        return (0, 0, -vy * .0003, 1 - give + (vy > 0 ? .05 : 0));
    }
  }

  /// The others as ghosts on the same path, never far: a little ahead of
  /// the rider if they have more points, a little behind with fewer.
  void _drawGhosts(Canvas c, double w) {
    for (final g in ghosts.all) {
      // Each a little to one side of where its points put it.
      final gx = _me + g.gap(120, 60, 60) + const [-34.0, 44, -62, 76][g.slot];
      // They hop over whatever is on the path where they are.
      var lift = 0.0;
      for (final t in things) {
        if (t.kind != JumpKind.log &&
            t.kind != JumpKind.stack &&
            t.kind != JumpKind.pond) {
          continue;
        }
        final d = (t.x + t.w / 2 - gx).abs(), reach = 80 + t.w / 2;
        if (d < reach) {
          lift = math.max(lift, (t.h + 40) * (1 - d * d / (reach * reach)));
        }
      }
      c.saveLayer(
          Rect.fromLTRB(gx - 64, _floor - lift - 96, gx + 64, _floor + 14),
          Paint()..color = Colors.white.withAlpha((115 * g.seen).round()));
      drawRider(c, g.who.look, gx, _floor - lift, .5,
          travelled / 14 + g.slot * 1.7, clock, RideMood.normal,
          style: CharStyle.naive);
      c.restore();
      // The names at two heights, so that neighbours can be read.
      label(
          c,
          g.who.name,
          Offset(gx, _floor - lift - 82 - g.slot ~/ 2 * 15),
          13,
          Vint.teams[g.who.team.clamp(0, 1)]
              .withAlpha((210 * g.seen).round()),
          font: 'Rubik',
          weight: FontWeight.w800,
          maxWidth: 110);
    }
  }

  @override
  void draw(Canvas c, double w) {
    // The countryside behind, toned down like every background, so the
    // logs and the runners stand out against it.
    paintArt('jump', c, w);
    calmLayer(c, w, () => movingFields(c, w, _floor, travelled));
    // Behind the logs: they must not hide what there is to jump.
    _drawGhosts(c, w);
    for (final t in things) {
      if (t.kind != JumpKind.bird && t.kind != JumpKind.star) _thing(c, t);
    }
    final (dx, lift, angle, squash) = _pose;
    final ground = _floor - support;
    c.drawOval(
        Rect.fromCenter(
            center: Offset(_me + dx, ground + 4),
            width: 90 - (y - support + lift) * .3,
            height: 9),
        Paint()..color = Art.dusk.withAlpha(70));
    final low = duck > 0 ? .6 : 1.0;
    // It turns about its middle, so lying down it rests on the ground.
    const mid = 34.0;
    final lying = math.sin(angle.abs().clamp(0.0, math.pi / 2));
    c.save();
    c.translate(_me + dx, _floor - y - lift - mid + lying * 14);
    c.rotate(angle);
    c.translate(0, mid);
    c.scale(1 / math.sqrt(squash * low), squash * low);
    drawRider(c, ctx.look, 0, 0, .62, travelled / 14, clock,
        fall != JumpFall.none ? RideMood.skid : RideMood.normal,
        style: CharStyle.naive);
    c.restore();
    if (fall == JumpFall.splash) {
      // The water in front of the wheels, and rings going out.
      final f = fallTime / fallSeconds;
      for (var i = 0; i < 2; i++) {
        final p = (f * 1.6 - i * .3).clamp(0.0, 1.0);
        if (p <= 0 || p >= 1) continue;
        c.drawOval(
            Rect.fromCenter(
                center: const Offset(_me, _floor + 4),
                width: 50 + p * 90,
                height: 8 + p * 12),
            _s(Colors.white.withAlpha((220 * (1 - p)).round()), 2.5));
      }
    } else if (fall != JumpFall.none && fallTime > .35) {
      // Seeing stars.
      for (var i = 0; i < 3; i++) {
        final a = clock * 7 + i * math.pi * 2 / 3;
        final head = Offset(
            _me + dx + (fall == JumpFall.trip ? 34 : -30) * lying,
            _floor - y - lift - 62 + lying * 44);
        c.drawPath(
            starPath(head + Offset(math.cos(a) * 20, math.sin(a) * 7), 6),
            _p(const Color(0xFFF2C14B)));
      }
    }
    for (final t in things) {
      if (t.kind == JumpKind.bird || t.kind == JumpKind.star) _thing(c, t);
    }
    for (final b in _bits) {
      c.drawCircle(b.at, b.size,
          _p(b.color.withAlpha((255 * (b.life * 2).clamp(0.0, 1.0)).round())));
    }
    if (ctx.older && clock < 4) {
      label(c, ctx.t('jumpkeys'), Offset(w / 2, 34), 22, Vint.ink);
    }
  }
}

/// What comes down the lanes of [DodgeMini].
enum Falls { fire, water, straw }

/// A bale of straw put across a lane. It stops the fire that comes down
/// and burns: it loses a little every second, twice as fast with two
/// flames on it, until there is none left.
class Bale {
  Bale(this.placed);

  /// Seconds of burning it can take, with a single flame.
  static const whole = 4.0;
  final double placed;
  double life = whole;

  /// The fires it has stopped that are still burning. Each needs its own
  /// water to go out.
  int flames = 0;

  /// How high the fire is drawn: it goes after [flames] little by little,
  /// so that it catches and dies down instead of coming and going at once.
  double heat = 0;
}

/// 6. Balls of fire come down the lanes: keep out of their way, pick up
/// the water, and put them out with the water pistol; or close a lane
/// with a bale of straw.
class DodgeMini extends MiniGame {
  DodgeMini(super.seed, super.ctx);

  static const lanes = 5, _meY = 372.0;
  int lane = 2;
  double _x = 2; // where the rider is drawn, catching up with [lane]
  final things = <({int lane, double y, Falls what})>[];
  double _wait = .6, hurt = 0, _points = 0;

  /// Jets of water flying up their lane, and the fires they have put out.
  final arrows = <({int lane, double y})>[];
  final booms = <({int lane, double y, double t})>[];
  double _reload = 0;
  static const _arrowSpeed = 760.0;

  /// Shots of water in the pistol: two to start with, and one more for
  /// every refill picked up, up to five. So the water has to be gone for.
  int quiver = 2;
  double _got = -9; // when the last one came

  /// Bales picked up and not used yet, and the ones across the lanes.
  int straw = 0;
  static const mostStraw = 2, _baleY = 214.0;
  final bales = <int, Bale>{};

  /// The bales that have burnt down, falling to ashes.
  final ashes = <({int lane, double t})>[];
  double _gotStraw = -9;
  static const _ashTime = 1.1;
  int _dry = 0; // things since the last water

  /// Everything goes a little slower for the small ones.
  double get _pace => ctx.older ? 1.3 : .8;

  /// What comes down next: more water than fire to begin with, and never
  /// long without any.
  Falls _next() {
    final n = rnd.nextInt(100);
    final what = things.isEmpty && clock < 2 || _dry >= 3 || n < 44
        ? Falls.water
        : n < 58
            ? Falls.straw
            : Falls.fire;
    _dry = what == Falls.water ? 0 : _dry + 1;
    return what;
  }

  /// Water on a bale that burns: one flame less.
  void _wet(int lane, Bale b) {
    b.flames--;
    booms.add((lane: lane, y: _baleY, t: clock));
  }

  void _burn(double dt) {
    bales.removeWhere((lane, b) {
      b.life -= b.flames * dt;
      b.heat += (b.flames - b.heat) * math.min(1.0, dt * 7);
      if (b.life > 0) return false;
      ashes.add((lane: lane, t: clock));
      return true;
    });
  }

  @override
  void update(double dt) {
    _x += (lane - _x) * math.min(1.0, dt * 16);
    hurt = math.max(0, hurt - dt);
    _reload = math.max(0, _reload - dt);
    booms.removeWhere((b) => clock - b.t > .6);
    ashes.removeWhere((a) => clock - a.t > _ashTime);
    _burn(dt);
    for (var i = arrows.length - 1; i >= 0; i--) {
      final a = arrows[i];
      final y = a.y - _arrowSpeed * dt;
      // The first fire in its lane that it reaches goes out in steam;
      // refills let it through.
      final hit = things.indexWhere(
          (t) =>
              t.what == Falls.fire &&
              t.lane == a.lane &&
              t.y > y - 24 &&
              t.y < a.y + 24);
      final bale = bales[a.lane];
      if (hit < 0 &&
          bale != null &&
          bale.flames > 0 &&
          y < _baleY + 24 &&
          a.y > _baleY - 24) {
        // A bale on fire: the water saves what is left of it. One that is
        // not burning lets the water by.
        _wet(a.lane, bale);
        arrows.removeAt(i);
        _points += 5;
        add(5);
      } else if (hit >= 0) {
        booms.add((lane: a.lane, y: things[hit].y, t: clock));
        things.removeAt(hit);
        arrows.removeAt(i);
        _points += 5;
        add(5);
      } else if (y < -40) {
        arrows.removeAt(i);
      } else {
        arrows[i] = (lane: a.lane, y: y);
      }
    }
    _points += 3 * dt;
    _wait -= dt;
    if (_wait <= 0) {
      _wait = math.max(.26, .54 - clock * .0025) / (ctx.older ? 1 : _pace);
      things.add((lane: rnd.nextInt(lanes), y: -30.0, what: _next()));
    }
    final v = math.min(430.0, 190 + clock * 1.8) * _pace;
    for (var i = things.length - 1; i >= 0; i--) {
      final t = things[i];
      final y = t.y + v * dt;
      final bale = bales[t.lane];
      if (bale != null && t.y < _baleY - 30 && y >= _baleY - 30) {
        if (t.what == Falls.fire) {
          // It stops there and the straw catches fire.
          bale.flames++;
          things.removeAt(i);
          _points += 5;
          add(5);
          continue;
        }
        if (t.what == Falls.water && bale.flames > 0) {
          _wet(t.lane, bale); // and the drop is spent
          things.removeAt(i);
          continue;
        }
      }
      if (t.lane == lane && y > _meY - 62 && y < _meY + 6) {
        things.removeAt(i);
        if (t.what == Falls.water) {
          if (quiver < 5) _got = clock;
          quiver = math.min(5, quiver + 1);
          _points += 10;
          add(10);
        } else if (t.what == Falls.straw) {
          if (straw < mostStraw) _gotStraw = clock;
          straw = math.min(mostStraw, straw + 1);
          _points += 5;
          add(5);
        } else {
          _points = math.max(0, _points - 30);
          hurt = .5;
          add(-30);
        }
      } else if (y > MiniGame.high + 30) {
        things.removeAt(i);
      } else {
        things[i] = (lane: t.lane, y: y, what: t.what);
      }
    }
    score = _points.round();
  }

  @override
  void key(String k) {
    if (k == 'left') lane = math.max(0, lane - 1);
    if (k == 'right') lane = math.min(lanes - 1, lane + 1);
    if (k == ' ' && _reload <= 0 && quiver > 0) {
      // An arrow up the lane, a moment before the next one is ready.
      quiver--;
      arrows.add((lane: lane, y: _meY - 40));
      _reload = .3;
    }
    if (k == 'up' && straw > 0 && !bales.containsKey(lane)) {
      // Across the lane, up ahead.
      straw--;
      bales[lane] = Bale(clock);
    }
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('dodge', c, w);
    final lw = math.min(120.0, (w - 40) / lanes);
    final x0 = (w - lw * lanes) / 2;
    double mid(num l) => x0 + (l + .5) * lw;
    farmNight(c, w, x0, clock);
    farmLanes(c, x0, lw, lanes, clock * 60);
    for (final t in things) {
      final at = Offset(mid(t.lane), t.y);
      switch (t.what) {
        case Falls.water:
          _refill(c, at, 1);
        case Falls.straw:
          _straw(c, at, 1);
        case Falls.fire:
          _fire(c, at, t.lane * 1.7);
      }
    }
    for (final a in ashes) {
      _ash(c, Offset(mid(a.lane), _baleY), lw, (clock - a.t) / _ashTime);
    }
    bales.forEach((l, b) => _barrier(c, Offset(mid(l), _baleY), lw, l, b));
    // Where a shot from here would go: a dotted line up the lane, as far
    // as the first fire, which wears a target when there is water.
    final ahead = [
      for (final t in things)
        if (t.what == Falls.fire && t.lane == lane && t.y < _meY - 40) t.y,
      if ((bales[lane]?.flames ?? 0) > 0) _baleY,
    ].fold<double?>(null, (y, t) => y == null || t > y ? t : y);
    if (quiver > 0) {
      final aim = Paint()
        ..color = const Color(0xFF2F8FD8).withAlpha(170)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      final x = mid(_x);
      for (var y = _meY - 50 - (clock * 90) % 26;
          y > (ahead ?? 0) + 30;
          y -= 26) {
        c.drawLine(Offset(x, y), Offset(x, y - 10), aim);
      }
      if (ahead != null) {
        final at = Offset(mid(lane), ahead);
        final ring = Paint()
          ..color = const Color(0xFF2F8FD8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
        c.drawCircle(at, 36 + math.sin(clock * 8) * 3, ring);
        for (final d in const [
          Offset(0, -1),
          Offset(0, 1),
          Offset(-1, 0),
          Offset(1, 0)
        ]) {
          c.drawLine(at + d * 28, at + d * 46, ring);
        }
      }
    }
    // The jets: a long drop of water going up, with its light.
    for (final a in arrows) {
      final at = Offset(mid(a.lane), a.y);
      c.drawLine(
          at + const Offset(0, 46),
          at,
          Paint()
            ..color = const Color(0xCC3D9BE9)
            ..strokeWidth = 12
            ..strokeCap = StrokeCap.round);
      c.drawLine(
          at + const Offset(-2, 36),
          at + const Offset(-2, 6),
          Paint()
            ..color = const Color(0xCCE8F7FF)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
      c.drawCircle(at, 8, Paint()..color = const Color(0xFF3D9BE9));
    }
    // A fire put out: a hiss of steam going up, and drops flying.
    for (final b in booms) {
      final f = ((clock - b.t) / .6).clamp(0.0, 1.0);
      final at = Offset(mid(b.lane), b.y);
      final fade = ((1 - f) * 255).round();
      for (var k = 0; k < 5; k++) {
        c.drawCircle(
            at + Offset((k - 2) * 12.0 * (1 + f), -f * 50 - k % 2 * 10),
            12 + f * 16,
            Paint()..color = Colors.white.withAlpha(fade * 2 ~/ 3));
      }
      for (var k = 0; k < 8; k++) {
        final ang = k * math.pi / 4 + b.lane;
        final p = at + Offset(math.cos(ang), math.sin(ang)) * (10 + f * 58);
        c.drawCircle(p, 4 * (1 - f) + 1,
            Paint()..color = const Color(0xFF3D9BE9).withAlpha(fade));
      }
    }
    c.save();
    c.translate(mid(_x), _meY + 30);
    if (hurt > 0) c.rotate(math.sin(clock * 40) * .15);
    drawRider(c, ctx.look, 0, 0, .52, clock * 6, clock,
        hurt > 0 ? RideMood.skid : RideMood.normal,
        style: CharStyle.classic);
    c.restore();
    _quiver(c, w, x0);
    _barn(c, w, x0);
  }

  /// A bale of straw [k] times its size, tied with two strings, with only
  /// [left] of it still there.
  void _straw(Canvas c, Offset at, double k,
      {double left = 1, bool faint = false}) {
    final all = Rect.fromCenter(center: at, width: 62 * k, height: 40 * k);
    final r = Rect.fromLTRB(
        all.left, all.bottom - all.height * left, all.right, all.bottom);
    final box = RRect.fromRectAndRadius(r, Radius.circular(7 * k));
    if (faint) {
      c.drawRRect(box, Paint()..color = const Color(0x33503C28));
      return;
    }
    Paint line(Color colour, double wide) => Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide * k
      ..strokeCap = StrokeCap.round;
    // It goes black as it burns.
    final char = (1 - left) * .6;
    c.drawRRect(
        box,
        Paint()
          ..color = Color.lerp(
              const Color(0xFFE9BE4B), const Color(0xFF4A3018), char)!);
    c.save();
    c.clipRRect(box);
    for (var i = 0; i < 14; i++) {
      final x = all.left + (i * 23 % 62) * k, y = all.top + (i * 17 % 40) * k;
      c.drawLine(
          Offset(x, y),
          Offset(x + 13 * k, y + (i.isEven ? 3 : -3) * k),
          line(i % 3 == 0 ? const Color(0xFFB98524) : const Color(0xFFF8DF8C),
              2));
    }
    for (final f in const [.28, .72]) {
      final x = all.left + all.width * f;
      c.drawLine(
          Offset(x, all.top), Offset(x, all.bottom), line(Vint.red, 3.5));
    }
    c.restore();
    c.drawRRect(box, line(const Color(0xFF3A2A1A), 3));
    // Loose ends at the sides.
    for (final (dx, dy) in const [(-1, .3), (-1, .7), (1, .4), (1, .8)]) {
      final p = Offset(at.dx + dx * all.width / 2, r.top + r.height * dy);
      c.drawLine(
          p, p + Offset(dx * 7.0 * k, -3 * k), line(const Color(0xFFB98524), 2.5));
    }
  }

  /// A bale across lane [l], with its flames and what is left of its life.
  void _barrier(Canvas c, Offset at, double lw, int l, Bale b) {
    final left = (b.life / Bale.whole).clamp(0.0, 1.0);
    final k = math.min(1.35, (lw - 16) / 62);
    // It drops into place.
    final fall = math.max(0.0, 1 - (clock - b.placed) * 5);
    final stand = at - Offset(0, fall * 40);
    final still = .35 + .65 * left; // how much of its height is there
    final box = Rect.fromLTRB(stand.dx - 31 * k, stand.dy + (20 - 40 * still) * k,
        stand.dx + 31 * k, stand.dy + 20 * k);
    final heat = math.min(3.0, b.heat);
    if (heat > .03) _blazeBehind(c, box, heat, l * 1.7);
    _straw(c, stand, k, left: still);
    if (left < 1) _charred(c, box, 1 - left, math.min(1.0, heat), k);
    if (heat > .03) _blazeBefore(c, box, heat, l * 1.7);
    // A face for each fire: that is how many shots of water it takes.
    final faces = math.min(3, b.flames);
    for (var i = 0; i < faces; i++) {
      final phase = l * 1.7 + i * 2.3;
      c.save();
      c.translate(
          box.center.dx + (i - (faces - 1) / 2) * 27 + math.sin(clock * 3 + phase),
          box.top - 3 + math.sin(clock * 7 + phase) * 2);
      c.scale(.72 * math.min(1.0, heat));
      _fire(c, Offset.zero, phase, glow: false);
      c.restore();
    }
    final bar = Rect.fromCenter(
        center: at + Offset(0, 20 * k + 13), width: lw * .66, height: 10);
    c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)),
        Paint()..color = const Color(0xFF3A2A1A));
    final full = bar.deflate(2);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(full.left, full.top, full.width * left, full.height),
            const Radius.circular(3)),
        Paint()
          ..color = left > .5
              ? const Color(0xFF58B14C)
              : left > .25
                  ? const Color(0xFFF2B01E)
                  : const Color(0xFFD9412F));
  }

  /// A row of [n] tongues of fire standing on [base], the ones in the
  /// middle the tallest, each swaying and stretching at its own pace.
  void _tongues(Canvas c, Rect base, int n, double tall, double phase,
      List<(Color, double)> layers) {
    final step = base.width / n;
    for (final (colour, size) in layers) {
      final p = Path();
      for (var i = 0; i < n; i++) {
        final s = phase + i * 2.4;
        final x = base.left + (i + .5) * step;
        final arch = .62 + .38 * math.sin((i + .5) / n * math.pi);
        final beat = .78 +
            .16 * math.sin(clock * 8.3 + s) +
            .1 * math.sin(clock * 14.7 + s * 1.9);
        final high = tall * arch * beat * size;
        final half = step * .85 * size;
        final sway = math.sin(clock * 5.2 + s * 1.3) * step * .45;
        final foot = base.bottom, tip = foot - high;
        p
          ..moveTo(x - half, foot)
          ..cubicTo(x - half * 1.15, foot - high * .45, x - half * .1 + sway * .2,
              foot - high * .55, x + sway, tip)
          ..cubicTo(x + half * .5 + sway * .5, foot - high * .6, x + half * 1.15,
              foot - high * .4, x + half, foot)
          ..close();
      }
      c.drawPath(p, Paint()..color = colour);
    }
  }

  /// What burns behind a bale at [box]: its light, the smoke and the tall
  /// flames.
  void _blazeBehind(Canvas c, Rect box, double heat, double phase) {
    final on = math.min(1.0, heat);
    final at = box.topCenter;
    final wide = 74 + heat * 8 + math.sin(clock * 9 + phase) * 4;
    c.drawCircle(
        at,
        wide,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFF9A3F).withAlpha((150 * on).round()),
            const Color(0x00FF9A3F)
          ]).createShader(Rect.fromCircle(center: at, radius: wide)));
    for (var i = 0; i < 5; i++) {
      final f = (clock * .55 + i / 5 + phase) % 1;
      final fade = math.min(1.0, f * 4) * (1 - f);
      c.drawCircle(
          at +
              Offset(math.sin(clock * 1.6 + i * 2.1 + phase) * 12 * (.4 + f),
                  -34 - f * 78),
          7 + f * 15,
          Paint()
            ..color = const Color(0xFFCDBBC4).withAlpha((95 * fade * on).round()));
    }
    _tongues(
        c,
        Rect.fromLTRB(box.left + 1, box.top, box.right - 1, box.top + 9),
        5,
        (38 + 11 * heat) * on,
        phase,
        const [
          (Color(0xFFD9412F), 1),
          (Color(0xFFFF8F3F), .76),
          (Color(0xFFFFD25A), .48),
        ]);
  }

  /// What burns in front of it: low flames along the top edge, and the
  /// sparks that fly off.
  void _blazeBefore(Canvas c, Rect box, double heat, double phase) {
    final on = math.min(1.0, heat);
    _tongues(
        c,
        Rect.fromLTRB(box.left + 3, box.top, box.right - 3, box.top + 11),
        7,
        (17 + 3 * heat) * on,
        phase + 4,
        const [
          (Color(0xFFFF8F3F), 1),
          (Color(0xFFFFE27A), .6),
        ]);
    final sparks = (5 + heat * 3).round();
    for (var i = 0; i < sparks; i++) {
      final own = i * .618 % 1;
      final f = (clock * (.8 + own * .6) + own * 7 + phase) % 1;
      c.drawCircle(
          Offset(
              box.left +
                  box.width * (i * .381 % 1) +
                  math.sin(clock * 4 + i * 1.7) * 9 * f,
              box.top - f * (62 + own * 34)),
          (2.6 - f * 1.6) * on,
          Paint()
            ..color = Color.lerp(
                    const Color(0xFFFFE27A), const Color(0xFFFF6A2E), f)!
                .withAlpha((255 * (1 - f) * on).round()));
    }
  }

  /// The burnt part of a bale at [box], [gone] of it from 0 to 1: black from
  /// the top down, with embers that glow while there is fire ([on]).
  void _charred(Canvas c, Rect box, double gone, double on, double k) {
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(box, Radius.circular(7 * k)));
    c.drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [Color(0xE62A1710), Color(0x002A1710)],
              stops: [gone * .45, math.min(1.0, .3 + gone)]).createShader(box));
    for (var i = 0; i < 9; i++) {
      final glow = (.5 + .5 * math.sin(clock * 6 + i * 2.6)) * on;
      final at = Offset(box.left + box.width * (.06 + i * .618 % 1 * .88),
          box.top + box.height * (.12 + i * .381 % 1 * .7 * gone));
      c.drawLine(
          at,
          at + Offset(7 * k, (i.isEven ? 2 : -2) * k),
          Paint()
            ..color = const Color(0xFFFF7A2E).withAlpha((230 * glow).round())
            ..strokeWidth = 2.4 * k
            ..strokeCap = StrokeCap.round);
    }
    c.restore();
  }

  /// A bale that has burnt down, [f] of the way from 0 to 1: a last puff of
  /// smoke, embers thrown about and a heap of ash that fades away.
  void _ash(Canvas c, Offset at, double lw, double f) {
    final k = math.min(1.35, (lw - 16) / 62);
    final floor = at + Offset(0, 18 * k);
    final fade = 1 - f;
    final low = 1 - math.pow(1 - math.min(1.0, f * 3), 2) * 1.0;
    final heap = Rect.fromCenter(
        center: floor, width: (54 + 14 * low) * k, height: (26 - 14 * low) * k);
    c.drawOval(heap,
        Paint()..color = const Color(0xFF2A1A18).withAlpha((230 * fade).round()));
    for (var i = 0; i < 6; i++) {
      c.drawCircle(
          floor +
              Offset((i - 2.5) * 10 * k + math.sin(f * 5 + i) * 5,
                  -8 - f * (46 + i % 3 * 16)),
          9 + f * 17,
          Paint()
            ..color = const Color(0xFFB9A8B0).withAlpha((120 * fade).round()));
    }
    for (var i = 0; i < 14; i++) {
      final own = i * .618 % 1;
      final far = (i / 13 - .5) * 2;
      c.drawCircle(
          floor +
              Offset(far * (14 + 44 * f) * k,
                  -(30 + own * 70) * f + 70 * f * f * (1 - own * .5)),
          2.8 - f * 1.6,
          Paint()
            ..color = Color.lerp(
                    const Color(0xFFFFD25A), const Color(0xFFD9412F), f)!
                .withAlpha((255 * fade).round()));
    }
  }

  /// The bales in store, up the right edge, and the key that puts one
  /// across the lane.
  void _barn(Canvas c, double w, double room) {
    final wide = (room - 12).clamp(64.0, 104.0);
    const tall = 178.0;
    final box =
        Rect.fromLTWH(w - 6 - wide, (MiniGame.high - tall) / 2, wide, tall);
    final k = wide / 104;
    final edge = RRect.fromRectAndRadius(box, const Radius.circular(16));
    c.drawRRect(edge, Paint()..color = const Color(0xF2FFF6E0));
    c.drawRRect(
        edge,
        Paint()
          ..color = const Color(0xFF3A2A1A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    for (var i = 0; i < mostStraw; i++) {
      final hop =
          i == straw - 1 ? math.max(0.0, 1 - (clock - _gotStraw) * 3) : 0.0;
      _straw(c, Offset(box.center.dx, box.bottom - 86 - i * 52 - hop * 10),
          .95 * k,
          faint: i >= straw);
    }
    final key = Rect.fromCenter(
        center: Offset(box.center.dx, box.bottom - 34),
        width: 48 * k,
        height: 40);
    c.drawRRect(RRect.fromRectAndRadius(key, const Radius.circular(9)),
        Paint()..color = Color(straw > 0 ? 0xFF3A2A1A : 0x553A2A1A));
    c.drawRRect(
        RRect.fromRectAndRadius(
            key.translate(0, -4).deflate(2), const Radius.circular(8)),
        Paint()..color = const Color(0xFFFFFAEE));
    // Drawn, so that it does not depend on the letters having an arrow.
    final up = key.center - const Offset(0, 4);
    c.drawPath(
        Path()
          ..moveTo(up.dx, up.dy - 11)
          ..lineTo(up.dx + 10, up.dy + 1)
          ..lineTo(up.dx + 4, up.dy + 1)
          ..lineTo(up.dx + 4, up.dy + 11)
          ..lineTo(up.dx - 4, up.dy + 11)
          ..lineTo(up.dx - 4, up.dy + 1)
          ..lineTo(up.dx - 10, up.dy + 1)
          ..close(),
        Paint()..color = Color(straw > 0 ? 0xFF3A2A1A : 0x553A2A1A));
  }

  /// A ball of fire coming down: flames that lick upwards behind it.
  void _fire(Canvas c, Offset at, double phase, {bool glow = true}) {
    if (glow) {
      c.drawCircle(
          at,
          44,
          Paint()
            ..shader = const RadialGradient(
                    colors: [Color(0x88FF8F3F), Color(0x00FF8F3F)])
                .createShader(Rect.fromCircle(center: at, radius: 44)));
    }
    for (final (colour, k) in const [
      (Color(0xFFD9412F), 1.0),
      (Color(0xFFFF8F3F), .72),
      (Color(0xFFFFE27A), .42),
    ]) {
      final r = 24 * k;
      final lick = math.sin(clock * 13 + phase) * 6 * k;
      c.drawPath(
          Path()
            ..moveTo(at.dx - r, at.dy)
            ..quadraticBezierTo(
                at.dx - r, at.dy - r * 1.5, at.dx + lick, at.dy - r * 2.5)
            ..quadraticBezierTo(at.dx + r, at.dy - r * 1.5, at.dx + r, at.dy)
            ..arcToPoint(Offset(at.dx - r, at.dy),
                radius: Radius.circular(r), clockwise: true)
            ..close(),
          Paint()..color = colour);
    }
    // An imp of a flame: two little horns and a naughty smile.
    final ink = Paint()..color = const Color(0xFF3A1226);
    for (final d in const [-1.0, 1.0]) {
      c.drawPath(
          Path()
            ..moveTo(at.dx + d * 23, at.dy - 2)
            ..quadraticBezierTo(
                at.dx + d * 32, at.dy - 8, at.dx + d * 29, at.dy - 20)
            ..quadraticBezierTo(
                at.dx + d * 22, at.dy - 15, at.dx + d * 16, at.dy - 16)
            ..close(),
          ink);
      c.drawOval(
          Rect.fromCenter(
              center: at + Offset(d * 8, -2), width: 9, height: 11),
          Paint()..color = Colors.white);
      c.drawCircle(at + Offset(d * 7, 0), 3, ink);
    }
    c.drawArc(
        Rect.fromCenter(center: at + const Offset(0, 8), width: 18, height: 12),
        .2,
        math.pi - .4,
        false,
        Paint()
          ..color = ink.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round);
  }

  /// A refill of water: a big drop with its light.
  void _refill(Canvas c, Offset at, double k, {bool faint = false}) {
    final r = 20 * k;
    final drop = Path()
      ..moveTo(at.dx, at.dy - r * 1.5)
      ..quadraticBezierTo(at.dx + r * 1.3, at.dy + r * .2, at.dx, at.dy + r)
      ..quadraticBezierTo(
          at.dx - r * 1.3, at.dy + r * .2, at.dx, at.dy - r * 1.5);
    if (faint) {
      c.drawPath(drop, Paint()..color = const Color(0x33503C28));
      return;
    }
    c.drawPath(
        drop.shift(Offset(0, 2 * k)), Paint()..color = const Color(0xFF1F5F9E));
    c.drawPath(drop, Paint()..color = const Color(0xFF3D9BE9));
    c.drawCircle(at + Offset(-r * .3, r * .1), r * .22,
        Paint()..color = const Color(0xCCFFFFFF));
  }

  /// The water in the pistol, big, half way up the left edge: five
  /// places, the full ones in blue, and the key that shoots. With none
  /// left it says how to get more: pick up a drop.
  void _quiver(Canvas c, double w, double room) {
    final wide = (room - 12).clamp(64.0, 104.0);
    const tall = 300.0;
    final box = Rect.fromLTWH(6, (MiniGame.high - tall) / 2, wide, tall);
    final k = wide / 104;
    final empty = quiver == 0;
    c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(16)),
        Paint()..color = const Color(0xF2FFF6E0));
    c.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(16)),
        Paint()
          ..color = empty && clock % .8 < .4
              ? const Color(0xFFD12F2F)
              : const Color(0xFF3A2A1A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    for (var i = 0; i < 5; i++) {
      // Filled from the bottom up, like a tank.
      final at = Offset(box.center.dx, box.bottom - 86 - i * 40.0);
      final hop = i == quiver - 1 ? math.max(0.0, 1 - (clock - _got) * 3) : 0.0;
      _refill(c, at - Offset(0, hop * 10), .82 * k, faint: i >= quiver);
    }
    // The key, or what gives one more.
    final key = Rect.fromCenter(
        center: Offset(box.center.dx, box.bottom - 34),
        width: wide - 18,
        height: 40);
    if (empty) {
      _refill(c, key.center - Offset(14 * k, -4), .6 * k);
      label(c, '+1', key.center + Offset(18 * k, 0), 26 * k,
          const Color(0xFFD12F2F));
    } else {
      c.drawRRect(RRect.fromRectAndRadius(key, const Radius.circular(9)),
          Paint()..color = const Color(0xFF3A2A1A));
      c.drawRRect(
          RRect.fromRectAndRadius(
              key.translate(0, -4).deflate(2), const Radius.circular(8)),
          Paint()..color = const Color(0xFFFFFAEE));
      label(c, ctx.t('space'), key.center - const Offset(0, 4), 16 * k,
          const Color(0xFF3A2A1A),
          maxWidth: key.width - 8);
    }
  }
}

/// 7. The letters are in a muddle: type the word they make.
class AnagramMini extends MiniGame {
  AnagramMini(super.seed, super.ctx) {
    final all = (wordLists[ctx.lang] ?? wordLists['ca']!)
        .split(RegExp(r'\s+'))
        .where((w) =>
            RegExp(ctx.older ? r'^[a-z]{5,8}$' : r'^[a-z]{4,5}$').hasMatch(w))
        .toList();
    _words = all.isEmpty ? ['casa', 'gat', 'tren'] : all;
    _next();
  }

  late final List<String> _words;
  String word = '';
  List<String> tiles = [];
  List<bool> used = [];
  int at = 0;
  double shake = 0, _age = 0;

  void _next() {
    var w = word;
    for (var i = 0; i < 8 && w == word; i++) {
      w = _words[rnd.nextInt(_words.length)];
    }
    word = w;
    tiles = word.split('');
    for (var i = 0; i < 8 && tiles.join() == word; i++) {
      tiles.shuffle(rnd);
    }
    used = List.filled(tiles.length, false);
    at = 0;
    _age = 0;
    _misses = 0;
  }

  /// After a short while the first letters show by themselves, one more
  /// every few seconds (sooner for the younger ones), and each wrong key
  /// brings the next one forward.
  int get hinted {
    final first = ctx.older ? 4.0 : 2.5, every = ctx.older ? 4.0 : 3.0;
    final t = _age + _misses * every;
    return math.min(word.length - 1, t < first ? 0 : 1 + (t - first) ~/ every);
  }

  int _misses = 0;

  /// The tile holding the next letter to type, lit once that letter is
  /// given away.
  int get _litTile {
    if (at >= hinted || at >= word.length) return -1;
    for (var i = 0; i < tiles.length; i++) {
      if (!used[i] && tiles[i] == word[at]) return i;
    }
    return -1;
  }

  @override
  void update(double dt) {
    shake = math.max(0, shake - dt);
    _age += dt;
  }

  @override
  void key(String k) {
    if (k == 'enter') {
      _next(); // skip: no points
      return;
    }
    if (!RegExp(r'^[a-z]$').hasMatch(k)) return;
    if (k != word[at]) {
      shake = .35;
      _misses++;
      add(-3);
      return;
    }
    for (var i = 0; i < tiles.length; i++) {
      if (!used[i] && tiles[i] == k) {
        used[i] = true;
        break;
      }
    }
    at++;
    if (at == word.length) {
      add(40 + 10 * word.length);
      _next();
    }
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('anagram', c, w);
    final n = tiles.length;
    // Room for the vases at the sides, where there are any.
    final size = math.min(86.0, (w - (w > 640 ? 250 : 40)) / n - 10);
    double x(int i) => w / 2 + (i - (n - 1) / 2) * (size + 10);
    for (var i = 0; i < n; i++) {
      final r = Rect.fromCenter(
          center: Offset(x(i), 165 + math.sin(clock * 2 + i) * 4),
          width: size,
          height: size);
      if (i == _litTile) {
        // The letter that goes next, glowing.
        c.drawRRect(
            RRect.fromRectAndRadius(r.inflate(7 + math.sin(clock * 7) * 2),
                const Radius.circular(12)),
            Paint()..color = Art.cream.withAlpha(200));
      }
      card(c, r, used[i] ? const Color(0xFFB9622F) : Art.black,
          radius: 8, drop: used[i] ? 1 : 5);
      label(c, tiles[i].toUpperCase(), r.center, size * .6,
          used[i] ? Art.black.withAlpha(90) : Art.terracotta);
    }
    final dx = shake > 0 ? math.sin(clock * 70) * 7 : 0.0;
    for (var i = 0; i < n; i++) {
      final at0 = Offset(x(i) + dx, 310);
      final show = i < at || i < hinted;
      c.drawLine(
          at0 + Offset(-size * .4, size * .42),
          at0 + Offset(size * .4, size * .42),
          Paint()
            ..color = shake > 0 ? Art.cream : Art.black
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round);
      if (show) {
        label(c, word[i].toUpperCase(), at0, size * .68,
            i < at ? Art.cream : Art.black.withAlpha(120));
      }
    }
    label(c, ctx.t('skip'), Offset(w / 2, 404), 20, Art.black,
        font: 'Rubik', weight: FontWeight.w600);
  }
}

/// 8. A quick question and four answers: press 1, 2, 3 or 4. The faster,
/// the more points.
class QuizMini extends MiniGame {
  QuizMini(super.seed, super.ctx) {
    bank = QuizBank(rnd, lang: ctx.lang, older: ctx.older);
    _next();
  }

  static const _time = 12.0;
  late final QuizBank bank;
  late QuizItem item;
  String question = '';
  List<String> options = [];
  int right = 0, chosen = -1;
  double left = _time, reveal = 0;
  int asked = 0; // questions so far
  int streak = 0; // right answers in a row

  void _next() {
    chosen = -1;
    left = _time;
    asked++;
    item = bank.next();
    question = item.question;
    options = item.options;
    right = item.right;
  }

  @override
  void update(double dt) {
    if (reveal > 0) {
      reveal -= dt;
      if (reveal <= 0) _next();
      return;
    }
    left -= dt;
    if (left <= 0) {
      streak = 0;
      reveal = 1.4;
    }
  }

  @override
  void key(String k) {
    if (reveal > 0) return;
    final i = ['1', '2', '3', '4'].indexOf(k);
    if (i < 0 || i >= options.length) return;
    chosen = i;
    reveal = i == right ? 1.0 : 1.5; // a moment longer to see the right one
    if (i != right) {
      streak = 0;
      return;
    }
    // The faster, the more points; and a little more for each one in a row.
    streak++;
    add(40 + (60 * left / _time).round() + 10 * math.min(streak - 1, 5));
  }

  /// Text as big as [size] that still fits in [wide] on [lines] lines.
  void _fit(Canvas c, String text, Offset at, double size, Color color,
      double wide, int lines) {
    wide = math.max(24.0, wide); // on a very narrow screen
    var s = size;
    final room = wide * lines * .92;
    final need = text.length * size * .56;
    if (need > room) s = math.max(18.0, size * room / need);
    label(c, text, at, s, color, maxWidth: wide);
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('quiz', c, w);
    final wide = math.min(w - 40, 760.0);
    final picture = item.picture;
    // A question with a drawing gets a taller card, and slimmer answers.
    final tall = picture != null;
    final q = Rect.fromLTWH((w - wide) / 2, 60, wide, tall ? 168 : 136);
    // The topic, on a little flag above the card, and the streak.
    final topic = quizTopic(item.topic, ctx.lang);
    final tag =
        Rect.fromLTWH(q.left + 18, q.top - 26, topic.length * 11.5 + 34, 34);
    card(c, tag, Art.dusk, radius: 17, edge: 0, drop: 3);
    label(c, topic, tag.center, 18, Art.cloud,
        font: 'Rubik', weight: FontWeight.w800);
    if (streak > 1) {
      final hot = Rect.fromLTWH(q.right - 118, q.top - 26, 100, 34);
      card(c, hot, Art.red, radius: 17, edge: 0, drop: 3);
      label(c, '${ctx.t('streak')} ×$streak', hot.center, 16, Colors.white,
          font: 'Rubik', weight: FontWeight.w800);
    }
    card(c, q, Art.cloud, radius: 26);
    if (picture == null) {
      _fit(c, question, q.center, 44, Art.dusk, wide - 40, 2);
    } else {
      final box = Rect.fromLTWH(q.left + 16, q.top + 10,
          math.min(wide * .42, item.wide ? 290 : 148), q.height - 22);
      picture(c, box);
      final room = q.right - box.right - 28;
      _fit(c, question, Offset(box.right + 14 + room / 2, q.center.dy), 36,
          Art.dusk, room, 3);
    }
    // The time left, as a ribbon that shortens.
    final f = (left / _time).clamp(0.0, 1.0);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(q.left, q.bottom + 12, wide, 10),
            const Radius.circular(5)),
        Paint()..color = const Color(0x33201A44));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(q.left, q.bottom + 12, wide * f, 10),
            const Radius.circular(5)),
        Paint()..color = f < .3 ? Art.red : Art.dusk);
    const colours = [Art.red, Color(0xFF2F55A4), Color(0xFFC97F0A), Art.leaf];
    final shown = reveal > 0;
    for (var i = 0; i < options.length; i++) {
      final col = i % 2, row = i ~/ 2;
      final r = Rect.fromLTWH(
          q.left + col * (wide / 2 + 6),
          q.bottom + 36 + row * (tall ? 88 : 102),
          wide / 2 - 6,
          tall ? 74 : 86);
      final good = shown && i == right;
      final fill =
          !shown || good ? colours[i] : Color.lerp(colours[i], Art.cloud, .75)!;
      // The right one hops when it shows.
      final lift = good ? math.sin(clock * 14).abs() * 5 : 0.0;
      card(c, r.shift(Offset(0, -lift)), fill,
          radius: 24, drop: shown && !good ? 1 : 5 + lift);
      final key = Rect.fromCenter(
          center: r.centerLeft + Offset(42, -lift), width: 48, height: 48);
      card(c, key, Art.cloud, radius: 24, edge: 2.5, drop: 3);
      label(c, '${i + 1}', key.center, 28, Art.dusk);
      final room = r.width - 96;
      _fit(c, options[i], Offset(r.left + 78 + room / 2, r.center.dy - lift),
          34, shown && !good ? Art.dusk.withAlpha(150) : Colors.white, room, 2);
      if (shown && i == chosen && i != right) {
        final p = Paint()
          ..color = Art.red
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round;
        c.drawLine(r.topRight + const Offset(-34, 12),
            r.topRight + const Offset(-12, 34), p);
        c.drawLine(r.topRight + const Offset(-12, 12),
            r.topRight + const Offset(-34, 34), p);
      }
    }
  }
}
