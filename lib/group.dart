import 'dart:math' as math;

import 'group_strings.dart';
import 'minigames_live.dart';
import 'party.dart';

/// The rules of the minigames that the whole class plays together. They run
/// on the teacher's page only: the pupils send their moves, and everyone
/// gets back what [GroupRules.view] says. Their screens are in
/// minigames_group.dart.
final Map<String, GroupRules Function(int seed, PartyState party)> groupRules =
    {
  'bomb': BombRules.new,
  'tug': TugRules.new,
  'alike': AlikeRules.new,
  'thieves': ThievesRules.new,
  'sea': SeaRules.new,
  'draw': DrawRules.new,
  ...liveRules,
};

/// How many players a minigame needs to make sense. The rest need none.
const minPlayers = {
  'bomb': 2,
  'tug': 2,
  'alike': 4,
  'thieves': 3,
  'sea': 2,
  'draw': 4,
  'race': 2,
  'wall': 2,
  'ttower': 2,
};

/// Seconds between the teacher's messages while a group game has news.
const groupBeat = .4;

abstract class GroupRules {
  GroupRules(int seed, this.party) : rnd = math.Random(seed);
  final math.Random rnd;

  /// The game as it is now: the rules read its members and give them points.
  final PartyState party;

  /// Something changed that the pupils should hear about soon.
  bool dirty = true;

  bool get older => party.age >= 13;

  /// Who is on team [t] and connected.
  List<Member> team(int t) => party.team(t).where((m) => m.on).toList();
  List<Member> get everyone => [...team(0), ...team(1)];

  void add(Member m, int points) {
    m.pts = math.max(0, m.pts + points);
    dirty = true;
  }

  /// The game has been won before its time was up: the teacher's page
  /// lets it run a few seconds more, to see how it ended, and closes it.
  bool over = false;

  /// Seconds this game has been running, on the teacher's page.
  double clock = 0;
  final _saved = <String, (double, double)>{}; // when, and how many left

  /// The teacher's page calls this every frame.
  void run(double dt) {
    clock += dt;
    tick(dt);
  }

  /// How many of the [want] things [m] asks for it may do now. Each player
  /// earns [rate] of them a second and can save up to [most], enough for a
  /// batch of moves that arrives late. The pupils' pages keep the pace
  /// themselves; this is for whoever sends more than a page ever would.
  int allow(Member m, double rate, double most, [int want = 1]) {
    final was = _saved[m.id];
    final have =
        was == null ? most : math.min(most, was.$2 + (clock - was.$1) * rate);
    final got = math.max(0, math.min(want, have.floor()));
    _saved[m.id] = (clock, have - got);
    return got;
  }

  void tick(double dt);

  /// A move from [who]. Whatever is in [m] came over the network: it may be
  /// anything.
  void move(Member who, Map<String, dynamic> m);

  /// What everyone sees. It travels as JSON.
  Map<String, dynamic> view();
}

/// A whole number out of something that came over the network, or null.
int? intOf(Object? x) => x is num && x.isFinite ? x.toInt() : null;

double _tenths(double x) => (math.max(0.0, x) * 10).round() / 10;

// -------------------------------------------------------------------- bomb

/// The hot bomb: the team that has it types words to throw it to the other.
class BombRules extends GroupRules {
  BombRules(super.seed, super.party) {
    _light(rnd.nextInt(2));
  }

  int holder = 0;
  int done = 0; // words typed since it landed on this team
  double fuse = 0, _whole = 1;
  double pause = 0; // after it goes off
  int booms = 0;
  int _heat = 0;

  /// Words it takes to throw it: it depends on how many there are to type.
  int get need => math.max(1, (team(holder).length * .6).round());

  void _light(int t) {
    holder = t;
    done = 0;
    fuse = _whole = 14 + rnd.nextDouble() * 14;
    dirty = true;
  }

  int get heat => fuse / _whole > .6
      ? 0
      : fuse / _whole > .3
          ? 1
          : 2;

  @override
  void tick(double dt) {
    if (pause > 0) {
      pause -= dt;
      if (pause <= 0) _light(1 - holder);
      return;
    }
    fuse -= dt;
    if (heat != _heat) {
      _heat = heat;
      dirty = true;
    }
    if (fuse > 0) return;
    for (final m in team(holder)) {
      add(m, -50);
    }
    for (final m in team(1 - holder)) {
      add(m, 60);
    }
    booms++;
    pause = 3;
    dirty = true;
  }

  @override
  void move(Member who, Map<String, dynamic> m) {
    // Nobody types a word much faster than this.
    if (m['w'] == null || allow(who, 1.5, 8) == 0) return;
    final hot = pause <= 0 && who.team == holder;
    add(who, hot ? 35 : 20);
    if (!hot) return;
    if (++done >= need) {
      holder = 1 - holder;
      done = 0;
    }
  }

  @override
  Map<String, dynamic> view() => {
        'h': holder,
        'd': done,
        'n': need,
        'f': heat,
        'b': pause > 0,
        'k': booms,
      };
}

// --------------------------------------------------------------------- tug

/// Tug of war: each team pulls as well as its players keep the beat.
class TugRules extends GroupRules {
  TugRules(super.seed, super.party);

  double pos = 0; // 1: the red team has won the heat, -1: the blue one
  double heat = 0; // seconds of this heat
  double pause = 0;
  int won = -1; // who won the last heat, 2 for a draw
  final heats = [0, 0];

  @override
  void tick(double dt) {
    if (pause > 0) {
      pause -= dt;
      if (pause <= 0) {
        pos = heat = 0;
        won = -1;
        dirty = true;
      }
      return;
    }
    heat += dt;
    if (pos.abs() < 1 && heat < 40) return;
    won = pos > .03
        ? 0
        : pos < -.03
            ? 1
            : 2;
    if (won < 2) heats[won]++;
    for (final m in everyone) {
      if (won == 2) add(m, 40);
      if (won == m.team) add(m, 120);
    }
    pause = 3;
    dirty = true;
  }

  @override
  void move(Member who, Map<String, dynamic> m) {
    // The beat allows two pulls every .38 seconds at the very most.
    final p = allow(who, 5.5, 28, (intOf(m['p']) ?? 0).clamp(0, 8));
    if (p == 0) return;
    add(who, p * 4);
    if (pause > 0) return;
    // Shared out among the team, so more hands do not pull harder.
    final pull = .06 * p / math.max(1, team(who.team).length);
    pos = (pos + (who.team == 0 ? pull : -pull)).clamp(-1.0, 1.0);
  }

  @override
  Map<String, dynamic> view() => {
        'x': (pos * 1000).round() / 1000,
        'b': pause > 0,
        'w': won,
        'k': heats,
      };
}

// ------------------------------------------------------- everybody chooses

/// Everyone chooses in secret, then all the choices are shown.
abstract class ChoiceRules extends GroupRules {
  ChoiceRules(super.seed, super.party);

  static const askSeconds = 9.0, showSeconds = 3.0;
  double left = askSeconds;
  bool shown = false;
  int turn = 0;
  final votes = <String, int>{};

  int get options;

  /// The choices are in: gives the points.
  void settle();

  /// A new question.
  void next();

  @override
  void tick(double dt) {
    left -= dt;
    if (left > 0) return;
    if (shown) {
      votes.clear();
      turn++;
      next();
      left = askSeconds;
    } else {
      settle();
      left = showSeconds;
    }
    shown = !shown;
    dirty = true;
  }

  @override
  void move(Member who, Map<String, dynamic> m) {
    final v = intOf(m['v']);
    if (shown || m['n'] != turn || v == null || v < 0 || v >= options) return;
    votes[who.id] = v;
    dirty = true;
    // All in: no need to wait, but leave time for a change of mind.
    if (everyone.every((m) => votes.containsKey(m.id))) {
      left = math.min(left, 1);
    }
  }

  @override
  Map<String, dynamic> view() => {
        'n': turn,
        'l': _tenths(left),
        's': shown,
        'c': votes.length,
        // Who has chosen, but not what: a page whose choice got lost on the
        // way sees that it is missing here and sends it again.
        if (!shown) 'w': votes.keys.toList(),
        if (shown) 'v': votes,
      };
}

/// Think alike: choose what most of your team will choose.
class AlikeRules extends ChoiceRules {
  AlikeRules(super.seed, super.party) {
    _order = List.generate(alikeCount, (i) => i)..shuffle(rnd);
  }

  late final List<int> _order;

  @override
  int get options => 2;

  @override
  void next() {}

  /// What choosing like the whole team is worth, and what a player alone
  /// in a team gets, having nobody to agree with.
  static const most = 250, alone = 125;

  /// The more of your team chose like you, the more points: all of [most]
  /// if everyone did, nothing if nobody did. Whatever the size of the team,
  /// choosing at random gives half of it, so small teams win nothing by it.
  @override
  void settle() {
    for (var t = 0; t < 2; t++) {
      final ms = team(t).where((m) => votes.containsKey(m.id)).toList();
      final a = ms.where((m) => votes[m.id] == 0).length, b = ms.length - a;
      for (final m in ms) {
        final like = (votes[m.id] == 0 ? a : b) - 1;
        add(m,
            ms.length == 1 ? alone : (most * like / (ms.length - 1)).round());
      }
    }
  }

  @override
  Map<String, dynamic> view() =>
      {...super.view(), 'q': _order[turn % _order.length]};
}

/// Treasure thieves: whoever opens the same chest shares what is inside.
class ThievesRules extends ChoiceRules {
  ThievesRules(super.seed, super.party) {
    next();
  }

  List<int> chests = [];
  bool mystery = false; // the last chest does not say what it holds

  @override
  int get options => chests.length;

  @override
  void next() {
    final n = everyone.length >= 7 ? 5 : 4;
    final values = <int>{};
    while (values.length < n) {
      values.add(180 + rnd.nextInt(28) * 30);
    }
    chests = values.toList();
    mystery = older;
    if (mystery) chests[n - 1] = rnd.nextInt(45) * 30;
  }

  int share(int chest) {
    // Only among those still here: whoever left takes nothing with them.
    final here = {for (final m in everyone) m.id};
    final n = votes.entries
        .where((e) => e.value == chest && here.contains(e.key))
        .length;
    return n == 0 ? 0 : (chests[chest] / n).round();
  }

  @override
  void settle() {
    for (final m in everyone) {
      final v = votes[m.id];
      if (v != null) add(m, share(v));
    }
  }

  @override
  Map<String, dynamic> view() => {
        ...super.view(),
        // -1: nobody knows yet.
        'p': [
          for (var i = 0; i < chests.length; i++)
            mystery && !shown && i == chests.length - 1 ? -1 : chests[i]
        ],
      };
}

// --------------------------------------------------------------------- sea

/// One team's sea, with its hidden ships.
class Sea {
  Sea(this.n, List<int> sizes, math.Random r) {
    // Ships never touch. If one does not fit anywhere, start again.
    while (ships.length < sizes.length) {
      ships.clear();
      for (final size in sizes) {
        for (var tries = 0; tries < 200; tries++) {
          final flat = r.nextBool();
          final x = r.nextInt(flat ? n - size + 1 : n);
          final y = r.nextInt(flat ? n : n - size + 1);
          final cells = [
            for (var i = 0; i < size; i++)
              flat ? y * n + x + i : (y + i) * n + x
          ];
          if (cells.any(_near)) continue;
          ships.add(cells);
          break;
        }
      }
    }
  }

  /// A sea with nothing in it yet: the team puts its own ships there.
  Sea.empty(this.n);

  final int n;
  final ships = <List<int>>[];
  final shots = <int>{};

  /// The squares of a ship [size] long from [cell], lying [flat] or
  /// standing, or null if it would stick out of the sea.
  List<int>? shipAt(int cell, int size, bool flat) {
    if (cell < 0 || cell >= n * n) return null;
    final x = cell % n, y = cell ~/ n;
    if ((flat ? x : y) + size > n) return null;
    return [for (var i = 0; i < size; i++) flat ? cell + i : cell + i * n];
  }

  /// Whether nothing is on any of [cells] yet.
  bool free(List<int> cells) => !ships.any((s) => s.any(cells.contains));

  /// Puts a ship of [size] wherever there is room.
  void drop(int size, math.Random r) {
    for (var tries = 0; tries < 400; tries++) {
      final cells = shipAt(r.nextInt(n * n), size, r.nextBool());
      if (cells == null || !free(cells)) continue;
      // Away from the others if it can be, at least at first.
      if (tries < 200 && cells.any(_near)) continue;
      ships.add(cells);
      return;
    }
  }

  bool _near(int cell) => ships.any((s) => s.any(
      (c) => (c % n - cell % n).abs() <= 1 && (c ~/ n - cell ~/ n).abs() <= 1));

  bool sunk(List<int> ship) => ship.every(shots.contains);
  bool get beaten => ships.every(sunk);

  /// '.' not shot at, 'o' water, 'x' hit, '#' sunk.
  String get seen {
    final out = List.filled(n * n, '.');
    for (final c in shots) {
      out[c] = 'o';
    }
    for (final s in ships) {
      for (final c in s.where(shots.contains)) {
        out[c] = sunk(s) ? '#' : 'x';
      }
    }
    return out.join();
  }

  String get fleet {
    final all = {for (final s in ships) ...s};
    return [for (var i = 0; i < n * n; i++) all.contains(i) ? '1' : '0'].join();
  }

  List<int> get afloat => [
        for (final s in ships)
          if (!sunk(s)) s.length
      ];
}

/// Hit and sunk: the whole team fires at the other team's sea.
class SeaRules extends GroupRules {
  SeaRules(super.seed, super.party) {
    final most = math.max(team(0).length, team(1).length);
    // Up to F for the younger ones, unless the team is too big to fit its
    // ships in a sea that small.
    size = older
        ? 10
        : most > 5
            ? 8
            : 6;
    seas = [Sea.empty(size), Sea.empty(size)];
    // Everyone gets a ship to place; two each in a small team, three for
    // someone alone. The first ones are the big ones.
    for (var t = 0; t < 2; t++) {
      final ms = team(t);
      final each = ms.length >= 4
          ? 1
          : ms.length >= 2
              ? 2
              : 3;
      var k = 0;
      for (var i = 0; i < each; i++) {
        for (final m in ms) {
          (toPlace[m.id] ??= []).add(k < _sizes.length ? _sizes[k] : 2);
          k++;
        }
      }
    }
  }

  late final int size;
  List<int> get _sizes => size == 10
      ? const [5, 4, 3, 3, 2, 2, 3, 2]
      : size == 8
          ? const [4, 3, 3, 2, 2, 3]
          : const [3, 2, 2, 3, 2];
  Sea _new() => Sea(
      size,
      _sizes
          .take(size == 10
              ? 6
              : size == 8
                  ? 5
                  : 4)
          .toList(),
      rnd);

  /// Seconds the teams have to put their ships in their sea. Whatever is
  /// not placed by then is placed for them.
  /// The younger ones get longer.
  double get placeSeconds => older ? 24.0 : longestPlace;
  static const longestPlace = 36.0;
  bool placing = true;
  late double placeLeft = placeSeconds;

  /// The ships each player has to place, by size, and how many of them
  /// they have placed.
  final toPlace = <String, List<int>>{};
  final placed = <String, int>{};

  void _begin() {
    placing = false;
    dirty = true;
    for (var t = 0; t < 2; t++) {
      for (final m in party.team(t)) {
        final sizes = toPlace[m.id] ?? const [];
        for (var i = placed[m.id] ?? 0; i < sizes.length; i++) {
          seas[t].drop(sizes[i], rnd);
        }
        placed[m.id] = sizes.length;
      }
      // Nobody there to place anything: a fleet all the same.
      if (seas[t].ships.isEmpty) seas[t] = _new();
    }
  }

  /// What a team shares out for a ship sunk and for a whole fleet.
  static const shipPrize = 100, fleetPrize = 400;

  /// The sea each team defends.
  late final List<Sea> seas;
  final beaten = [0, 0]; // fleets each team has sunk

  /// Each team's last shot: number, who, cell, and what it did
  /// (0 water, 1 hit, 2 sunk, 3 the whole fleet).
  final last = <List<Object>>[
    [0, '', 0, 0],
    [0, '', 0, 0]
  ];

  @override
  void tick(double dt) {
    if (!placing) return;
    placeLeft -= dt;
    final done =
        toPlace.entries.every((e) => (placed[e.key] ?? 0) >= e.value.length);
    if (placeLeft <= 0 || done) _begin();
  }

  @override
  void move(Member who, Map<String, dynamic> m) {
    if (placing) {
      // A ship: where it starts, which way it lies, and which of this
      // player's ships it is.
      final s = m['s'];
      if (s is! List || s.length != 3) return;
      final at = intOf(s[0]), flat = intOf(s[1]), i = intOf(s[2]);
      final sizes = toPlace[who.id];
      if (at == null || flat == null || sizes == null) return;
      if (i != (placed[who.id] ?? 0) || i! >= sizes.length) return;
      final sea = seas[who.team.clamp(0, 1)];
      final cells = sea.shipAt(at, sizes[i], flat == 1);
      if (cells == null || !sea.free(cells)) return;
      sea.ships.add(cells);
      placed[who.id] = i + 1;
      dirty = true;
      return;
    }
    if (over) return;
    final cell = intOf(m['c']);
    if (cell == null || cell < 0 || cell >= size * size) return;
    final t = who.team;
    // Aimed at a fleet that a teammate has just finished off.
    if (m['k'] != beaten[t]) return;
    final sea = seas[1 - t];
    if (sea.shots.contains(cell)) return;
    // The cannon takes its time to load, here as on the pupil's page.
    const rate = .7;
    if (allow(who, rate, rate * 5) == 0) return;
    sea.shots.add(cell);
    dirty = true;
    var did = 0;
    final hit = sea.ships.where((s) => s.contains(cell));
    if (hit.isEmpty) {
      add(who, 8);
    } else if (!sea.sunk(hit.first)) {
      did = 1;
      add(who, 45);
    } else {
      did = 2;
      add(who, 45);
      // What the team wins together is shared out, so a bigger team, which
      // sinks more ships, does not get more for each player.
      final mates = team(t);
      for (final mate in mates) {
        add(mate, (shipPrize / mates.length).round());
      }
      if (sea.beaten) {
        did = 3;
        for (final mate in mates) {
          add(mate, (fleetPrize / mates.length).round());
        }
        // The whole fleet is down: that team has won, and the game ends.
        beaten[t]++;
        over = true;
      }
    }
    last[t] = [(last[t][0] as int) + 1, who.id, cell, did];
  }

  @override
  Map<String, dynamic> view() => {
        'z': size,
        's': [
          for (final s in seas) {'c': s.seen, 'f': s.fleet, 'a': s.afloat}
        ],
        'k': beaten,
        'e': last,
        'ph': placing ? 0 : 1,
        if (placing) ...{
          'l': _tenths(placeLeft),
          'q': toPlace,
          'n': placed,
        },
      };
}

// -------------------------------------------------------------------- draw

/// Letters only, with no accents, so "avió" and "avio" are the same guess.
String plainWord(String s) {
  const from = 'àáâäèéêëìíîïòóôöùúûüçñ', to = 'aaaaeeeeiiiioooouuuucn';
  final out = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    final c = i < 0 ? ch : to[i];
    if (RegExp(r'^[a-z]$').hasMatch(c)) out.write(c);
  }
  return out.toString();
}

/// A guess is right in any of the languages: not everyone plays in the same.
bool guessed(int word, String guess) {
  final g = plainWord(guess);
  return g.isNotEmpty &&
      drawWords.values.any((list) => plainWord(list[word]) == g);
}

/// Draw it! One player of each team draws, their team guesses.
class DrawRules extends GroupRules {
  DrawRules(super.seed, super.party) {
    _order = older
        ? (List.generate(drawCount, (i) => i)..shuffle(rnd))
        // The easy words are the first ones of the list.
        : [
            ...List.generate(drawEasy, (i) => i)..shuffle(rnd),
            ...List.generate(drawCount - drawEasy, (i) => drawEasy + i)
              ..shuffle(rnd),
          ];
    _start();
  }

  /// A moment to read what the word was, with the drawing still there:
  /// nothing else stops the game between one drawing and the next.
  static const showSeconds = 1.2;

  /// A game is about this many drawings (more, if they are guessed fast),
  /// and its last seconds show them all side by side.
  static const drawings = 3, gallerySeconds = 9.0;

  /// The drawing is over: the gallery is on show until time is up.
  bool over = false;
  late final double _total = party.left > 0 ? party.left : party.dur;
  static const mostInk = 6000; // letters of drawing that one turn may send

  /// Seconds between two sendings of a whole drawing. In between only what
  /// is new travels: a drawing is far bigger than everything else.
  static const wholeEvery = 4.0;

  /// Seconds a drawer may be away before a teammate takes the pen.
  static const penWait = 3.0;

  late final List<int> _order;
  int turn = 0;
  bool shown = false; // between turns, with the word on show
  double left = 0, length = 30;
  final drawer = ['', '']; // '' for a team too small to draw for itself
  final strokes = [<String>[], <String>[]];
  final got = [<String>[], <String>[]]; // who has guessed it

  // What each team has been sent of its drawing: which sheet (a new number
  // every time one is wiped), how many lines and how long the last one was.
  var _sheets = 0;
  final _sheet = [0, 0];
  final _sentLines = [0, 0], _sentLast = [0, 0], _sentSheet = [-1, -1];
  double _whole = 0;
  final _away = [0.0, 0.0];
  final _drawn = <String, int>{}; // how many times each one has drawn
  final _lineIds = [<int>[], <int>[]]; // the number the drawer gave each line

  /// Whoever of [from] has drawn the fewest times, so that people coming
  /// and going do not make anyone draw twice while others wait.
  String _nextDrawer(List<Member> from) {
    var who = from.first;
    for (final m in from) {
      if ((_drawn[m.id] ?? 0) < (_drawn[who.id] ?? 0)) who = m;
    }
    _drawn[who.id] = (_drawn[who.id] ?? 0) + 1;
    return who.id;
  }

  int _used(int t) => strokes[t].fold<int>(0, (a, x) => a + x.length);

  int get word => _order[turn % _order.length];

  void _wipe(int t) {
    strokes[t].clear();
    _lineIds[t].clear();
    _sheet[t] = ++_sheets;
    dirty = true;
  }

  void _start() {
    // Long enough to draw, and short enough for everyone to have a go.
    length = ((_total - gallerySeconds) / drawings - showSeconds)
        .clamp(15, 60)
        .toDouble();
    left = length;
    shown = false;
    for (var t = 0; t < 2; t++) {
      final ms = team(t);
      // One player alone cannot draw and guess: they guess the other
      // team's drawing instead.
      drawer[t] = ms.length < 2 ? '' : _nextDrawer(ms);
      got[t].clear();
      _away[t] = 0;
      _wipe(t);
    }
    _whole = 0;
  }

  /// The team draws for itself: it has someone to draw and someone to guess.
  bool playing(int t) => drawer[t].isNotEmpty;

  List<Member> _guessers(int t) =>
      team(t).where((m) => m.id != drawer[t]).toList();

  bool _done(int t) => _guessers(t).every((m) => got[t].contains(m.id));

  /// Keeps a pen in a hand: if a drawer leaves, a teammate who has not
  /// guessed yet takes over, and a team left with one player stops drawing.
  void _pens(double dt) {
    for (var t = 0; t < 2; t++) {
      final ms = team(t);
      if (ms.length < 2) {
        if (drawer[t].isNotEmpty) {
          drawer[t] = '';
          _wipe(t);
          _whole = 0;
        }
        continue;
      }
      if (party.members[drawer[t]]?.on == true) {
        _away[t] = 0;
        continue;
      }
      // A moment of patience: connections blink.
      _away[t] += dt;
      if (drawer[t].isNotEmpty && _away[t] < penWait) continue;
      final free = ms.where((m) => !got[t].contains(m.id)).toList();
      if (free.isEmpty) continue; // everyone here has guessed: nothing to do
      drawer[t] = _nextDrawer(free);
      _away[t] = 0;
      _wipe(t);
      _whole = 0;
    }
  }

  @override
  void tick(double dt) {
    if (over) return;
    left -= dt;
    _whole -= dt;
    if (clock >= _total - gallerySeconds) {
      // Time for the gallery: whatever was being drawn is the last one.
      over = shown = true;
      dirty = true;
      return;
    }
    if (shown) {
      if (left > 0) return;
      turn++;
      _start();
      return;
    }
    _pens(dt);
    // Early only if somebody could guess and all of them have.
    final anyone = _guessers(0).isNotEmpty || _guessers(1).isNotEmpty;
    final drawn = playing(0) || playing(1);
    if (left <= 0 || (anyone && drawn && _done(0) && _done(1))) {
      shown = true;
      left = showSeconds;
      dirty = true;
    }
  }

  @override
  void move(Member who, Map<String, dynamic> m) {
    if (shown || m['n'] != turn) return;
    final t = who.team;
    if (who.id == drawer[t]) {
      if (m['c'] != null) _wipe(t);
      final s = m['s'];
      if (s is! String || s.isEmpty) return;
      if (_used(t) + s.length > mostInk) return;
      final line = intOf(m['k']);
      if (line != null) {
        // A piece says which line it belongs to ('k') and its colour ('i'),
        // so a piece lost on the way only leaves a gap in its own line.
        final last = _lineIds[t].isEmpty ? null : _lineIds[t].last;
        if (last == line && strokes[t].isNotEmpty) {
          strokes[t].last += s;
        } else {
          strokes[t].add('${(intOf(m['i']) ?? 0).clamp(0, 9)}$s');
          _lineIds[t].add(line);
        }
      } else if (s.length < 5) {
        return;
      } else if (s[0] == '+') {
        // The older way: the first letter is the colour, and '+' carries on
        // the last line.
        if (strokes[t].isNotEmpty) strokes[t].last += s.substring(1);
      } else {
        strokes[t].add(s);
        _lineIds[t].add(-1);
      }
      dirty = true;
      return;
    }
    if (got[t].contains(who.id) || !guessed(word, '${m['g'] ?? ''}')) return;
    got[t].add(who.id);
    add(who, 150 + (150 * left / length).round());
    final artist = party.members[drawer[t]];
    if (artist != null) {
      add(artist, (330 / math.max(1, _guessers(t).length)).round());
    }
  }

  /// What team [t] must hear about the drawing it looks at, which is the
  /// other team's if it does not draw. Either all of it ('f'), or what is
  /// new since the last time: from line 'a', which already had 'o' letters.
  Map<String, dynamic> _ink(int t, bool whole) {
    final from = playing(t) || !playing(1 - t) ? t : 1 - t;
    final all = strokes[from];
    final sheet = _sheet[from];
    final Map<String, dynamic> out;
    if (whole || _sentSheet[t] != sheet) {
      out = {'r': sheet, 'f': 1, 's': List.of(all)};
    } else {
      final a = math.max(0, _sentLines[t] - 1);
      final o = _sentLines[t] == 0 ? 0 : _sentLast[t];
      out = {
        'r': sheet,
        'a': a,
        'o': o,
        's': [
          for (var i = a; i < all.length; i++)
            i == a ? all[i].substring(math.min(o, all[i].length)) : all[i]
        ],
      };
    }
    _sentSheet[t] = sheet;
    _sentLines[t] = all.length;
    _sentLast[t] = all.isEmpty ? 0 : all.last.length;
    return out;
  }

  /// Each call says what is new in the drawings since the one before, and
  /// every [wholeEvery] seconds the whole of them, for whoever has just
  /// arrived or has missed a message.
  @override
  Map<String, dynamic> view() {
    final whole = _whole <= 0;
    if (whole) _whole = wholeEvery;
    return {
      'n': turn,
      'l': _tenths(left),
      't': _tenths(length),
      's': shown,
      if (over) 'x': true,
      'w': word,
      'd': drawer,
      'i': [_ink(0, whole), _ink(1, whole)],
      // How much of its ink each drawer has used, out of 100.
      'u': [for (var t = 0; t < 2; t++) (_used(t) * 100 / mostInk).round()],
      'g': got,
    };
  }
}
