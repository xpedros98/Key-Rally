import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'group.dart';
import 'group_art.dart';
import 'group_strings.dart';
import 'minigames.dart';
import 'painter.dart';
import 'party.dart';
import 'sea_art.dart';
import 'words.dart';

/// The minigames about the class itself. The first two are played alone,
/// like the others; the rest are played together, with the rules in
/// group.dart.
final Map<String, MiniGame Function(int seed, MiniCtx ctx)> groupMinis = {
  'friend': FriendMini.new,
  'stop': StopMini.new,
  'bomb': BombMini.new,
  'tug': TugMini.new,
  'alike': AlikeMini.new,
  'thieves': ThievesMini.new,
  'sea': SeaMini.new,
  'draw': DrawMini.new,
};

String _say(MiniCtx ctx, String key, [Object? part]) {
  final s = (groupStrings[ctx.lang] ?? groupStrings['ca']!)[key] ?? key;
  return part == null ? s : s.replaceFirst('{}', '$part');
}

/// A label that gets smaller to fit in [max].
void _fit(Canvas c, String s, Offset at, double size, Color color, double max,
    {String font = 'Lilita'}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontFamily: font, fontSize: size)),
    textDirection: TextDirection.ltr,
  )..layout();
  final k = tp.width > max && max > 0 ? max / tp.width : 1.0;
  tp.dispose();
  label(c, s, at, size * k, color, font: font);
}

Paint _ink([double width = 3]) => Paint()
  ..color = Vint.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A player's face in a ring of their team's colour.
void _face(Canvas c, Member m, Offset at, double r, {bool me = false}) {
  final ring = Rect.fromCircle(center: at, radius: r);
  c.drawCircle(at, r, Paint()..color = me ? Vint.mustard : Vint.paperDark);
  c.save();
  c.clipPath(Path()..addOval(ring));
  c.translate(at.dx - r * 1.2, at.dy - r);
  FaceIcon(lookOf(m.look, m.color, m.ride)).paint(c, Size(r * 2.4, r * 2));
  c.restore();
  c.drawCircle(at, r, _ink(3)..color = Vint.teams[m.team]);
}

/// Faces in rows, centred on [at], no wider than [max].
void _faces(Canvas c, List<Member> ms, Offset at, double max, String me,
    {double r = 17}) {
  if (ms.isEmpty) return;
  final per = math.max(1, (max / (r * 2.2)).floor());
  for (var i = 0; i < ms.length; i++) {
    final row = i ~/ per;
    final n = math.min(per, ms.length - row * per);
    _face(c, ms[i],
        at + Offset(((i % per) - (n - 1) / 2) * r * 2.2, row * r * 2.2), r,
        me: ms[i].id == me);
  }
}

// ------------------------------------------------------------------ friend

typedef Walker = ({Look look, double x, double y, double vx, double vy});

/// Find your friend: somebody from the class walks in a crowd.
class FriendMini extends MiniGame {
  FriendMini(super.seed, super.ctx) {
    _next();
  }

  static const _top = 190.0, _floor = 432.0, _size = .5;

  /// The crowd: x goes from 0 to 1, y is where they stand.
  final crowd = <Walker>[];
  int wanted = 0; // which of the crowd it is
  String name = '';
  int found = 0;
  double _since = 0, _miss = 0;
  int _friend = 0;
  double _w = 800;

  Look get look => crowd[wanted].look;

  /// Every other time there is no name and no picture: only what to look
  /// for, in words. The animal, what it rides and the colour of it.
  bool get clue => found.isOdd;

  /// Things to walk behind, and be lost from sight for a moment: where
  /// each stands, x from 0 to 1.
  final hides = <({double x, double y})>[];

  /// Where they all are this time, and what they are up to there: the
  /// park, the beach, the snow or the fair at night. It changes with every
  /// friend found.
  int get place => found % 4;

  void _next() {
    final all = allLooks.keys.toList();
    Look any() => lookOf(
        all[rnd.nextInt(all.length)],
        scooterColors[rnd.nextInt(scooterColors.length)].toARGB32(),
        vehicles[rnd.nextInt(vehicles.length)]);
    Look who;
    if (ctx.friends.isEmpty) {
      who = any();
      name = '?';
    } else {
      if (_friend == 0) _friend = 1 + rnd.nextInt(ctx.friends.length);
      final f = ctx.friends[_friend++ % ctx.friends.length];
      who = f.look;
      name = f.name;
    }
    crowd.clear();
    // Few to begin with, and two more for every friend found.
    final n = math.min(24, (ctx.older ? 9 : 6) + found * 2);
    hides
      ..clear()
      ..addAll([
        for (var i = 0; i < 3; i++)
          (
            x: .2 + i * .3 + (rnd.nextDouble() - .5) * .12,
            y: _top + 40 + rnd.nextDouble() * (_floor - _top - 40)
          )
      ]);
    while (crowd.length < n) {
      final o = crowd.isEmpty ? who : any();
      // Nobody else may pass for the one wanted. For the older ones, the
      // same animal in another colour can be there too.
      if (crowd.isNotEmpty &&
          o.id == who.id &&
          (!ctx.older || o.scooter == who.scooter)) {
        continue;
      }
      final speed = (.04 + rnd.nextDouble() * .06) *
          (1 + math.min(found, 15) * .06) *
          (rnd.nextBool() ? 1 : -1);
      crowd.add((
        look: o,
        x: .06 + rnd.nextDouble() * .88,
        y: _top + rnd.nextDouble() * (_floor - _top),
        vx: speed,
        vy: (rnd.nextDouble() - .5) * 44,
      ));
    }
    crowd.sort((a, b) => a.y.compareTo(b.y));
    wanted = crowd.indexWhere((o) => identical(o.look, who));
    _since = 0;
  }

  @override
  void update(double dt) {
    _since += dt;
    _miss = math.max(0, _miss - dt);
    for (var i = 0; i < crowd.length; i++) {
      final o = crowd[i];
      if (place == 2) {
        // On the ice everyone slides the same way and comes round again.
        final x = (o.x + o.vx.abs() * 1.7 * dt + .04) % 1.08 - .04;
        crowd[i] = (look: o.look, x: x, y: o.y, vx: o.vx.abs(), vy: 0);
        continue;
      }
      // At the fair they keep changing their minds; on the beach they
      // hardly move from their spot.
      final lazy = place == 1 ? .35 : 1.0;
      final turn = place == 3 && math.sin(clock * 1.3 + i * 2.1) < 0 ? -1 : 1;
      var x = o.x + o.vx * turn * lazy * dt, y = o.y + o.vy * lazy * dt;
      var vx = o.vx, vy = o.vy;
      if (x < .05 || x > .95) {
        vx = x < .05 ? vx.abs() : -vx.abs();
        x = x.clamp(.05, .95);
      }
      if (y < _top || y > _floor) {
        vy = y < _top ? vy.abs() : -vy.abs();
        y = y.clamp(_top, _floor);
      }
      crowd[i] = (look: o.look, x: x, y: y, vx: vx, vy: vy);
    }
  }

  Offset _middle(Walker o) => Offset(o.x * _w, o.y - 70 * _size);

  /// The ground and the sky of wherever they are now, over the park.
  void _place(Canvas c, double w) {
    const top = 122.0, h = MiniGame.high;
    Paint p(Color x) => Paint()..color = x;
    switch (place) {
      case 1: // the beach: sea, sand, parasols
        c.drawRect(Rect.fromLTWH(0, 0, w, top), p(const Color(0xFFBFE6F7)));
        c.drawRect(Rect.fromLTWH(0, top, w, 46), p(const Color(0xFF4FA9C9)));
        for (var x = 0.0; x < w; x += 46) {
          c.drawArc(
              Rect.fromLTWH(x + math.sin(clock + x) * 4, top + 30, 46, 22),
              math.pi,
              math.pi,
              false,
              Paint()
                ..color = Colors.white
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3);
        }
        c.drawRect(Rect.fromLTWH(0, top + 46, w, h - top - 46),
            p(const Color(0xFFF2DDA4)));
        for (var i = 0; i < 6; i++) {
          final at = Offset(w * (.08 + i * .17), top + 74 + (i % 2) * 14);
          c.drawLine(
              at,
              at + const Offset(0, 40),
              Paint()
                ..color = Vint.ink
                ..strokeWidth = 3);
          c.drawArc(
              Rect.fromCenter(center: at, width: 76, height: 50),
              math.pi,
              math.pi,
              true,
              p(const [Vint.red, Vint.blue, Vint.mustard][i % 3]));
        }
      case 2: // the snow: white ground, firs, flakes coming down
        c.drawRect(Rect.fromLTWH(0, 0, w, top), p(const Color(0xFFDCEAF4)));
        c.drawRect(
            Rect.fromLTWH(0, top, w, h - top), p(const Color(0xFFF4F8FB)));
        for (var i = 0; i < 9; i++) {
          final x = w * (.05 + i * .115), y = top + 8.0;
          for (var k = 0; k < 3; k++) {
            c.drawPath(
                Path()
                  ..moveTo(x, y - 62 + k * 16)
                  ..lineTo(x - 18 - k * 5, y - 22 + k * 14)
                  ..lineTo(x + 18 + k * 5, y - 22 + k * 14)
                  ..close(),
                p(const Color(0xFF3F7D5A)));
          }
        }
        for (var i = 0; i < 40; i++) {
          c.drawCircle(
              Offset((i * 97.0 + math.sin(clock + i) * 20) % w,
                  (i * 53.0 + clock * (24 + i % 5 * 6)) % h),
              2.5,
              p(const Color(0xCCFFFFFF)));
        }
      case 3: // the fair at night: a dark sky and strings of lights
        c.drawRect(Rect.fromLTWH(0, 0, w, top), p(const Color(0xFF1E2450)));
        c.drawRect(
            Rect.fromLTWH(0, top, w, h - top), p(const Color(0xFF6B5B7B)));
        for (var x = 20.0; x < w; x += 34) {
          final on = ((x / 34).floor() + (clock * 2).floor()).isEven;
          c.drawCircle(Offset(x, top - 14 + math.sin(x * .03) * 8), 6,
              p(on ? const Color(0xFFFFE08A) : const Color(0xFFE0705A)));
        }
      default:
        break; // the park, as it is painted
    }
  }

  @override
  void key(String k) {}

  @override
  void pointer(String kind, Offset at) {
    if (kind != 'down' || _miss > 0 || at.dy < 120) return;
    var best = -1;
    var far = 46.0;
    for (var i = 0; i < crowd.length; i++) {
      final d = (_middle(crowd[i]) - at).distance;
      if (d < far) {
        far = d;
        best = i;
      }
    }
    // Two of them on top of each other: whoever knows, gets it.
    if (best >= 0 && (_middle(crowd[wanted]) - at).distance < 34) best = wanted;
    if (best < 0) return;
    if (best == wanted) {
      found++;
      add(50 + (40 * math.max(0.0, 1 - _since / 8)).round());
      _next();
    } else {
      _miss = .6;
      add(-10);
    }
  }

  @override
  void draw(Canvas c, double w) {
    _w = w;
    paintGroupArt('friend', c, w);
    _place(c, w);
    final order = List.generate(crowd.length, (i) => i)
      ..sort((a, b) => crowd[a].y.compareTo(crowd[b].y));
    final cover = [...hides]..sort((a, b) => a.y.compareTo(b.y));
    var next = 0;
    for (final i in order) {
      final o = crowd[i];
      // Whatever stands nearer than this one goes on top of those before.
      while (next < cover.length && cover[next].y + 6 < o.y) {
        _hide(c, Offset(cover[next].x * w, cover[next].y));
        next++;
      }
      c.save();
      c.translate(o.x * w, o.y);
      if (o.vx < 0) c.scale(-1, 1);
      drawRider(
          c, o.look, 0, 0, _size, clock * 6 + i, clock + i, RideMood.normal,
          style: CharStyle.vintage);
      c.restore();
    }
    for (; next < cover.length; next++) {
      _hide(c, Offset(cover[next].x * w, cover[next].y));
    }
    // Who to look for.
    final box = Rect.fromCenter(
        center: Offset(w / 2, 58), width: math.min(w - 16, 460), height: 96);
    card(c, box, _miss > 0 ? const Color(0xFFF0B7A6) : Vint.paperLight);
    if (clue) {
      // Only words, and the colour to look for: read, then look.
      final ride = look.scooter;
      c.drawCircle(Offset(box.left + 56, box.center.dy), 26,
          Paint()..color = ride);
      c.drawCircle(Offset(box.left + 56, box.center.dy), 26, _ink(3));
      _fit(c, '${ctx.t(look.id)} · ${ctx.t(look.vehicle)}',
          box.center + const Offset(40, 0), 34, Vint.ink, box.width - 130);
      return;
    }
    // In the same paints as the crowd, or the colours would not match.
    drawRider(
        c, look, box.left + 66, box.bottom - 9, .5, 0, .3, RideMood.normal,
        style: CharStyle.vintage);
    _fit(c, _say(ctx, 'find', name), box.center + const Offset(54, 0), 34,
        Vint.ink, box.width - 140);
  }

  /// Something big enough to pass behind: a bush in the park, a dune on
  /// the beach, a heap of snow, a tent at the fair.
  void _hide(Canvas c, Offset at) {
    final (body, light) = switch (place) {
      1 => (const Color(0xFFDDBE7C), const Color(0xFFEBD49B)),
      2 => (const Color(0xFFE3EDF4), Colors.white),
      3 => (const Color(0xFF4A3F6B), const Color(0xFF6A5C92)),
      _ => (const Color(0xFF4F8F4A), const Color(0xFF6FAE62)),
    };
    final p = Paint()..color = body;
    c.drawOval(Rect.fromCenter(center: at, width: 130, height: 22),
        Paint()..color = const Color(0x33000000));
    for (final (dx, dy, r) in const [
      (-34.0, -24.0, 30.0),
      (30.0, -26.0, 32.0),
      (0.0, -46.0, 38.0),
    ]) {
      c.drawCircle(at + Offset(dx, dy), r, p);
    }
    c.drawRect(Rect.fromLTRB(at.dx - 62, at.dy - 26, at.dx + 62, at.dy), p);
    c.drawCircle(at + const Offset(-10, -56), 16, Paint()..color = light);
    c.drawCircle(at + const Offset(26, -36), 10, Paint()..color = light);
  }
}

// -------------------------------------------------------------------- stop

/// Stop the clock: it hides, and you have to count in your head.
class StopMini extends MiniGame {
  StopMini(super.seed, super.ctx) {
    _next();
  }

  /// Three goes and that is the game: it is a short one.
  static const rounds = 3;

  int target = 10;
  double time = 0;
  bool stopped = false;
  double _wait = 0;
  int _turn = 0;

  /// The three goes are done: nothing more to stop.
  bool get over => _turn > rounds;

  double get _seen => ctx.older ? 2 : 3;
  double get miss => (time - target).abs();

  void _next() {
    target = _turn++ == 0 ? 10 : 5 + rnd.nextInt(ctx.older ? 5 : 4);
    if (over) return;
    time = 0;
    stopped = false;
  }

  void _stop() {
    stopped = true;
    _wait = 1.8;
    final near = math.max(0.0, 1 - miss / 1.5);
    add(miss <= .1 ? 250 : (200 * near).round());
  }

  @override
  void update(double dt) {
    if (over) return;
    if (stopped) {
      _wait -= dt;
      if (_wait <= 0) _next();
      return;
    }
    time += dt;
    if (time > target + 3) _stop();
  }

  @override
  void key(String k) {
    if (k == ' ' && !over && !stopped && time > 1) _stop();
  }

  @override
  void pointer(String kind, Offset at) {
    if (kind == 'down') key(' ');
  }

  @override
  void draw(Canvas c, double w) {
    paintGroupArt('stop', c, w);
    // Something quiet going on behind: specks of light that drift up, each
    // at its own pace, so that nothing here keeps time.
    for (var i = 0; i < 16; i++) {
      final seed = i * 37.7;
      final pace = 7 + (i * 13 % 9);
      final x = (w * ((i * .618) % 1) + math.sin(clock * .25 + seed) * 26) % w;
      final y = MiniGame.high -
          ((clock * pace + seed * 9) % (MiniGame.high + 60)) +
          30;
      final r = 7.0 + (i * 5 % 11);
      final glow = .5 + .5 * math.sin(clock * .5 + seed);
      c.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = Vint.mustard.withAlpha((26 + 30 * glow).round())
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    _fit(
        c,
        over
            ? _say(ctx, 'stopdone')
            : '${math.min(_turn, rounds)}/$rounds · ${_say(ctx, 'stopat', target)}',
        Offset(w / 2, 46),
        40,
        Vint.red,
        w - 30);
    final at = Offset(w / 2, 232);
    const r = 128.0;
    // A pocket watch.
    c.drawCircle(at - const Offset(0, r + 18), 16, _ink(6));
    c.drawCircle(at + const Offset(0, 6), r + 10, Paint()..color = Vint.ink);
    c.drawCircle(at, r + 10, Paint()..color = Vint.mustard);
    c.drawCircle(at, r + 10, _ink());
    c.drawCircle(at, r, Paint()..color = Vint.paperLight);
    c.drawCircle(at, r, _ink());
    for (var i = 0; i < 12; i++) {
      final d = Offset(math.sin(i * math.pi / 6), -math.cos(i * math.pi / 6));
      c.drawLine(at + d * (r - 14), at + d * (r - 4), _ink(i % 3 == 0 ? 5 : 2));
    }
    // The seconds blur away and the question mark comes in over them.
    final fade =
        stopped ? 0.0 : ((time - _seen) / .9).clamp(0.0, 1.0).toDouble();
    if (fade < 1) {
      c.saveLayer(
          Rect.fromCircle(center: at, radius: r),
          Paint()
            ..color = Colors.white.withAlpha((255 * (1 - fade)).round())
            ..imageFilter =
                ui.ImageFilter.blur(sigmaX: fade * 12, sigmaY: fade * 12));
      label(c, time.toStringAsFixed(stopped ? 2 : 1), at, 76 * (1 + fade * .25),
          !stopped || miss < .5 ? Vint.ink : Vint.red);
      c.restore();
      if (stopped) {
        final text = miss <= .1
            ? _say(ctx, 'perfect')
            : time > target + 2.9
                ? _say(ctx, 'late')
                : '${time > target ? '+' : '−'}${miss.toStringAsFixed(2)}';
        label(
            c, text, Offset(w / 2, 412), 36, miss < .5 ? Vint.green : Vint.red);
      }
    }
    if (fade > 0) {
      label(c, '?', at, 130 * (.75 + .25 * Curves.easeOutBack.transform(fade)),
          Vint.inkSoft.withAlpha((255 * fade).round()));
    }
    if (!stopped) {
      label(c, _say(ctx, 'space'), Offset(w / 2, 412), 32,
          Vint.ink.withAlpha(time > 1 ? 255 : 90));
    }
  }
}

// ---------------------------------------------------------------- together

/// A minigame whose rules run on the teacher's page (see [GroupRules]).
/// This is only what one player sees and does: it sends moves with [send]
/// and [hear]s how the game goes. The points come from there too.
abstract class GroupMini extends MiniGame {
  GroupMini(super.seed, super.ctx);

  String me = '';
  PartyState? party;

  /// What the rules last said.
  Map<String, dynamic> v = {};

  /// Moves on their way to the teacher's page.
  final out = <Map<String, dynamic>>[];

  /// Seconds left of whatever is going on, counted here in between.
  double left = 0;

  int get team => party?.members[me]?.team ?? 0;
  String say(String key, [Object? part]) => _say(ctx, key, part);

  /// There is a move that should not wait for the next batch: a choice or
  /// a guess, things done once in a while, where every second counts.
  bool urgent = false;

  /// Seconds before something sent and not yet seen back is sent again.
  static const again = 3.5;

  void send(Map<String, dynamic> m, {bool now = false}) {
    out.add(m);
    if (now) urgent = true;
  }

  /// Time is up: whatever was being saved to send goes into [out] now.
  void finish() {}

  List<Member> mates(int t) =>
      party?.team(t).where((m) => m.on).toList() ?? const [];

  int number(String key, [int or = 0]) => (v[key] as num?)?.toInt() ?? or;

  void hear(Map<String, dynamic> view, PartyState s) {
    party = s;
    v = view;
    left = (view['l'] as num?)?.toDouble() ?? left;
    final p = s.members[me]?.pts ?? 0;
    if (p != score) add(p - score);
    heard();
  }

  void heard() {}
  void step(double dt) {}
  void scene(Canvas c, double w);

  /// The sheet of paper is painted once and kept.
  void backdrop(Canvas c, double w) => paintGroupArt(
      switch (this) {
        BombMini() => 'bomb',
        TugMini() => 'tug',
        AlikeMini() => 'alike',
        ThievesMini() => 'thieves',
        SeaMini() => 'sea',
        DrawMini() => 'draw',
        _ => '',
      },
      c,
      w);

  @override
  void update(double dt) {
    left = math.max(0, left - dt);
    step(dt);
  }

  @override
  void draw(Canvas c, double w) {
    backdrop(c, w);
    if (v.isEmpty) {
      _fit(c, say('waiting'), Offset(w / 2, 225), 34, Vint.ink, w - 30);
    } else {
      scene(c, w);
    }
  }
}

/// A bar that empties as the time runs out.
void _timeBar(Canvas c, double w, double y, double f) {
  final r = Rect.fromCenter(
      center: Offset(w / 2, y), width: math.min(w - 40, 520), height: 14);
  const round = Radius.circular(7);
  c.drawRRect(
      RRect.fromRectAndRadius(r, round), Paint()..color = Vint.paperDark);
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(r.left, r.top, r.width * f.clamp(0.0, 1.0), r.height),
          round),
      Paint()..color = f < .3 ? Vint.red : Vint.green);
  c.drawRRect(RRect.fromRectAndRadius(r, round), _ink(2.5));
}

// -------------------------------------------------------------------- bomb

class BombMini extends GroupMini {
  BombMini(super.seed, super.ctx);

  /// Words without accents, as nobody has time for them here.
  late final List<String> _words = [
    for (final word in (wordLists[ctx.lang] ?? wordLists['ca']!).split(' '))
      if (RegExp(r'^[a-z]+$').hasMatch(word) &&
          (ctx.older
              ? word.length >= 5 && word.length <= 8
              : word.length >= 3 && word.length <= 5))
        word
  ];

  math.Random? _own; // each player has their own words
  String word = '';
  int at = 0;
  double _bad = 0;
  double _side = 0; // where the bomb is drawn: -1 the red side, 1 the blue

  void _next() {
    final before = word;
    while (word == before) {
      word = _words[_own!.nextInt(_words.length)];
    }
    at = 0;
  }

  @override
  void heard() {
    if (_own != null) return;
    _own = math.Random(me.hashCode ^ rnd.nextInt(1 << 30));
    _next();
  }

  @override
  void step(double dt) {
    _bad = math.max(0, _bad - dt);
    final to = number('h') == 0 ? -1.0 : 1.0;
    _side += (to - _side) * math.min(1, dt * 7);
  }

  @override
  void key(String k) {
    if (word.isEmpty) return;
    if (k != word[at]) {
      _bad = .25;
      return;
    }
    if (++at == word.length) {
      send({'w': 1});
      _next();
    }
  }

  @override
  void scene(Canvas c, double w) {
    final holder = number('h'), boom = v['b'] == true, mine = holder == team;
    for (var t = 0; t < 2; t++) {
      final r = Rect.fromLTWH(t * w / 2, 0, w / 2, 250);
      c.drawRect(
          r, Paint()..color = Vint.teams[t].withAlpha(t == holder ? 110 : 45));
      _faces(c, mates(t), Offset(r.center.dx, 28), w / 2 - 20, me);
    }
    c.drawLine(Offset(w / 2, 0), Offset(w / 2, 250), _ink(2));
    final heat = number('f');
    final x = w / 2 + _side * w / 4;
    // It hops from one side to the other.
    final hop = (1 - _side * _side).clamp(0.0, 1.0) * 60;
    if (boom) {
      final f = 1 + .12 * math.sin(clock * 30);
      c.drawPath(
          starPath(Offset(x, 165), 92 * f), Paint()..color = Vint.mustard);
      c.drawPath(starPath(Offset(x, 165), 92 * f), _ink(4));
      _fit(c, say('boom'), Offset(x, 168), 44, Vint.red, w / 2);
    } else {
      final beat = 1 + .06 * (heat + 1) * math.sin(clock * (6 + heat * 9));
      c.save();
      c.translate(x, 160 - hop);
      c.scale(beat);
      c.drawPath(
          Path()
            ..moveTo(22, -40)
            ..quadraticBezierTo(40, -74, 62, -54),
          _ink(6));
      c.drawPath(starPath(const Offset(64, -54), 13 + heat * 5.0),
          Paint()..color = heat == 2 ? Vint.red : Vint.mustard);
      c.drawCircle(Offset.zero, 50,
          Paint()..color = Color.lerp(Vint.ink, Vint.red, heat * .33)!);
      c.drawCircle(const Offset(-18, -18), 9,
          Paint()..color = Vint.paperLight.withAlpha(170));
      c.restore();
      // How many words are left to throw it.
      final need = number('n', 1), done = number('d');
      for (var i = 0; i < need; i++) {
        final p = Offset(x + (i - (need - 1) / 2) * 24, 230);
        c.drawCircle(
            p, 9, Paint()..color = i < done ? Vint.green : Vint.paperLight);
        c.drawCircle(p, 9, _ink(2.5));
      }
    }
    _fit(c, say(mine ? 'yours' : 'theirs'), Offset(w / 2, 278), 28,
        mine ? Vint.red : Vint.inkSoft, w - 24);
    final box = Rect.fromCenter(
        center: Offset(w / 2 + (_bad > 0 ? math.sin(clock * 70) * 6 : 0), 358),
        width: math.min(w - 16, math.max(260, word.length * 40 + 60)),
        height: 100);
    card(c, box, _bad > 0 ? const Color(0xFFF0B7A6) : Vint.paperLight);
    _typed(c, word, at, box);
  }
}

/// A word with the letters already typed greyed out.
void _typed(Canvas c, String word, int at, Rect box) {
  TextSpan part(String s, Color color, [bool line = false]) => TextSpan(
      text: s,
      style: TextStyle(
          color: color, decoration: line ? TextDecoration.underline : null));
  final tp = TextPainter(
    text: TextSpan(
        style: const TextStyle(
            fontFamily: 'Rubik', fontSize: 56, fontWeight: FontWeight.w800),
        children: [
          part(word.substring(0, at), const Color(0xFFB9A48C)),
          if (at < word.length) part(word[at], Vint.red, true),
          if (at < word.length) part(word.substring(at + 1), Vint.ink),
        ]),
    textDirection: TextDirection.ltr,
  )..layout();
  final k = math.min(1.0, (box.width - 24) / math.max(1, tp.width));
  c.save();
  c.translate(box.center.dx, box.center.dy);
  c.scale(k);
  tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
  c.restore();
}

// --------------------------------------------------------------------- tug

class TugMini extends GroupMini {
  TugMini(super.seed, super.ctx) {
    _words = [
      for (final w in (wordLists[ctx.lang] ?? wordLists['ca']!).split(' '))
        if (RegExp(r'^[a-z]+$').hasMatch(w) &&
            w.length >= 3 &&
            w.length <= (ctx.older ? 7 : 4))
          w
    ]..shuffle(rnd);
    _next();
  }

  late final List<String> _words;
  int _turn = 0;

  /// The word to type, and how many of its letters are in. Every word
  /// finished is a pull on the rope.
  String word = '';
  int at = 0;
  int combo = 0;
  int _pull = 0;
  double _wait = 0, _x = 0, _flash = 0;
  bool _good = true;

  void _next() {
    word = _words[_turn++ % _words.length];
    at = 0;
  }

  @override
  void step(double dt) {
    _flash = math.max(0, _flash - dt);
    final to = (v['x'] as num?)?.toDouble() ?? 0;
    _x += (to - _x) * math.min(1, dt * 5);
    _wait += dt;
    if (_wait >= .5 && _pull > 0) {
      send({'p': _pull});
      _pull = 0;
      _wait = 0;
    }
  }

  @override
  void finish() {
    if (_pull > 0) send({'p': _pull});
    _pull = 0;
  }

  @override
  void key(String k) {
    if (k.length != 1 || k == ' ') return;
    _flash = .18;
    _good = k == word[at];
    if (!_good) {
      combo = 0;
      return;
    }
    at++;
    if (at < word.length) return;
    // The whole word: a pull, harder for a long one.
    combo++;
    _pull += word.length > 4 ? 3 : 2;
    _next();
  }

  @override
  void scene(Canvas c, double w) {
    const y = 190.0;
    // The red team is on the left, so a red pull moves the rope to the left.
    final mid = w / 2 - _x * w * .2;
    for (final s in [-1, 1]) {
      c.drawLine(
          Offset(w / 2 + s * w * .2, 130),
          Offset(w / 2 + s * w * .2, 238),
          _ink(4)..color = Vint.teams[s < 0 ? 0 : 1]);
    }
    c.drawLine(
        Offset(mid - w, y), Offset(mid + w, y), _ink(11)..color = Vint.ink);
    c.drawLine(Offset(mid - w, y), Offset(mid + w, y),
        _ink(6)..color = const Color(0xFFC79A5B));
    c.drawPath(
        Path()
          ..moveTo(mid - 14, y)
          ..lineTo(mid + 14, y)
          ..lineTo(mid, y + 36)
          ..close(),
        Paint()..color = Vint.mustard);
    final tremble = math.sin(clock * 24) * 1.5;
    for (var t = 0; t < 2; t++) {
      final ms = mates(t);
      if (ms.isEmpty) continue;
      final gap = math.min(54.0, w * .34 / ms.length);
      for (var i = ms.length - 1; i >= 0; i--) {
        final x = mid + (t == 0 ? -1 : 1) * (w * .07 + 24 + i * gap) + tremble;
        c.save();
        c.translate(x, 236);
        if (t == 1) c.scale(-1, 1);
        c.rotate(-.16);
        drawRider(c, lookOf(ms[i].look, ms[i].color, ms[i].ride), 0, 0, .5,
            -_x * 20, clock, RideMood.normal,
            style: CharStyle.vintage);
        c.restore();
      }
    }
    final k = v['k'];
    if (k is List && k.length == 2) {
      label(c, '${k[0]}', Offset(w * .36, 46), 54, Vint.red);
      label(c, '${k[1]}', Offset(w * .64, 46), 54, Vint.blue);
    }
    if (v['b'] == true) {
      final won = number('w', 2);
      _fit(
          c,
          won == 2 ? say('even') : say('heat', say('team$won')),
          Offset(w / 2, 104),
          36,
          won == 2 ? Vint.ink : Vint.teams[won],
          w * .8);
    } else if (combo > 2) {
      label(c, '×$combo', Offset(w / 2, 104), 34, Vint.mustard);
    }
    // The word to type, big, with what is done greyed out.
    final box = Rect.fromCenter(
        center: Offset(
            w / 2 + (_flash > 0 && !_good ? math.sin(clock * 60) * 5 : 0), 350),
        width: math.min(w - 30, 420),
        height: 84);
    card(c, box,
        _flash > 0 && !_good ? const Color(0xFFF0B7A6) : Vint.paperLight);
    _typed(c, word, at, box);
  }
}

// ----------------------------------------------------------------- choices

abstract class ChoiceMini extends GroupMini {
  ChoiceMini(super.seed, super.ctx);

  int choice = -1;
  int _turn = -1;
  List<Rect> spots = []; // where each option was last drawn
  int _over = -1;

  int get options;
  bool get shown => v['s'] == true;

  double _sentAt = 0;

  @override
  void heard() {
    if (number('n') != _turn) {
      _turn = number('n');
      choice = -1;
    }
    // Once they are all shown, what counts is what arrived.
    final votes = v['v'];
    if (shown && votes is Map) choice = intOf(votes[me]) ?? -1;
  }

  void choose(int i) {
    if (v.isEmpty || shown || i < 0 || i >= options || i == choice) return;
    choice = i;
    _sentAt = clock;
    send({'n': _turn, 'v': i}, now: true);
  }

  @override
  void step(double dt) {
    // A choice that never showed up among those who have chosen got lost
    // on the way: it goes again.
    final voters = v['w'];
    if (choice < 0 || shown || voters is! List || voters.contains(me)) return;
    if (clock - _sentAt < GroupMini.again) return;
    _sentAt = clock;
    send({'n': _turn, 'v': choice}, now: true);
  }

  @override
  void key(String k) {
    final n = int.tryParse(k);
    if (n != null) choose(n - 1);
  }

  @override
  void pointer(String kind, Offset at) {
    _over = spots.indexWhere((r) => r.contains(at));
    if (kind == 'down') choose(_over);
  }

  /// Who chose [option], once it can be known.
  List<Member> choosers(int option) {
    final votes = v['v'];
    if (votes is! Map) return const [];
    return [
      for (final m in party?.members.values ?? const <Member>[])
        if (votes[m.id] == option) m
    ];
  }

  void foot(Canvas c, double w) {
    if (shown) return;
    _timeBar(c, w, 436, left / ChoiceRules.askSeconds);
    label(
        c,
        say('voted', '${number('c')} / ${mates(0).length + mates(1).length}'),
        Offset(w / 2, 410),
        20,
        Vint.inkSoft);
  }

  Color fill(int i) => i == choice
      ? Vint.mustard
      : i == _over && !shown
          ? Vint.paperDark
          : Vint.paperLight;
}

class AlikeMini extends ChoiceMini {
  AlikeMini(super.seed, super.ctx);

  @override
  int get options => 2;

  @override
  void key(String k) => switch (k) {
        'left' => choose(0),
        'right' => choose(1),
        _ => super.key(k),
      };

  @override
  void scene(Canvas c, double w) {
    final pairs = alikePairs[ctx.lang] ?? alikePairs['ca']!;
    final pair = pairs[number('q') % pairs.length];
    final cw = math.min(w / 2 - 26, 330.0);
    spots = [
      for (final s in [-1, 1])
        Rect.fromCenter(
            center: Offset(w / 2 + s * (cw / 2 + 20), 130),
            width: cw,
            height: 170)
    ];
    for (var i = 0; i < 2; i++) {
      card(c, spots[i], fill(i));
      label(c, '${i + 1}', spots[i].topLeft + const Offset(24, 26), 28,
          Vint.inkSoft);
      _fit(c, i == 0 ? pair.$1 : pair.$2, spots[i].center, 46, Vint.ink,
          cw - 28);
    }
    label(c, say('or'), Offset(w / 2, 130), 24, Vint.ink);
    if (shown) {
      final sides = [
        for (var i = 0; i < 2; i++)
          choosers(i).where((m) => m.team == team).toList()
      ];
      for (var i = 0; i < 2; i++) {
        label(c, '${sides[i].length}', Offset(spots[i].center.dx, 256), 50,
            Vint.teams[team]);
        _faces(c, sides[i], Offset(spots[i].center.dx, 312), cw, me, r: 22);
      }
      final (a, b) = (sides[0].length, sides[1].length);
      if (a + b > 1 && (a == 0 || b == 0)) {
        _fit(c, say('together'), Offset(w / 2, 420), 36, Vint.green, w - 30);
      }
    }
    foot(c, w);
  }
}

class ThievesMini extends ChoiceMini {
  ThievesMini(super.seed, super.ctx);

  List<int> get chests =>
      [for (final p in (v['p'] as List? ?? const [])) (p as num).toInt()];

  @override
  int get options => chests.length;

  @override
  void scene(Canvas c, double w) {
    final all = chests;
    final gap = w / all.length;
    final cw = math.min(gap - 12, 150.0);
    spots = [
      for (var i = 0; i < all.length; i++)
        Rect.fromCenter(
            center: Offset(gap * (i + .5), 150), width: cw, height: 190)
    ];
    for (var i = 0; i < all.length; i++) {
      final r = spots[i];
      card(c, r, fill(i));
      label(c, '${i + 1}', Offset(r.center.dx, r.top + 22), 26, Vint.inkSoft);
      _chest(c, Offset(r.center.dx, r.top + 92), cw * .36, shown);
      _fit(c, all[i] < 0 ? '?' : '${all[i]}',
          Offset(r.center.dx, r.bottom - 26), 38, Vint.red, cw - 16);
      if (!shown) continue;
      final who = choosers(i);
      _fit(
          c,
          who.isEmpty ? say('nobody') : '+${(all[i] / who.length).round()}',
          Offset(r.center.dx, 272),
          32,
          who.isEmpty ? Vint.inkSoft : Vint.green,
          gap - 8);
      _faces(c, who, Offset(r.center.dx, 318), gap - 8, me);
    }
    foot(c, w);
  }
}

void _chest(Canvas c, Offset at, double r, bool open) {
  const wood = Color(0xFF9A6238);
  final box = Rect.fromCenter(
      center: at + Offset(0, r * .35), width: r * 2, height: r * .9);
  final lid = Rect.fromLTWH(
      box.left, box.top - r * .6 - (open ? r * .35 : 0), box.width, r * .6);
  if (open) {
    c.drawOval(
        Rect.fromCenter(center: box.topCenter, width: r * 1.7, height: r * .6),
        Paint()..color = Vint.mustard);
  }
  c.drawRect(box, Paint()..color = wood);
  c.drawRect(box, _ink());
  final top = RRect.fromRectAndCorners(lid,
      topLeft: Radius.circular(r * .5), topRight: Radius.circular(r * .5));
  c.drawRRect(top, Paint()..color = wood);
  c.drawRRect(top, _ink());
  final lock = Rect.fromCenter(
      center: box.topCenter + Offset(0, r * .1),
      width: r * .36,
      height: r * .4);
  c.drawRect(lock, Paint()..color = Vint.mustard);
  c.drawRect(lock, _ink(2.5));
}

// --------------------------------------------------------------------- sea

class SeaMini extends GroupMini {
  SeaMini(super.seed, super.ctx);

  int column = -1; // the letter already typed
  double load = 0; // seconds until the cannon is ready
  /// Nothing has to be solved to load the cannon any more: these stay
  /// empty.
  final String sum = '', answer = '';
  String _note = '';
  Color _noteColor = Vint.ink;
  double _noteTime = 0;
  int _over = -1;
  int _seenShot = 0;
  double _splash = 0;
  Rect _grid = Rect.zero;

  /// The lesson the game opens with: how a letter and a number name a
  /// square, shown twice on the board itself. Any key or click ends it.
  bool teach = true;
  double _lesson = 0;

  static const lessonLap = 3.8, lessonSeconds = lessonLap * 2;

  /// This player's shots that the sea does not show yet, and when each was
  /// fired: in a big class the answer takes a moment, and meanwhile nobody
  /// here should waste a shot on the same square.
  final flying = <int, double>{};

  int get size => number('z', 8);
  bool get ready => load <= 0 && sum.isEmpty;

  Map<String, dynamic> _seaOf(int t) {
    final s = v['s'];
    return s is List && s.length == 2 && s[t] is Map
        ? Map<String, dynamic>.from(s[t] as Map)
        : const {};
  }

  void _say2(String text, Color color) {
    _note = text;
    _noteColor = color;
    _noteTime = 1.6;
  }

  void _reload() => load = 1.6;

  // ---- before the battle: everyone puts a ship in the team's sea

  /// The teams are still placing their ships.
  bool get placing => v['ph'] == 0;

  /// The sizes of the ships this player places, and how many are in.
  List<int> get myShips => [
        for (final x in ((v['q'] as Map?)?[me] as List?) ?? const [])
          intOf(x) ?? 2
      ];
  int get placedCount => intOf((v['n'] as Map?)?[me]) ?? 0;

  /// The ship to place now: how long it is, or null when there is none.
  int? get shipNow {
    final all = myShips, done = placedCount;
    return placing && done < all.length ? all[done] : null;
  }

  int gx = 0, gy = 0; // where the ship being placed starts
  bool gflat = true;
  int _sentShip = -1;
  double _sentAt = 0;
  bool _spread = false;

  void _keepIn() {
    final len = shipNow ?? 1;
    gx = gx.clamp(0, size - (gflat ? len : 1));
    gy = gy.clamp(0, size - (gflat ? 1 : len));
  }

  /// The squares the ship would take where it is now.
  List<int> get ghost {
    final len = shipNow;
    if (len == null) return const [];
    return [
      for (var i = 0; i < len; i++)
        gflat ? gy * size + gx + i : (gy + i) * size + gx
    ];
  }

  /// Whether there is room for it there.
  bool get ghostFits {
    final fleet = '${_seaOf(team)['f'] ?? ''}';
    return ghost.every((i) => i < fleet.length && fleet[i] != '1');
  }

  void _placeKey(String k) {
    if (shipNow == null) return;
    final digit = int.tryParse(k);
    switch (k) {
      case 'left':
        gx--;
      case 'right':
        gx++;
      case 'up':
        gy--;
      case 'down':
        gy++;
      case ' ':
        gflat = !gflat;
      case 'enter':
        if (_sentShip == placedCount) return; // on its way already
        if (!ghostFits) {
          _say2(say('noroom'), Vint.red);
          return;
        }
        _sentShip = placedCount;
        _sentAt = clock;
        send({
          's': [gy * size + gx, gflat ? 1 : 0, placedCount]
        }, now: true);
      default:
        // A letter and a number move it too: the same names as in battle.
        if (digit != null) {
          gy = size == 10 ? digit : digit - 1;
        } else if (k.length == 1) {
          final i = k.codeUnitAt(0) - 97;
          if (i >= 0 && i < size) gx = i;
        }
    }
    _keepIn();
  }

  void fire(int cell) {
    if (v.isEmpty || placing || !ready) return;
    teach = false;
    column = -1;
    final seen = '${_seaOf(1 - team)['c'] ?? ''}';
    if (cell >= seen.length || seen[cell] != '.' || flying.containsKey(cell)) {
      _say2(say('already'), Vint.inkSoft);
      return;
    }
    final k = v['k'];
    send({'c': cell, 'k': k is List ? k[team] : 0});
    flying[cell] = clock;
    _reload();
  }

  @override
  void heard() {
    if (placing && !_spread) {
      // Everyone starts somewhere else, so they do not get in the way.
      _spread = true;
      final i = math.max(0, mates(team).indexWhere((m) => m.id == me));
      gy = (i * 2 + 1) % size;
      gx = (i * 3) % math.max(1, size - 3);
    }
    if (placing) _keepIn();
    final enemy = '${_seaOf(1 - team)['c'] ?? ''}';
    flying.removeWhere((cell, at) =>
        clock - at > 6 || (cell < enemy.length && enemy[cell] != '.'));
    final e = v['e'];
    if (e is! List || e.length != 2) return;
    final shot = e[team];
    if (shot is! List || shot.length != 4) return;
    final n = (shot[0] as num).toInt();
    if (n == _seenShot) return;
    _seenShot = n;
    _splash = .9;
    final did = (shot[3] as num).toInt();
    final who = party?.members[shot[1]]?.name ?? '';
    final what = say(const ['water', 'hit', 'sunk', 'fleet'][did.clamp(0, 3)]);
    _say2('$who: $what', did == 0 ? Vint.blue : Vint.red);
  }

  @override
  void step(double dt) {
    load = math.max(0, load - dt);
    // A ship sent and not seen in the sea: it got lost, or a teammate was
    // there first. It can be placed again.
    if (_sentShip >= 0 && clock - _sentAt > 2.5) _sentShip = -1;
    if (teach && v.isNotEmpty && !placing) {
      _lesson += dt;
      if (_lesson >= lessonSeconds) teach = false;
    }
    _noteTime = math.max(0, _noteTime - dt);
    _splash = math.max(0, _splash - dt);
  }

  @override
  void key(String k) {
    if (v.isEmpty) return;
    if (placing) {
      _placeKey(k);
      return;
    }
    teach = false;
    final digit = int.tryParse(k);
    if (k == 'back') {
      column = -1;
    } else if (digit != null) {
      // Ten rows go from 0 to 9, eight go from 1 to 8.
      final row = size == 10 ? digit : digit - 1;
      if (column >= 0 && row >= 0 && row < size) fire(row * size + column);
    } else if (k.length == 1) {
      final i = k.codeUnitAt(0) - 97;
      if (i >= 0 && i < size) column = i;
    }
  }

  int _cellAt(Offset at) {
    if (!_grid.contains(at)) return -1;
    final cell = _grid.width / size;
    final x = ((at.dx - _grid.left) / cell).floor().clamp(0, size - 1);
    final y = ((at.dy - _grid.top) / cell).floor().clamp(0, size - 1);
    return y * size + x;
  }

  @override
  void pointer(String kind, Offset at) {
    if (placing) return;
    if (kind == 'down') teach = false;
    // The mouse gives the square's name away, but it does not fire: the
    // name has to be typed.
    _over = _cellAt(at);
    if (kind == 'down' && _over >= 0) _say2(say('typeit'), Vint.red);
  }

  String _row(int i) => '${size == 10 ? i : i + 1}';
  String _letter(int i) => String.fromCharCode(65 + i);

  /// Where the lesson is: which of its two examples, the seconds into it,
  /// and the square it points at.
  ({double p, int col, int row}) get _taught {
    final lap = (_lesson / lessonLap).floor().clamp(0, 1);
    return (
      p: _lesson - lap * lessonLap,
      col: lap == 0 ? 2 : size - 3,
      row: lap == 0 ? 3 : 1
    );
  }

  void _sea(Canvas c, Rect r, Map<String, dynamic> sea, {bool ours = false}) {
    final n = size, cell = r.width / n;
    final seen = '${sea['c'] ?? ''}', fleet = '${sea['f'] ?? ''}';
    paintWater(c, r, n, clock, radar: !ours);
    if (seen.length != n * n || fleet.length != n * n) return;
    Rect span(Hull h) => Rect.fromLTWH(
        r.left + (h.at % n) * cell,
        r.top + (h.at ~/ n) * cell,
        (h.flat ? h.len : 1) * cell,
        (h.flat ? 1 : h.len) * cell);
    if (ours) {
      for (final h in hullsIn(fleet, n, (ch) => ch == '1')) {
        paintShip(c, span(h), h.flat, sunk: seen[h.at] == '#');
      }
    } else {
      // Of the enemy's, only the wrecks are seen.
      for (final h in hullsIn(seen, n, (ch) => ch == '#')) {
        paintShip(c, span(h), h.flat, sunk: true);
      }
    }
    for (var i = 0; i < n * n; i++) {
      final at = r.topLeft + Offset((i % n + .5) * cell, (i ~/ n + .5) * cell);
      switch (seen[i]) {
        case 'o':
          paintMiss(c, at, cell);
        case 'x':
          paintFire(c, at, cell, clock, i);
        case '#':
          final d = cell * .2;
          final cross = _ink(math.max(2, cell * .09))..color = Vint.red;
          c.drawLine(at - Offset(d, d), at + Offset(d, d), cross);
          c.drawLine(at - Offset(d, -d), at + Offset(d, -d), cross);
        default:
          // A shot of ours still in the air.
          if (!ours && flying.containsKey(i)) paintAim(c, at, cell, clock);
      }
    }
  }

  /// The enemy's fleet from the side: what is afloat and what has gone down.
  void _fleet(Canvas c, dynamic afloat, Offset at, double max) {
    if (afloat is! List) return;
    // The fleets are placed by hand now, so only what is afloat is known.
    final left = [for (final s in afloat) (s as num).toInt()];
    final all = [...left]..sort((a, b) => b.compareTo(a));
    final units = all.fold<double>(0, (a, s) => a + s + .7) - .7;
    final unit = math.min(12.0, max / units);
    var x = at.dx - units * unit / 2;
    for (final s in all) {
      paintSilhouette(c, Offset(x, at.dy), unit, s, sunk: !left.remove(s));
      x += (s + .7) * unit;
    }
  }

  /// A square's name, the letter and the number each in its colour.
  void _tag(Canvas c, Offset at, int col, int row, {double size = 22}) {
    final r =
        Rect.fromCenter(center: at, width: size * 2.5, height: size * 1.5);
    card(c, r, const Color(0xFF0E2330), radius: 8, edge: 2.5, drop: 3);
    label(c, _letter(col), at - Offset(size * .42, 0), size, SeaInk.column);
    label(c, _row(row), at + Offset(size * .42, 0), size, SeaInk.row);
  }

  /// A tiny board with one column or one row lit.
  void _hint(Canvas c, Offset at, bool column, Color color) {
    const s = 6.0;
    for (var i = 0; i < 9; i++) {
      final on = column ? i % 3 == 1 : i ~/ 3 == 1;
      c.drawRect(
          Rect.fromLTWH(at.dx - s * 1.5 + (i % 3) * s + .5,
              at.dy - s * 1.5 + (i ~/ 3) * s + .5, s - 1, s - 1),
          Paint()..color = on ? color : const Color(0x55FFFFFF));
    }
  }

  /// The cannon's panel: what has been typed, or the sum that loads it. In
  /// the lesson, the two keys to press.
  void _console(Canvas c, Rect r) {
    card(c, r, SeaInk.steel, radius: 10);
    final x = r.center.dx, max = r.width - 16;
    final mid = Offset(x, r.top + 70);
    if (teach) {
      final l = _taught;
      final text = l.p < 1.2
          ? say('sea1')
          : l.p < 2.4
              ? say('sea2')
              : say('sea3', '${_letter(l.col)}${_row(l.row)}');
      _fit(
          c,
          text,
          Offset(x, r.top + 20),
          19,
          l.p < 1.2
              ? SeaInk.column
              : l.p < 2.4
                  ? SeaInk.row
                  : Vint.paperLight,
          max);
      double press(double from) => l.p >= from && l.p < from + .45 ? 1 : 0;
      paintKey(c, mid - const Offset(36, 0), 52, _letter(l.col), SeaInk.column,
          down: press(0));
      paintKey(c, mid + const Offset(36, 0), 52, _row(l.row), SeaInk.row,
          down: press(1.2), dim: l.p < 1.2);
      return;
    }
    _fit(c, say(ready ? 'aim' : 'load'), Offset(x, r.top + 20), 20,
        ready ? SeaInk.glow : Vint.paperLight, max);
    final n = size, over = column < 0 && _over >= 0 && _over < n * n;
    final col = column >= 0 ? column : (over ? _over % n : -1);
    paintReadout(
        c,
        Rect.fromCenter(
            center: mid - const Offset(33, 0), width: 56, height: 56),
        col < 0 ? '' : _letter(col),
        SeaInk.column,
        active: ready && column < 0,
        t: clock);
    paintReadout(
        c,
        Rect.fromCenter(
            center: mid + const Offset(33, 0), width: 56, height: 56),
        over ? _row(_over ~/ n) : '',
        SeaInk.row,
        active: ready && column >= 0,
        t: clock);
    if (max > 190) {
      _hint(c, mid - const Offset(82, 0), true, SeaInk.column);
      _hint(c, mid + const Offset(82, 0), false, SeaInk.row);
    }
    if (!ready) {
      // The shell on its way into the cannon.
      final bar = Rect.fromCenter(
          center: Offset(x, r.bottom - 12),
          width: math.min(max, 150),
          height: 8);
      const round = Radius.circular(4);
      c.drawRRect(RRect.fromRectAndRadius(bar, round),
          Paint()..color = SeaInk.steelDark);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(bar.left, bar.top,
                  bar.width * (1 - load / 1.6).clamp(0.0, 1.0), bar.height),
              round),
          Paint()..color = SeaInk.glow);
    }
  }

  /// Letters along the top and numbers down the side of the big board,
  /// with those of column [col] and row [row] lit.
  void _headers(Canvas c, int col, int row, {bool wantRow = false}) {
    final n = size, cell = _grid.width / n;
    final font = math.min(20.0, cell * .56);
    for (var i = 0; i < n; i++) {
      final top = Offset(_grid.left + (i + .5) * cell, _grid.top - 14);
      final lead = Offset(_grid.left - 14, _grid.top + (i + .5) * cell);
      if (i == col) {
        c.drawCircle(top, font * .68, Paint()..color = SeaInk.column);
        c.drawCircle(top, font * .68, _ink(2));
      }
      label(c, _letter(i), top, font, i == col ? Vint.ink : Vint.paperLight);
      if (i == row) {
        c.drawCircle(lead, font * .68, Paint()..color = SeaInk.row);
        c.drawCircle(lead, font * .68, _ink(2));
      }
      label(
          c,
          _row(i),
          lead,
          font * (wantRow ? 1 + .12 * math.sin(clock * 6 - i * .7) : 1),
          i == row
              ? Vint.ink
              : wantRow
                  ? SeaInk.row
                  : Vint.paperLight);
    }
  }

  /// Before the battle: our own sea, big, and the ship to put in it.
  void _placeScene(Canvas c, double w, bool wide) {
    final n = size, cell = _grid.width / n;
    _fit(c, say('placefleet'), Offset(_grid.center.dx, 16), 22,
        Vint.teams[team], _grid.width + 40);
    paintSeaFrame(c, _grid, left: 28, top: 28);
    _sea(c, _grid, _seaOf(team), ours: true);
    final len = shipNow;
    final sent = _sentShip == placedCount;
    if (len != null) {
      c.drawRect(
          Rect.fromLTWH(_grid.left + gx * cell, _grid.top, cell, _grid.height),
          Paint()..color = SeaInk.column.withAlpha(70));
      c.drawRect(
          Rect.fromLTWH(_grid.left, _grid.top + gy * cell, _grid.width, cell),
          Paint()..color = SeaInk.row.withAlpha(60));
      final r = Rect.fromLTWH(_grid.left + gx * cell, _grid.top + gy * cell,
          (gflat ? len : 1) * cell, (gflat ? 1 : len) * cell);
      final fits = ghostFits;
      // The ship in hand bobs a little; red where there is no room.
      c.saveLayer(r.inflate(cell),
          Paint()..color = Colors.white.withAlpha(sent ? 255 : 215));
      paintShip(
          c, r.shift(Offset(0, sent ? 0 : math.sin(clock * 5) * 2)), gflat);
      c.restore();
      c.drawRRect(
          RRect.fromRectAndRadius(r.deflate(1.5), Radius.circular(cell * .2)),
          _ink(3.5)
            ..color = fits ? const Color(0xFF7BE08A) : const Color(0xFFFF6B5E));
      if (!fits) {
        c.drawRect(r, Paint()..color = const Color(0x66FF3B30));
      }
      _tag(
          c,
          r.topLeft +
              Offset(cell / 2, gy == 0 ? r.height + cell * .55 : -cell * .55),
          gx,
          gy,
          size: 18);
    }
    _headers(c, len == null ? -1 : gx, len == null ? -1 : gy);

    final x = wide ? w * .8 : w / 2;
    final max = wide ? math.min(w * .36, 300.0) : w - 24;
    if (!wide) {
      if (_noteTime > 0) {
        _fit(c, _note, Offset(x, 440), 22, _noteColor, max);
      }
      return;
    }
    // The clock, the ships still to place and the keys.
    label(
        c, '${left.ceil()}', Offset(x, 54), 62, left < 6 ? Vint.red : Vint.ink);
    final r = Rect.fromCenter(center: Offset(x, 240), width: max, height: 250);
    card(c, r, SeaInk.steel, radius: 10);
    if (len == null) {
      _fit(c, say('placedone'), r.center, 24, SeaInk.glow, max - 20);
    } else {
      _fit(
          c, say('yourship'), Offset(x, r.top + 24), 21, SeaInk.glow, max - 16);
      final todo = myShips.skip(placedCount).toList();
      var sx = x - todo.fold<double>(0, (a, s) => a + s * 13 + 10) / 2;
      for (final s in todo) {
        paintSilhouette(c, Offset(sx, r.top + 58), 13, s);
        sx += s * 13 + 10;
      }
      final rows = [
        ('← ↑ ↓ →', say('placemove')),
        (say('spacekey'), say('placeturn')),
        ('ENTER', say('placeput')),
      ];
      for (var i = 0; i < rows.length; i++) {
        final y = r.top + 110 + i * 46.0;
        final key = Rect.fromCenter(
            center: Offset(r.left + 62, y), width: 100, height: 34);
        card(c, key, Vint.paperLight, radius: 8, edge: 2.5, drop: 3);
        _fit(c, rows[i].$1, key.center, 17, Vint.ink, 88);
        _fit(c, rows[i].$2, Offset(r.left + 124 + (r.width - 136) / 2, y), 18,
            Vint.paperLight, r.width - 140,
            font: 'Rubik');
      }
    }
    if (_noteTime > 0) {
      _fit(c, _note, Offset(x, 400), 24, _noteColor, max);
    }
  }

  @override
  void scene(Canvas c, double w) {
    final wide = w > 620;
    final area = wide ? w * .58 : w;
    final side = math.max(80.0, math.min(area - 70, 366.0));
    final left = (area - side) / 2 + 16;
    _grid = Rect.fromLTWH(left, 60, side, side);
    if (placing) {
      _placeScene(c, w, wide);
      return;
    }
    final n = size, cell = side / n;
    final enemy = _seaOf(1 - team);
    _fit(c, say('enemy'), Offset(_grid.center.dx, 16), 22, Vint.teams[1 - team],
        side);
    paintSeaFrame(c, _grid, left: 28, top: 28);
    _sea(c, _grid, enemy);

    // The column and the row that are lit: those of the lesson, the letter
    // typed, or the square under the mouse.
    final l = _taught;
    var col = -1, row = -1;
    var colGrow = 1.0, rowGrow = 1.0;
    if (teach) {
      col = l.col;
      colGrow = Curves.easeOut.transform((l.p / .8).clamp(0.0, 1.0));
      rowGrow = Curves.easeOut.transform(((l.p - 1.2) / .8).clamp(0.0, 1.0));
      if (rowGrow > 0) row = l.row;
      c.drawRect(_grid, Paint()..color = const Color(0x88061722));
    } else if (column >= 0 && column < n) {
      col = column;
    } else if (_over >= 0 && _over < n * n) {
      col = _over % n;
      row = _over ~/ n;
    }
    final strong = teach || ready;
    if (col >= 0) {
      c.drawRect(
          Rect.fromLTWH(
              _grid.left + col * cell, _grid.top, cell, side * colGrow),
          Paint()..color = SeaInk.column.withAlpha(strong ? 120 : 50));
    }
    if (row >= 0) {
      c.drawRect(
          Rect.fromLTWH(
              _grid.left, _grid.top + row * cell, side * rowGrow, cell),
          Paint()..color = SeaInk.row.withAlpha(strong ? 110 : 45));
    }
    final here = col >= 0 && row >= 0
        ? _grid.topLeft + Offset((col + .5) * cell, (row + .5) * cell)
        : null;
    if (here != null && (!teach || l.p > 2.4)) {
      c.drawRect(Rect.fromCenter(center: here, width: cell, height: cell),
          Paint()..color = Colors.white.withAlpha(strong ? 120 : 50));
      if (teach) paintAim(c, here, cell, clock);
    }

    // With a letter typed, the numbers ask to be next.
    _headers(c, col, row, wantRow: !teach && column >= 0);

    if (teach) {
      // The shot of the lesson, and the name of its square.
      if (here != null && l.p > 2.4) {
        if (l.p > 2.9) {
          paintImpact(c, here, cell, ((l.p - 2.9) / .9).clamp(0.0, 1.0), false);
        }
        _tag(c, here + Offset(0, l.row == 0 ? cell * 1.1 : -cell * 1.1), l.col,
            l.row,
            size: 26);
      }
    } else {
      final e = v['e'];
      if (_splash > 0 && e is List && (e[team] as List)[3] != 3) {
        final shot = e[team] as List;
        final at = (shot[2] as num).toInt();
        paintImpact(
            c,
            _grid.topLeft + Offset((at % n + .5) * cell, (at ~/ n + .5) * cell),
            cell,
            1 - _splash / .9,
            shot[3] != 0);
      }
      if (here != null && column < 0) {
        _tag(c, here + Offset(0, row == 0 ? cell * .95 : -cell * .95), col, row,
            size: 18);
      }
    }

    // The cannon sits in the middle of the room beside the board, on its
    // own; our sea is small and out of the way, up in the corner.
    final x = wide ? (_grid.right + w) / 2 + 4 : w / 2;
    final max = wide ? math.min(w - _grid.right - 60, 300.0) : w - 24;
    if (wide) {
      const own = 112.0;
      final ox = w - own / 2 - 24;
      _fit(c, say('oursea'), Offset(ox, 14), 17, Vint.teams[team], own + 30);
      final r = Rect.fromLTWH(ox - own / 2, 30, own, own);
      paintSeaFrame(c, r);
      _sea(c, r, _seaOf(team), ours: true);
      _fleet(c, enemy['a'], Offset(x, 222), max);
      _console(
          c, Rect.fromCenter(center: Offset(x, 300), width: max, height: 124));
    } else if (teach) {
      _console(
          c, Rect.fromCenter(center: Offset(x, 330), width: max, height: 118));
    }
    final note = Offset(x, wide ? 392 : 432);
    if (teach) {
      if ((clock * 1.6).floor().isEven || _lesson < 1) {
        _fit(c, say('seago'), note, 17, Vint.inkSoft, max, font: 'Rubik');
      }
    } else if (_noteTime > 0) {
      _fit(c, _note, note, 26, _noteColor, max);
    }
  }
}

// -------------------------------------------------------------------- draw

const _pens = [
  Color(0xFF2A211C),
  Color(0xFFC93A2B),
  Color(0xFF2C6FB3),
  Color(0xFF3F8F46),
  Color(0xFFE9A92C),
];

/// A point of the board, from 0 to 1, as four letters.
String packPoint(Offset p) {
  String two(double x) =>
      (x.clamp(0.0, 1.0) * 1295).round().toRadixString(36).padLeft(2, '0');
  return two(p.dx) + two(p.dy);
}

/// The points of a line, without its first letter (the colour).
List<Offset> unpackPoints(String s) => [
      for (var i = 1; i + 4 <= s.length; i += 4)
        Offset((int.tryParse(s.substring(i, i + 2), radix: 36) ?? 0) / 1295,
            (int.tryParse(s.substring(i + 2, i + 4), radix: 36) ?? 0) / 1295)
    ];

typedef PenLine = ({Color color, List<Offset> points});

class DrawMini extends GroupMini {
  DrawMini(super.seed, super.ctx);

  int _turn = -1;
  String typed = '';
  double _bad = 0;
  int pen = 0;
  bool _down = false;
  bool _fresh = true; // the next points start a new line
  String _packed = ''; // points not sent yet
  double _wait = 0;
  bool _sentRight = false;
  String _guess = ''; // the right guess, kept until it is seen to arrive
  double _guessAt = 0;
  int _line = 0; // a number for each line drawn, so its pieces stay together
  int _wiped = -9; // the sheet that was on show when the bin was pressed
  Rect _board = Rect.zero;
  final mine = <PenLine>[]; // the drawer sees their own lines at once
  List<List<PenLine>> lines = [[], []];
  final _raw = [<String>[], <String>[]]; // the lines as they travel
  final _sheet = [-1, -1]; // which sheet of paper each team's lines are on

  /// Seconds left of the card that says, at the start of each turn, whether
  /// this player draws or guesses. Any key or click puts it away.
  double intro = 0;
  static const introSeconds = 3.4;
  String _role = '';
  String _hint = '';
  double _hintTime = 0;

  void _remind(String key) {
    _hint = say(key);
    _hintTime = 2;
  }

  /// Whose drawing this player looks at: their own team's drawer, or the
  /// other team's if this one is too small to draw for itself.
  Member? get artist {
    final own = drawerOf(team);
    return party?.members[own.isNotEmpty ? own : drawerOf(1 - team)];
  }

  bool get shown => v['s'] == true;

  /// The drawing is over: the last seconds show every drawing side by side.
  bool get over => v['x'] == true;

  /// The drawings of the turns gone by: the word, and what each team drew
  /// of it and who held the pen (nobody, if that team did not draw).
  final gallery =
      <({String word, List<List<PenLine>> lines, List<String> by})>[];
  String _wordWas = '';
  List<String> _byWas = ['', ''];
  bool _kept = false; // the turn on show is already in the gallery

  void _keep() {
    if (_kept || _wordWas.isEmpty) return;
    _kept = true;
    if (lines.every((l) => l.isEmpty)) return; // nothing was drawn
    gallery.add((
      word: _wordWas,
      lines: [List.of(lines[0]), List.of(lines[1])],
      by: _byWas
    ));
  }

  /// How much ink this team's drawer has used, out of 100.
  int get inkUsed {
    final u = v['u'];
    return u is List && u.length == 2 ? intOf(u[team]) ?? 0 : 0;
  }

  String drawerOf(int t) {
    final d = v['d'];
    return d is List && d.length == 2 ? '${d[t]}' : '';
  }

  bool get drawing => me.isNotEmpty && drawerOf(team) == me;
  List<String> gotOf(int t) {
    final g = v['g'];
    return g is List && g.length == 2
        ? [for (final id in g[t] as List) '$id']
        : const [];
  }

  String get word {
    final list = drawWords[ctx.lang] ?? drawWords['ca']!;
    return list[number('w') % list.length];
  }

  @override
  void heard() {
    if (number('n') != _turn) {
      if (_turn >= 0) _keep();
      _kept = false;
      _turn = number('n');
      typed = _packed = _guess = '';
      _sentRight = _down = false;
      _fresh = true;
      _wiped = -9;
      mine.clear();
    }
    // A new turn, or the pen has changed hands: say again who does what.
    final role = '$_turn/$drawing';
    if (role != _role) {
      _role = role;
      intro = shown ? 0 : introSeconds;
      _hintTime = 0;
    }
    final all = v['i'];
    if (all is! List || all.length != 2) return;
    for (var t = 0; t < 2; t++) {
      if (all[t] is Map) _take(t, Map<String, dynamic>.from(all[t] as Map));
    }
    lines = [
      for (final team in _raw)
        [
          for (final s in team)
            if (s.isNotEmpty)
              (
                color:
                    _pens[(int.tryParse(s[0]) ?? 0).clamp(0, _pens.length - 1)],
                points: unpackPoints(s)
              )
        ]
    ];
    _wordWas = word;
    _byWas = [
      for (var t = 0; t < 2; t++) party?.members[drawerOf(t)]?.name ?? ''
    ];
    if (over) _keep();
  }

  /// A team's drawing as it arrives: all of it now and then ('f'), and in
  /// between only what is new, from line 'a', which already had 'o'
  /// letters. A piece that does not fit what is here (a message was lost)
  /// is left out: the next whole drawing puts it right.
  void _take(int t, Map<String, dynamic> piece) {
    final sheet = intOf(piece['r']) ?? 0;
    final s = [for (final x in piece['s'] as List? ?? const []) '$x'];
    if (piece['f'] != null) {
      _raw[t] = s;
      _sheet[t] = sheet;
      return;
    }
    if (sheet != _sheet[t]) {
      // The sheet was wiped: a clean one, and the news may start on it.
      _raw[t] = [];
      _sheet[t] = sheet;
    }
    final raw = _raw[t];
    final a = intOf(piece['a']) ?? 0, o = intOf(piece['o']) ?? 0;
    final fits =
        a == raw.length ? o == 0 : a == raw.length - 1 && raw[a].length == o;
    if (!fits || s.isEmpty) return;
    if (a < raw.length) {
      raw[a] += s.first;
    } else {
      raw.add(s.first);
    }
    raw.addAll(s.skip(1));
  }

  void _flush() {
    if (_packed.isEmpty) return;
    if (_fresh) _line++;
    send({'n': _turn, 'k': _line, 'i': pen, 's': _packed});
    _packed = '';
    _fresh = false;
    _wait = 0;
  }

  @override
  void step(double dt) {
    _bad = math.max(0, _bad - dt);
    intro = math.max(0, intro - dt);
    _hintTime = math.max(0, _hintTime - dt);
    _wait += dt;
    if (_wait >= .35) _flush();
    // A right guess that does not show among those who have it got lost on
    // the way: it goes again.
    if (_sentRight &&
        !shown &&
        !gotOf(team).contains(me) &&
        clock - _guessAt >= GroupMini.again) {
      _guessAt = clock;
      send({'n': _turn, 'g': _guess}, now: true);
    }
  }

  @override
  void key(String k) {
    if (v.isEmpty || shown) return;
    intro = 0;
    if (drawing) {
      // Typing does nothing for whoever draws: say so.
      if (k.length == 1 && k != ' ') _remind('usemouse');
      return;
    }
    if (_sentRight) return;
    if (k == 'back') {
      if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
      return;
    }
    if (k == 'enter') {
      if (typed.trim().isEmpty) return;
      if (guessed(number('w'), typed)) {
        _sentRight = true;
        _guess = typed;
        _guessAt = clock;
        send({'n': _turn, 'g': typed}, now: true);
      } else {
        _bad = .4;
        typed = '';
      }
      return;
    }
    if (typed.length < 18 && k.length == 1 && !RegExp(r'\d').hasMatch(k)) {
      typed += k;
    }
  }

  /// The pens, down the left of the board, and the bin below them.
  Offset _penAt(int i) => Offset(_board.left - 30, _board.top + 24 + i * 46);

  @override
  void pointer(String kind, Offset at) {
    if (shown || _board.isEmpty) return;
    if (kind == 'down') intro = 0;
    if (!drawing) {
      // A click on the sheet from someone who guesses: say what to do.
      if (kind == 'down' && _board.contains(at)) _remind('notyou');
      return;
    }
    if (kind == 'up') {
      _down = false;
      _flush();
      return;
    }
    if (kind == 'down') {
      for (var i = 0; i <= _pens.length; i++) {
        if ((at - _penAt(i)).distance > 22) continue;
        if (i < _pens.length) {
          pen = i;
        } else {
          mine.clear();
          _packed = '';
          _wiped = _sheet[team];
          send({'n': _turn, 'c': 1});
        }
        return;
      }
      if (!_board.contains(at)) return;
      _flush();
      _down = _fresh = true;
      mine.add((color: _pens[pen], points: []));
    } else if (kind != 'move' || !_down || mine.isEmpty) {
      return;
    }
    final p = Offset(
        ((at.dx - _board.left) / _board.width).clamp(0.0, 1.0).toDouble(),
        ((at.dy - _board.top) / _board.height).clamp(0.0, 1.0).toDouble());
    if (inkUsed >= 100) return; // the pen has run dry for this turn
    final points = mine.last.points;
    if (points.isNotEmpty && (points.last - p).distance < .012) return;
    points.add(p);
    _packed += packPoint(p);
  }

  void _drawing(Canvas c, Rect r, List<PenLine> all,
      {Color paper = const Color(0xFFFFFDF6)}) {
    card(c, r, paper, radius: 8);
    c.save();
    c.clipRect(r);
    for (final line in all) {
      if (line.points.isEmpty) continue;
      Offset on(Offset p) =>
          Offset(r.left + p.dx * r.width, r.top + p.dy * r.height);
      final width = r.width * .012;
      if (line.points.length == 1) {
        c.drawCircle(on(line.points[0]), width, Paint()..color = line.color);
        continue;
      }
      final first = on(line.points[0]);
      final path = Path()..moveTo(first.dx, first.dy);
      for (final p in line.points.skip(1)) {
        final q = on(p);
        path.lineTo(q.dx, q.dy);
      }
      c.drawPath(path, _ink(width)..color = line.color);
    }
    c.restore();
  }

  /// A pencil, point down to the left.
  void _pencil(Canvas c, Offset at, double s) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(-math.pi / 4);
    c.scale(s);
    final body = Rect.fromLTWH(-5, -16, 10, 24);
    c.drawRect(body, Paint()..color = const Color(0xFFF2B93B));
    c.drawRect(Rect.fromLTWH(-5, -20, 10, 5),
        Paint()..color = const Color(0xFFE58A9C));
    final tip = Path()
      ..moveTo(-5, 8)
      ..lineTo(5, 8)
      ..lineTo(0, 18)
      ..close();
    c.drawPath(tip, Paint()..color = const Color(0xFFF3DDB8));
    c.drawPath(
        Path()
          ..moveTo(-2, 14)
          ..lineTo(2, 14)
          ..lineTo(0, 18)
          ..close(),
        Paint()..color = Vint.ink);
    c.drawPath(
        Path()
          ..moveTo(-5, -20)
          ..lineTo(5, -20)
          ..lineTo(5, 8)
          ..lineTo(0, 18)
          ..lineTo(-5, 8)
          ..close(),
        _ink(2));
    c.restore();
  }

  /// An eye, wide open.
  void _eye(Canvas c, Offset at, double s) {
    final lid = Path()
      ..moveTo(at.dx - 17 * s, at.dy)
      ..quadraticBezierTo(at.dx, at.dy - 17 * s, at.dx + 17 * s, at.dy)
      ..quadraticBezierTo(at.dx, at.dy + 17 * s, at.dx - 17 * s, at.dy)
      ..close();
    c.drawPath(lid, Paint()..color = Colors.white);
    c.drawCircle(at, 6.5 * s, Paint()..color = Vint.blue);
    c.drawCircle(at, 3 * s, Paint()..color = Vint.ink);
    c.drawCircle(
        at - Offset(2 * s, 2 * s), 1.4 * s, Paint()..color = Colors.white);
    c.drawPath(lid, _ink(2.2 * s));
  }

  /// The strip along the top that says what this player does: yellow with
  /// a pencil for whoever draws, blue with an eye for whoever guesses.
  void _banner(Canvas c, double w, bool draws) {
    final r = Rect.fromCenter(
        center: Offset(w / 2, 41), width: math.min(w - 16, 600), height: 36);
    card(c, r, draws ? Vint.mustard : Vint.blue, radius: 18, drop: 3);
    final icon = r.centerLeft + const Offset(26, 0);
    draws ? _pencil(c, icon, .78) : _eye(c, icon, .8);
    if (!draws) {
      final who = artist;
      _fit(
          c,
          who == null
              ? say('guessrole')
              : '${say('guessrole')} · ${say('whodraws', who.name)}',
          r.center + const Offset(18, 0),
          23,
          Vint.paperLight,
          r.width - 76);
      return;
    }
    // The word, on its own white label: it is what matters most.
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(
            text: '${say('drawrole')}:  ',
            style: const TextStyle(color: Vint.ink)),
        TextSpan(
            text: word.toUpperCase(),
            style: const TextStyle(
                color: Vint.red, decoration: TextDecoration.underline)),
      ], style: const TextStyle(fontFamily: 'Lilita', fontSize: 24)),
      textDirection: TextDirection.ltr,
    )..layout();
    final k = math.min(1.0, (r.width - 76) / tp.width);
    c.save();
    c.translate(r.center.dx + 18, r.center.dy);
    c.scale(k);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
    tp.dispose();
  }

  /// The card a turn opens with: what this player does now, in big.
  void _introCard(Canvas c, double w) {
    final a = math.min(1.0, intro / .35);
    c.saveLayer(Rect.fromLTWH(0, 0, w, MiniGame.high),
        Paint()..color = Colors.white.withAlpha((255 * a).round()));
    c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high),
        Paint()..color = const Color(0xB03B2A20));
    final draws = drawing;
    final r = Rect.fromCenter(
        center: Offset(w / 2, 222), width: math.min(w - 20, 470), height: 262);
    card(c, r, draws ? Vint.mustard : Vint.blue, radius: 22, edge: 4);
    final x = r.center.dx, max = r.width - 30;
    final light = draws ? Vint.ink : Vint.paperLight;
    draws
        ? _pencil(c, Offset(x, r.top + 48), 1.9)
        : _eye(c, Offset(x, r.top + 48), 1.9);
    _fit(c, say(draws ? 'drawturn' : 'guessturn'), Offset(x, r.top + 106), 38,
        light, max);
    final tag = Rect.fromCenter(
        center: Offset(x, r.top + 163), width: math.min(max, 330), height: 56);
    card(c, tag, Vint.paperLight, radius: 12, drop: 3);
    final who = artist;
    _fit(
        c,
        draws
            ? word.toUpperCase()
            : who == null
                ? '…'
                : say('whodraws', who.name),
        tag.center,
        draws ? 38 : 28,
        draws ? Vint.red : Vint.ink,
        tag.width - 20);
    _fit(c, say(draws ? 'drawhow' : 'guesshow'), Offset(x, r.top + 222), 19,
        light, max,
        font: 'Rubik');
    // What is left of it, as a line that runs out.
    final f = (intro / introSeconds).clamp(0.0, 1.0);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(x, r.bottom - 12),
                width: (r.width - 60) * f,
                height: 5),
            const Radius.circular(3)),
        Paint()..color = light.withAlpha(150));
    c.restore();
  }

  /// Every drawing of the game, just to look at them: a column for each
  /// word and a row for each team, so the two drawings of the same word
  /// are one above the other.
  void _gallery(Canvas c, double w) {
    _fit(c, say('gallery'), Offset(w / 2, 24), 30, Vint.ink, w - 30);
    final turns = gallery.reversed.take(4).toList().reversed.toList();
    if (turns.isEmpty) return;
    final teams = [
      for (var t = 0; t < 2; t++)
        if (turns.any((g) => g.by[t].isNotEmpty)) t
    ];
    if (teams.isEmpty) return;
    const top = 74.0, gap = 14.0, side = 30.0, under = 24.0;
    final cols = turns.length, rows = teams.length;
    final bw = math.min((w - side - gap * (cols + 1)) / cols,
        ((MiniGame.high - top - 6) / rows - under - gap) / .625);
    final bh = bw * .625;
    final left = (w - side - cols * bw - (cols - 1) * gap) / 2 + side;
    for (var i = 0; i < cols; i++) {
      // The word over its column.
      _fit(c, turns[i].word.toUpperCase(),
          Offset(left + i * (bw + gap) + bw / 2, top - 18), 22, Vint.red, bw);
    }
    for (var row = 0; row < rows; row++) {
      final t = teams[row];
      final y = top + row * (bh + under + gap);
      // The team's colour down the side of its row.
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(left - side, y - 4, 14, bh + 8),
              const Radius.circular(7)),
          Paint()..color = Vint.teams[t]);
      for (var i = 0; i < cols; i++) {
        final g = turns[i];
        final r = Rect.fromLTWH(left + i * (bw + gap), y, bw, bh);
        c.drawRRect(
            RRect.fromRectAndRadius(r.inflate(5), const Radius.circular(12)),
            Paint()..color = Vint.teams[t]);
        _drawing(c, r, g.by[t].isEmpty ? const [] : g.lines[t]);
        _fit(c, g.by[t], Offset(r.center.dx, r.bottom + 17), 17, Vint.teams[t],
            bw);
      }
    }
  }

  @override
  void scene(Canvas c, double w) {
    if (over) {
      _gallery(c, w);
      return;
    }
    final bw = math.min(w - 150, 480.0).clamp(80.0, 480.0).toDouble();
    _board = Rect.fromLTWH((w - bw) / 2, 66, bw, bw * .625);
    _timeBar(c, w, 12, left / math.max(1, (v['t'] as num?) ?? 30));
    _banner(c, w, drawing);
    // The sheet wears the colour of what this player does with it.
    c.drawRRect(
        RRect.fromRectAndRadius(_board.inflate(6), const Radius.circular(13)),
        Paint()..color = drawing ? Vint.mustard : Vint.blue);
    if (drawing) {
      // What the team sees, under what is being drawn right now: after a
      // reload of the page the drawing is still there. Not the lines just
      // thrown in the bin, which the team stops seeing in a moment.
      _drawing(
          c, _board, [if (_sheet[team] != _wiped) ...lines[team], ...mine]);
      if (mine.isEmpty && (lines[team].isEmpty || _sheet[team] == _wiped)) {
        _pencil(c, _board.center - const Offset(0, 34), 1.3);
        _fit(c, say('drawhere'), _board.center + const Offset(0, 22), 24,
            const Color(0x883B2A20), _board.width - 30);
      }
      // The ink left, as a line under the sheet that shortens.
      final bottle =
          Rect.fromLTWH(_board.left, _board.bottom + 16, _board.width, 10);
      final left = (1 - inkUsed / 100).clamp(0.0, 1.0);
      c.drawRRect(RRect.fromRectAndRadius(bottle, const Radius.circular(5)),
          Paint()..color = Vint.paperLight);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(
                  bottle.left, bottle.top, bottle.width * left, bottle.height),
              const Radius.circular(5)),
          Paint()..color = left < .15 ? Vint.red : Vint.ink);
      c.drawRRect(
          RRect.fromRectAndRadius(bottle, const Radius.circular(5)), _ink(2));
      for (var i = 0; i < _pens.length; i++) {
        c.drawCircle(_penAt(i), i == pen ? 20 : 15, Paint()..color = _pens[i]);
        c.drawCircle(_penAt(i), i == pen ? 20 : 15, _ink(i == pen ? 4 : 2));
      }
      final bin = _penAt(_pens.length);
      c.drawCircle(bin, 18, Paint()..color = Vint.paperLight);
      c.drawCircle(bin, 18, _ink(2.5));
      c.drawLine(bin - const Offset(7, 7), bin + const Offset(7, 7), _ink(4));
      c.drawLine(bin - const Offset(7, -7), bin + const Offset(7, -7), _ink(4));
    } else {
      _drawing(c, _board, lines[team], paper: const Color(0xFFF1F5F8));
      if (lines[team].isEmpty) {
        final who = artist;
        if (who != null) {
          _face(c, who, _board.center - const Offset(0, 30), 30);
          _fit(
              c,
              say('isdrawing', who.name),
              _board.center + const Offset(0, 28),
              24,
              const Color(0x993B2A20),
              _board.width - 30);
        }
      }
      final right = _sentRight || gotOf(team).contains(me);
      final box = Rect.fromCenter(
          center:
              Offset(w / 2 + (_bad > 0 ? math.sin(clock * 70) * 6 : 0), 408),
          width: math.min(w - 16, 460),
          height: 54);
      card(
          c,
          box,
          right
              ? const Color(0xFFC4D6A0)
              : _bad > 0
                  ? const Color(0xFFF0B7A6)
                  : Vint.paperLight);
      _fit(
          c,
          right
              ? '${say('gotit')} $word'
              : typed.isEmpty
                  ? say('guess')
                  : '$typed${(clock * 2).floor().isEven ? '|' : ' '}',
          box.center,
          32,
          typed.isEmpty && !right ? Vint.inkSoft : Vint.ink,
          box.width - 24);
    }
    // Who has guessed it already.
    final got = [
      for (final m in mates(team))
        if (gotOf(team).contains(m.id)) m
    ];
    for (var i = 0; i < got.length; i++) {
      _face(c, got[i], Offset(_board.right + 34, _board.top + 24 + i * 42), 18,
          me: got[i].id == me);
    }
    if (_hintTime > 0) {
      // A reminder for whoever tried the other one's job.
      final at = Offset(_board.center.dx, _board.bottom - 30);
      final r = Rect.fromCenter(
          center: at, width: math.min(_board.width - 16, 420), height: 40);
      card(c, r, Vint.red, radius: 20, drop: 3);
      _fit(c, _hint, at, 21, Vint.paperLight, r.width - 24);
    }
    if (shown) {
      // Time is up for this one: what it was, with the drawing still there.
      final r = Rect.fromCenter(
          center: _board.center,
          width: math.min(_board.width - 20, 400),
          height: 70);
      card(c, r, Vint.paperLight, radius: 16, edge: 4);
      _fit(c, say('itwas', word.toUpperCase()), r.center, 36, Vint.red,
          r.width - 24);
    }
    if (intro > 0) _introCard(c, w);
  }
}
