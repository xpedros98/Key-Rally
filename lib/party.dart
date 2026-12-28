import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'minigames.dart';

/// The board: squares 0 (start) to [boardSquares] - 1 (the end).
const boardSquares = 50;

/// What a square does to a team that lands on it: 0 nothing, 1 a tail wind
/// (two more squares), 2 a puddle (two squares back).
int squareKind(int i) {
  if (i <= 0 || i >= boardSquares - 1) return 0;
  if (i % 7 == 4) return 1;
  if (i % 9 == 6) return 2;
  return 0;
}

/// Seconds the instructions stay up before a minigame starts.
const introSeconds = 12.0;

/// Seconds between the teacher's messages while a minigame runs, and
/// between each player's score reports. Low on purpose: Supabase counts
/// every message delivered.
const beatSeconds = 2.0;

/// How the party talks: everyone hears who is connected and the teacher's
/// state; only the teacher hears the scores going up.
/// [LocalLink] in tests and previews, a Supabase one in the app.
abstract class PartyLink {
  /// Who is connected: id to what they announced. Called on every change.
  void Function(Map<String, Map<String, dynamic>> all)? onPresence;

  /// The whole game, as the teacher's page sees it.
  void Function(Map<String, dynamic> state)? onState;

  /// A player's score: {id, round, p}. Only the teacher's page hears it.
  void Function(Map<String, dynamic> msg)? onUp;

  /// Connected (true) or lost (false).
  void Function(bool live)? onStatus;

  Future<void> connect(String id, {required bool host});
  Future<void> track(Map<String, dynamic> me);
  Future<void> sendState(Map<String, dynamic> state);
  Future<void> sendUp(Map<String, dynamic> msg);
  Future<void> close();
}

/// A room inside this one program, for tests and previews without a server.
class LocalHub {
  final _links = <LocalLink>[];
  final _present = <String, Map<String, dynamic>>{};

  LocalLink link() => LocalLink(this);

  void _sync() {
    for (final l in _links.toList()) {
      l.onPresence?.call({
        for (final e in _present.entries) e.key: Map.of(e.value),
      });
    }
  }
}

class LocalLink extends PartyLink {
  LocalLink(this.hub);
  final LocalHub hub;
  String id = '';
  bool host = false;

  @override
  Future<void> connect(String id, {required bool host}) async {
    this.id = id;
    this.host = host;
    hub._links.add(this);
    onStatus?.call(true);
    hub._sync();
  }

  @override
  Future<void> track(Map<String, dynamic> me) async {
    hub._present[id] = me;
    hub._sync();
  }

  @override
  Future<void> sendState(Map<String, dynamic> state) async {
    final text = jsonEncode(state); // what a real server would carry
    for (final l in hub._links.toList()) {
      if (l != this) l.onState?.call(jsonDecode(text) as Map<String, dynamic>);
    }
  }

  @override
  Future<void> sendUp(Map<String, dynamic> msg) async {
    for (final l in hub._links.toList()) {
      if (l.host) l.onUp?.call(Map.of(msg));
    }
  }

  @override
  Future<void> close() async {
    hub._links.remove(this);
    hub._present.remove(id);
    hub._sync();
  }
}

enum Phase { lobby, teams, board, intro, play, results, end }

/// A pupil in the game.
class Member {
  Member(this.id);
  final String id;
  String name = '?';
  String look = 'fox';
  int? color;
  String ride = 'scooter';
  int team = 0;
  int total = 0; // points from the rounds already settled
  int pts = 0; // points in the round being played
  bool on = true; // connected right now

  Map<String, dynamic> toJson() => {
        'n': name,
        'l': look,
        'c': color,
        'r': ride,
        't': team,
        's': total,
        'p': pts,
        'on': on,
      };

  static Member fromJson(String id, Map<String, dynamic> j) => Member(id)
    ..name = '${j['n'] ?? '?'}'
    ..look = '${j['l'] ?? 'fox'}'
    ..color = (j['c'] as num?)?.toInt()
    ..ride = '${j['r'] ?? 'scooter'}'
    ..team = (j['t'] as num?)?.toInt() ?? 0
    ..total = (j['s'] as num?)?.toInt() ?? 0
    ..pts = (j['p'] as num?)?.toInt() ?? 0
    ..on = j['on'] != false;
}

/// The whole game at one moment. The teacher's page owns it and sends it to
/// everyone; the pupils' pages only read it.
class PartyState {
  Phase phase = Phase.lobby;
  int round = 0; // rounds already settled; also the one being played
  int rounds = 8;
  String game = ''; // the minigame being played, or the next one
  int seed = 0; // the same for everyone, so everyone gets the same game
  double left = 0; // seconds left of the instructions or the minigame
  double dur = 150; // seconds each minigame lasts
  int age = 9; // who it is for: 9-year-olds or 13-year-olds
  Map<String, Member> members = {};
  List<int> pos = [0, 0]; // each team's square
  List<int> from = [0, 0]; // where they were before the last move
  List<int> steps = [0, 0]; // what the last round gave each team
  List<int> bonus = [0, 0]; // and what the square they landed on did
  int win = -1; // who won the last round: 0, 1, 2 for a draw, -1 for none
  List<String> picked = [];

  Map<String, dynamic> toJson() => {
        'phase': phase.name,
        'round': round,
        'rounds': rounds,
        'game': game,
        'seed': seed,
        'left': left,
        'dur': dur,
        'age': age,
        'members': {for (final m in members.values) m.id: m.toJson()},
        'pos': pos,
        'from': from,
        'steps': steps,
        'bonus': bonus,
        'win': win,
        'picked': picked,
      };

  static List<int> _pair(dynamic v) => v is List && v.length == 2
      ? [(v[0] as num).toInt(), (v[1] as num).toInt()]
      : [0, 0];

  static PartyState fromJson(Map<String, dynamic> j) {
    final s = PartyState()
      ..phase = Phase.values
          .firstWhere((p) => p.name == j['phase'], orElse: () => Phase.lobby)
      ..round = (j['round'] as num?)?.toInt() ?? 0
      ..rounds = (j['rounds'] as num?)?.toInt() ?? 8
      ..game = '${j['game'] ?? ''}'
      ..seed = (j['seed'] as num?)?.toInt() ?? 0
      ..left = (j['left'] as num?)?.toDouble() ?? 0
      ..dur = (j['dur'] as num?)?.toDouble() ?? 150
      ..age = (j['age'] as num?)?.toInt() == 13 ? 13 : 9
      ..pos = _pair(j['pos'])
      ..from = _pair(j['from'])
      ..steps = _pair(j['steps'])
      ..bonus = _pair(j['bonus'])
      ..win = (j['win'] as num?)?.toInt() ?? -1
      ..picked = [for (final g in (j['picked'] as List? ?? [])) '$g'];
    final ms = j['members'];
    if (ms is Map) {
      ms.forEach((id, m) {
        if (m is Map) {
          s.members['$id'] =
              Member.fromJson('$id', Map<String, dynamic>.from(m));
        }
      });
    }
    return s;
  }

  /// A team's members, by name.
  List<Member> team(int t) => members.values.where((m) => m.team == t).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// A team's score in this round: the average of its players, so a team
  /// with one more player has no advantage. Whoever left without scoring
  /// does not count.
  double avg(int t) {
    final ms = members.values.where((m) => m.team == t && (m.on || m.pts > 0));
    if (ms.isEmpty) return 0;
    return ms.fold<int>(0, (a, m) => a + m.pts) / ms.length;
  }

  /// Everyone, best first: by this round's points, or by all of them.
  List<Member> ranking({bool overall = false}) {
    int of(Member m) => overall ? m.total : m.pts;
    return members.values.toList()
      ..sort((a, b) {
        final d = of(b).compareTo(of(a));
        return d != 0 ? d : a.name.compareTo(b.name);
      });
  }

  /// Who is ahead on the board: 0, 1, or 2 for a draw.
  int get leader => pos[0] > pos[1]
      ? 0
      : pos[1] > pos[0]
          ? 1
          : 2;

  bool get lastRoundDone => round >= rounds;
}

/// The teacher's page: it owns the game and tells everyone about it.
class PartyHost extends ChangeNotifier {
  PartyHost(this.link, {math.Random? random, this.store, String? id})
      : _random = random ?? math.Random(),
        id = id ?? 'host-${math.Random().nextInt(1 << 30).toRadixString(36)}';

  final PartyLink link;
  final math.Random _random;

  /// The teacher's own id: the teacher may play too, under it.
  final String id;

  /// Keeps the game, so a reload of the teacher's page does not lose it.
  final void Function(String json)? store;

  PartyState state = PartyState();
  bool live = false;
  Map<String, Map<String, dynamic>> _present = {};
  double _beat = 0;
  double _grace = 0; // seconds the last scores may still arrive
  bool _dirty = false;
  List<String> _lastPicked = [];
  Map<String, dynamic>? _me; // the teacher as a player, once they join
  _Seat? _seat;

  /// Opens the room. [saved] is what [store] last kept, if anything.
  Future<void> open({String? saved}) async {
    if (saved != null) {
      try {
        final j = jsonDecode(saved) as Map<String, dynamic>;
        final s = PartyState.fromJson(j);
        if (s.phase != Phase.lobby) {
          state = s;
          for (final m in state.members.values) {
            m.on = false;
          }
        }
      } catch (_) {
        // Unreadable: a new game.
      }
    }
    link
      ..onStatus = (ok) {
        live = ok;
        notifyListeners();
      }
      ..onPresence = _presence
      ..onUp = _up;
    await link.connect(id, host: true);
    await link.track({'host': true, ...?_me});
    _push();
  }

  /// The teacher's own place in the game: a link for a [PartyClient] on the
  /// same page, with the same [id]. It talks to this host directly, since
  /// the server does not send anyone their own messages back.
  PartyLink seat() => _seat = _Seat(this);

  Map<String, Map<String, dynamic>> get _everyone => {
        ..._present,
        if (_me != null) id: {'host': true, ..._me!},
      };

  int get connected => state.members.values.where((m) => m.on).length;

  void _presence(Map<String, Map<String, dynamic>> all) {
    _present = all;
    all = _everyone;
    // The teacher counts as a player only after joining as one.
    final ids = all.keys
        .where((k) => all[k]!['host'] != true || (k == id && _me != null))
        .toSet();
    for (final m in state.members.values) {
      m.on = ids.contains(m.id);
    }
    for (final id in ids) {
      final p = all[id]!;
      var m = state.members[id];
      if (m == null) {
        m = Member(id);
        // Whoever arrives late joins the smaller team.
        if (state.phase != Phase.lobby) {
          m.team = state.team(0).length <= state.team(1).length ? 0 : 1;
        }
        state.members[id] = m;
      }
      m
        ..name = '${p['name'] ?? '?'}'
        ..look = '${p['look'] ?? 'fox'}'
        ..color = (p['color'] as num?)?.toInt()
        ..ride = '${p['ride'] ?? 'scooter'}';
    }
    if (state.phase == Phase.lobby) {
      state.members.removeWhere((_, m) => !m.on);
    }
    _push();
  }

  void _up(Map<String, dynamic> m) {
    final open = state.phase == Phase.play ||
        (state.phase == Phase.results && _grace > 0);
    if (!open || m['round'] != state.round) return;
    final who = state.members[m['id']];
    final p = (m['p'] as num?)?.toInt();
    if (who == null || p == null || who.pts == p) return;
    who.pts = math.max(0, p);
    _dirty = true;
  }

  void setRounds(int n) {
    if (state.phase != Phase.lobby) return;
    state.rounds = n.clamp(1, 12);
    _push();
  }

  void setMinutes(double minutes) {
    if (state.phase != Phase.lobby) return;
    state.dur = (minutes * 60).clamp(30, 600).toDouble();
    _push();
  }

  /// The level of every minigame: for 9-year-olds or for 13-year-olds.
  void setAge(int age) {
    if (state.phase != Phase.lobby) return;
    state.age = age >= 13 ? 13 : 9;
    _push();
  }

  /// Two teams at random, as even as the numbers allow.
  void shuffleTeams() {
    final ms = state.members.values.toList()..shuffle(_random);
    for (var i = 0; i < ms.length; i++) {
      ms[i].team = i % 2;
    }
    _push();
  }

  /// The minigames of this game: [PartyState.rounds] of them, no repeats
  /// while there are enough to choose from.
  List<String> _pick() {
    final out = <String>[];
    while (out.length < state.rounds) {
      // First the ones the last game did not use, so no two games are alike.
      final fresh = minis.keys.where((g) => !_lastPicked.contains(g)).toList()
        ..shuffle(_random);
      final seen = minis.keys.where(_lastPicked.contains).toList()
        ..shuffle(_random);
      final all = out.isEmpty
          ? [...fresh, ...seen]
          : ([...fresh, ...seen]..shuffle(_random));
      if (out.isNotEmpty && all.length > 1 && all.first == out.last) {
        all.add(all.removeAt(0));
      }
      out.addAll(all);
    }
    return out.sublist(0, state.rounds);
  }

  /// The teacher's one big button: on to whatever comes next.
  void next() {
    final s = state;
    switch (s.phase) {
      case Phase.lobby:
        if (s.members.isEmpty) return;
        s
          ..picked = _pick()
          ..round = 0
          ..pos = [0, 0]
          ..from = [0, 0]
          ..steps = [0, 0]
          ..bonus = [0, 0]
          ..win = -1
          ..game = '';
        for (final m in s.members.values) {
          m.total = m.pts = 0;
        }
        s.phase = Phase.teams;
        shuffleTeams();
        return;
      case Phase.teams:
        s.game = s.picked.isEmpty ? '' : s.picked[0];
        s.phase = Phase.board;
      case Phase.board:
        if (s.lastRoundDone) {
          s.phase = Phase.end;
        } else {
          s
            ..game = s.picked[s.round]
            ..seed = _random.nextInt(1 << 30)
            ..left = introSeconds
            ..phase = Phase.intro;
          for (final m in s.members.values) {
            m.pts = 0;
          }
        }
      case Phase.intro:
        _toPlay();
        return;
      case Phase.play:
        _toResults();
        return;
      case Phase.results:
        _settle();
        s.phase = Phase.board;
      case Phase.end:
        newGame();
        return;
    }
    _push();
  }

  void _toPlay() {
    state
      ..left = state.dur
      ..phase = Phase.play;
    _push();
  }

  void _toResults() {
    state
      ..left = 0
      ..phase = Phase.results;
    _grace = 5;
    _push();
  }

  /// The round is over: the teams move on the board.
  void _settle() {
    final s = state;
    final a = s.avg(0), b = s.avg(1);
    s.win = a > b
        ? 0
        : b > a
            ? 1
            : 2;
    for (var t = 0; t < 2; t++) {
      final base = s.win == t
          ? 3
          : s.win == 2
              ? 2
              : 1;
      final go = base + 1 + _random.nextInt(3);
      s.from[t] = s.pos[t];
      s.steps[t] = go;
      final at = math.min(boardSquares - 1, s.pos[t] + go);
      s.bonus[t] = switch (squareKind(at)) { 1 => 2, 2 => -2, _ => 0 };
      s.pos[t] = (at + s.bonus[t]).clamp(0, boardSquares - 1);
    }
    for (final m in s.members.values) {
      m.total += m.pts;
    }
    s.round++;
    s.game = s.lastRoundDone ? '' : s.picked[s.round];
  }

  /// Back to the waiting room, with whoever is still connected.
  void newGame() {
    final keep = state;
    if (keep.picked.isNotEmpty) _lastPicked = keep.picked;
    state = PartyState()
      ..rounds = keep.rounds
      ..age = keep.age
      ..dur = keep.dur;
    _presence(_present);
  }

  /// Call every frame.
  void tick(double dt) {
    final s = state;
    _beat += dt;
    if (s.phase == Phase.intro || s.phase == Phase.play) {
      s.left -= dt;
      if (s.left <= 0) {
        s.phase == Phase.intro ? _toPlay() : _toResults();
      } else if (_beat >= beatSeconds) {
        _push();
      }
    } else if (s.phase == Phase.results && _grace > 0) {
      _grace -= dt;
      if (_dirty && _beat >= 1) _push();
    }
  }

  void _push() {
    _beat = 0;
    _dirty = false;
    final j = state.toJson();
    link.sendState(j);
    final seat = _seat;
    if (seat != null) {
      seat.onState?.call(jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
      seat.onPresence?.call(_everyone);
    }
    store?.call(jsonEncode(j));
    notifyListeners();
  }

  Future<void> close() => link.close();
}

/// The teacher's seat as a player, wired straight to the [PartyHost].
class _Seat extends PartyLink {
  _Seat(this.host);
  final PartyHost host;

  @override
  Future<void> connect(String id, {required bool host}) async {
    onStatus?.call(true);
    onPresence?.call(this.host._everyone);
    onState?.call(jsonDecode(jsonEncode(this.host.state.toJson()))
        as Map<String, dynamic>);
  }

  @override
  Future<void> track(Map<String, dynamic> me) async {
    host._me = me;
    host._presence(host._present);
    await host.link.track({'host': true, ...me});
  }

  @override
  Future<void> sendState(Map<String, dynamic> state) async {}

  @override
  Future<void> sendUp(Map<String, dynamic> msg) async => host._up(msg);

  @override
  Future<void> close() async {}
}

/// A pupil's page: it follows the teacher's game and plays the minigames.
class PartyClient extends ChangeNotifier {
  PartyClient(this.link, {required this.id});

  final PartyLink link;
  final String id;

  PartyState? state; // null until the teacher's page is heard
  Map<String, Map<String, dynamic>> present = {};
  bool live = false;
  bool joined = false;
  Map<String, dynamic> me = {};
  String lang = 'ca';
  String Function(String key) text = (k) => k;

  MiniGame? mini;
  int _miniRound = -1;
  double left = 0;
  double _since = 0;
  int _sent = -1;
  bool _last = false;

  Future<void> connect() async {
    link
      ..onStatus = (ok) {
        live = ok;
        notifyListeners();
      }
      ..onPresence = (all) {
        present = all;
        notifyListeners();
      }
      ..onState = _state;
    await link.connect(id, host: false);
  }

  /// Enters the room as [name], looking like [look].
  Future<void> join(
      {required String name,
      required String look,
      int? color,
      String ride = 'scooter'}) async {
    me = {'name': name, 'look': look, 'color': color, 'ride': ride};
    joined = true;
    notifyListeners();
    await link.track(me);
  }

  bool get hostHere => present.values.any((p) => p['host'] == true);
  Member? get mine => state?.members[id];
  bool get playing =>
      joined && state?.phase == Phase.play && mini != null && left > 0;

  void _state(Map<String, dynamic> j) {
    final s = PartyState.fromJson(j);
    final before = state;
    state = s;
    left = s.left;
    if (s.phase == Phase.play && joined) {
      if (mini == null || _miniRound != s.round) {
        mini = makeMini(
            s.game,
            s.seed,
            MiniCtx(
                lang: lang,
                animal: '${me['look'] ?? 'fox'}',
                color: (me['color'] as num?)?.toInt(),
                vehicle: '${me['ride'] ?? 'scooter'}',
                age: s.age,
                t: text));
        _miniRound = s.round;
        _sent = -1;
        _since = 0;
        _last = false;
      }
    } else {
      if (before?.phase == Phase.play && mini != null && !_last) {
        _last = true;
        _send(); // the teacher ended it early: the final score
      }
      if (s.phase != Phase.results) mini = null;
    }
    notifyListeners();
  }

  void _send() {
    final m = mini, s = state;
    if (m == null || s == null) return;
    _since = 0;
    _sent = m.score;
    link.sendUp({'id': id, 'round': _miniRound, 'p': m.score});
  }

  /// Call every frame.
  void tick(double dt) {
    final s = state;
    if (s == null) return;
    if (s.phase == Phase.intro || s.phase == Phase.play) {
      left = math.max(0, left - dt);
    }
    final m = mini;
    if (s.phase != Phase.play || m == null) return;
    if (left > 0) {
      m.tick(dt);
      _since += dt;
      if (_since >= beatSeconds && m.score != _sent) _send();
    } else if (!_last) {
      // Time is up here: the final score goes out once.
      _last = true;
      _send();
    }
  }

  /// A key: a letter, a digit, ' ', 'enter', 'back', 'left', 'right', 'up'
  /// or 'down'.
  void key(String k) {
    if (playing) mini!.key(k);
  }

  Future<void> close() => link.close();
}
