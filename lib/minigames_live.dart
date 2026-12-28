import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'group.dart';
import 'minigames.dart';
import 'minigames_group.dart';
import 'painter.dart';
import 'party.dart';
import 'settings.dart';
import 'strings.dart';
import 'words.dart';

/// Two minigames where everyone runs at once and sees the others: a typing
/// race along the same road, and an obstacle course that runs into the
/// screen. Each player moves on their own page and tells the teacher's page
/// how far they have got; it tells everyone where the others are.
final Map<String, MiniGame Function(int seed, MiniCtx ctx)> liveMinis = {
  'race': RaceMini.new,
  'course': CourseMini.new,
};

final Map<String, GroupRules Function(int seed, PartyState party)> liveRules = {
  'race': RaceRules.new,
  'course': CourseRules.new,
};

// ------------------------------------------------------------------- rules

/// How far each player has got. A page says where its player is ('x'); the
/// rules believe it only as far as anyone could have gone in that time.
class ProgressRules extends GroupRules {
  ProgressRules(super.seed, super.party,
      {required this.most, required this.worth});

  /// The most anyone can advance in a second, and the points for each unit.
  final double most, worth;
  final where = <String, double>{};

  @override
  void tick(double dt) {}

  @override
  void move(Member who, Map<String, dynamic> m) {
    final x = m['x'];
    if (x is! num || !x.isFinite) return;
    final was = where[who.id] ?? 0;
    if (x <= was) return;
    final got = allow(who, most, most * 6, (x - was).ceil());
    if (got <= 0) return;
    final now = math.min(x.toDouble(), was + got);
    where[who.id] = now;
    final points = (now * worth).round();
    if (points != who.pts) add(who, points - who.pts);
    dirty = true;
  }

  @override
  Map<String, dynamic> view() => {
        'p': {
          for (final e in where.entries) e.key: (e.value * 10).round() / 10
        },
      };
}

/// The race: letters typed.
class RaceRules extends ProgressRules {
  RaceRules(int seed, PartyState party)
      : super(seed, party, most: 14, worth: 8);
}

/// The obstacle course: metres run.
class CourseRules extends ProgressRules {
  CourseRules(int seed, PartyState party)
      : super(seed, party, most: 34, worth: 1.1);
}

// ------------------------------------------------------------ shared pieces

/// Where another player is, as this page last heard, and how fast they
/// were going: in between, the page guesses.
class _Seen {
  double told = 0, at = 0, speed = 0, shown = 0;
}

/// Follows the others between one message and the next.
mixin _Others on GroupMini {
  final seen = <String, _Seen>{};

  /// How far this player has got: what the others are measured against.
  double get mine;

  /// The fastest anyone can go, to keep a guess from running away.
  double get topSpeed;

  @override
  void hear(Map<String, dynamic> view, PartyState s) {
    party = s;
    v = view;
    // No "+N" jumping about: the points follow the distance, all the time.
    score = s.members[me]?.pts ?? score;
    final p = view['p'];
    if (p is! Map) return;
    seen.removeWhere((id, _) => s.members[id]?.on != true);
    for (final m in s.members.values) {
      if (m.id == me || !m.on) continue;
      final x = (p[m.id] as num?)?.toDouble() ?? 0;
      final o = seen.putIfAbsent(m.id, () => _Seen()..shown = x);
      if (x != o.told) {
        final v = ((x - o.told) / math.max(.3, clock - o.at))
            .clamp(0.0, topSpeed)
            .toDouble();
        o.speed = o.at == 0 ? 0 : o.speed * .4 + v * .6;
        o.told = x;
        o.at = clock;
      }
    }
  }

  void follow(double dt) {
    for (final o in seen.values) {
      final guess = o.told + o.speed * math.min(clock - o.at, 2.5);
      o.shown += (guess - o.shown) * math.min(1.0, dt * 4);
    }
  }

  /// Everyone here, best first: (id, how far).
  List<(String, double)> get order => [
        (me, mine),
        for (final e in seen.entries) (e.key, e.value.shown),
      ]..sort((a, b) => b.$2.compareTo(a.$2));

  /// Who is ahead: the first few and, if further back, this player.
  void ranking(Canvas c, double x, double y) {
    final all = order;
    final at = all.indexWhere((e) => e.$1 == me);
    final rows = [
      for (var i = 0; i < math.min(4, all.length); i++) i,
      if (at >= 4) at,
    ];
    var line = 0;
    for (final i in rows) {
      final m = party?.members[all[i].$1];
      final r = Rect.fromLTWH(x, y + line * 30, 178, 26);
      c.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(13)),
          Paint()
            ..color =
                i == at ? const Color(0xF2FFD27A) : const Color(0xCCFFF8E7));
      c.drawCircle(r.centerLeft + const Offset(14, 0), 8,
          Paint()..color = Vint.teams[(m?.team ?? 0).clamp(0, 1)]);
      final name = m?.name ?? '?';
      final tp = TextPainter(
        text: TextSpan(
            text:
                '${i + 1}. ${name.length > 12 ? '${name.substring(0, 11)}…' : name}',
            style: const TextStyle(
                fontFamily: 'Rubik',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Vint.ink)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 146);
      tp.paint(c, Offset(r.left + 28, r.center.dy - tp.height / 2));
      line++;
    }
  }
}

// -------------------------------------------------------------------- race

/// The race, all on one road: type the words to ride, and watch the others
/// ride beside you.
class RaceMini extends GroupMini with _Others {
  RaceMini(super.seed, super.ctx) {
    final s = Settings(uiLang: ctx.lang)
      ..wordLang = wordLists.containsKey(ctx.lang) ? ctx.lang : 'ca'
      ..wordLength = ctx.older ? 0 : 4
      ..animal = ctx.animal
      ..color = ctx.color
      ..vehicle = ctx.vehicle;
    game = Game(s, random: rnd)
      ..startOnline()
      ..tick(3.1); // the countdown already happened
    game.others = _riders.values;
  }

  late final Game game;
  final _riders = <String, Rider>{};
  double _told = 0, _since = 0;

  @override
  double get mine => game.target;
  @override
  double get topSpeed => 14;

  @override
  void step(double dt) {
    game.tick(dt);
    follow(dt);
    _riders.removeWhere((id, _) => !seen.containsKey(id));
    for (final e in seen.entries) {
      final m = party?.members[e.key];
      if (m == null) continue;
      _riders
          .putIfAbsent(
              e.key,
              () => Rider(m.id, m.name, m.look)
                ..color = m.color
                ..vehicle = m.ride)
          .pos = e.value.shown;
    }
    _since += dt;
    if (_since >= .4 && game.target - _told >= .5) {
      _since = 0;
      _told = game.target;
      send({'x': game.target});
    }
  }

  @override
  void finish() {
    if (game.target > _told) send({'x': game.target});
  }

  @override
  void key(String k) => k == 'enter' ? game.fireRocket() : game.press(k);

  @override
  void scene(Canvas c, double w) {}

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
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
    card(c, box, Vint.paperLight);
    tp.paint(c, box.center - Offset(tp.width / 2, tp.height / 2));
    label(c, game.nextWord, Offset(w / 2, 214), 22, Palette.cream,
        font: 'Rubik', weight: FontWeight.w600);
    if (game.hasRocket) {
      label(c, ctx.t('rocketkey'), Offset(w / 2, 250), 24, Palette.sun);
    } else if (game.turboReady) {
      label(c, ctx.t('turbokey'), Offset(w / 2, 250), 24, Palette.sun);
    } else if (game.flashTime > 0 && game.flash.isNotEmpty) {
      label(c, strings[ctx.lang]?[game.flash] ?? '', Offset(w / 2, 250), 24,
          Palette.sun);
    }
    ranking(c, 12, 12);
  }
}

// ------------------------------------------------------------------ course

/// What stands in the way: a block on some lanes, a low wall or a hole
/// right across (jump), a high bar (duck), a swinging ball (pick the lane
/// it is not in), or a star to pick up.
enum Hurdle { block, wall, bar, hole, swing, star }

class Thing {
  Thing(this.z, this.kind, {this.lanes = 7, this.phase = 0});
  final double z; // metres from the start
  final Hurdle kind;
  final int lanes; // which of the three lanes: bits 1, 2 and 4
  final double phase;
  bool done = false, taken = false;
}

/// The obstacle course: you run into the screen along a track in the sky.
/// Arrows change lane, space jumps, the down arrow ducks.
class CourseMini extends GroupMini with _Others {
  CourseMini(super.seed, super.ctx);

  static const lanes = [-1.6, 0.0, 1.6];
  static const _holeLong = 3.0, _rope = 3.5, _pivot = 4.2;

  double dist = 0, bonus = 0;
  int lane = 1;
  double x = 0; // where the runner is across the track, catching up
  double y = 0, vy = 0; // height above the track
  double duck = 0, stumble = 0;
  int hits = 0, stars = 0;
  final things = <Thing>[];
  double _made = 26; // the course is laid as far as here
  double _told = 0, _since = 0;

  @override
  double get mine => dist + bonus;
  @override
  double get topSpeed => 30;

  double get speed {
    final top = ctx.older ? 22.0 : 18.0;
    final v = math.min(top, (ctx.older ? 11.0 : 9.0) + dist * .006);
    return stumble > 0 ? v * .42 : v;
  }

  /// Where the ball of a swing is across the track, now or [ahead]
  /// seconds from now.
  double swingX(Thing t, [double ahead = 0]) =>
      _rope * math.sin(.62 * math.sin(t.phase + (clock + ahead) * 2.1));

  /// Lays more of the course, the same for everyone.
  void _lay() {
    while (_made < dist + 110) {
      final gap = math.max(ctx.older ? 8.5 : 10.0, 17 - _made * .006);
      _made += gap + rnd.nextDouble() * 5;
      final roll = rnd.nextInt(100);
      if (roll < 28) {
        // One or two lanes blocked: there is always a way round.
        final free = rnd.nextInt(3);
        final two = rnd.nextBool();
        things.add(Thing(_made, Hurdle.block,
            lanes: two ? 7 ^ (1 << free) : 1 << rnd.nextInt(3)));
      } else if (roll < 44) {
        things.add(Thing(_made, Hurdle.wall));
      } else if (roll < 60) {
        things.add(Thing(_made, Hurdle.bar));
      } else if (roll < 76) {
        things.add(Thing(_made, Hurdle.hole));
        _made += _holeLong;
      } else {
        things.add(
            Thing(_made, Hurdle.swing, phase: rnd.nextDouble() * math.pi * 2));
      }
      // Stars in between, to tempt you from the easy lane.
      if (rnd.nextInt(3) > 0) {
        final l = rnd.nextInt(3);
        for (var i = 0; i < 3; i++) {
          things.add(Thing(_made + 3.5 + i * 1.6, Hurdle.star, lanes: 1 << l));
        }
      }
    }
  }

  int get _myLane {
    var best = 0;
    for (var i = 1; i < 3; i++) {
      if ((x - lanes[i]).abs() < (x - lanes[best]).abs()) best = i;
    }
    return best;
  }

  void _hit() {
    hits++;
    stumble = 1.0;
    vy = 0;
  }

  bool _crash(Thing t) {
    switch (t.kind) {
      case Hurdle.block:
        return t.lanes & (1 << _myLane) != 0 && y < .75;
      case Hurdle.wall:
        return y < .5;
      case Hurdle.bar:
        return duck <= 0;
      case Hurdle.hole:
        // In the air, and for long enough to land on the far side.
        final air =
            y <= 0 && vy <= 0 ? 0.0 : (vy + math.sqrt(vy * vy + 36 * y)) / 18;
        return air * speed < _holeLong * .85;
      case Hurdle.swing:
        return (swingX(t) - x).abs() < .85;
      case Hurdle.star:
        return false;
    }
  }

  @override
  void step(double dt) {
    follow(dt);
    _lay();
    stumble = math.max(0, stumble - dt);
    duck = math.max(0, duck - dt);
    dist += speed * dt;
    x += (lanes[lane] - x) * math.min(1.0, dt * 13);
    vy -= 18 * dt;
    y = math.max(0, y + vy * dt);
    if (y == 0) vy = 0;
    for (final t in things) {
      if (t.done || t.z - dist > .25) continue;
      t.done = true;
      if (t.kind == Hurdle.star) {
        if (t.lanes & (1 << _myLane) != 0 && y < 1.3) {
          t.taken = true;
          stars++;
          bonus += 5;
        }
      } else if (stumble <= 0 && _crash(t)) {
        _hit();
      }
    }
    things.removeWhere((t) => t.z < dist - 8);
    _since += dt;
    if (_since >= .5 && mine - _told >= 1) {
      _since = 0;
      _told = mine;
      send({'x': mine});
    }
  }

  @override
  void finish() {
    if (mine > _told) send({'x': mine});
  }

  @override
  void key(String k) {
    if (k == 'left') lane = math.max(0, lane - 1);
    if (k == 'right') lane = math.min(2, lane + 1);
    if ((k == ' ' || k == 'up') && y == 0) {
      vy = 6.6;
      duck = 0;
    }
    if (k == 'down') {
      duck = .7;
      if (y > 0) vy = math.min(vy, -9); // come down fast
    }
  }

  // ---- drawing: a track seen from behind the runner

  static const _horizon = 150.0, _unit = 96.0, _eye = 2.55, _lens = 7.0;
  static const _half = 2.7; // half the width of the track

  double _w = 800;

  double _s(double z) => _lens / (_lens + math.max(-3.0, z));

  /// A point [x] across, [h] up and [z] metres ahead, on the screen.
  Offset _at(double xw, double h, double z) {
    final s = _s(z);
    return Offset(
        _w / 2 + (xw - x * .5) * _unit * s, _horizon + (_eye - h) * _unit * s);
  }

  Path _quad(Offset a, Offset b, Offset c2, Offset d) => Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c2.dx, c2.dy)
    ..lineTo(d.dx, d.dy)
    ..close();

  /// A box on the track, from [x0] to [x1] across and [h] tall, [deep] long.
  void _box(Canvas c, double x0, double x1, double z, double h, double deep,
      Color front, Color top) {
    c.drawPath(
        _quad(_at(x0, h, z), _at(x1, h, z), _at(x1, h, z + deep),
            _at(x0, h, z + deep)),
        Paint()..color = top);
    c.drawPath(
        _quad(_at(x0, 0, z), _at(x1, 0, z), _at(x1, h, z), _at(x0, h, z)),
        Paint()..color = front);
    c.drawPath(
        _quad(_at(x0, 0, z), _at(x1, 0, z), _at(x1, h, z), _at(x0, h, z)),
        Paint()
          ..color = const Color(0xFF201A44)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = math.max(1, 3 * _s(z)));
  }

  bool _overHole(double z) => things
      .any((t) => t.kind == Hurdle.hole && z >= t.z && z < t.z + _holeLong);

  void _thing(Canvas c, Thing t) {
    final z = t.z - dist;
    final s = _s(z);
    switch (t.kind) {
      case Hurdle.block:
        for (var l = 0; l < 3; l++) {
          if (t.lanes & (1 << l) == 0) continue;
          _box(c, lanes[l] - .72, lanes[l] + .72, z, .85, .9,
              const Color(0xFFE2457D), const Color(0xFFFF8FB1));
          // A warning stripe.
          c.drawPath(
              _quad(_at(lanes[l] - .72, .5, z), _at(lanes[l] + .72, .5, z),
                  _at(lanes[l] + .72, .3, z), _at(lanes[l] - .72, .3, z)),
              Paint()..color = const Color(0xFFFFF3E4));
        }
      case Hurdle.wall:
        _box(c, -_half, _half, z, .55, .5, const Color(0xFFF0B429),
            const Color(0xFFFFE08A));
        for (var i = 0; i < 9; i++) {
          final a = -_half + i * .6;
          c.drawPath(
              _quad(_at(a, 0, z), _at(a + .3, 0, z), _at(a + .6, .55, z),
                  _at(a + .3, .55, z)),
              Paint()..color = const Color(0xFF201A44));
        }
      case Hurdle.bar:
        final post = Paint()
          ..color = const Color(0xFF201A44)
          ..strokeWidth = math.max(2, 14 * s)
          ..strokeCap = StrokeCap.round;
        c.drawLine(_at(-_half, 0, z), _at(-_half, 2.1, z), post);
        c.drawLine(_at(_half, 0, z), _at(_half, 2.1, z), post);
        c.drawPath(
            _quad(_at(-_half, 2.0, z), _at(_half, 2.0, z), _at(_half, 1.15, z),
                _at(-_half, 1.15, z)),
            Paint()..color = const Color(0xFF3565C9));
        for (var i = 0; i < 6; i++) {
          final a = -_half + .2 + i * .9;
          c.drawPath(
              _quad(_at(a, 1.85, z), _at(a + .45, 1.85, z),
                  _at(a + .45, 1.3, z), _at(a, 1.3, z)),
              Paint()..color = const Color(0xFFBFD4FF));
        }
      case Hurdle.hole:
        break; // the track itself is missing there
      case Hurdle.swing:
        final frame = Paint()
          ..color = const Color(0xFF6B4A2A)
          ..strokeWidth = math.max(2, 16 * s)
          ..strokeCap = StrokeCap.round;
        c.drawLine(_at(-_half - .2, 0, z), _at(-_half - .2, _pivot, z), frame);
        c.drawLine(_at(_half + .2, 0, z), _at(_half + .2, _pivot, z), frame);
        c.drawLine(
            _at(-_half - .2, _pivot, z), _at(_half + .2, _pivot, z), frame);
        final a = .62 * math.sin(t.phase + clock * 2.1);
        final ball = _at(_rope * math.sin(a), _pivot - _rope * math.cos(a), z);
        c.drawLine(
            _at(0, _pivot, z),
            ball,
            Paint()
              ..color = const Color(0xFF201A44)
              ..strokeWidth = math.max(1.5, 6 * s));
        // Its shadow on the track tells where it is across.
        c.drawOval(
            Rect.fromCenter(
                center: _at(_rope * math.sin(a), 0, z),
                width: 150 * s,
                height: 26 * s),
            Paint()..color = const Color(0x55201A44));
        c.drawCircle(ball, 72 * s, Paint()..color = const Color(0xFF201A44));
        c.drawCircle(ball, 64 * s, Paint()..color = const Color(0xFF7B4FD6));
        c.drawCircle(ball - Offset(20 * s, 22 * s), 16 * s,
            Paint()..color = const Color(0x88FFFFFF));
      case Hurdle.star:
        if (t.taken) break;
        for (var l = 0; l < 3; l++) {
          if (t.lanes & (1 << l) == 0) continue;
          final at = _at(lanes[l], .7 + math.sin(clock * 5 + t.z) * .1, z);
          c.save();
          c.translate(at.dx, at.dy);
          c.scale(math.cos(clock * 4 + t.z).abs() * .7 + .3, 1);
          c.drawPath(starPath(Offset.zero, 34 * s),
              Paint()..color = const Color(0xFF201A44));
          c.drawPath(starPath(Offset.zero, 28 * s),
              Paint()..color = const Color(0xFFFFD27A));
          c.restore();
        }
    }
  }

  /// A runner seen from behind, feet at [feet], [s] pixels to the metre.
  void _runner(Canvas c, Offset feet, double s, Look look,
      {double alpha = 1, double duck = 0, double step = 0, bool hurt = false}) {
    Paint fill(Color color) => Paint()
      ..color = (hurt ? Color.lerp(color, const Color(0xFFE0483A), .5)! : color)
          .withAlpha((255 * alpha).round());
    final squat = duck > 0 ? .5 : 1.0;
    final body = .7 * squat, legs = .42 * squat;
    // Legs, one forward and one back.
    for (final (dx, lift) in [
      (-.14, math.max(0.0, step)),
      (.14, math.max(0.0, -step))
    ]) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(feet.dx + (dx - .09) * s,
                  feet.dy - (legs + lift * .16) * s, .18 * s, legs * s),
              Radius.circular(.08 * s)),
          fill(const Color(0xFF2B2440)));
    }
    final top = feet.dy - (legs + body) * s;
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(feet.dx - .3 * s, top, .6 * s, (body + .05) * s),
            Radius.circular(.2 * s)),
        fill(look.scooter));
    // A scarf, blowing back.
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(feet.dx - .32 * s, top - .02 * s, .64 * s, .14 * s),
            Radius.circular(.07 * s)),
        fill(const Color(0xFFE0483A)));
    final head = Offset(feet.dx, top - .22 * s);
    for (final dx in [-.2, .2]) {
      c.drawCircle(head + Offset(dx * s, -.22 * s), .11 * s, fill(look.fur));
    }
    c.drawCircle(head, .28 * s, fill(look.fur));
  }

  @override
  void scene(Canvas c, double w) {}

  @override
  void draw(Canvas c, double w) {
    _w = w;
    const h = MiniGame.high;
    // The sky, the sun, and a sea of clouds far below.
    final all = Rect.fromLTWH(0, 0, w, h);
    c.drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3D8FE0), Color(0xFFA9DDF7), Color(0xFFFFF3D6)],
            stops: [0, .34, .62],
          ).createShader(all));
    c.drawCircle(
        Offset(w * .8, 62), 34, Paint()..color = const Color(0xFFFFE08A));
    c.drawCircle(
        Offset(w * .8, 62), 46, Paint()..color = const Color(0x44FFE08A));
    for (var i = 0; i < 9; i++) {
      final cx = ((i * 197.0 - dist * (3 + i % 3)) % (w + 240)) - 120;
      final cy = _horizon + 30 + (i % 4) * 62.0;
      final r = 26.0 + (i % 3) * 16 + cy * .05;
      for (final (dx, k) in const [(-1.1, .7), (0.0, 1.0), (1.1, .75)]) {
        c.drawCircle(Offset(cx + dx * r, cy), r * k,
            Paint()..color = const Color(0xDDFFFFFF));
      }
    }

    // The track, in bands that roll towards you, missing where the holes
    // are; its rails; its lane lines.
    final first = (dist - 3).floorToDouble();
    for (var zw = first + 86; zw >= first; zw -= 1) {
      if (_overHole(zw + .5)) continue;
      final z0 = zw - dist, z1 = z0 + 1.02;
      if (z1 < -2.6) continue;
      final band = (zw ~/ 4).isEven;
      c.drawPath(
          _quad(_at(-_half, 0, z0), _at(_half, 0, z0), _at(_half, 0, z1),
              _at(-_half, 0, z1)),
          Paint()
            ..color = band ? const Color(0xFF2FB5A0) : const Color(0xFF27A08D));
      for (final side in [-1.0, 1.0]) {
        c.drawPath(
            _quad(_at(side * _half, 0, z0), _at(side * (_half + .28), 0, z0),
                _at(side * (_half + .28), 0, z1), _at(side * _half, 0, z1)),
            Paint()
              ..color = zw.toInt().isEven
                  ? const Color(0xFFE0483A)
                  : const Color(0xFFFFF3E4));
      }
      if (zw.toInt() % 3 != 0) {
        for (final lx in [-.8, .8]) {
          c.drawPath(
              _quad(_at(lx - .04, 0, z0), _at(lx + .04, 0, z0),
                  _at(lx + .04, 0, z1), _at(lx - .04, 0, z1)),
              Paint()..color = const Color(0x88FFFFFF));
        }
      }
      // The front edge of the track where a hole begins behind it.
      if (_overHole(zw - .5)) {
        c.drawPath(
            _quad(_at(-_half, 0, z0), _at(_half, 0, z0), _at(_half, -.5, z0),
                _at(-_half, -.5, z0)),
            Paint()..color = const Color(0xFF1B7A6C));
      }
    }
    // Flags along the sides, to feel the speed.
    for (var zw = (dist / 8).floorToDouble() * 8 + 72; zw > dist - 2; zw -= 8) {
      final z = zw - dist;
      for (final side in [-1.0, 1.0]) {
        final foot = _at(side * (_half + .6), 0, z);
        final top = _at(side * (_half + .6), 2.6, z);
        c.drawLine(
            foot,
            top,
            Paint()
              ..color = const Color(0xFF6B4A2A)
              ..strokeWidth = math.max(1.5, 8 * _s(z)));
        c.drawPath(
            Path()
              ..moveTo(top.dx, top.dy)
              ..lineTo(top.dx - side * 70 * _s(z), top.dy + 22 * _s(z))
              ..lineTo(top.dx, top.dy + 44 * _s(z))
              ..close(),
            Paint()
              ..color = (zw ~/ 8).isEven
                  ? const Color(0xFFE2457D)
                  : const Color(0xFFF0B429));
      }
    }

    // Everything on the track, the furthest first; the other runners
    // among it, as ghosts; then this runner; then what is already behind.
    final ahead = things.where((t) => t.z - dist > .3).toList()
      ..sort((a, b) => b.z.compareTo(a.z));
    final ghosts = [
      for (final e in seen.entries)
        if (e.value.shown - mine > -3 && e.value.shown - mine < 60)
          (e.key, e.value.shown - mine)
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    var g = 0;
    void ghostsBefore(double z) {
      while (g < ghosts.length && ghosts[g].$2 >= z) {
        final (id, gz) = ghosts[g++];
        final m = party?.members[id];
        if (m == null) continue;
        final lx = lanes[id.codeUnits.fold<int>(3, (a, b) => a * 7 + b) % 3];
        final feet = _at(lx * .9 + .35, 0, gz);
        _runner(c, feet, _unit * _s(gz), lookOf(m.look, m.color, m.ride),
            alpha: .55, step: math.sin(clock * 14 + gz));
        if (gz < 30) {
          label(c, m.name, feet - Offset(0, 1.75 * _unit * _s(gz)),
              math.max(10, 20 * _s(gz) + 6), Vint.teams[m.team.clamp(0, 1)],
              font: 'Rubik', weight: FontWeight.w800);
        }
      }
    }

    for (final t in ahead) {
      ghostsBefore(t.z - dist);
      _thing(c, t);
    }
    ghostsBefore(.3);
    final feet = _at(x, y, 0);
    c.drawOval(
        Rect.fromCenter(
            center: _at(x, 0, 0), width: 74 - y * 22, height: 16 - y * 4),
        Paint()..color = const Color(0x55201A44));
    final shake = stumble > 0 ? math.sin(clock * 50) * 5 : 0.0;
    _runner(c, feet + Offset(shake, 0), _unit, ctx.look,
        duck: duck, step: y > 0 ? 0 : math.sin(clock * 16), hurt: stumble > .6);
    // Not what is right at the eye: it would fill the screen.
    for (final t in things.where((t) => t.z - dist <= .3 && t.z - dist > -.7)) {
      _thing(c, t);
    }
    ghostsBefore(-99);

    // Speed lines at the edges when it goes fast.
    final fast = ((speed - 12) / 10).clamp(0.0, 1.0);
    for (var i = 0; i < 10 && fast > 0; i++) {
      final a = (clock * 3 + i * .37) % 1;
      final side = i.isEven ? -1.0 : 1.0;
      final from =
          Offset(w / 2 + side * (w * .34 + a * w * .2), 170 + i * 27.0);
      c.drawLine(
          from,
          from + Offset(side * 46 * a, 12 * a),
          Paint()
            ..color = Colors.white.withAlpha((150 * fast * (1 - a)).round())
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
    }

    // How far, how many stars, who is ahead, and the keys for a while.
    final box = Rect.fromLTWH(w - 168, 12, 156, 58);
    card(c, box, const Color(0xF2FFF8E7), radius: 14, edge: 2.5, drop: 4);
    label(
        c, '${dist.round()} m', box.center - const Offset(0, 10), 26, Vint.ink);
    c.drawPath(starPath(box.center + const Offset(-22, 16), 9),
        Paint()..color = Vint.mustard);
    label(c, '$stars', box.center + const Offset(8, 16), 18, Vint.ink);
    ranking(c, 12, 12);
    if (clock < 9) {
      final tip = Rect.fromCenter(
          center: Offset(w / 2, 34), width: math.min(w - 380, 520), height: 40);
      if (tip.width > 200) {
        card(c, tip, const Color(0xE6FFF8E7), radius: 20, edge: 2, drop: 3);
        label(c, ctx.t('coursekeys'), tip.center, 17, Vint.ink,
            font: 'Rubik', weight: FontWeight.w800, maxWidth: tip.width - 16);
      }
    }
    if (stumble > .55) {
      c.drawRect(all, Paint()..color = const Color(0xFFE0483A).withAlpha(60));
    }
  }
}
