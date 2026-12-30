import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'group.dart';
import 'hands.dart';
import 'minigames.dart';
import 'minigames_extra.dart' show TowerMini, calmLayer;
import 'minigames_group.dart';
import 'minigames_wall.dart';
import 'painter.dart';
import 'party.dart';
import 'words.dart';

/// Two minigames where everyone runs at once and sees the others: a finger
/// race round the same circuit, and an obstacle course that runs into the
/// screen. Each player moves on their own page and tells the teacher's page
/// how far they have got; it tells everyone where the others are.
final Map<String, MiniGame Function(int seed, MiniCtx ctx)> liveMinis = {
  'rally': RaceMini.new,
  'course': CourseMini.new,
  'wall': WallMini.new,
  'ttower': TeamTowerMini.new,
};

final Map<String, GroupRules Function(int seed, PartyState party)> liveRules = {
  'rally': RaceRules.new,
  'course': CourseRules.new,
  'wall': WallRules.new,
  'ttower': TowerRules.new,
};

/// The team pagoda: one tower for each team, and everyone in the team
/// drops floors on it. Who goes first when two drop at once:
///
///  1. Floors are taken in the order they reach the teacher's page.
///  2. Each lands on the top as it is at that moment, as wide as that top,
///     even if its player was aiming at a floor that has since been
///     covered by a teammate's.
///  3. One that lands badly falls off, and the floor under it crumbles
///     with it; so the tower gets wider again.
///  4. Unless a teammate got in first and moved the top: then the one who
///     came second loses the floor, but nothing crumbles and no points go.
class TowerRules extends GroupRules {
  TowerRules(super.seed, super.party) {
    for (var t = 0; t < 2; t++) {
      floors.add([(x: 0.0, w: first)]);
      by.add(['']);
    }
  }

  /// How wide the tower starts, and how many floors a view carries.
  double get first => older ? 150 : 200;
  static const shown = 10;

  final floors = <List<({double x, double w})>>[];
  final by = <List<String>>[]; // who put each floor there
  final _done = <String, int>{};

  /// Where a floor dropped at [x] ends up on [top]: itself, cut to what
  /// rests on it, or nothing if too little does.
  static ({double x, double w, bool exact})? land(
      ({double x, double w}) top, double x, double first, bool big) {
    final off = x - top.x;
    if (off.abs() <= (big ? 6 : 10)) {
      return (x: top.x, w: math.min(first, top.w + 8), exact: true);
    }
    final keep = top.w - off.abs();
    if (keep < 14) return null;
    return (x: top.x + off / 2, w: keep, exact: false);
  }

  @override
  void tick(double dt) {}

  @override
  void move(Member who, Map<String, dynamic> m) {
    final k = intOf(m['k']), x = m['d'], aimed = intOf(m['h']);
    if (k == null || x is! num || !x.isFinite) return;
    if (k <= (_done[who.id] ?? 0)) return;
    // Nobody drops floors faster than they come.
    if (allow(who, 2, 5) == 0) return;
    _done[who.id] = k;
    dirty = true;
    final t = who.team.clamp(0, 1);
    final tower = floors[t];
    final got =
        land(tower.last, x.toDouble().clamp(-400.0, 400.0), first, older);
    if (got == null) {
      final beaten = aimed != null && aimed < tower.length - 1;
      if (beaten) return;
      add(who, -10);
      if (tower.length > 1) {
        tower.removeLast();
        by[t].removeLast();
      }
      return;
    }
    tower.add((x: got.x, w: got.w));
    by[t].add(who.id);
    add(who, got.exact ? 30 : 18);
    // Every ten floors, a prize for the whole team.
    if ((tower.length - 1) % 10 == 0) {
      for (final mate in team(t)) {
        add(mate, 25);
      }
    }
  }

  @override
  Map<String, dynamic> view() => {
        // The top of each tower: where the part sent begins, then x and
        // width of each floor.
        't': [
          for (final tower in floors)
            [
              math.max(0, tower.length - shown),
              for (final f
                  in tower.skip(math.max(0, tower.length - shown))) ...[
                (f.x * 10).round() / 10,
                (f.w * 10).round() / 10
              ],
            ]
        ],
        'by': [
          for (final ids in by) ids.skip(math.max(0, ids.length - 3)).toList()
        ],
        'k': _done,
      };
}

/// The team pagoda: the whole team drops its floors on the same tower.
/// Each player has a floor of their own sliding by; whichever comes down
/// first is the next floor, and the others land on top of that.
class TeamTowerMini extends GroupMini {
  TeamTowerMini(int seed, MiniCtx ctx) : super(seed, ctx) {
    inner = _TeamTower(seed, ctx, this);
  }

  late final _TeamTower inner;
  int _k = 0;

  /// Floors dropped here that the teacher's page has not counted yet:
  /// shown at once, as if they had landed.
  final _waiting = <({int k, double x})>[];

  double get _first => inner.big ? 150 : 200;

  /// The tower of team [t] as the teacher's page has it: floor 0 is the
  /// base. Those too far down to be sent are filled in as plain ones.
  List<({double x, double w})> tower(int t) {
    final all = v['t'];
    final list = all is List && t < all.length ? all[t] : null;
    if (list is! List || list.isEmpty) return [(x: 0, w: _first)];
    final start = intOf(list[0]) ?? 0;
    return [
      for (var i = 0; i < start; i++) (x: 0, w: _first),
      for (var i = 1; i + 1 < list.length; i += 2)
        (
          x: (list[i] as num?)?.toDouble() ?? 0,
          w: (list[i + 1] as num?)?.toDouble() ?? _first
        ),
    ];
  }

  /// Who put the last floors of this team's tower, the newest last.
  List<String> get lastHands {
    final all = v['by'];
    final list = all is List && team < all.length ? all[team] : null;
    return list is List ? [for (final id in list) '$id'] : const [];
  }

  /// This team's tower with the floors still on their way on top.
  void _show() {
    final done = v['k'];
    final seen = done is Map ? intOf(done[me]) ?? 0 : 0;
    _waiting.removeWhere((p) => p.k <= seen);
    final now = tower(team);
    for (final p in _waiting) {
      final got = TowerRules.land(now.last, p.x, _first, inner.big);
      if (got != null) now.add((x: got.x, w: got.w));
    }
    final was = inner.floors.length;
    inner.floors
      ..clear()
      ..addAll(now);
    inner.width = now.last.w;
    if (now.length < was && inner.fallen <= 0) {
      // It crumbled, by this hand or another: a floor comes down.
      inner.chips.add((
        x: now.last.x + 30,
        w: now.last.w,
        y: TowerMini.baseY - (now.length + 1) * TowerMini.floorH,
        at: inner.clock
      ));
    }
  }

  /// This player's floor comes down at [x].
  void drop(double x) {
    final top = inner.floors.last;
    final got = TowerRules.land(top, x, _first, inner.big);
    _k++;
    send({
      'k': _k,
      'd': (x * 10).round() / 10,
      'h': inner.floors.length - 1,
    }, now: true);
    if (got == null) {
      inner.chips.add((
        x: x,
        w: inner.width,
        y: TowerMini.baseY - (inner.floors.length + 1) * TowerMini.floorH,
        at: inner.clock
      ));
      inner.fallen = .6;
    }
    _waiting.add((k: _k, x: x));
    _show();
  }

  @override
  void heard() => _show();

  @override
  void step(double dt) => inner.tick(dt);

  @override
  void key(String k) => inner.key(k);

  @override
  void scene(Canvas c, double w) {}

  @override
  void draw(Canvas c, double w) => inner.draw(c, w);
}

class _TeamTower extends TowerMini {
  _TeamTower(super.seed, super.ctx, this.game);
  final TeamTowerMini game;

  // Many hands make it grow fast: it speeds up more gently than alone.
  @override
  double get speed => math.min(big ? 520.0 : 380.0,
      (big ? 300.0 : 200.0) + (floors.length - 1) * (big ? 9 : 6));

  @override
  int? get show => null;

  @override
  void key(String k) {
    if (k != ' ' || fallen > 0) return;
    game.drop(x);
    again();
  }

  @override
  void behind(Canvas c, double w) {
    // The other team's pagoda, small and to one side. The crown says who
    // is winning; by how much is not told, nor drawn past a few floors.
    final other = 1 - game.team;
    final theirs = game.tower(other).length - 1, ours = floors.length - 1;
    final gx = math.min(w - 70, w * .88);
    ghostPagoda(c, gx, math.min(theirs, ours + 3), null, Vint.teams[other],
        scale: .5, alpha: 190);
    if (theirs > ours) _crown(c, Offset(gx, 150));
    if (ours > theirs) _crown(c, Offset(w / 2, 26));
    // Whose hands put the last floors: their faces beside them.
    final hands = game.lastHands;
    final climb = math.max(0, floors.length - 9) * TowerMini.floorH;
    final k = math.min(1.0, w / TowerMini.field);
    for (var i = 0; i < hands.length; i++) {
      final at = floors.length - hands.length + i;
      if (at < 1 || at >= floors.length) continue;
      final m = game.party?.members[hands[i]];
      if (m == null) continue;
      final f = floors[at];
      final spot = Offset(w / 2 + (f.x + f.w / 2) * k + 34,
          TowerMini.baseY - (at + 1) * TowerMini.floorH + climb + 14);
      c.drawCircle(spot, 13, Paint()..color = Vint.teams[m.team.clamp(0, 1)]);
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: spot, radius: 11)));
      c.translate(spot.dx - 13, spot.dy - 11);
      FaceIcon(lookOf(m.look, m.color, m.ride)).paint(c, const Size(26, 22));
      c.restore();
    }
  }

  void _crown(Canvas c, Offset top) {
    c.drawPath(
        Path()
          ..moveTo(top.dx - 16, top.dy)
          ..lineTo(top.dx - 16, top.dy - 14)
          ..lineTo(top.dx - 8, top.dy - 6)
          ..lineTo(top.dx, top.dy - 18)
          ..lineTo(top.dx + 8, top.dy - 6)
          ..lineTo(top.dx + 16, top.dy - 14)
          ..lineTo(top.dx + 16, top.dy)
          ..close(),
        Paint()..color = const Color(0xFFF2B632));
  }
}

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

  /// How each runner was going when they last said so: when that was on
  /// their own clock, metres run, pace, seconds left of a turbo (or, below
  /// zero, of a stumble) and lane. The others' pages work out from it where
  /// the runner must be now.
  final going = <String, List<num>>{};

  @override
  void move(Member who, Map<String, dynamic> m) {
    super.move(who, m);
    final g = m['g'];
    if (g is! List || g.length != 5) return;
    if (g.any((e) => e is! num || !e.isFinite)) return;
    final n = [for (final e in g) (e as num).toDouble()];
    double tidy(double x) => (x * 100).round() / 100;
    going[who.id] = [
      tidy(n[0].clamp(0, 9999)),
      tidy(n[1].clamp(0, where[who.id] ?? 0)),
      tidy(n[2].clamp(0, 25)),
      tidy(n[3].clamp(-2, 2)),
      n[4].round().clamp(0, 2),
    ];
    dirty = true;
  }

  @override
  Map<String, dynamic> view() => {...super.view(), 'g': going};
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
      // Never backwards: a guess that ran too far waits where it is until
      // the player it stands for catches up with it.
      if (guess > o.shown) {
        o.shown += (guess - o.shown) * math.min(1.0, dt * 4);
      }
    }
  }

  /// Everyone here, best first: (id, how far).
  List<(String, double)> get order => [
        (me, mine),
        for (final e in seen.entries) (e.key, e.value.shown),
      ]..sort((a, b) => b.$2.compareTo(a.$2));

  /// This player among those around: two in front and one behind, or
  /// thereabouts. Only the first three wear their number, so nobody reads
  /// that they are the twentieth.
  void ranking(Canvas c, double x, double y) {
    final all = order;
    final at = all.indexWhere((e) => e.$1 == me);
    final from = (at - 2).clamp(0, math.max(0, all.length - 4)).toInt();
    final rows = [
      for (var i = from; i < math.min(from + 4, all.length); i++) i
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
                '${i < 3 ? '${i + 1}. ' : ''}${name.length > 12 ? '${name.substring(0, 11)}…' : name}',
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

/// A circuit seen from above: a closed loop with a few bends, different for
/// every [seed] and the same for everyone who gets that seed. The points
/// go round it once, inside a square from -1 to 1.
List<Offset> circuitShape(int seed, {int points = 240, bool calm = false}) {
  final r = math.Random(seed);
  // A circle whose radius swells and shrinks two, three and five times a
  // lap. It never crosses itself, and never comes close to.
  // A [calm] one bends less, and leaves more room in the middle.
  // Four and six more swells a lap give it more bends, a hairpin or two.
  final k = calm ? .6 : 1.0;
  final a2 = (.08 + r.nextDouble() * .08) * k,
      p2 = r.nextDouble() * math.pi * 2;
  final a3 = (.07 + r.nextDouble() * .08) * k,
      p3 = r.nextDouble() * math.pi * 2;
  final a4 = (.05 + r.nextDouble() * .05) * k,
      p4 = r.nextDouble() * math.pi * 2;
  final a5 = (.03 + r.nextDouble() * .04) * k,
      p5 = r.nextDouble() * math.pi * 2;
  final a6 = (.03 + r.nextDouble() * .03) * k,
      p6 = r.nextDouble() * math.pi * 2;
  final back = r.nextBool() ? 1.0 : -1.0; // which way round
  final raw = [
    for (var i = 0; i < points; i++)
      () {
        final t = back * i / points * math.pi * 2;
        final d = 1 +
            a2 * math.sin(2 * t + p2) +
            a3 * math.sin(3 * t + p3) +
            a4 * math.sin(4 * t + p4) +
            a5 * math.sin(5 * t + p5) +
            a6 * math.sin(6 * t + p6);
        return Offset(math.cos(t) * d, math.sin(t) * d);
      }()
  ];
  var box = Rect.fromPoints(raw.first, raw.first);
  for (final p in raw) {
    box = box.expandToInclude(Rect.fromPoints(p, p));
  }
  return [
    for (final p in raw)
      Offset((p.dx - box.center.dx) / (box.width / 2),
          (p.dy - box.center.dy) / (box.height / 2))
  ];
}

/// The typing race: everyone drives round the same circuit, a step for
/// every right letter of the words that come up.
class RaceMini extends GroupMini with _Others {
  RaceMini(super.seed, super.ctx) : shape = circuitShape(seed, calm: true) {
    _more();
  }

  /// Letters in a lap, in a stretch, and in a row for a push.
  static const lap = 48.0, stretch = 16, combo = 10, push = 3.0;

  /// Seconds the car spins after a wrong key.
  static const spin = .55;

  final _starts = <int>[0]; // where each word begins

  late final List<String> _pool = [
    for (final w in (wordLists[ctx.lang] ?? wordLists['ca']!).split(' '))
      if (RegExp(r'^[a-z]+$').hasMatch(w) &&
          w.length >= 3 &&
          w.length <= (ctx.older ? 8 : 5))
        w
  ];

  int get _wordAt => _starts.lastIndexWhere((i) => i <= at);

  /// The word being typed, and the one after it.
  String get currentWord => _word(_wordAt);
  String get nextWord => _word(_wordAt + 1);
  String _word(int i) =>
      i + 1 < _starts.length ? _all.substring(_starts[i], _starts[i + 1]) : '';

  final List<Offset> shape;
  final _letters = StringBuffer();
  String _all = '';
  int at = 0; // letters typed right
  double pos = 0; // steps along the road: letters and pushes
  double _shown = 0; // where the car is drawn, catching up
  int streak = 0, wrong = 0;
  double stall = 0;
  double _boost = 0, _lapFlash = 0, _press = 0;
  double _told = 0, _since = 0;

  void _more() {
    while (_all.length < at + stretch * 3) {
      // A handful of words, one after another.
      for (var i = 0; i < 4; i++) {
        _letters.write(_pool[rnd.nextInt(_pool.length)]);
        _starts.add(_letters.length);
      }
      _all = _letters.toString();
    }
  }

  /// The key to press now.
  String get currentLetter => _all[at];

  /// The keys of the word being typed, and of the next one.
  String get keys => currentWord;
  String get nextKeys => nextWord;
  int get laps => pos ~/ lap;

  @override
  double get mine => pos;
  @override
  double get topSpeed => 14;

  @override
  void step(double dt) {
    stall = math.max(0, stall - dt);
    _boost = math.max(0, _boost - dt);
    _lapFlash = math.max(0, _lapFlash - dt);
    _press = math.max(0, _press - dt);
    _shown += (pos - _shown) * math.min(1.0, dt * 7);
    follow(dt);
    _since += dt;
    if (_since >= .4 && pos - _told >= .5) {
      _since = 0;
      _told = pos;
      send({'x': pos});
    }
  }

  @override
  void finish() {
    if (pos > _told) send({'x': pos});
  }

  @override
  void key(String k) {
    // Only keys with a letter on them count, and none while spinning.
    if (k.length != 1 || k == ' ' || stall > 0) return;
    if (k != currentLetter) {
      streak = 0;
      wrong++;
      stall = spin;
      return;
    }
    final before = laps;
    at++;
    pos++;
    streak++;
    _press = .12;
    if (streak % combo == 0) {
      pos += push;
      _boost = 1;
    }
    if (laps > before) _lapFlash = 1.6;
    _more();
  }

  // ---- the picture

  ui.Picture? _track;
  double _trackW = 0;
  List<Offset> _road = const [];
  List<double> _along = const [];
  Rect _field = Rect.zero;
  double _wide = 30;

  /// Lays the circuit on a sheet [w] wide, and paints what never moves.
  void _lay(double w) {
    if (_track != null && _trackW == w) return;
    _track?.dispose();
    _trackW = w;
    final split = w > 620;
    // The circuit goes right round the sheet and the word and the hands
    // sit inside it; on a narrow screen they go underneath.
    _field = split
        ? Rect.fromLTWH(0, 0, w, MiniGame.high)
        : Rect.fromLTWH(0, 0, w, 250);
    _wide = (_field.shortestSide * .085).clamp(16.0, 34.0);
    final in_ = _field.deflate(_wide * .5 + 22);
    _road = [
      for (final p in shape)
        in_.center + Offset(p.dx * in_.width / 2, p.dy * in_.height / 2)
    ];
    var total = 0.0;
    _along = [0];
    for (var i = 0; i < _road.length; i++) {
      total += (_road[(i + 1) % _road.length] - _road[i]).distance;
      _along.add(total);
    }
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    // Grass, mown in stripes.
    c.drawRect(Rect.fromLTWH(0, 0, w, MiniGame.high),
        Paint()..color = const Color(0xFF7FB069));
    for (var x = -MiniGame.high; x < w; x += 64) {
      c.drawPath(
          Path()
            ..moveTo(x, MiniGame.high)
            ..lineTo(x + 32, MiniGame.high)
            ..lineTo(x + 32 + MiniGame.high * .35, 0)
            ..lineTo(x + MiniGame.high * .35, 0)
            ..close(),
          Paint()..color = const Color(0x12FFFFFF));
    }
    final line = Path()..addPolygon(_road, true);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    // Sand, then kerbs in red and white, then the tarmac.
    c.drawPath(line, stroke(const Color(0xFFE3CF9A), _wide + 30));
    c.drawPath(line, stroke(Vint.ink, _wide + 14));
    c.drawPath(line, stroke(Vint.paperLight, _wide + 9));
    for (final m in line.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 28) {
        c.drawPath(m.extractPath(d, math.min(m.length, d + 14)),
            stroke(Vint.red, _wide + 9));
      }
    }
    c.drawPath(line, stroke(const Color(0xFF4B4B52), _wide));
    for (final m in line.computeMetrics()) {
      for (var d = 6.0; d < m.length; d += 26) {
        c.drawPath(m.extractPath(d, math.min(m.length, d + 11)),
            stroke(const Color(0x99FFFFFF), 2));
      }
    }
    // The line: black and white squares right across the road.
    final a = _road[0], dir = _heading(0);
    final side = Offset(-dir.dy, dir.dx);
    const rows = 6;
    final sq = _wide / rows;
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < 2; j++) {
        final at =
            a + side * ((i - rows / 2 + .5) * sq) + dir * ((j - .5) * sq);
        c.save();
        c.translate(at.dx, at.dy);
        c.rotate(dir.direction);
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: sq, height: sq),
            Paint()..color = (i + j).isEven ? Colors.white : Vint.ink);
        c.restore();
      }
    }
    // Bushes and tyres, wherever the road leaves room.
    final r = math.Random(shape.length + (shape[7].dx * 1e6).round());
    for (var i = 0; i < 46; i++) {
      final p = Offset(_field.left + r.nextDouble() * _field.width,
          r.nextDouble() * _field.height);
      final near =
          _road.fold<double>(1e9, (m, q) => math.min(m, (q - p).distance));
      if (near < _wide * .5 + 26) continue;
      if (i % 5 == 0) {
        c.drawCircle(p, 7, Paint()..color = Vint.ink);
        c.drawCircle(p, 3, Paint()..color = const Color(0xFF7FB069));
      } else {
        final s = 8 + r.nextDouble() * 8;
        c.drawCircle(p + const Offset(2, 3), s,
            Paint()..color = const Color(0x33203A1E));
        c.drawCircle(p, s, Paint()..color = const Color(0xFF4F8F4A));
        c.drawCircle(p - Offset(s * .3, s * .3), s * .45,
            Paint()..color = const Color(0xFF6FAE5C));
      }
    }
    _track = rec.endRecording();
  }

  Offset _heading(int i) {
    final n = _road.length;
    final d = _road[(i + 2) % n] - _road[(i - 2 + n) % n];
    return d / math.max(d.distance, .001);
  }

  /// Where on the sheet a car that has done [steps] is, and where it faces.
  (Offset, Offset) place(double steps) {
    final total = _along.last;
    final want = (steps / lap % 1.0) * total;
    var lo = 0, hi = _road.length;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      _along[mid] <= want ? lo = mid : hi = mid;
    }
    final a = _road[lo], b = _road[(lo + 1) % _road.length];
    final f = (want - _along[lo]) / math.max(.001, _along[lo + 1] - _along[lo]);
    return (Offset.lerp(a, b, f)!, _heading(lo));
  }

  void _car(Canvas c, Look look, double steps, double lane,
      {bool mine = false, double turn = 0, Color? ring}) {
    final (p, dir) = place(steps);
    final at = p + Offset(-dir.dy, dir.dx) * lane;
    final s = _wide / 30 * (mine ? 1.9 : 1.0);
    if (mine) {
      // A beating glow under this player's car, so it is easy to find.
      final beat = .5 + .5 * math.sin(clock * 6);
      final glow = 17 * s + 4 * beat;
      c.drawCircle(
          at,
          glow,
          Paint()
            ..color = Vint.mustard.withAlpha((90 + 70 * beat).round())
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      c.drawCircle(
          at,
          glow * .8,
          Paint()
            ..color = Colors.white.withAlpha(220)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(dir.direction + turn);
    c.scale(s);
    final ink = Paint()
      ..color = Vint.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-12, -7, 26, 18), const Radius.circular(6)),
        Paint()..color = const Color(0x44000000));
    for (final x in [-8.0, 8.0]) {
      for (final y in [-9.0, 9.0]) {
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, y), width: 8, height: 5),
                const Radius.circular(2)),
            Paint()..color = Vint.ink);
      }
    }
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-13, -8, 26, 16), const Radius.circular(6));
    c.drawRRect(body, Paint()..color = look.scooter);
    c.drawRRect(body, ink);
    c.drawRect(const Rect.fromLTWH(9, -6, 3, 12), Paint()..color = Vint.ink);
    c.restore();
    // The driver's face, the right way up whichever way the car points.
    final r = 7.0 * s;
    final face = Rect.fromCircle(center: at, radius: r);
    c.drawCircle(at, r + 2.5, Paint()..color = ring ?? Vint.ink);
    c.drawCircle(at, r, Paint()..color = Vint.paperDark);
    c.save();
    c.clipPath(Path()..addOval(face));
    c.translate(at.dx - r * 1.2, at.dy - r);
    FaceIcon(look).paint(c, Size(r * 2.4, r * 2));
    c.restore();
    if (mine) {
      // And an arrow bobbing over it, pointing down at it.
      final tip = at - Offset(0, r + 8 + 4 * math.sin(clock * 5).abs());
      final arrow = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(tip.dx - 11, tip.dy - 15)
        ..lineTo(tip.dx + 11, tip.dy - 15)
        ..close();
      c.drawPath(arrow, Paint()..color = Vint.mustard);
      c.drawPath(
          arrow,
          Paint()
            ..color = Vint.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeJoin = StrokeJoin.round);
    }
  }

  @override
  void backdrop(Canvas c, double w) {
    _lay(w);
    calmLayer(c, w, () => c.drawPicture(_track!));
  }

  @override
  void draw(Canvas c, double w) {
    backdrop(c, w);
    scene(c, w);
  }

  Color _tint(String key) => fingerColor(key) ?? Vint.inkSoft;

  @override
  void scene(Canvas c, double w) {
    final split = w > 620;
    // The others first, each a little to one side, then this player on top.
    final ids = seen.keys.toList()..sort();
    for (var i = 0; i < ids.length; i++) {
      final m = party?.members[ids[i]];
      if (m == null) continue;
      final lane = ((i % 5) - 2) * _wide * .16;
      _car(c, lookOf(m.look, m.color, m.ride), seen[ids[i]]!.shown, lane,
          ring: Vint.teams[m.team.clamp(0, 1)]);
    }
    if (_boost > 0) {
      // A push: flames out of the back.
      final (p, dir) = place(_shown);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(
            p - dir * (_wide * (.7 + k * .3)),
            _wide * (.26 - k * .06),
            Paint()
              ..color = (k == 0 ? Vint.mustard : Vint.red)
                  .withAlpha((255 * _boost).round()));
      }
    }
    _car(c, ctx.look, _shown, 0,
        mine: true,
        turn: stall > 0 ? (1 - stall / spin) * math.pi * 2 : 0,
        ring: Vint.mustard);

    // In the middle of the circuit: the lap and who is ahead.
    final mid = _field.center;
    // The word and the hands are in the middle: the lap and the list go
    // to the corners. (On a narrow screen the list would not fit.)
    final ring = split;
    if (ring) {
      label(c, ctx.t('racelap').replaceFirst('{}', '${laps + 1}'),
          Offset(w - 70, 22), 24, Vint.paperLight);
      ranking(c, 8, 8);
      if (_lapFlash > 0) {
        label(c, ctx.t('racelapdone'), Offset(w - 90, 50), 22,
            Vint.mustard.withAlpha((255 * math.min(1, _lapFlash)).round()));
      }
    } else {
      label(c, ctx.t('racelap').replaceFirst('{}', '${laps + 1}'),
          mid - const Offset(0, 20), 24, Vint.paperLight);
      if (_lapFlash > 0) {
        label(c, ctx.t('racelapdone'), mid + const Offset(0, 26), 26,
            Vint.mustard.withAlpha((255 * math.min(1, _lapFlash)).round()));
      }
    }

    // The fingers' side: the word to type and the hands on the keyboard.
    final area = ring
        ? Rect.fromCenter(
            center: mid, width: math.min(w * .44, 440), height: 266)
        : Rect.fromLTWH(0, _field.bottom, w, MiniGame.high - _field.bottom);
    if (ring) {
      c.drawRRect(RRect.fromRectAndRadius(area, const Radius.circular(18)),
          Paint()..color = const Color(0xE6FBF1DA));
    } else {
      card(c, area.deflate(8), Vint.paperLight, radius: 14);
    }
    final x = area.center.dx, max = area.width - 40;
    var y = area.top + (ring ? 2 : 22);
    final now = currentLetter;
    {
      // The word to type: what is done, the letter to press, what is left.
      final word = currentWord, into = at - _starts[_wordAt];
      final tp = TextPainter(
        text: TextSpan(
            style: const TextStyle(
                fontFamily: 'Rubik', fontSize: 44, fontWeight: FontWeight.w800),
            children: [
              TextSpan(
                  text: word.substring(0, into),
                  style: const TextStyle(color: Vint.paperDark)),
              TextSpan(
                  text: word.substring(into, into + 1),
                  style: TextStyle(
                      color: stall > 0 ? Vint.red : _tint(now),
                      decoration: TextDecoration.underline)),
              TextSpan(
                  text: word.substring(into + 1),
                  style: const TextStyle(color: Vint.ink)),
            ]),
        textDirection: TextDirection.ltr,
      )..layout();
      final k = math.min(1.0, (max - 30) / tp.width);
      final box = Rect.fromCenter(
          center: Offset(x, y + (ring ? 38 : 44)),
          width: math.min(max, tp.width * k + 60),
          height: ring ? 62 : 76);
      card(c, box, Colors.white, radius: 14);
      c.save();
      c.translate(box.center.dx, box.center.dy);
      c.scale(k);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
      tp.dispose();
      y += ring ? 82 : 104;
    }

    // A dot for each right key in a row: ten of them is a push.
    for (var i = 0; i < combo; i++) {
      final p = Offset(x + (i - (combo - 1) / 2) * 15, y);
      final lit = i < streak % combo || _boost > .5;
      c.drawCircle(p, 5, Paint()..color = lit ? Vint.mustard : Vint.paperDark);
      c.drawCircle(
          p,
          5,
          Paint()
            ..color = Vint.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
    y += 16;
    final note = stall > 0
        ? ctx.t('raceoops')
        : _boost > 0
            ? ctx.t('racepush')
            : '${ctx.t('racenext')} ${nextKeys.toUpperCase().split('').join(' ')}';
    // (Inside the circuit there is no room for it: the hands get it.)
    if (!ring) {
      label(
          c,
          note,
          Offset(x, y + 4),
          17,
          stall > 0
              ? Vint.red
              : _boost > 0
                  ? Vint.mustard
                  : Vint.inkSoft,
          font: 'Rubik',
          weight: FontWeight.w600);
      y += 20;
    }

    // The keyboard, with a hand on it: the keys of this stretch in their
    // fingers' colours and the one to press ringed.
    final room = area.bottom - (ring ? 6 : 14) - y;
    if (room > 70) {
      final gw = math.min(max, room * 10.6 / 6.3);
      c.save();
      c.translate(x - gw / 2, y);
      HandGuide(
              spanish: ctx.lang != 'en',
              active: keys.split('').toSet(),
              fresh: stall > 0 ? '' : now)
          .paint(c, Size(gw, room));
      c.restore();
    }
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

/// A turbo on the floor of one lane: whoever glides over it shoots off.
class Turbo {
  Turbo(this.z, this.lane);
  final double z; // metres from the start
  final int lane;
  bool done = false, taken = false;

  static const long = 2.6;
}

/// Another runner on the course. Their page says now and then how they are
/// going; in between, this one works out where they must be by now, and
/// they get past the obstacles like anybody else.
class _Runner {
  // What they last said.
  double t = -1, told = 0, pace = 0, effect = 0;
  int lane = 1;

  /// How much later than their clock the quickest of their messages came.
  double late = 0;

  // What is drawn.
  double at = 0, v = 0; // metres run, and metres a second
  double x = 0, y = 0, vy = 0, fold = 0, spring = CourseMini._tall;
  bool turbo = false, hurt = false;

  /// How much of it is there, from 0 to 1: only the nearest few are shown,
  /// and they fade in and out.
  double seen = 0;

  /// Longest guess without news of them: then they slow down and wait.
  static const patience = 4.0;

  void hear(List<num> g, double clock) {
    final now = g[0].toDouble();
    if (now == t) return;
    final delay = clock - now;
    // (An earlier time than before: their page was loaded again.)
    late = t < 0 || now < t ? delay : math.min(delay, late + .05);
    final first = t < 0;
    t = now;
    told = g[1].toDouble();
    pace = g[2].toDouble();
    effect = g[3].toDouble();
    lane = g[4].toInt().clamp(0, 2);
    if (first) x = CourseMini.lanes[lane];
  }

  /// Seconds since what they last said was true. Everyone's clock starts
  /// with the game; if theirs clearly did not, it is worked out from how
  /// late their messages come.
  double age(double clock) {
    final skew = late >= -.3 && late <= 1.6 ? 0.0 : late - .4;
    return math.max(0, clock - t - skew);
  }

  void step(double dt, double clock, Iterable<Thing> things) {
    final old = age(clock), a = math.min(old, patience);
    final gain = effect > 0 ? CourseMini._push : CourseMini._trip - 1;
    final under = a < effect.abs();
    turbo = under && effect > 0;
    hurt = under && effect < 0;
    final want = told + pace * a + pace * gain * math.min(a, effect.abs());
    final going = old > patience ? 0.0 : pace * (under ? 1 + gain : 1);
    final off = want - at;
    if (off.abs() > 40) {
      // Too far out to make up on the way: it was out of sight, or nearly.
      at = want;
      v = going;
    } else {
      // A little faster or slower until it is where it should be: never a
      // leap, never a dead stop.
      final aim =
          math.max(0.0, going + (off * 1.4).clamp(-.45 * pace, .6 * pace));
      v += (aim - v) * math.min(1.0, dt * 5);
      at += v * dt;
    }

    // What is in front of them, and what they do about it.
    var to = lane;
    var flat = false;
    final fast = math.max(v, 4.0);
    for (final t in things) {
      final time = (t.z - at) / fast;
      if (time > .8 || t.z - at < -1.2) continue;
      switch (t.kind) {
        case Hurdle.block:
          if (t.lanes & (1 << to) != 0) {
            for (final l in [1, 0, 2]) {
              if (t.lanes & (1 << l) == 0) {
                to = l;
                break;
              }
            }
          }
        case Hurdle.wall:
        case Hurdle.hole:
          if (time > 0 && time < .22 && y == 0) vy = 6.6;
        case Hurdle.bar:
          if (time < .3) flat = true;
        case Hurdle.swing:
        case Hurdle.star:
          break;
      }
    }
    x += (CourseMini.lanes[to] - x) * math.min(1.0, dt * 9);
    vy -= 18 * dt;
    y = math.max(0, y + vy * dt);
    if (y == 0) vy = 0;
    fold += ((flat && y == 0 ? 1 : 0) - fold) * math.min(1.0, dt * 14);
    final rest = CourseMini._tall * (1 - fold * .9);
    final reach =
        y == 0 || y < CourseMini._reach ? rest + y : CourseMini._tall * .55;
    spring += (reach - spring) * math.min(1.0, dt * 26);
  }
}

/// The obstacle course: you run into the screen along a track in the sky.
/// Arrows change lane, space jumps, the down arrow ducks.
class CourseMini extends GroupMini with _Others {
  CourseMini(int seed, MiniCtx ctx)
      : _luck = math.Random(seed ^ 0x7B0),
        super(seed, ctx);

  /// Where the turbos go: apart, but the same for everyone too.
  final math.Random _luck;
  final turbos = <Turbo>[];
  double turbo = 0; // seconds left of the push

  /// How long a turbo lasts, how much faster it goes, and how much is left
  /// of the pace after a knock.
  static const _turboLong = 1.2, _push = .45, _trip = .42;

  final _runners = <String, _Runner>{};

  /// How far another runner may be and still be seen, in metres. Whoever
  /// is further ahead is out of sight, not a dot nobody can reach.
  static const _sight = 34.0;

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
  double _since = 0;
  double _landed = -9; // when it last came down from a jump

  @override
  double get mine => dist + bonus;
  @override
  double get topSpeed => 34;

  /// The pace without knocks or turbos.
  double get pace =>
      math.min(ctx.older ? 22.0 : 18.0, (ctx.older ? 11.0 : 9.0) + dist * .006);

  double get speed => stumble > 0
      ? pace * _trip
      : pace * (1 + _push * math.min(1.0, turbo / .25));

  @override
  void hear(Map<String, dynamic> view, PartyState s) {
    super.hear(view, s);
    _runners.removeWhere((id, _) => !seen.containsKey(id));
    final g = view['g'];
    if (g is! Map) return;
    for (final id in seen.keys) {
      final said = g[id];
      if (said is! List || said.length != 5) continue;
      if (said.any((e) => e is! num)) continue;
      _runners.putIfAbsent(id, _Runner.new).hear(said.cast<num>(), clock);
    }
  }

  @override
  void follow(double dt) {
    double off(_Runner r) => (r.at - dist).abs();
    final near = (_runners.values.where((r) => off(r) < _sight).toList()
          ..sort((a, b) => off(a).compareTo(off(b))))
        .take(5)
        .toSet();
    for (final r in _runners.values) {
      r.seen = (r.seen + (near.contains(r) ? dt : -dt) / .7).clamp(0.0, 1.0);
    }
    for (final e in _runners.entries) {
      final r = e.value..step(dt, clock, things);
      // In the ranking the stars count too, as in the points.
      final o = seen[e.key];
      if (o != null) o.shown = r.at + math.max(0, o.told - r.told);
    }
  }

  /// Tells the others how this runner is going. Only the latest matters:
  /// it takes the place of whatever has not gone out yet.
  void _tell() {
    double tidy(double x) => (x * 100).round() / 100;
    out.clear();
    send({
      'x': tidy(mine),
      'g': [
        tidy(clock),
        tidy(dist),
        tidy(pace),
        tidy(stumble > 0 ? -stumble : turbo),
        lane
      ],
    });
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
      // Now and then a turbo, with a clear stretch behind it to enjoy it.
      if (_luck.nextInt(4) == 0) {
        turbos.add(Turbo(_made + 9, _luck.nextInt(3)));
        _made += 26;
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
    turbo = 0;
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
    _lay();
    follow(dt);
    turbo = math.max(0, turbo - dt);
    stumble = math.max(0, stumble - dt);
    duck = math.max(0, duck - dt);
    _fold += ((duck > 0 && y == 0 ? 1 : 0) - _fold) * math.min(1.0, dt * 18);
    dist += speed * dt;
    x += (lanes[lane] - x) * math.min(1.0, dt * 13);
    final high = y > 0;
    vy -= 18 * dt;
    y = math.max(0, y + vy * dt);
    if (y == 0) {
      vy = 0;
      if (high) _landed = clock;
    }
    // The accordion in a jump: it stretches from the track as the ball
    // goes up, lets go and tucks itself in under the ball, reaches down
    // for the track again, and is squashed and springs back on landing.
    if (y > 0) {
      final to = y < _reach ? _rest + y : _rest * .55;
      _spring += (to - _spring) * math.min(1.0, dt * 26);
    } else {
      final since = clock - _landed;
      final squash =
          since < .7 ? .4 * math.exp(-since * 7) * math.cos(since * 24) : 0.0;
      _spring = _rest * (1 - squash);
    }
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
    for (final t in turbos) {
      if (t.done || dist < t.z) continue;
      if (dist > t.z + Turbo.long) {
        t.done = true;
      } else if (_myLane == t.lane && y < .25 && stumble <= 0) {
        t.done = t.taken = true;
        turbo = _turboLong;
      }
    }
    turbos.removeWhere((t) => t.z < dist - 8);
    // Always something fresh to go out with the next batch.
    _since += dt;
    if (_since >= .1) {
      _since = 0;
      _tell();
    }
  }

  @override
  void finish() => _tell();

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

  /// How far the accordion under the ball is folded: 1 when ducking.
  double _fold = 0;

  /// How long the accordion is right now, in the track's units, and how
  /// long when it just stands there. It lets go of the track once the
  /// ball is [_reach] up.
  double _spring = _tall;
  static const _tall = .62, _reach = .6;
  double get _rest => _tall * (1 - _fold * .9);

  /// The colours of the track change every so often, and every other
  /// stretch runs through a tunnel.
  static const _stretch = 90.0;
  static const _zones = [
    (
      Color(0xFF2FB5A0),
      Color(0xFF27A08D),
      Color(0xFFE0483A),
      Color(0xFF1B7A6C)
    ),
    (
      Color(0xFF7B6FD6),
      Color(0xFF6A5EC2),
      Color(0xFFF0B429),
      Color(0xFF453C8A)
    ),
    (
      Color(0xFFF0934A),
      Color(0xFFDF8038),
      Color(0xFF3565C9),
      Color(0xFF9A5220)
    ),
    (
      Color(0xFF4FA3E0),
      Color(0xFF3F90CC),
      Color(0xFFE2457D),
      Color(0xFF2A628E)
    ),
  ];
  int _zone(double zw) => (zw / _stretch).floor() % _zones.length;
  bool _tunnel(double zw) => (zw / _stretch).floor().isOdd;

  /// A point of the tunnel's arch at [z]: [f] goes from 0 on the left,
  /// over the top, to 1 on the right.
  Offset _arch(double f, double z) => _at(
      -(_half + .9) * math.cos(f * math.pi), 3.5 * math.sin(f * math.pi), z);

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
    // Which of its three looks this one has: always the same for it.
    final look = (t.z * 3.7).floor() % 3;
    switch (t.kind) {
      case Hurdle.block:
        for (var l = 0; l < 3; l++) {
          if (t.lanes & (1 << l) == 0) continue;
          final (front, top) = const [
            (Color(0xFFE2457D), Color(0xFFFF8FB1)),
            (Color(0xFF2F9E6B), Color(0xFF7BD6A4)),
            (Color(0xFFF0934A), Color(0xFFFFC38A)),
          ][look];
          _box(c, lanes[l] - .72, lanes[l] + .72, z, look == 1 ? 1.05 : .85, .9,
              front, top);
          // A warning stripe.
          c.drawPath(
              _quad(_at(lanes[l] - .72, .5, z), _at(lanes[l] + .72, .5, z),
                  _at(lanes[l] + .72, .3, z), _at(lanes[l] - .72, .3, z)),
              Paint()..color = const Color(0xFFFFF3E4));
        }
      case Hurdle.wall:
        final (front, top) = const [
          (Color(0xFFF0B429), Color(0xFFFFE08A)),
          (Color(0xFFE0483A), Color(0xFFFF9C8A)),
          (Color(0xFF8FD3F4), Color(0xFFE8F7FF)),
        ][look];
        _box(c, -_half, _half, z, .55, .5, front, top);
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
            Paint()
              ..color = const [
                Color(0xFF3565C9),
                Color(0xFF7B4FD6),
                Color(0xFF2F9E6B)
              ][look]);
        if (look == 1) {
          // A beam of light instead of a banner: it glows.
          c.drawLine(
              _at(-_half, 1.55, z),
              _at(_half, 1.55, z),
              Paint()
                ..blendMode = BlendMode.plus
                ..color = const Color(0xAAFF7AF0)
                ..strokeWidth = math.max(3, 70 * s)
                ..maskFilter = MaskFilter.blur(BlurStyle.normal, 18 * s + 1));
        }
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
        c.drawCircle(
            ball,
            64 * s,
            Paint()
              ..color = const [
                Color(0xFF7B4FD6),
                Color(0xFFF0934A),
                Color(0xFF4A5560)
              ][look]);
        if (look == 2) {
          // Spikes all round it.
          for (var i = 0; i < 10; i++) {
            final d = Offset(math.cos(i * math.pi / 5 + clock),
                math.sin(i * math.pi / 5 + clock));
            c.drawLine(
                ball + d * 60 * s,
                ball + d * 88 * s,
                Paint()
                  ..color = const Color(0xFF201A44)
                  ..strokeWidth = math.max(2, 14 * s)
                  ..strokeCap = StrokeCap.round);
          }
        }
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

  /// A turbo: a lit panel on the floor with arrows running forwards.
  void _pad(Canvas c, Turbo t) {
    final z = t.z - dist;
    if (z < -2.4 || z > 80) return;
    final mid = lanes[t.lane];
    Path flat(double x0, double x1, double z0, double z1) =>
        _quad(_at(x0, 0, z0), _at(x1, 0, z0), _at(x1, 0, z1), _at(x0, 0, z1));
    c.drawPath(flat(mid - .72, mid + .72, z, z + Turbo.long),
        Paint()..color = const Color(0xFF201A44));
    c.drawPath(
        flat(mid - .64, mid + .64, z + .1, z + Turbo.long - .1),
        Paint()
          ..color =
              t.taken ? const Color(0xFFFFE08A) : const Color(0xFFF2701D));
    const thick = .38, tip = .42;
    const room = Turbo.long - .2 - thick - tip;
    for (var i = 0; i < 3; i++) {
      final f = (i / 3 + clock * 1.3) % 1;
      final a = z + .1 + f * room;
      // They fade in at the back and out at the front.
      final lit = math.sin(f * math.pi);
      c.drawPath(
          Path()
            ..addPolygon([
              _at(mid - .52, 0, a),
              _at(mid, 0, a + tip),
              _at(mid + .52, 0, a),
              _at(mid + .52, 0, a + thick),
              _at(mid, 0, a + thick + tip),
              _at(mid - .52, 0, a + thick),
            ], true),
          Paint()
            ..color = const Color(0xFFFFF3B0).withAlpha((255 * lit).round()));
    }
  }

  /// The fire a turbo leaves behind a ball standing at [feet].
  void _flames(Canvas c, Offset feet, double unit, double f) {
    for (final side in [-1.0, 1.0]) {
      final wave = 1 + .12 * math.sin(clock * 22 + side);
      for (final (k, colour) in const [
        (1.0, Color(0xFFE0483A)),
        (.68, Color(0xFFF2901D)),
        (.36, Color(0xFFFFF3B0)),
      ]) {
        final from = feet + Offset(side * unit * .3, -unit * .16);
        final wide = unit * .17 * k, long = unit * .75 * k * f * wave;
        final end = from + Offset(side * long * .55, long * .8);
        c.drawPath(
            Path()
              ..moveTo(from.dx - wide, from.dy)
              ..quadraticBezierTo(
                  from.dx - wide, from.dy + long * .5, end.dx, end.dy)
              ..quadraticBezierTo(
                  from.dx + wide, from.dy + long * .5, from.dx + wide, from.dy)
              ..arcToPoint(Offset(from.dx - wide, from.dy),
                  radius: Radius.circular(wide), clockwise: false)
              ..close(),
            Paint()..color = colour.withAlpha((230 * math.min(1, f)).round()));
      }
    }
  }

  /// The player on the track: a little round craft that glides, in their
  /// colour and with their face on it. Nothing on it spins or flickers.
  void _ball(Canvas c, Offset feet0, double unit, Look look,
      {double fold = 0,
      double? spring,
      bool hurt = false,
      double stretch = 0,
      double alpha = 1}) {
    var feet = feet0;
    final r = unit * .42;
    // The accordion it rides on, all in one piece: tall when it stands,
    // pressed flat to go under a bar, pulled long in a jump.
    final tall = unit * (spring ?? _tall * (1 - fold * .9));
    Color shade(Color x) => x.withAlpha((255 * alpha).round());
    const pleats = 5;
    final out = r * .78, inn = r * .5;
    final sides = Path()..moveTo(feet.dx - inn, feet.dy);
    for (var i = 1; i <= pleats * 2; i++) {
      sides.lineTo(
          feet.dx - (i.isOdd ? out : inn), feet.dy - tall * i / (pleats * 2));
    }
    for (var i = pleats * 2; i >= 0; i--) {
      sides.lineTo(
          feet.dx + (i.isOdd ? out : inn), feet.dy - tall * i / (pleats * 2));
    }
    sides.close();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    c.drawPath(sides, Paint()..color = shade(const Color(0xFF4A515C)));
    // The folds: a bright ridge where it sticks out, a dark crease where
    // it goes in.
    for (var i = 1; i < pleats * 2; i++) {
      final y0 = feet.dy - tall * i / (pleats * 2);
      final half = i.isOdd ? out : inn;
      c.drawLine(
          Offset(feet.dx - half, y0),
          Offset(feet.dx + half, y0),
          line
            ..color = shade(
                i.isOdd ? const Color(0xFFA9B4BE) : const Color(0xFF262A31))
            ..strokeWidth = math.max(1.2, unit * (i.isOdd ? .035 : .025)));
    }
    c.drawPath(
        sides,
        line
          ..color = shade(Vint.ink)
          ..strokeWidth = math.max(1.5, r * .07));
    // A plate at each end.
    for (final y0 in [feet.dy, feet.dy - tall]) {
      final plate = Rect.fromCenter(
          center: Offset(feet.dx, y0),
          width: r * 1.7,
          height: math.max(3, unit * .07));
      c.drawRRect(
          RRect.fromRectAndRadius(plate, Radius.circular(plate.height / 2)),
          Paint()..color = shade(const Color(0xFF8E99A3)));
    }
    feet = feet - Offset(0, tall);
    final colour = look.scooter;
    Color a(Color x) => x.withAlpha((x.a * 255 * alpha).round());
    final base =
        hurt ? Color.lerp(colour, const Color(0xFFE0483A), .6)! : colour;
    c.save();
    c.translate(feet.dx, feet.dy);
    c.scale(1 + fold * .12 - stretch * .3, 1 - fold * .12 + stretch * .5);
    final mid = Offset(0, -r);
    c.drawCircle(
        mid,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.45),
            colors: [
              a(Color.lerp(base, Colors.white, .5)!),
              a(base),
              a(Color.lerp(base, Vint.ink, .4)!)
            ],
            stops: const [0, .6, 1],
          ).createShader(Rect.fromCircle(center: mid, radius: r)));
    c.drawCircle(
        mid,
        r,
        Paint()
          ..color = a(Vint.ink)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, r * .07));
    // The face, in a round window.
    final q = r * .62;
    c.drawCircle(mid, q + r * .06, Paint()..color = a(Vint.ink));
    c.drawCircle(mid, q, Paint()..color = a(Vint.paperLight));
    if (alpha > .9) {
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: mid, radius: q)));
      c.translate(mid.dx - q * 1.2, mid.dy - q);
      FaceIcon(look).paint(c, Size(q * 2.4, q * 2));
      c.restore();
    }
    c.restore();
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
            colors: [Color(0xFF4E84B4), Color(0xFFA2C3D2), Color(0xFFE8DEC8)],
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

    // Changing lane tips the whole track a little towards that side, as if
    // the ball rolled down it.
    c.save();
    c.translate(w / 2, h);
    c.rotate(((lanes[lane] - x) * .045).clamp(-.07, .07));
    c.translate(-w / 2, -h);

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
          Paint()..color = band ? _zones[_zone(zw)].$1 : _zones[_zone(zw)].$2);
      for (final side in [-1.0, 1.0]) {
        c.drawPath(
            _quad(_at(side * _half, 0, z0), _at(side * (_half + .28), 0, z0),
                _at(side * (_half + .28), 0, z1), _at(side * _half, 0, z1)),
            Paint()
              ..color = zw.toInt().isEven
                  ? _zones[_zone(zw)].$3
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
            Paint()..color = _zones[_zone(zw)].$4);
      }
    }
    // The tunnels: ribs over the track and walls between them, the
    // furthest first, with a line of lights along the top.
    const rib = 6.0, parts = 10;
    for (var zw = (dist / rib).floorToDouble() * rib + 78;
        zw > dist - 3;
        zw -= rib) {
      if (!_tunnel(zw)) continue;
      final z0 = zw - dist, z1 = z0 + rib;
      final zone = _zones[_zone(zw)];
      {
        for (var k = 0; k < parts; k++) {
          final f0 = k / parts, f1 = (k + 1) / parts;
          c.drawPath(
              _quad(_arch(f0, z0), _arch(f1, z0), _arch(f1, z1), _arch(f0, z1)),
              Paint()
                ..color = Color.lerp(zone.$4, const Color(0xFF14121E),
                    (k + (zw ~/ rib)).isEven ? .55 : .7)!);
        }
      }
      final glow = Paint()
        ..color = zone.$3
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, 12 * _s(z0));
      final hoop = Path()
        ..addPolygon(
            [for (var k = 0; k <= parts; k++) _arch(k / parts, z0)], false);
      c.drawPath(hoop, glow);
      c.drawCircle(_arch(.5, z0 + rib / 2), math.max(1.5, 14 * _s(z0)),
          Paint()..color = const Color(0xFFFFF3B0));
    }
    // Flags along the sides, to feel the speed.
    for (var zw = (dist / 8).floorToDouble() * 8 + 72; zw > dist - 2; zw -= 8) {
      if (_tunnel(zw)) continue;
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

    for (final t in turbos.reversed) {
      _pad(c, t);
    }

    // Everything on the track, the furthest first; the other runners
    // among it, as ghosts; then this runner; then what is already behind.
    final ahead = things.where((t) => t.z - dist > .3).toList()
      ..sort((a, b) => b.z.compareTo(a.z));
    final ghosts = [
      // By metres run, without the stars: beside whatever they are beside.
      for (final e in _runners.entries)
        if (e.value.seen > 0 &&
            e.value.at - dist > -3 &&
            e.value.at - dist < _sight + 10)
          (e.key, e.value.at - dist)
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    var g = 0;
    void ghostsBefore(double z) {
      while (g < ghosts.length && ghosts[g].$2 >= z) {
        final (id, gz) = ghosts[g++];
        final m = party?.members[id];
        if (m == null) continue;
        final o = _runners[id]!;
        // A little to one side, always the same, so two in a lane show.
        final aside = (id.codeUnits.fold<int>(3, (a, b) => a * 7 + b) % 3 - 1);
        final gx = o.x + aside * .28, unit = _unit * _s(gz);
        final top = o.y > 0 ? o.y + _tall : o.spring;
        final feet = _at(gx, math.max(0, top - o.spring), gz);
        // They fade in far away, and out as they fall behind.
        // (Quickly: what is behind the player is in front of the picture.)
        final fade = o.seen *
            math.min(((gz + 1.8) / 1.8).clamp(0.0, 1.0),
                ((_sight + 10 - gz) / 12).clamp(0.0, 1.0));
        c.drawOval(
            Rect.fromCenter(
                center: _at(gx, 0, gz), width: unit * .75, height: unit * .16),
            Paint()
              ..color = const Color(0xFF201A44).withAlpha((60 * fade).round()));
        if (o.turbo) _flames(c, feet, unit, .8 * fade);
        _ball(c, feet, unit, lookOf(m.look, m.color, m.ride),
            fold: o.fold,
            spring: math.min(o.spring, top),
            hurt: o.hurt,
            stretch: (o.vy * .012).clamp(-.12, .16),
            alpha: .6 * fade);
        if (gz < 30) {
          label(c, m.name, feet - Offset(0, 1.75 * unit),
              math.max(10, 20 * _s(gz) + 6),
              Vint.teams[m.team.clamp(0, 1)].withAlpha((255 * fade).round()),
              font: 'Rubik', weight: FontWeight.w800);
        }
      }
    }

    for (final t in ahead) {
      ghostsBefore(t.z - dist);
      _thing(c, t);
    }
    ghostsBefore(.3);
    // The ball flies; the accordion hangs on to the track while it can.
    final top = y > 0 ? y + _rest : _spring;
    final feet = _at(x, math.max(0, top - _spring), 0);
    c.drawOval(
        Rect.fromCenter(
            center: _at(x, 0, 0), width: 74 - y * 22, height: 16 - y * 4),
        Paint()..color = const Color(0x55201A44));
    // Dust where it has just landed, or where it slides.
    final since = clock - _landed;
    if (since < .35 || (duck > 0 && y == 0)) {
      final f = duck > 0 ? (clock * 3) % 1 : since / .35;
      for (final side in [-1.0, 1.0]) {
        c.drawCircle(
            _at(x, 0, 0) + Offset(side * (26 + f * 34), -6 - f * 10),
            9 + f * 12,
            Paint()
              ..color =
                  const Color(0xFFFFFFFF).withAlpha((170 * (1 - f)).round()));
      }
    }
    if (turbo > 0) _flames(c, feet, _unit, math.min(1.0, turbo / .4));
    // The player glides along: up for a jump, flat to duck, red for a
    // moment after a knock.
    _ball(c, feet, _unit, ctx.look,
        fold: _fold,
        spring: math.min(_spring, top),
        hurt: stumble > .45,
        stretch: (vy * .012).clamp(-.12, .16));
    // Not what is right at the eye: it would fill the screen.
    for (final t in things.where((t) => t.z - dist <= .3 && t.z - dist > -.7)) {
      _thing(c, t);
    }
    ghostsBefore(-99);
    c.restore();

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
    if (clock < 5) {
      final tip = Rect.fromCenter(
          center: Offset(w / 2, 34), width: math.min(w - 380, 520), height: 40);
      if (tip.width > 200) {
        card(c, tip, const Color(0xE6FFF8E7), radius: 20, edge: 2, drop: 3);
        label(c, ctx.t('coursekeys'), tip.center, 17, Vint.ink,
            font: 'Rubik', weight: FontWeight.w800, maxWidth: tip.width - 16);
      }
    }
    if (turbo > 0) {
      label(c, 'TURBO!', Offset(w / 2, 92), 40,
          Vint.mustard.withAlpha((255 * math.min(1, turbo / .4)).round()));
    }
    if (stumble > .55) {
      c.drawRect(all, Paint()..color = const Color(0xFFE0483A).withAlpha(60));
    }
  }
}
