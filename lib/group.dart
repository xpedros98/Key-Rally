import 'dart:math' as math;

import 'group_strings.dart';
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
};

/// How many players a minigame needs to make sense. The rest need none.
const minPlayers = {
  'bomb': 2,
  'tug': 2,
  'alike': 4,
  'thieves': 3,
  'sea': 2,
  'draw': 4,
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

  void tick(double dt);
  void move(Member who, Map<String, dynamic> m);

  /// What everyone sees. It travels as JSON.
  Map<String, dynamic> view();
}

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
  int get need => math.max(1, (team(holder).length * .6).ceil());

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
    if (m['w'] == null) return;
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
    final p = ((m['p'] as num?)?.toInt() ?? 0).clamp(0, 8);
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

  static const askSeconds = 9.0, showSeconds = 5.0;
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
    final v = (m['v'] as num?)?.toInt();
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

  @override
  void settle() {
    for (var t = 0; t < 2; t++) {
      final ms = team(t).where((m) => votes.containsKey(m.id)).toList();
      final a = ms.where((m) => votes[m.id] == 0).length, b = ms.length - a;
      final all = ms.length > 1 && (a == 0 || b == 0);
      for (final m in ms) {
        final mine = votes[m.id] == 0 ? a : b;
        add(
            m,
            all
                ? 150
                : a == b
                    ? 40
                    : mine > ms.length - mine
                        ? 100
                        : 0);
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
      values.add(60 + rnd.nextInt(28) * 10);
    }
    chests = values.toList();
    mystery = older;
    if (mystery) chests[n - 1] = rnd.nextInt(45) * 10;
  }

  int share(int chest) {
    final n = votes.values.where((v) => v == chest).length;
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

  final int n;
  final ships = <List<int>>[];
  final shots = <int>{};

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
    seas = [_new(), _new()];
  }

  int get size => older ? 10 : 8;
  List<int> get _sizes =>
      older ? const [5, 4, 3, 3, 2, 2] : const [4, 3, 3, 2, 2];
  Sea _new() => Sea(size, _sizes, rnd);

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
  void tick(double dt) {}

  @override
  void move(Member who, Map<String, dynamic> m) {
    final cell = (m['c'] as num?)?.toInt();
    if (cell == null || cell < 0 || cell >= size * size) return;
    final t = who.team;
    // Aimed at a fleet that a teammate has just finished off.
    if (m['k'] != beaten[t]) return;
    final sea = seas[1 - t];
    if (!sea.shots.add(cell)) return;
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
      for (final mate in team(t)) {
        add(mate, 25);
      }
      if (sea.beaten) {
        did = 3;
        for (final mate in team(t)) {
          add(mate, 100);
        }
        beaten[t]++;
        seas[1 - t] = _new();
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

  static const showSeconds = 4.0;
  static const mostInk = 9000; // letters of drawing that one turn may send

  late final List<int> _order;
  int turn = 0;
  bool shown = false; // between turns, with the word on show
  double left = 0, length = 30;
  final drawer = ['', ''];
  final strokes = [<String>[], <String>[]];
  final got = [<String>[], <String>[]]; // who has guessed it

  int get word => _order[turn % _order.length];

  void _start() {
    // Long enough to draw, and short enough for everyone to have a go.
    final most = math.max(team(0).length, team(1).length);
    length = (party.dur / math.max(1, most) - showSeconds - .5)
        .clamp(18, 40)
        .toDouble();
    left = length;
    shown = false;
    for (var t = 0; t < 2; t++) {
      final ms = team(t);
      drawer[t] = ms.isEmpty ? '' : ms[turn % ms.length].id;
      strokes[t].clear();
      got[t].clear();
    }
    dirty = true;
  }

  List<Member> _guessers(int t) =>
      team(t).where((m) => m.id != drawer[t]).toList();

  bool _done(int t) =>
      party.members[drawer[t]]?.on != true ||
      _guessers(t).every((m) => got[t].contains(m.id));

  @override
  void tick(double dt) {
    left -= dt;
    if (shown) {
      if (left > 0) return;
      turn++;
      _start();
    } else if (left <= 0 || (_done(0) && _done(1))) {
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
      if (m['c'] != null) {
        strokes[t].clear();
        dirty = true;
      }
      final s = m['s'];
      if (s is! String || s.length < 5) return;
      final ink = strokes[t].fold<int>(0, (a, x) => a + x.length);
      if (ink + s.length > mostInk) return;
      // The first letter is the colour. One that carries on a line that is
      // already there starts with '+'.
      if (s[0] == '+') {
        if (strokes[t].isNotEmpty) strokes[t].last += s.substring(1);
      } else {
        strokes[t].add(s);
      }
      dirty = true;
      return;
    }
    if (got[t].contains(who.id) || !guessed(word, '${m['g'] ?? ''}')) return;
    got[t].add(who.id);
    add(who, 90 + (110 * left / length).round());
    final artist = party.members[drawer[t]];
    if (artist != null) {
      add(artist, (220 / math.max(1, _guessers(t).length)).round());
    }
  }

  @override
  Map<String, dynamic> view() => {
        'n': turn,
        'l': _tenths(left),
        't': _tenths(length),
        's': shown,
        'w': word,
        'd': drawer,
        'i': strokes,
        'g': got,
      };
}
