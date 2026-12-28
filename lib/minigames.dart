import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'lessons.dart';
import 'minigames_extra.dart';
import 'minigames_group.dart';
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

/// What a minigame needs to know about its player.
class MiniCtx {
  MiniCtx(
      {this.lang = 'ca',
      this.animal = 'fox',
      this.color,
      this.vehicle = 'scooter',
      this.age = 9,
      this.friends = const [],
      String Function(String)? t})
      : t = t ?? ((k) => k);
  final String lang;
  final String animal;
  final int? color;
  final String vehicle;

  /// The others in the room, for the games about them.
  final List<({String name, Look look})> friends;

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
  String _pop = '';
  double _popTime = 0;
  bool _popGood = true;

  /// The drawing is laid out 450 high; the width follows the screen.
  static const high = 450.0;

  void tick(double dt) {
    clock += dt;
    _popTime = math.max(0, _popTime - dt);
    update(dt);
  }

  void update(double dt);
  void key(String k);

  /// The mouse, on the same sheet as [draw]: 'down', 'move' with the button
  /// down, 'up', or 'hover'.
  void pointer(String kind, Offset at) {}

  double _scale = 1;

  /// The mouse at [at] on the screen area that [paint] fills.
  void touch(String kind, Offset at) => pointer(kind, at / _scale);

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
}

/// Every minigame, by its name in the texts (m_name and h_name).
final Map<String, MiniGame Function(int seed, MiniCtx ctx)> minis = {
  'rally': RallyMini.new,
  'maths': MathsMini.new,
  'rain': RainMini.new,
  'jump': JumpMini.new,
  'memory': MemoryMini.new,
  'dodge': DodgeMini.new,
  'anagram': AnagramMini.new,
  'quiz': QuizMini.new,
  ...extraMinis,
  ...groupMinis,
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
    (minis[id] ?? MathsMini.new)(seed, ctx);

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

/// 2. Sums on the blackboard: type the answer.
class MathsMini extends MiniGame {
  MathsMini(super.seed, super.ctx) {
    _next();
  }

  String question = '', answer = '', typed = '';
  int streak = 0;
  double shake = 0;

  void _next() {
    final p = sumFor(rnd, ctx.older);
    answer = p.$1;
    question = p.$2;
    typed = '';
  }

  @override
  void update(double dt) => shake = math.max(0, shake - dt);

  @override
  void key(String k) {
    if (k == 'back') {
      if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
      return;
    }
    if (!RegExp(r'^[0-9]$').hasMatch(k)) return;
    typed += k;
    if (typed.length < answer.length) return;
    if (typed == answer) {
      streak++;
      add(40 + math.min(streak, 5) * 4);
      _next();
    } else {
      streak = 0;
      shake = .4;
      typed = '';
      add(-5);
    }
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('maths', c, w);
    final dx = shake > 0 ? math.sin(clock * 70) * 8 : 0.0;
    final r = Rect.fromCenter(
        center: Offset(w / 2 + dx, 235),
        width: math.min(w - 40, 640),
        height: 270);
    papyrusSheet(c, r);
    label(c, '$question =', r.center - const Offset(0, 55), 84, Art.kohl);
    final slots = [
      for (var i = 0; i < answer.length; i++) i < typed.length ? typed[i] : '_'
    ].join(' ');
    label(c, slots, r.center + const Offset(0, 55), 84,
        shake > 0 ? Art.brick : Art.lapis);
    if (streak > 1) {
      label(c, '${ctx.t('streak')} ×$streak', Offset(w / 2, 392), 24, Art.kohl);
    }
  }
}

/// 3. Letters fall from the sky: press each one before it lands.
class RainMini extends MiniGame {
  RainMini(super.seed, super.ctx);

  static const _ground = 405.0;
  final drops = <({String ch, double x, double y, double v})>[];
  final pops = <({double x, double y, double t, bool good})>[];
  double _wait = .4;

  @override
  void update(double dt) {
    _wait -= dt;
    if (_wait <= 0) {
      _wait = math.max(.42, 1.15 - clock * .006) * (.7 + rnd.nextDouble() * .6);
      drops.add((
        ch: String.fromCharCode(97 + rnd.nextInt(26)),
        x: .06 + rnd.nextDouble() * .88,
        y: -20.0,
        v: (55 + math.min(70.0, clock * .5) + rnd.nextDouble() * 25) *
            (ctx.older ? 1.35 : 1),
      ));
    }
    for (var i = drops.length - 1; i >= 0; i--) {
      final d = drops[i];
      final y = d.y + d.v * dt;
      if (y >= _ground) {
        drops.removeAt(i);
        pops.add((x: d.x, y: _ground, t: clock, good: false));
        add(-5);
      } else {
        drops[i] = (ch: d.ch, x: d.x, y: y, v: d.v);
      }
    }
    pops.removeWhere((p) => clock - p.t > .5);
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
    add(10);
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
    for (final p in pops) {
      final f = (clock - p.t) / .5;
      c.drawCircle(
          Offset(p.x * w, p.y),
          16 + f * 30,
          Paint()
            ..color = (p.good ? Art.washi : Art.vermilion)
                .withAlpha((200 * (1 - f)).round())
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5);
    }
  }
}

/// 4. Ride and jump: space (or the up arrow) clears the logs.
class JumpMini extends MiniGame {
  JumpMini(super.seed, super.ctx);

  static const _floor = 372.0, _me = 150.0;
  final logs = <({double x, double h, bool hit})>[];
  double y = 0, vy = 0; // height above the ground
  double travelled = 0, _gap = 500, stumble = 0;
  double _points = 0;

  double get speed => ctx.older
      ? math.min(600, 320 + clock * 3)
      : math.min(520, 250 + clock * 2.4);

  @override
  void update(double dt) {
    final v = speed * (stumble > 0 ? .45 : 1);
    stumble = math.max(0, stumble - dt);
    travelled += v * dt;
    _points += v * dt / 25;
    vy -= 1500 * dt;
    y = math.max(0, y + vy * dt);
    if (y == 0) vy = 0;
    _gap -= v * dt;
    if (_gap <= 0) {
      logs.add((x: 1100.0, h: 30 + rnd.nextDouble() * 22, hit: false));
      _gap = speed * (.85 + rnd.nextDouble() * .9);
    }
    for (var i = logs.length - 1; i >= 0; i--) {
      final l = logs[i];
      final x = l.x - v * dt;
      var hit = l.hit;
      if (!hit && x < _me + 34 && x + 30 > _me - 30 && y < l.h - 8) {
        hit = true;
        stumble = .7;
        _points = math.max(0, _points - 30);
        add(-30);
      } else if (!hit && l.x + 30 >= _me - 30 && x + 30 < _me - 30) {
        _points += 10;
      }
      if (x < -60) {
        logs.removeAt(i);
      } else {
        logs[i] = (x: x, h: l.h, hit: hit);
      }
    }
    score = _points.round();
  }

  @override
  void key(String k) {
    if ((k == ' ' || k == 'up') && y == 0) vy = 560;
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('jump', c, w);
    movingFields(c, w, _floor, travelled);
    for (final l in logs) {
      final r = Rect.fromLTWH(l.x, _floor - l.h, 30, l.h);
      naiveLog(c, r, l.hit);
    }
    c.drawOval(
        Rect.fromCenter(
            center: const Offset(_me, _floor + 4),
            width: 90 - y * .3,
            height: 9),
        Paint()..color = Art.dusk.withAlpha(70));
    c.save();
    c.translate(_me, _floor - y);
    c.rotate(stumble > 0 ? math.sin(clock * 30) * .12 : -vy * .0003);
    drawRider(c, ctx.look, 0, 0, .62, travelled / 14, clock,
        stumble > 0 ? RideMood.skid : RideMood.normal,
        style: CharStyle.naive);
    c.restore();
  }
}

/// 5. Watch the arrows light up, then repeat them in order.
class MemoryMini extends MiniGame {
  MemoryMini(super.seed, super.ctx) {
    _new(_least);
  }

  int get _least => ctx.older ? 4 : 3;
  double get _step => ctx.older ? .5 : .62;

  static const _keys = ['up', 'left', 'down', 'right'];
  List<int> seq = [];
  int shown = 0; // how many have lit so far
  int at = 0; // how many the player has repeated
  double _t = 0;
  bool watching = true;
  double wrong = 0;
  int lit = -1;
  double _litTime = 0;

  void _new(int length) {
    seq = [for (var i = 0; i < length; i++) rnd.nextInt(4)];
    _watch();
  }

  void _watch() {
    watching = true;
    shown = at = 0;
    _t = -.6;
  }

  @override
  void update(double dt) {
    _litTime = math.max(0, _litTime - dt);
    if (wrong > 0) {
      wrong -= dt;
      if (wrong <= 0) _new(math.max(_least, seq.length - 1));
      return;
    }
    if (!watching) return;
    _t += dt;
    final step = _step;
    shown = (_t / step).floor().clamp(0, seq.length);
    if (_t >= seq.length * step) watching = false;
  }

  /// The pad that is lit right now, or -1.
  int get glowing {
    if (_litTime > 0) return lit;
    if (!watching || _t < 0 || wrong > 0) return -1;
    final i = (_t / _step).floor();
    return i < seq.length && (_t / _step - i) < .72 ? seq[i] : -1;
  }

  @override
  void key(String k) {
    final i = _keys.indexOf(k);
    if (i < 0 || watching || wrong > 0) return;
    lit = i;
    _litTime = .18;
    if (seq[at] != i) {
      wrong = .9;
      return;
    }
    at++;
    if (at == seq.length) {
      add(15 * seq.length);
      seq.add(rnd.nextInt(4));
      _watch();
    }
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('memory', c, w);
    final mid = Offset(w / 2, 250);
    final colours = [Art.tiles[3], Art.tiles[0], Art.tiles[2], Art.tiles[4]];
    const places = [
      Offset(0, -92),
      Offset(-104, 0),
      Offset(0, 92),
      Offset(104, 0)
    ];
    for (var i = 0; i < 4; i++) {
      final on = glowing == i;
      final r = Rect.fromCenter(center: mid + places[i], width: 92, height: 84);
      card(c, on ? r.shift(const Offset(0, 4)) : r,
          on ? colours[i] : Color.lerp(colours[i], Art.plaster, .62)!,
          drop: on ? 1 : 5);
      c.save();
      c.translate(r.center.dx, r.center.dy + (on ? 4 : 0));
      c.rotate([0, -math.pi / 2, math.pi, math.pi / 2][i].toDouble());
      c.drawPath(
          Path()
            ..moveTo(0, -24)
            ..lineTo(22, 4)
            ..lineTo(9, 4)
            ..lineTo(9, 24)
            ..lineTo(-9, 24)
            ..lineTo(-9, 4)
            ..lineTo(-22, 4)
            ..close(),
          Paint()..color = on ? Colors.white : Art.navy);
      c.restore();
    }
    final say = wrong > 0
        ? ctx.t('oops')
        : watching
            ? ctx.t('watch')
            : ctx.t('repeat');
    label(c, say, Offset(w / 2, 52), 36, wrong > 0 ? Art.tiles[3] : Art.navy);
    // One dot for each arrow of the sequence.
    for (var i = 0; i < seq.length; i++) {
      final done = watching ? i < shown : i < at;
      c.drawCircle(Offset(w / 2 + (i - (seq.length - 1) / 2) * 22, 92), 7,
          Paint()..color = done ? Art.tiles[4] : Art.navy.withAlpha(60));
    }
  }
}

/// 6. Catch the stars and keep away from the ink blots.
class DodgeMini extends MiniGame {
  DodgeMini(super.seed, super.ctx);

  static const lanes = 5, _meY = 372.0;
  int lane = 2;
  double _x = 2; // where the rider is drawn, catching up with [lane]
  final things = <({int lane, double y, bool star})>[];
  double _wait = .6, hurt = 0, _points = 0;

  @override
  void update(double dt) {
    _x += (lane - _x) * math.min(1.0, dt * 16);
    hurt = math.max(0, hurt - dt);
    _points += 3 * dt;
    _wait -= dt;
    if (_wait <= 0) {
      _wait = math.max(.28, .62 - clock * .0025);
      things
          .add((lane: rnd.nextInt(lanes), y: -30.0, star: rnd.nextInt(10) < 4));
    }
    final v = math.min(430.0, 190 + clock * 1.8) * (ctx.older ? 1.3 : 1);
    for (var i = things.length - 1; i >= 0; i--) {
      final t = things[i];
      final y = t.y + v * dt;
      if (t.lane == lane && y > _meY - 62 && y < _meY + 6) {
        things.removeAt(i);
        if (t.star) {
          _points += 15;
          add(15);
        } else {
          _points = math.max(0, _points - 30);
          hurt = .5;
          add(-30);
        }
      } else if (y > MiniGame.high + 30) {
        things.removeAt(i);
      } else {
        things[i] = (lane: t.lane, y: y, star: t.star);
      }
    }
    score = _points.round();
  }

  @override
  void key(String k) {
    if (k == 'left') lane = math.max(0, lane - 1);
    if (k == 'right') lane = math.min(lanes - 1, lane + 1);
  }

  @override
  void draw(Canvas c, double w) {
    paintArt('dodge', c, w);
    final lw = math.min(120.0, (w - 40) / lanes);
    final x0 = (w - lw * lanes) / 2;
    double mid(num l) => x0 + (l + .5) * lw;
    wovenLanes(c, x0, lw, lanes, clock * 60);
    for (final t in things) {
      final at = Offset(mid(t.lane), t.y);
      t.star ? sunCoin(c, at, clock) : thornStone(c, at);
    }
    c.save();
    c.translate(mid(_x), _meY + 30);
    if (hurt > 0) c.rotate(math.sin(clock * 40) * .15);
    drawRider(c, ctx.look, 0, 0, .52, clock * 6, clock,
        hurt > 0 ? RideMood.skid : RideMood.normal,
        style: CharStyle.inca);
    c.restore();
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
  }

  /// After a while the first letters show by themselves.
  int get hinted => math.min(word.length - 1, (_age / 9).floor());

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
