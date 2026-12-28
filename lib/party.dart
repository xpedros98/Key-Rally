import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import 'group.dart';
import 'minigames.dart';
import 'minigames_group.dart';
import 'painter.dart';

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

/// Supabase's free plan cuts connections off above 100 messages a second,
/// and a message to a class of 30 counts 30 times. So in the minigames
/// played together the pace follows the size of the class: [groupBeat]
/// with a few players, slower with many, to stay near 70 a second at most.
///
/// Seconds between the teacher's messages with [players] connected.
double stateBeat(int players) => math.max(groupBeat, players / 45);

/// Seconds between each player's batches of moves with [players] connected.
/// A batch counts twice: once going up and once reaching the teacher.
double moveBeat(int players) => math.max(groupBeat, players / 15);

/// The most moves of a game played together that are read from one message.
/// A drawer in a big class sends about ten pieces of line at a time.
const mostMoves = 60;

/// The die: seconds a player has to roll it before it rolls by itself, the
/// same if that player is not connected, and the seconds the die and the
/// pawn take on the screen, when nobody else can roll.
const rollSeconds = 25.0, awaySeconds = 4.0, rollRest = 4.2;

/// The minigames that can open the game: quick, played alone, and with
/// nothing to explain. The opening one lasts [openingSeconds] at most.
const openers = [
  'stop', 'rally', 'maths', 'rain', 'jump', //
  'dodge', 'quiz', 'count', 'ink', 'friend',
];
const openingSeconds = 60.0;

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
  int rolls = 0; // times they have rolled the die
  bool on = true; // connected right now

  Map<String, dynamic> toJson() => {
        'n': name,
        'l': look,
        'c': color,
        'r': ride,
        't': team,
        's': total,
        'p': pts,
        'd': rolls,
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
    ..rolls = (j['d'] as num?)?.toInt() ?? 0
    ..on = j['on'] != false;
}

/// The whole game at one moment. The teacher's page owns it and sends it to
/// everyone; the pupils' pages only read it.
class PartyState {
  Phase phase = Phase.lobby;
  int round = 0; // rounds already settled; also the one being played
  int rounds = 12; // at most: the game ends when a team gets to the end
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
  List<String> picked = []; // the minigame of each square
  List<String> played = []; // the minigames so far
  List<String> ready = []; // who has pressed Enter to begin

  /// The board with the welcome message, waiting for everyone to press
  /// Enter.
  bool get welcome => phase == Phase.board && round == 0 && win < 0;

  /// A team has got to the last square.
  bool get arrived => pos.any((p) => p >= boardSquares - 1);

  /// The die, after each minigame: one player of each team rolls it, the
  /// winners first. Which team rolls first, who rolls for each team ('' for
  /// nobody), how many have rolled, and what came out (0: not yet).
  int first = 0;
  List<String> rollers = ['', ''];
  int rolled = 2;
  List<int> dice = [0, 0];

  bool get rolling => phase == Phase.board && rolled < 2;

  /// The team whose turn it is to roll.
  int get rollTeam => rolled == 0 ? first : 1 - first;
  String get roller => rolling ? rollers[rollTeam] : '';

  /// The team that rolled last, the only one moving on the board; -1 if
  /// none has since the minigame.
  int get mover => rolled == 0 || dice[first] == 0
      ? -1
      : dice[1 - first] == 0
          ? first
          : 1 - first;

  /// The squares a team gets on top of its die for the last minigame. The
  /// opening one only decides who rolls first.
  int extra(int t) => round <= 1
      ? 0
      : win == t
          ? 2
          : win == 2
              ? 1
              : 0;

  /// How a minigame played together goes (see [GroupRules.view]).
  Map<String, dynamic>? group;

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
        'played': played,
        'ready': ready,
        'first': first,
        'rollers': rollers,
        'rolled': rolled,
        'dice': dice,
        if (group != null) 'group': group,
      };

  static List<int> _pair(dynamic v) => v is List && v.length == 2
      ? [(v[0] as num).toInt(), (v[1] as num).toInt()]
      : [0, 0];

  static PartyState fromJson(Map<String, dynamic> j) {
    final s = PartyState()
      ..phase = Phase.values
          .firstWhere((p) => p.name == j['phase'], orElse: () => Phase.lobby)
      ..round = (j['round'] as num?)?.toInt() ?? 0
      ..rounds = (j['rounds'] as num?)?.toInt() ?? 12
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
      ..picked = [for (final g in (j['picked'] as List? ?? [])) '$g']
      ..played = [for (final g in (j['played'] as List? ?? [])) '$g']
      ..ready = [for (final id in (j['ready'] as List? ?? [])) '$id'];
    s
      ..first = j['first'] == 1 ? 1 : 0
      ..rolled = (j['rolled'] as num?)?.toInt() ?? 2
      ..dice = _pair(j['dice']);
    final who = j['rollers'];
    if (who is List && who.length == 2) s.rollers = ['${who[0]}', '${who[1]}'];
    final g = j['group'];
    if (g is Map) s.group = Map<String, dynamic>.from(g);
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

  bool get lastRoundDone => round >= rounds || arrived;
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
  double _rest = 0; // seconds until the next player can roll
  double _away = 0; // seconds that the one who should roll has been away
  GroupRules? _rules; // of the minigame, if it is one played together
  List<String> _lastPlayed = [];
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
    if (m['ready'] != null) {
      final id = '${m['id']}';
      if (!state.welcome ||
          state.ready.contains(id) ||
          !state.members.containsKey(id)) {
        return;
      }
      state.ready.add(id);
      _rest = 1.2; // time to see the last one arrive
      _push();
      return;
    }
    if (m['roll'] != null) {
      // Only whoever's turn it is, and only once.
      if (state.rolling && m['id'] == state.roller && m['turn'] == _turn) {
        roll();
      }
      return;
    }
    final open = state.phase == Phase.play ||
        (state.phase == Phase.results && _grace > 0);
    if (!open || m['round'] != state.round) return;
    final who = state.members[m['id']];
    final rules = _rules, moves = m['m'];
    // In a game played together the points come from the rules here, never
    // from a pupil's page: not during the game and not just after it.
    if (rules != null || groupRules.containsKey(state.game)) {
      if (rules == null || who == null || moves is! List) return;
      // More moves than a page would ever send at once are not read.
      for (final x in moves.take(mostMoves)) {
        if (x is! Map) continue;
        try {
          rules.move(who, Map<String, dynamic>.from(x));
        } catch (_) {
          // A move that makes no sense: the others still count.
        }
      }
      if (rules.dirty) _dirty = true;
      return;
    }
    final p = intOf(m['p']);
    if (who == null || p == null || who.pts == p) return;
    who.pts = math.max(0, p);
    _dirty = true;
  }

  void setRounds(int n) {
    if (state.phase != Phase.lobby) return;
    state.rounds = n.clamp(1, 20);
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

  /// The minigames that can be played with whoever is here.
  List<String> _playable() => [
        for (final g in minis.keys)
          if (connected >= (minPlayers[g] ?? 0)) g
      ];

  /// What each square of the board holds: a minigame, in an order that is
  /// new in every game.
  List<String> _pick() {
    final all = _playable()..shuffle(_random);
    return [for (var i = 0; i < boardSquares; i++) all[i % all.length]];
  }

  /// The minigame of [square]. If it has been played already, the one of the
  /// next square that has not, so there are no repeats while there are
  /// others; and those of the last game wait until the end.
  String _gameAt(int square) {
    final s = state, can = _playable();
    final from = [
      for (var i = 0; i < s.picked.length; i++)
        s.picked[(square + i) % s.picked.length]
    ];
    if (from.isEmpty) return can[_random.nextInt(can.length)];
    bool fresh(String g) => can.contains(g) && !s.played.contains(g);
    return from.firstWhere((g) => fresh(g) && !_lastPlayed.contains(g),
        orElse: () => from.firstWhere(fresh,
            orElse: () => from.firstWhere(
                (g) => can.contains(g) && g != s.played.lastOrNull,
                orElse: () => from.first)));
  }

  /// The short minigame that decides which team rolls first.
  String _opening() {
    final fresh = openers.where((g) => !_lastPlayed.contains(g)).toList();
    final from = fresh.isEmpty ? openers : fresh;
    return from[_random.nextInt(from.length)];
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
          ..rolled = 2
          ..dice = [0, 0]
          ..played = []
          ..ready = []
          ..game = _opening();
        for (final m in s.members.values) {
          m.total = m.pts = m.rolls = 0;
        }
        s.phase = Phase.teams;
        shuffleTeams();
        return;
      case Phase.teams:
        s.phase = Phase.board;
      case Phase.board:
        if (s.rolling) {
          roll(); // for whoever is taking too long
          return;
        } else if (s.lastRoundDone) {
          s.phase = Phase.end;
        } else {
          s
            ..game = s.game.isEmpty ? _gameAt(0) : s.game
            ..played = [...s.played, s.game]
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
        _rules = null;
        _settle();
        s.phase = Phase.board;
        _openTurn();
      case Phase.end:
        newGame();
        return;
    }
    _push();
  }

  void _toPlay() {
    state
      ..left = state.round == 0 && openers.contains(state.game)
          ? math.min(state.dur, openingSeconds)
          : state.dur
      ..phase = Phase.play;
    _rules = groupRules[state.game]?.call(state.seed, state);
    _push();
  }

  void _toResults() {
    // The rules stay a moment longer, for the moves already on their way.
    state
      ..group = null
      ..left = 0
      ..phase = Phase.results;
    _grace = 5;
    _push();
  }

  int get _turn => state.round * 2 + state.rolled;

  /// The die or the pawn is still moving: nobody can roll yet.
  bool get resting => state.rolling && _rest > 0;

  /// Chooses who rolls now: whoever in the team has rolled the fewest times,
  /// so everyone rolls once before anyone rolls again.
  void _openTurn() {
    final s = state;
    if (!s.rolling) return;
    final all = s.team(s.rollTeam);
    final here = all.where((m) => m.on).toList();
    final from = here.isEmpty ? all : here;
    var who = '';
    var least = 1 << 30;
    for (final m in from) {
      if (m.rolls < least) {
        least = m.rolls;
        who = m.id;
      }
    }
    s.rollers[s.rollTeam] = who;
    s.left = rollSeconds;
    _away = 0;
  }

  /// Rolls the die for the player whose turn it is, and moves their team.
  void roll() {
    final s = state;
    if (!s.rolling || _rest > 0) return;
    final t = s.rollTeam;
    final die = 1 + _random.nextInt(6);
    final go = die + s.extra(t);
    s.members[s.rollers[t]]?.rolls++;
    s.dice[t] = die;
    s.from[t] = s.pos[t];
    s.steps[t] = go;
    final at = math.min(boardSquares - 1, s.pos[t] + go);
    s.bonus[t] = switch (squareKind(at)) { 1 => 2, 2 => -2, _ => 0 };
    s.pos[t] = (at + s.bonus[t]).clamp(0, boardSquares - 1);
    s.rolled++;
    if (s.arrived) s.rolled = 2; // the first one there wins
    // The square where the last pawn stops says what to play.
    if (!s.rolling && !s.lastRoundDone) s.game = _gameAt(s.pos[t]);
    _rest = rollRest;
    _openTurn();
    _push();
  }

  /// The round is over: the teams will move on the board, each with its die.
  void _settle() {
    final s = state;
    final a = s.avg(0), b = s.avg(1);
    s.win = a > b
        ? 0
        : b > a
            ? 1
            : 2;
    s
      ..from = List.of(s.pos)
      ..steps = [0, 0]
      ..bonus = [0, 0]
      ..dice = [0, 0]
      ..rollers = ['', '']
      ..rolled = 0
      // The winners roll first; after a draw, one team each time.
      ..first = s.win < 2 ? s.win : s.round % 2;
    _rest = 0;
    for (final m in s.members.values) {
      m.total += m.pts;
    }
    s.round++;
    s.game = '';
  }

  /// Back to the waiting room, with whoever is still connected.
  void newGame() {
    final keep = state;
    _rules = null;
    if (keep.played.isNotEmpty) _lastPlayed = keep.played;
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
      if (s.phase == Phase.play) {
        // Missing after a reload of this page: it starts again.
        _rules ??= groupRules[s.game]?.call(s.seed, s);
        _rules?.run(dt);
      }
      if (s.left <= 0) {
        s.phase == Phase.intro ? _toPlay() : _toResults();
      } else if (_beat >= beatSeconds ||
          (_beat >= stateBeat(connected) && _rules?.dirty == true)) {
        _push();
      }
    } else if (s.welcome) {
      // Everyone here has pressed Enter: off we go.
      final here = s.members.values.where((m) => m.on);
      if (here.isEmpty || !here.every((m) => s.ready.contains(m.id))) return;
      _rest -= dt;
      if (_rest <= 0) next();
    } else if (s.rolling) {
      if (_rest > 0) {
        _rest -= dt;
        if (_rest <= 0) _push(); // the next one can roll
        return;
      }
      s.left -= dt;
      _away = s.members[s.roller]?.on == true ? 0 : _away + dt;
      if (s.left <= 0 || _away >= awaySeconds) {
        roll();
      } else if (_beat >= beatSeconds) {
        _push();
      }
    } else if (s.phase == Phase.results && _grace > 0) {
      _grace -= dt;
      if (_grace <= 0) _rules = null; // too late for any more moves
      if (_dirty && _beat >= 1) _push();
    }
  }

  void _push() {
    _beat = 0;
    _dirty = false;
    final rules = _rules;
    if (rules != null) {
      rules.dirty = false;
      if (state.phase == Phase.play) state.group = rules.view();
    }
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
  bool _busy = false; // moves on their way: the next ones wait their turn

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

  /// The game waits for this player to press Enter.
  bool get canReady =>
      joined && state?.welcome == true && !state!.ready.contains(id);

  void ready() {
    if (canReady) link.sendUp({'id': id, 'ready': 1});
  }

  /// It is this player's turn to roll the die.
  bool get canRoll => joined && state?.roller == id;

  /// Asks the teacher's page to roll: the number comes from there.
  void roll() {
    final s = state;
    if (s == null || !canRoll) return;
    link.sendUp({'id': id, 'roll': 1, 'turn': s.round * 2 + s.rolled});
  }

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
                friends: [
                  for (final m in s.members.values)
                    if (m.id != id && m.on)
                      (name: m.name, look: lookOf(m.look, m.color, m.ride))
                ],
                t: text));
        _miniRound = s.round;
        _sent = -1;
        _since = 0;
        _last = false;
      }
      final m = mini, g = s.group;
      if (m is GroupMini && g != null) {
        m
          ..me = id
          ..hear(g, s);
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
    // The points of the games played together come from the teacher's page.
    if (m == null || s == null || m is GroupMini) return;
    _since = 0;
    _sent = m.score;
    link.sendUp({'id': id, 'round': _miniRound, 'p': m.score});
  }

  /// The moves of a game played together, a few at a time and in order.
  Future<void> _sendMoves(GroupMini m) async {
    if (_busy || m.out.isEmpty) return;
    _busy = true;
    _since = 0;
    final moves = List.of(m.out);
    m.out.clear();
    try {
      await link.sendUp({'id': id, 'round': _miniRound, 'm': moves});
    } finally {
      _busy = false;
    }
  }

  /// Call every frame.
  void tick(double dt) {
    final s = state;
    if (s == null) return;
    if (s.phase == Phase.intro || s.phase == Phase.play || s.rolling) {
      left = math.max(0, left - dt);
    }
    final m = mini;
    if (s.phase != Phase.play || m == null) return;
    if (left > 0) {
      m.tick(dt);
      _since += dt;
      if (m is GroupMini) {
        final here = s.members.values.where((x) => x.on).length;
        if (_since >= moveBeat(here)) _sendMoves(m);
      } else if (_since >= beatSeconds && m.score != _sent) {
        _send();
      }
    } else if (!_last) {
      // Time is up here: the final score, or the last moves, go out once.
      _last = true;
      m is GroupMini ? _sendMoves(m) : _send();
    }
  }

  /// A key: a letter, a digit, ' ', 'enter', 'back', 'left', 'right', 'up'
  /// or 'down'.
  void key(String k) {
    if (playing) mini!.key(k);
  }

  /// The mouse, on the minigame's picture.
  void touch(String kind, Offset at) {
    if (playing) mini!.touch(kind, at);
  }

  Future<void> close() => link.close();
}
