import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import 'group.dart';
import 'minigames.dart';
import 'minigames_group.dart';
import 'painter.dart';

/// The board: squares 0 (start) to the last (the end). Every square but
/// the first holds a minigame. [boardSquares] is the most there can be.
const boardSquares = 40;

/// How many squares a game of [rounds] rounds is played on: a short game
/// gets a short path, so that the end can be reached.
int squaresFor(int rounds) => (rounds * 4 / 3).round().clamp(14, boardSquares);

/// The rounds it takes for each of [players] to roll the die once: the
/// opening one has no roll, and then the teams take turns.
int roundsForAll(int players) => math.max(2, (players + 1) ~/ 2 * 2 + 1);

/// The scenes the path goes through, in order, from the start to the end.
const scenes = ['coast', 'desert', 'asia', 'andes', 'volcano'];

/// Which scene square [i] is in, on a board of [squares]: four stretches
/// of the same length, and the volcano for the last few squares.
int sceneOf(int i, int squares) {
  final lava = math.max(2, (squares * .12).round());
  if (i >= squares - lava) return 4;
  return (i * 4 ~/ math.max(1, squares - lava)).clamp(0, 3);
}

/// The minigames that belong to each scene, by the style they are painted
/// in: each square holds one of its own scene's, while there are any.
const sceneGames = <String, Set<String>>{
  'coast': {
    'sea', 'jump', 'rally', 'course', 'park', 'snake', 'count', //
    'friend', 'feather', 'water',
  },
  'desert': {'maths', 'anagram', 'quiz', 'labels', 'cans', 'paints'},
  'asia': {'ink', 'tower', 'ttower', 'gap', 'rain', 'draw'},
  'andes': {'density', 'wires', 'maze', 'pairs', 'dodge'},
  'volcano': {'stop', 'wall', 'tunnel'},
};

/// The rounds that teach, by kind: the keyboard, the blanks to fill in and
/// the words. They come up among the minigames for fun, a kind each time: see [PartyHost.planFor].
const lessons = <List<String>>[
  ['rally', 'rain'],
  ['labels', 'gap', 'labels'],
  ['anagram', 'snake', 'quiz'],
];

/// With anyone this old or younger in the room, every minigame is played
/// at its easy level; with everyone older, at the hard one.
const easyUpTo = 10;

/// Where a team on square [from] goes with [die]: on along the path, and
/// if that is past the end, back from the end by what is left over. Only
/// the exact number stays on the last square.
int landing(int from, int die, [int last = boardSquares - 1]) {
  final at = from + die;
  return (at > last ? last - (at - last) : at).clamp(0, last);
}

/// Squares used to push forward or pull back; now every square is a
/// minigame and the prize is the square itself. Kept at 0 for the drawing
/// of the board, which paints each kind its own way.
int squareKind(int i) => 0;

/// Seconds the results stay up, and seconds the board shows where the pawn
/// has stopped, before the game goes on by itself. The teacher only starts
/// the game; the button stays for whoever is in a hurry.
const resultsSeconds = 9.0, boardSeconds = 4.0;

/// A minigame to show off: it is the first one played on the board,
/// whatever the first roll is, when there are enough players for it.
/// '' for none.
const firstGame = '';

/// Minigames that last less than the others, in seconds at most.
const shortGames = {
  'quiz': 60.0, 'stop': 46.0, 'maze': 60.0, 'gap': 60.0, 'tower': 60.0, //
  'ttower': 60.0, 'feather': 60.0, 'friend': 60.0,
};

/// The minigame kept for the very end: everyone plays it once the winner is
/// known, just for fun. It is never on the board and changes no score.
const finaleGame = 'smash';

/// Seconds the winner is on the screen before the last minigame.
const winnerSeconds = 12.0;

/// Extra seconds for the 13-year-olds in the minigames where their level
/// takes longer: in Battleships their sea is bigger.
const olderExtra = {'sea': 45.0};

/// Extra seconds for everyone in the minigames that open with something
/// to do before the game itself, or that take some thinking. Battleships has the fleet to place and
/// ends when a fleet is sunk, so it gets the most.
const extraSeconds = {
  'sea': 90.0, 'density': 45.0, 'water': 30.0, 'wires': 30.0, //
};

/// Seconds a minigame goes on once a player has finished all of it.
const doneSeconds = 1.5;

/// Seconds a minigame goes on after a team has won it outright.
const wonSeconds = 4.0;

/// Extra seconds for the younger ones, who aim and type more slowly.
const youngerExtra = {'sea': 40.0};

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

/// Seconds a player may be missing before being marked as away: a
/// connection that blinks should not change a game.
const leaveSeconds = 2.5;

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
  'stop', 'maths', 'rain', 'jump', //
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

  /// What this page sends up does not seem to arrive: try another way, if
  /// there is one. A page notices because the teacher's state never shows
  /// what it sent.
  void doubt() {}

  /// The other way is in use, and it costs more: send less often.
  bool get slow => false;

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

  /// Loses everything the pupils send, like a bad connection would.
  bool lose = false;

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
    if (hub.lose) return;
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
  int? age; // as they said at the door
  int team = 0;
  int total = 0; // points from the rounds already settled
  int pts = 0; // points in the round being played

  /// What the others may see of this one's game, when the minigame has
  /// something to show: see [MiniGame.show].
  int? show;
  int rolls = 0; // times they have rolled the die

  /// Times the die was rolled for them: they took too long, or were away.
  int missed = 0;

  /// Their place in the queue for the die. The first turn they miss does
  /// not count, so they get another; the next ones do, or someone who is
  /// not there would take all the turns of the team.
  int get turns => rolls + math.max(0, missed - 1);

  /// Here, and with their first turn at the die still to come.
  bool get waiting => on && turns == 0;
  bool on = true; // connected right now

  Map<String, dynamic> toJson() => {
        'n': name,
        'l': look,
        'c': color,
        'r': ride,
        if (age != null) 'a': age,
        't': team,
        's': total,
        'p': pts,
        if (show != null) 'x': show,
        'd': rolls,
        if (missed > 0) 'dm': missed,
        'on': on,
      };

  static Member fromJson(String id, Map<String, dynamic> j) => Member(id)
    ..name = '${j['n'] ?? '?'}'
    ..look = '${j['l'] ?? 'fox'}'
    ..color = (j['c'] as num?)?.toInt()
    ..ride = '${j['r'] ?? 'scooter'}'
    ..age = (j['a'] as num?)?.toInt()
    ..team = (j['t'] as num?)?.toInt() ?? 0
    ..total = (j['s'] as num?)?.toInt() ?? 0
    ..pts = (j['p'] as num?)?.toInt() ?? 0
    ..show = (j['x'] as num?)?.toInt()
    ..rolls = (j['d'] as num?)?.toInt() ?? 0
    ..missed = (j['dm'] as num?)?.toInt() ?? 0
    ..on = j['on'] != false;
}

/// The whole game at one moment. The teacher's page owns it and sends it to
/// everyone; the pupils' pages only read it.
class PartyState {
  Phase phase = Phase.lobby;
  int round = 0; // rounds already settled; also the one being played
  int rounds = 30; // at most: the game ends when a team gets to the end
  String game = ''; // the minigame being played, or the next one
  int seed = 0; // the same for everyone, so everyone gets the same game
  double left = 0; // seconds left of the instructions or the minigame
  double dur = 90; // seconds each minigame lasts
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

  /// The last minigame, after the winner is known, has begun or is over.
  bool finale = false;

  /// The board with the welcome message, waiting for everyone to press
  /// Enter.
  bool get welcome => phase == Phase.board && round == 0 && win < 0;

  /// The team that has rolled and stands on the square being played for,
  /// and that square; -1 between rounds.
  int claim = -1;
  int target = -1;

  /// The team whose die went past the end: only the exact number gets
  /// there, so it stays where it was. -1 if the last roll was a good one.
  int over = -1;

  /// A team has got to the last square, and won it.
  bool get arrived => claim < 0 && pos.any((p) => p >= squares - 1);

  /// How many squares this game's board has.
  int get squares => picked.length > 1 ? picked.length : squaresFor(rounds);

  /// The die: in each round one team rolls it, a team each time. Which
  /// team ([first]), who rolls for it ('' for nobody), whether it has
  /// rolled (2) or not yet (0), and what came out (0: nothing).
  int first = 0;
  List<String> rollers = ['', ''];
  int rolled = 2;
  List<int> dice = [0, 0];

  bool get rolling => phase == Phase.board && rolled < 2;

  /// The team whose turn it is to roll.
  int get rollTeam => first;
  String get roller => rolling ? rollers[first] : '';

  /// The team that has just rolled, the only one walking on the board; -1
  /// if nobody has in this round.
  int get mover => claim;

  /// Nothing is added to the die any more: winning a minigame wins the
  /// square.
  int extra(int t) => 0;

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
        if (finale) 'finale': 1,
        'claim': claim,
        'target': target,
        'over': over,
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
      ..rounds = (j['rounds'] as num?)?.toInt() ?? 30
      ..game = '${j['game'] ?? ''}'
      ..seed = (j['seed'] as num?)?.toInt() ?? 0
      ..left = (j['left'] as num?)?.toDouble() ?? 0
      ..dur = (j['dur'] as num?)?.toDouble() ?? 90
      ..age = (j['age'] as num?)?.toInt() == 13 ? 13 : 9
      ..pos = _pair(j['pos'])
      ..from = _pair(j['from'])
      ..steps = _pair(j['steps'])
      ..bonus = _pair(j['bonus'])
      ..win = (j['win'] as num?)?.toInt() ?? -1
      ..picked = [for (final g in (j['picked'] as List? ?? [])) '$g']
      ..played = [for (final g in (j['played'] as List? ?? [])) '$g']
      ..finale = j['finale'] == 1
      ..ready = [for (final id in (j['ready'] as List? ?? [])) '$id'];
    s
      ..claim = (j['claim'] as num?)?.toInt() ?? -1
      ..target = (j['target'] as num?)?.toInt() ?? -1
      ..over = (j['over'] as num?)?.toInt() ?? -1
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
  double _auto = 0; // seconds until the game goes on by itself
  bool _early = false; // the die was pressed before it could be rolled
  double _away = 0; // seconds that the one who should roll has been away
  GroupRules? _rules; // of the minigame, if it is one played together
  final _keys = <String, String>{}; // each player's key, once heard
  final _gone = <String, double>{}; // who has just left, and for how long

  /// Games started on this computer, and in which of them each minigame
  /// last came up. Kept with the game, so that those that did not fit in
  /// one game come first in the next, even another day.
  int _party = 0;
  Map<String, int> _seen = {};
  bool _lately(String g) => _party > 0 && _seen[g] == _party - 1;

  Map<String, dynamic>? _me; // the teacher as a player, once they join
  bool _ageFixed = false; // the teacher has chosen the level by hand
  _Seat? _seat;

  /// Opens the room. [saved] is what [store] last kept, if anything.
  Future<void> open({String? saved}) async {
    if (saved != null) {
      try {
        final j = jsonDecode(saved) as Map<String, dynamic>;
        _party = (j['party'] as num?)?.toInt() ?? 0;
        _seen = {
          for (final e in (j['seen'] as Map? ?? {}).entries)
            '${e.key}': (e.value as num).toInt(),
        };
        final s = PartyState.fromJson(j);
        if (s.phase != Phase.lobby) {
          state = s;
          for (final m in state.members.values) {
            m.on = false;
          }
        } else {
          state.rounds = s.rounds; // as the teacher left it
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
      if (ids.contains(m.id)) {
        m.on = true;
        _gone.remove(m.id);
      } else if (m.on) {
        // Connections blink: a moment of patience before believing it.
        _gone.putIfAbsent(m.id, () => 0);
      }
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
        ..ride = '${p['ride'] ?? 'scooter'}'
        ..age = (p['age'] as num?)?.toInt();
    }
    // The level follows the youngest in the room, unless the teacher has
    // chosen it by hand: with anyone of [easyUpTo] or under, the easy one.
    if (state.phase == Phase.lobby && !_ageFixed) {
      final ages = [
        for (final m in state.members.values)
          if (m.age != null) m.age!
      ];
      if (ages.isNotEmpty) {
        state.age = ages.any((a) => a <= easyUpTo) ? 9 : 13;
      }
    }
    if (state.phase == Phase.lobby) {
      state.members.removeWhere((_, m) => !m.on);
    }
    _push();
  }

  /// Whether [m] comes from who it says. The first message with a key ties
  /// that key to the player; after that, nothing is taken in their name
  /// without it. It stops a pupil from playing for another from their own
  /// page; it is not a lock for someone who knows their way around.
  bool _signed(Map<String, dynamic> m) {
    final who = '${m['id']}', key = m['key'];
    final known = _keys[who];
    if (key is! String || key.isEmpty) return known == null;
    if (known == null) _keys[who] = key;
    return known == null || known == key;
  }

  void _up(Map<String, dynamic> m) {
    if (!_signed(m)) return;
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
        // Pressed while the pawns still take their places: it rolls as
        // soon as they have, with no need to press again.
        _rest > 0 ? _early = true : roll(own: true);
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
    if (who == null || p == null) return;
    // Someone has done all there was to do: that ends it for everyone,
    // with just time for the last points to come in.
    if (m['f'] == 1 && state.phase == Phase.play && state.left > doneSeconds) {
      state.left = doneSeconds;
      _dirty = true;
    }
    final x = intOf(m['x'])?.clamp(0, 999999);
    if (who.pts == p && who.show == x) return;
    who.pts = math.max(0, p);
    who.show = x;
    _dirty = true;
  }

  /// Two at least: the opening minigame counts as one, and there would be
  /// no roll of the die and no winner.
  void setRounds(int n) {
    if (state.phase != Phase.lobby) return;
    state.rounds = n.clamp(2, 40);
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
    _ageFixed = true;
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
          if (g != finaleGame && connected >= (minPlayers[g] ?? 0)) g
      ];

  /// [games] at random, but those that have gone the longest without coming
  /// up (or never have) first.
  List<String> _freshFirst(Iterable<String> games) {
    final by = <int, List<String>>{};
    for (final g in games) {
      (by[_seen[g] ?? -1] ??= []).add(g);
    }
    return [
      for (final when in by.keys.toList()..sort())
        ...by[when]!..shuffle(_random),
    ];
  }

  /// What each square of the board holds: a minigame, in an order that is
  /// new in every game, with those of the last game towards the end.
  List<String> _pick() {
    _plan = const [];
    _loaded = _loadedAt = -1;
    _due = '';
    final can = _playable();
    final all = _freshFirst(can);
    // Every minigame comes up before any comes up twice, as fresh as can
    // be; then they are laid along the path by scene, so that each land
    // holds the ones painted in its style, as far as the numbers allow.
    final n = squaresFor(state.rounds);
    int sceneOfGame(String g) {
      final z = scenes.indexWhere((s) => sceneGames[s]!.contains(g));
      return z < 0 ? 2 : z;
    }

    final board = [for (var i = 0; i < n; i++) all[i % all.length]];
    // Wherever the first roll lands, it lands on [firstGame]. Once it has
    // been played, those squares get other minigames like any other.
    var fixed = 1;
    if (can.contains(firstGame)) {
      for (var i = 1; i <= 6 && i < board.length; i++) {
        board[i] = firstGame;
      }
      fixed = math.min(7, board.length);
    }
    final rest = board.sublist(fixed);
    final order = [for (var i = 0; i < rest.length; i++) i]..sort((x, y) {
        final d = sceneOfGame(rest[x]) - sceneOfGame(rest[y]);
        return d != 0 ? d : x - y;
      });
    board.setRange(fixed, board.length, [for (final i in order) rest[i]]);
    return board;
  }

  /// What is played in each round from now to the end, decided beforehand:
  /// the die only looks as if it chose. After [firstGame], minigames for
  /// fun with rounds that teach (keyboard, blanks, words, in turn) spread
  /// among them: one of every two in a short game, and fewer in a game long
  /// enough for every minigame to come up. Nothing comes up twice before
  /// all of its sort have, and what the last games left out goes first.
  List<String> planFor(List<String> can) {
    if (can.isEmpty) return const [];
    final played = state.played;
    final n = math.max(1, state.rounds - state.round);
    final taught = lessons.expand((l) => l).toSet();
    final allFun = can.where((g) => !taught.contains(g)).toList();
    final fun = _freshFirst(allFun.where((g) => !played.contains(g)));
    if (fun.remove(firstGame)) fun.insert(0, firstGame);
    final newFun = fun.length;
    fun.addAll(_freshFirst(allFun.where(played.contains)));

    // The rounds that teach: each one once, a kind each time, and then
    // round again.
    final kinds = [
      for (final l in lessons) [...l.where(can.contains)]
    ].where((l) => l.isNotEmpty).toList();
    final fresh = [
      for (final l in kinds)
        _freshFirst(l.toSet().where((g) => !played.contains(g)))
    ];
    // The kind with the one that has waited the longest goes first, so that
    // no kind is left behind in short games.
    int wait(List<String> l) => l.isEmpty ? _party + 1 : _seen[l.first] ?? -1;
    fresh
      ..shuffle(_random)
      ..sort((x, y) => wait(x) - wait(y));
    final newTaught = fresh.fold(0, (sum, l) => sum + l.length);
    final teach = <String>[];
    for (var k = 0; teach.length < newTaught; k++) {
      final l = fresh[k % fresh.length];
      if (l.isNotEmpty) teach.add(l.removeAt(0));
    }
    final turn = [for (final l in kinds) _random.nextInt(l.length)];
    for (var k = 0; kinds.isNotEmpty && teach.length < n; k++) {
      final i = k % kinds.length;
      teach.add(kinds[i][turn[i]++ % kinds[i].length]);
    }

    final lessonRounds = kinds.isEmpty
        ? 0
        : fun.isEmpty
            ? n
            : math.min(n ~/ 2, math.max(newTaught, n - newFun));
    final plan = <String>[];
    var f = 0, k = 0;
    for (var r = 0; r < n; r++) {
      final lesson = (r + 1) * lessonRounds ~/ n > r * lessonRounds ~/ n;
      plan.add(lesson ? teach[k++] : fun[f++ % fun.length]);
    }
    return plan;
  }

  /// The minigame of the round that starts now. If players come or go and
  /// that changes what can be played, or this page has been reloaded, the
  /// rounds left are planned again.
  String _nextPlanned() {
    final can = _playable();
    if (_plan.isEmpty || !listEquals(can, _planCan)) {
      _planCan = can;
      _plan = planFor(can);
    }
    final g = _plan.first;
    _plan = _plan.sublist(1);
    return g;
  }

  /// The rounds still to come, and what could be played when planned.
  List<String> _plan = const [], _planCan = const [];

  /// With false the squares keep whatever they hold and the die is only
  /// luck: for the tests that lay the board out by hand.
  bool planned = true;

  /// The die for team [t] now: it looks like luck, but it keeps the game
  /// as long as its rounds. Each roll takes the team near where it should
  /// be by this round, and nobody gets to the end before the last one.
  int _dieFor(int t) {
    final s = state, last = s.squares - 1;
    final lastRound = s.round >= s.rounds - 1;
    final ideal = last * (s.round + 1) / math.max(1, s.rounds);
    final ok = [
      for (var d = 1; d <= 6; d++)
        if (lastRound || landing(s.pos[t], d, last) != last) d
    ];
    if (ok.isEmpty) return 1 + _random.nextInt(6);
    ok.sort((a, b) => (landing(s.pos[t], a, last) - ideal)
        .abs()
        .compareTo((landing(s.pos[t], b, last) - ideal).abs()));
    // In the last round, the end itself if it is within reach.
    if (lastRound && landing(s.pos[t], ok.first, last) == last) {
      return ok.first;
    }
    // One of the three that fit best, so that it never looks the same.
    return ok[_random.nextInt(math.min(3, ok.length))];
  }

  /// A square whose minigame has been played gets another: one not played
  /// yet and not waiting on another square, while there are any.
  void _refill(int square) {
    final s = state, can = _playable();
    if (square <= 0 || square >= s.picked.length || can.isEmpty) return;
    bool free(String g) => !s.played.contains(g);
    bool unseen(String g) => !_lately(g);
    // The best first: not played, not on another square, not in the last
    // game. Then whatever comes closest to that.
    final tiers = [
      can.where((g) => free(g) && !s.picked.contains(g) && unseen(g)),
      can.where((g) => free(g) && unseen(g)),
      can.where((g) => free(g) && !s.picked.contains(g)),
      can.where(free),
      can.where((g) => g != s.picked[square]),
      can,
    ];
    final best = tiers.firstWhere((t) => t.isNotEmpty).toList();
    // Among those, one of the square's own scene if there is one.
    final scene = sceneGames[scenes[sceneOf(square, s.picked.length)]]!;
    final own = best.where(scene.contains).toList();
    final from = own.isEmpty ? best : own;
    s.picked[square] = from[_random.nextInt(from.length)];
  }

  /// The short minigame that decides which team rolls first.
  String _opening() => _freshFirst(openers).first;

  /// The teacher's one big button: on to whatever comes next.
  void next() {
    final s = state;
    switch (s.phase) {
      case Phase.lobby:
        if (s.members.isEmpty) return;
        _party++;
        // Everyone rolls the die at least once, however few were asked for.
        s.rounds = math.max(s.rounds, roundsForAll(s.members.length));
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
          ..claim = -1
          ..target = -1
          ..over = -1
          ..played = []
          ..ready = []
          ..finale = false
          ..game = _opening();
        for (final m in s.members.values) {
          m.total = m.pts = m.rolls = m.missed = 0;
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
          _auto = winnerSeconds;
        } else {
          s
            ..game = s.game.isEmpty ? s.picked[1] : s.game
            ..played = [...s.played, s.game]
            ..seed = _random.nextInt(1 << 30)
            ..left = introSeconds
            ..phase = Phase.intro;
          _seen[s.game] = _party;
          for (final m in s.members.values) {
            m.pts = 0;
            m.show = null;
          }
        }
      case Phase.intro:
        _toPlay();
        return;
      case Phase.play:
        _afterPlay();
        return;
      case Phase.results:
        _rules = null;
        _settle();
        s.phase = Phase.board;
        _openTurn();
      case Phase.end:
        if (s.finale) {
          newGame();
          return;
        }
        // The winner has been told: now everyone lets off steam.
        s
          ..finale = true
          ..game = finaleGame
          ..seed = _random.nextInt(1 << 30)
          ..left = introSeconds
          ..phase = Phase.intro;
        _noPoints();
    }
    _push();
  }

  void _toPlay() {
    state
      ..left = state.round == 0 && openers.contains(state.game)
          ? math.min(math.min(state.dur, openingSeconds),
              shortGames[state.game] ?? openingSeconds)
          : math.min(state.dur, shortGames[state.game] ?? state.dur) +
              (extraSeconds[state.game] ?? 0) +
              (state.age >= 13
                  ? olderExtra[state.game] ?? 0
                  : youngerExtra[state.game] ?? 0)
      ..phase = Phase.play;
    _rules = groupRules[state.game]?.call(state.seed, state);
    _push();
  }

  void _noPoints() {
    for (final m in state.members.values) {
      m.pts = 0;
      m.show = null;
    }
  }

  /// On to the results; after the last minigame, back to the winner.
  void _afterPlay() {
    if (!state.finale) {
      _toResults();
      return;
    }
    _rules = null;
    _noPoints();
    state
      ..group = null
      ..left = 0
      ..phase = Phase.end;
    _push();
  }

  void _toResults() {
    // The rules stay a moment longer, for the moves already on their way.
    state
      ..group = null
      ..left = 0
      ..phase = Phase.results;
    _grace = 5;
    _auto = resultsSeconds;
    _push();
  }

  int get _turn => state.round;

  /// The die or the pawn is still moving: nobody can roll yet.
  bool get resting => state.rolling && _rest > 0;

  /// A draw goes to the team that rolled: it keeps its square.
  ///
  /// Chooses who rolls now: whoever in the team has rolled the fewest times,
  /// so everyone rolls once before anyone rolls again.
  void _openTurn() {
    if (!state.rolling) return;
    _chooseRoller();
    _load();
  }

  /// Nobody is left without rolling the die: if the rounds to come after
  /// [done] of them, with team [first] rolling next, are too few for those
  /// still waiting (someone came late, or missed their turn), there are
  /// more. Whether it had to add any.
  bool _roomForAll(int first, int done) {
    final s = state;
    int waiting(int t) => s.team(t).where((m) => m.waiting).length;
    final a = waiting(first), b = waiting(1 - first);
    final need = done + math.max<int>(a > 0 ? 2 * a - 1 : 0, 2 * b);
    if (need <= s.rounds) return false;
    s.rounds = need;
    return true;
  }

  void _chooseRoller() {
    final s = state;
    final all = s.team(s.rollTeam);
    final here = all.where((m) => m.on).toList();
    final from = here.isEmpty ? all : here;
    Member? who;
    for (final m in from) {
      if (who == null ||
          m.turns < who.turns ||
          (m.turns == who.turns && m.missed < who.missed)) {
        who = m;
      }
    }
    s.rollers[s.rollTeam] = who?.id ?? '';
    s.left = rollSeconds;
    _away = 0;
    _early = false;
  }

  /// What the die will say in this turn, the square that takes the team to
  /// and the minigame due there. Settled when the turn opens and not when
  /// the die is rolled, so that the square already shows what is going to
  /// be played on it. -1 and '' when nothing is settled.
  int _loaded = -1, _loadedAt = -1;
  String _due = '';

  void _load() {
    if (!planned) return;
    final s = state;
    _loaded = _dieFor(s.first);
    _loadedAt = landing(s.pos[s.first], _loaded, s.squares - 1);
    if (_loadedAt <= 0) return;
    if (!_playable().contains(_due)) _due = _nextPlanned();
    s.picked[_loadedAt] = _due;
  }

  /// Rolls the die for the player whose turn it is. Their team walks to
  /// the square it says, and the minigame of that square is played for it.
  /// Only with [own], when the player asked for it, has that player had
  /// their turn: see [Member.turns].
  void roll({bool own = false}) {
    final s = state;
    if (!s.rolling || _rest > 0) return;
    final t = s.first;
    final who = s.members[s.rollers[t]];
    if (who != null) own ? who.rolls++ : who.missed++;
    // With more rounds to come, this one must not reach the end.
    if (_roomForAll(1 - t, s.round + 1)) _loaded = -1;
    // Settled again if this page was reloaded, or somebody has left and
    // what was due can no longer be played.
    if (planned &&
        (_loaded < 0 ||
            _loadedAt != landing(s.pos[t], _loaded, s.squares - 1) ||
            !_playable().contains(_due))) {
      _load();
    }
    final die = planned ? _loaded : 1 + _random.nextInt(6);
    final at = landing(s.pos[t], die, s.squares - 1);
    _loaded = _loadedAt = -1;
    _due = '';
    s.over = -1;
    s
      ..dice = [0, 0]
      ..steps = [0, 0]
      ..bonus = [0, 0]
      ..from = List.of(s.pos)
      ..claim = t
      ..target = at
      ..rolled = 2
      ..game = s.picked[at];
    s.dice[t] = die;
    s.steps[t] = at - s.pos[t];
    s.pos[t] = at;
    _rest = rollRest;
    _auto = rollRest + boardSeconds;
    _push();
  }

  /// The minigame is over. After the opening one, the winners roll first.
  /// After any other, whoever won it keeps the square it was played for:
  /// the team that rolled stays there if it won (or drew), and goes back
  /// where it came from if it lost, while the winners take the square if
  /// it is ahead of theirs.
  void _settle() {
    final s = state;
    final a = s.avg(0), b = s.avg(1);
    s.win = a > b
        ? 0
        : b > a
            ? 1
            : 2;
    final r = s.claim, at = s.target;
    // Where the team that rolled came from: in the state, so that it is
    // still known if this page is reloaded during the minigame.
    final home = r < 0 ? 0 : s.from[r];
    s.from = List.of(s.pos);
    if (r < 0) {
      s.first = s.win < 2 ? s.win : _random.nextInt(2);
    } else {
      if (s.win == 1 - r) {
        s.pos[r] = home;
        if (at > s.pos[s.win]) s.pos[s.win] = at;
      }
      s.first = 1 - r; // a team each time
    }
    // Every square that held the minigame just played gets another one.
    for (var i = 1; i < s.picked.length; i++) {
      if (s.picked[i] == s.game) _refill(i);
    }
    s
      ..steps = [0, 0]
      ..bonus = [0, 0]
      ..dice = [0, 0]
      ..rollers = ['', '']
      ..claim = -1
      ..target = -1;
    for (final m in s.members.values) {
      m.total += m.pts;
    }
    s.round++;
    s.game = '';
    if (!s.arrived) _roomForAll(s.first, s.round);
    // On to the next roll, unless that was the end of the game.
    s.rolled = s.lastRoundDone ? 2 : 0;
    // The pawns take their places, if any has to move.
    _rest = listEquals(s.from, s.pos) ? .5 : 2.8;
    _auto = 6;
  }

  /// Trying a minigame out: nothing goes on by itself after it.
  bool trial = false;

  /// Starts [game] right away with whoever is here, with no board and no
  /// introduction: for the teacher to try the minigames out. When its time
  /// is up the results stay until another one is started.
  void tryGame(String game) {
    trial = true;
    _rules = null;
    final s = state;
    for (final m in s.members.values) {
      m.pts = 0;
      m.show = null;
    }
    s
      ..game = game
      ..round = s.round + 1
      ..seed = _random.nextInt(1 << 30)
      ..group = null
      ..claim = -1
      ..target = -1
      ..win = -1
      ..rolled = 2;
    shuffleTeams();
    _toPlay();
  }

  /// Back to the waiting room, with whoever is still connected.
  void newGame() {
    final keep = state;
    _rules = null;
    _gone.clear();
    state = PartyState()
      ..rounds = keep.rounds
      ..age = keep.age
      ..dur = keep.dur;
    _presence(_present);
  }

  /// Whoever has been missing for [leaveSeconds] is marked as away (and
  /// in the waiting room, forgotten).
  void _leavers(double dt) {
    if (_gone.isEmpty) return;
    var left = false;
    for (final id in _gone.keys.toList()) {
      final t = _gone[id]! + dt;
      if (t < leaveSeconds) {
        _gone[id] = t;
        continue;
      }
      _gone.remove(id);
      state.members[id]?.on = false;
      left = true;
    }
    if (!left) return;
    if (state.phase == Phase.lobby) {
      state.members.removeWhere((_, m) => !m.on);
    }
    _push();
  }

  /// Call every frame.
  void tick(double dt) {
    final s = state;
    _beat += dt;
    _leavers(dt);
    if (s.phase == Phase.intro || s.phase == Phase.play) {
      s.left -= dt;
      if (s.phase == Phase.play) {
        // Missing after a reload of this page: it starts again.
        // A new seed, or the same words, ships and questions would come
        // round again.
        _rules ??=
            groupRules[s.game]?.call(s.seed ^ (s.left.round() * 7919 + 13), s);
        _rules?.run(dt);
        // Won before time: a moment to see it, and on to the results.
        if (_rules?.over == true && s.left > wonSeconds) {
          s.left = wonSeconds;
          _push();
        }
      }
      if (s.left <= 0) {
        s.phase == Phase.intro ? _toPlay() : _afterPlay();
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
        if (_rest > 0) return;
        _early ? roll(own: true) : _push(); // the next one can roll
        return;
      }
      s.left -= dt;
      _away = s.members[s.roller]?.on == true ? 0 : _away + dt;
      if (_away >= awaySeconds && s.team(s.rollTeam).any((m) => m.on)) {
        // Whoever had to roll is gone: a teammate does, and the one who is
        // missing keeps their turn for when they are back.
        _chooseRoller();
        _push();
      } else if (s.left <= 0 || _away >= awaySeconds) {
        roll();
      } else if (_beat >= beatSeconds) {
        _push();
      }
    } else if (s.phase == Phase.results) {
      if (_grace > 0) {
        _grace -= dt;
        if (_grace <= 0) _rules = null; // too late for any more moves
        if (_dirty && _beat >= 1) _push();
      }
      if (trial) return;
      // The results have been seen: back to the board.
      _auto -= dt;
      if (_auto <= 0) next();
    } else if (s.phase == Phase.end) {
      if (s.finale) return;
      _auto -= dt;
      if (_auto <= 0) next();
    } else if (s.phase == Phase.board) {
      // The pawn has stopped: on to its minigame, or to the end.
      _auto -= dt;
      if (_auto <= 0) next();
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
    store?.call(jsonEncode({...j, 'party': _party, 'seen': _seen}));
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
  PartyClient(this.link, {required this.id, String? secret})
      : secret = secret ??
            math.Random().nextInt(0x7fffffff).toRadixString(36) +
                math.Random().nextInt(0x7fffffff).toRadixString(36);

  final PartyLink link;
  final String id;

  /// Goes with everything this page sends, and only this page knows it:
  /// the teacher's page takes nothing in this player's name without it.
  /// Kept on the computer, or a reload of the page would lock the player
  /// out.
  final String secret;

  /// Sends [msg] to the teacher's page, signed.
  Future<void> _tell(Map<String, dynamic> msg) =>
      link.sendUp({...msg, 'id': id, 'key': secret});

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
  int? _shown;
  bool _toldDone = false;
  bool _last = false;
  bool _busy = false; // moves on their way: the next ones wait their turn
  double _now = 0; // seconds this page has been running
  double? _readyAt; // when "ready" was last sent
  double? _rollAt; // when the die was asked for, until it rolls
  double _scoredAt = 0; // when a score above zero first went out

  /// Seconds to wait for the teacher's page to show what was sent, before
  /// taking it for lost.
  static const patience = 6.0;

  /// The same for the die, which rolls by itself after [rollSeconds].
  static const rollPatience = 4.0;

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
      String ride = 'scooter',
      int? age}) async {
    me = {
      'name': name,
      'look': look,
      'color': color,
      'ride': ride,
      if (age != null) 'age': age
    };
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
    if (!canReady) return;
    _readyAt = _now;
    _tell({'ready': 1});
  }

  /// It is this player's turn to roll the die.
  bool get canRoll => joined && state?.roller == id;

  /// Asks the teacher's page to roll: the number comes from there.
  void roll() {
    final s = state;
    if (s == null || !canRoll) return;
    _rollAt ??= _now;
    _tell({'roll': 1, 'turn': s.round});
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
                // Alone, each one plays at the level of their own age;
                // together, at the level of the room.
                age: groupRules.containsKey(s.game)
                    ? s.age
                    : switch (me['age']) {
                        final num a => a <= easyUpTo ? 9 : 13,
                        _ => s.age,
                      },
                friends: [
                  for (final m in s.members.values)
                    if (m.id != id && m.on)
                      (name: m.name, look: lookOf(m.look, m.color, m.ride))
                ],
                // Both sides as the teacher's page has them, so that the
                // same delay falls on everyone.
                rivals: () {
                  final now = state;
                  if (now == null) return const [];
                  final mine = now.members[id]?.pts ?? 0;
                  return [
                    for (final m in now.members.values)
                      if (m.id != id && m.on)
                        (
                          id: m.id,
                          name: m.name,
                          look: lookOf(m.look, m.color, m.ride),
                          team: m.team,
                          ahead: m.pts - mine,
                          show: m.show
                        )
                  ];
                },
                t: text));
        _miniRound = s.round;
        _sent = -1;
        _shown = null;
        _toldDone = false;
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
        // The teacher ended it early: the final score, or the last moves.
        final m = mini;
        if (m is GroupMini) {
          m.finish();
          _sendMoves(m);
        } else {
          _send();
        }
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
    _shown = m.show;
    _tell({
      'round': _miniRound,
      'p': m.score,
      if (_shown != null) 'x': _shown,
      if (m.finished) 'f': 1,
    });
  }

  /// The moves of a game played together, a few at a time and in order.
  Future<void> _sendMoves(GroupMini m) async {
    if (_busy || m.out.isEmpty) return;
    _busy = true;
    _since = 0;
    final moves = List.of(m.out);
    m.out.clear();
    m.urgent = false;
    try {
      await _tell({'round': _miniRound, 'm': moves});
    } finally {
      _busy = false;
    }
  }

  /// Call every frame.
  void tick(double dt) {
    _now += dt;
    final s = state;
    if (s == null) return;
    if (s.phase == Phase.intro || s.phase == Phase.play || s.rolling) {
      left = math.max(0, left - dt);
    }
    // "Ready" was sent and the teacher's page still does not count it:
    // what this page sends is not arriving. Another way, and once more.
    final asked = _readyAt;
    if (s.welcome && asked != null && _now - asked > patience) {
      if (s.ready.contains(id)) {
        _readyAt = null;
      } else {
        link.doubt();
        _readyAt = _now;
        _tell({'ready': 1});
      }
    }
    // The same with the die: asked for, and it has not rolled.
    final rollAt = _rollAt;
    if (!canRoll) {
      _rollAt = null;
    } else if (rollAt != null && _now - rollAt > rollPatience) {
      link.doubt();
      _rollAt = _now;
      roll();
    }
    final m = mini;
    if (s.phase != Phase.play || m == null) return;
    if (left > 0) {
      m.tick(dt);
      _since += dt;
      if (m is GroupMini) {
        final here = s.members.values.where((x) => x.on).length;
        if (m.urgent || _since >= moveBeat(here) * (link.slow ? 3 : 1)) {
          _sendMoves(m);
        }
      } else if (m.finished && !_toldDone) {
        // All done: said at once, for it ends the game for everyone.
        _toldDone = true;
        _send();
      } else if (_since >= (link.slow ? 6 : beatSeconds) &&
          (m.score != _sent || m.show != _shown)) {
        if (_sent <= 0 && m.score > 0) _scoredAt = _now;
        _send();
      } else if (_sent > 0 &&
          (mine?.pts ?? 0) == 0 &&
          _now - _scoredAt > patience) {
        // Points have gone out for a while and the teacher's page still
        // has none of them: they are not arriving. Another way.
        link.doubt();
        _scoredAt = _now;
        _send();
      }
    } else if (!_last) {
      // Time is up here: the final score, or the last moves, go out once.
      _last = true;
      if (m is GroupMini) {
        m.finish();
        _sendMoves(m);
      } else {
        _send();
      }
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
