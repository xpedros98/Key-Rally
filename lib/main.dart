import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'board.dart';
import 'board_scene.dart' show BoardCamera;
import 'board_space.dart';
import 'board_view.dart';
import 'group_strings.dart';
import 'mini_icons.dart';
import 'key_caps.dart';
import 'minigames.dart';
import 'minigames_air.dart';
import 'minigames_water.dart';
import 'minigames_wires.dart';
import 'minigames_paints.dart';
import 'minigames_tunnel.dart';
import 'minigames_extra.dart';
import 'minigames_labels.dart';
import 'minigames_density.dart';
import 'minigames_park.dart';
import 'minigames_smash.dart';
import 'painter.dart';
import 'party.dart';
import 'party_strings.dart';
import 'party_supabase.dart';
import 'settings.dart';
import 'space.dart';
import 'tryout.dart';
import 'strings.dart';
import 'welcome.dart';

/// The teacher's key for the /admin page. Set it when building:
///   --dart-define=ADMIN_PIN=1234
/// Empty means the page opens without asking.
const adminPin = String.fromEnvironment('ADMIN_PIN');

/// The teacher's page lives at .../admin (also #admin or ?admin).
bool get adminUrl {
  final u = Uri.base;
  final path = u.path.replaceAll(RegExp(r'/+$'), '');
  return path.endsWith('/admin') ||
      u.fragment.contains('admin') ||
      u.queryParameters.containsKey('admin');
}

/// Where the pupils go: this page's address without the admin part.
String get joinAddress {
  final u = Uri.base;
  final path = u.path.replaceFirst(RegExp(r'admin/?$'), '');
  return '${u.host}${u.hasPort && u.port != 80 && u.port != 443 ? ':${u.port}' : ''}$path'
      .replaceAll(RegExp(r'/+$'), '');
}

/// A text in [lang], from the board game's texts or the old ones.
String tr(String lang, String key) =>
    partyStrings[lang]?[key] ??
    extraStrings[lang]?[key] ??
    groupStrings[lang]?[key] ??
    labelStrings[lang]?[key] ??
    airStrings[lang]?[key] ??
    parkStrings[lang]?[key] ??
    smashStrings[lang]?[key] ??
    densityStrings[lang]?[key] ??
    waterStrings[lang]?[key] ??
    wiresStrings[lang]?[key] ??
    paintsStrings[lang]?[key] ??
    tunnelStrings[lang]?[key] ??
    keyStrings[lang]?[key] ??
    strings[lang]?[key] ??
    partyStrings['ca']?[key] ??
    key;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PartyLink Function() newLink = LocalHub().link;
  var online = false;
  if (onlineConfigured) {
    try {
      await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
      newLink = SupabaseParty.new;
      online = true;
    } catch (_) {
      // A test game on this computer still works.
    }
  }
  final settings = await Settings.load();
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {}
  var pid = prefs?.getString('pid');
  if (pid == null) {
    pid = 'p${math.Random().nextInt(1 << 31).toRadixString(36)}'
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    prefs?.setString('pid', pid);
  }
  // What this computer signs its messages with: kept, so that a reload of
  // the page is still the same player.
  var secret = prefs?.getString('secret');
  if (secret == null) {
    final r = math.Random.secure();
    secret = [
      for (var i = 0; i < 4; i++) r.nextInt(0x7fffffff).toRadixString(36)
    ].join();
    prefs?.setString('secret', secret);
  }
  runApp(PartyApp(
    settings: settings,
    admin: adminUrl,
    newLink: newLink,
    pid: pid,
    secret: secret,
    online: online,
    saved: prefs?.getString('party'),
    store: (json) => prefs?.setString('party', json),
  ));
}

class PartyApp extends StatelessWidget {
  const PartyApp(
      {super.key,
      required this.settings,
      required this.newLink,
      this.admin = false,
      this.pid = 'me',
      this.secret,
      this.online = true,
      this.pin = adminPin,
      this.saved,
      this.store});

  final Settings settings;
  final PartyLink Function() newLink;
  final bool admin;
  final String pid;
  final String? secret;
  final bool online;
  final String pin;
  final String? saved;
  final void Function(String json)? store;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Joc Rally',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'Rubik',
          scaffoldBackgroundColor: Vint.paper,
          colorScheme: ColorScheme.fromSeed(seedColor: Vint.red),
        ),
        home: admin
            ? AdminScreen(
                settings: settings,
                link: newLink(),
                pid: pid,
                secret: secret,
                online: online,
                pin: pin,
                saved: saved,
                store: store)
            : PlayerScreen(
                settings: settings,
                link: newLink(),
                pid: pid,
                secret: secret,
                online: online),
      );
}

// ---------------------------------------------------------------------------
// Pieces both pages share

const _title = TextStyle(fontFamily: 'Lilita', color: Vint.ink, height: 1.05);
const _body = TextStyle(
    fontFamily: 'Rubik',
    color: Vint.ink,
    fontWeight: FontWeight.w600,
    height: 1.25);

/// A printed label: a flat colour, an ink edge and a hard shadow.
Widget vCard(
        {required Widget child,
        Color color = Vint.paperLight,
        EdgeInsets padding = const EdgeInsets.all(14),
        double radius = 14}) =>
    Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Vint.ink, width: 3),
        boxShadow: const [BoxShadow(color: Vint.ink, offset: Offset(0, 5))],
      ),
      child: child,
    );

Widget vButton(String text, VoidCallback? onTap,
        {Color color = Vint.red, double size = 26, Key? key}) =>
    Opacity(
      key: key,
      opacity: onTap == null ? .45 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: MouseRegion(
          cursor: onTap == null
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          child: vCard(
            color: color,
            padding:
                EdgeInsets.symmetric(horizontal: size, vertical: size * .45),
            child: Text(text,
                textAlign: TextAlign.center,
                style: _title.copyWith(fontSize: size, color: Vint.paperLight)),
          ),
        ),
      ),
    );

/// A player: their animal's face and their name.
Widget chip(String name, Look look,
        {Color? color, String? trailing, bool dim = false, bool me = false}) =>
    Opacity(
      opacity: dim ? .4 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 3, 12, 3),
        decoration: BoxDecoration(
          color: me ? Vint.mustard : Vint.paperLight,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: color ?? Vint.ink, width: 2.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ClipOval(
            child: Container(
              color: Vint.paperDark,
              child: CustomPaint(
                  size: const Size(40, 34), painter: FaceIcon(look)),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _body.copyWith(fontSize: 17)),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            Text(trailing, style: _title.copyWith(fontSize: 19)),
          ],
        ]),
      ),
    );

Widget memberChip(Member m, {String? trailing, bool me = false}) =>
    chip(m.name, lookOf(m.look, m.color, m.ride),
        color: Vint.teams[m.team], trailing: trailing, dim: !m.on, me: me);

Widget sheet(Widget child) => Stack(fit: StackFit.expand, children: [
      const Positioned.fill(child: CustomPaint(painter: PaperPainter())),
      SafeArea(child: child),
    ]);

/// The first screens float in a galaxy: the way in and the waiting room.
/// [frame] makes the stars move.
Widget galaxy(Widget child, [ValueNotifier<int>? frame]) =>
    Stack(fit: StackFit.expand, children: [
      Positioned.fill(
        child:
            RepaintBoundary(child: CustomPaint(painter: GalaxyPainter(frame))),
      ),
      SafeArea(child: child),
    ]);

/// Titles and texts over the galaxy.
final _starTitle = _title.copyWith(color: Space.star, shadows: const [
  Shadow(color: Color(0xAA7B3FD0), blurRadius: 18),
  Shadow(color: Color(0xFF201A44), offset: Offset(0, 4)),
]);
final _starBody = _body.copyWith(color: Space.star);

/// The two teams' colours, bright enough to read against the night sky.
const _teamGlow = [Color(0xFFFF9580), Color(0xFF7FCBF5)];

/// Walks the pawns each time the board comes back with a new move.
class BoardWalk {
  String _seen = '';
  double t = 1;

  /// Seconds the die still tumbles: the pawn waits for it.
  double spin = 0;
  bool get still => t >= 1 && spin <= 0;

  void tick(PartyState? s, double dt) {
    if (s == null || s.phase != Phase.board) return;
    final now = '${s.round}:${s.rolled}:${s.pos}:${s.over}';
    if (now != _seen) {
      _seen = now;
      // After a roll the die tumbles and then the pawn walks (or stays,
      // if the die went past the end); after a minigame the pawns just
      // take their new places.
      final moved = s.from[0] != s.pos[0] || s.from[1] != s.pos[1];
      final rolled = s.mover >= 0 || s.over >= 0;
      t = !rolled && !moved ? 1 : 0;
      spin = rolled ? 1.4 : 0;
    }
    if (spin > 0) {
      spin -= dt;
    } else {
      t = math.min(1, t + dt / 2.6);
    }
  }
}

/// What everyone sees of the game once it has started: the teams, the
/// board, the instructions, the results and the end. The pupils' page draws
/// its own minigame instead of [_watch].
class StageView extends StatelessWidget {
  const StageView(
      {super.key,
      required this.s,
      required this.t,
      required this.frame,
      required this.walk,
      required this.left,
      this.onRoll,
      this.onReady,
      this.myId});

  final PartyState s;
  final String Function(String) t;
  final ValueNotifier<int> frame;
  final BoardWalk walk;
  final double Function() left;

  /// Rolls the die, when it is this player's turn.
  final VoidCallback? onRoll;

  /// The same as pressing Enter on the welcome message.
  final VoidCallback? onReady;
  final String? myId;

  String _fill(String key, List<Object> parts) {
    var out = t(key);
    for (final p in parts) {
      out = out.replaceFirst('{}', '$p');
    }
    return out;
  }

  @override
  Widget build(BuildContext context) => switch (s.phase) {
        Phase.lobby => const SizedBox(),
        Phase.teams => _teams(),
        Phase.board => _board(),
        Phase.intro => _intro(),
        Phase.play => _watch(),
        Phase.results => _results(),
        Phase.end => _end(),
      };

  Widget _teamColumn(int team, {bool points = false}) => Expanded(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(children: [
            vCard(
              color: Vint.teams[team],
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text(t('t$team'),
                  style: _title.copyWith(fontSize: 28, color: Vint.paperLight)),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in s.team(team))
                      memberChip(m,
                          me: m.id == myId,
                          trailing: points ? '${m.total}' : null),
                  ],
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _teams() {
    final mine = s.members[myId];
    return Column(children: [
      const SizedBox(height: 10),
      Text(t('teams'), style: _starTitle.copyWith(fontSize: 44)),
      if (mine != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_fill('yourteam', [t('t${mine.team}')]),
              style: _starTitle.copyWith(
                  fontSize: 26, color: _teamGlow[mine.team])),
        ),
      const SizedBox(height: 6),
      Expanded(
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_teamColumn(0), _teamColumn(1)]),
      ),
    ]);
  }

  /// The round, or what the opening minigame is for.
  String get _roundText => s.finale
      ? t('finale')
      : s.round == 0
          ? t('opening')
          : _fill('round', [s.round, s.rounds]);

  /// The welcome: how the game goes, and the key that starts it.
  Widget _welcome() {
    final here = s.members.values.where((m) => m.on).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final ready = here.where((m) => s.ready.contains(m.id)).length;
    final playing = s.members.containsKey(myId);
    final done = s.ready.contains(myId);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 820,
            child: vCard(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(t('welcome'),
                    textAlign: TextAlign.center,
                    style: _title.copyWith(fontSize: 44, color: Space.gold)),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 1; i <= 3; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('$i',
                                        style: _title.copyWith(
                                            fontSize: 26, color: Vint.blue)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(t('w$i'),
                                          style: _body.copyWith(fontSize: 20)),
                                    ),
                                  ]),
                            ),
                          const SizedBox(height: 10),
                          // How to look around the board, each with its sign.
                          Text(t('nav'),
                              style: _title.copyWith(
                                  fontSize: 20, color: Vint.red)),
                          for (final (icon, key) in const [
                            (Icons.ads_click, 'navclick'),
                            (Icons.zoom_in, 'navwheel'),
                            (Icons.open_with, 'navdrag'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                      color: Vint.mustard,
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(
                                          color: Vint.ink, width: 2)),
                                  child:
                                      Icon(icon, size: 22, color: Vint.ink),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(t(key),
                                      style: _body.copyWith(fontSize: 18)),
                                ),
                              ]),
                            ),
                        ]),
                  ),
                  const SizedBox(width: 20),
                  GestureDetector(
                    key: const Key('ready'),
                    onTap: done ? null : onReady,
                    child: Column(children: [
                      ValueListenableBuilder(
                        valueListenable: frame,
                        builder: (_, __, ___) => CustomPaint(
                          size: const Size(330, 210),
                          painter: EnterKeyPainter(frame.value / 60,
                              pressed: playing && done),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 330,
                        child: Text(t(done ? 'youready' : 'pressenter'),
                            textAlign: TextAlign.center,
                            style: _title.copyWith(
                                fontSize: 25,
                                color: done ? Vint.green : Vint.red)),
                      ),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(_fill('readycount', [ready, here.length]),
                    style: _title.copyWith(fontSize: 24)),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in here)
                      Opacity(
                        opacity: s.ready.contains(m.id) ? 1 : .4,
                        child: memberChip(m, me: m.id == myId),
                      ),
                  ],
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _board() {
    if (s.welcome) {
      return Stack(fit: StackFit.expand, children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: ValueListenableBuilder(
            valueListenable: frame,
            builder: (_, __, ___) => CustomPaint(
              size: Size.infinite,
              painter: BoardPainter(s, 1, frame.value / 60,
                  start: t('boardstart'), end: t('boardend')),
            ),
          ),
        ),
        _welcome(),
      ]);
    }
    return Column(children: [
      const SizedBox(height: 6),
      // Not before the pawn stops: the square decides what comes next.
      ValueListenableBuilder(
        valueListenable: frame,
        builder: (_, __, ___) =>
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(
              !s.rolling && s.lastRoundDone && walk.still
                  ? t('final')
                  : _roundText,
              style: _starTitle.copyWith(fontSize: 34)),
          if (!s.rolling &&
              walk.still &&
              !s.lastRoundDone &&
              s.game.isNotEmpty) ...[
            const SizedBox(width: 18),
            MiniIcon(s.game, 36),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                  '${s.mover < 0 ? '' : '${_fill('square', [
                          s.pos[s.mover]
                        ])} · '}'
                  '${t('nextgame')}: ${t('m_${s.game}')}',
                  overflow: TextOverflow.ellipsis,
                  style: _starBody.copyWith(fontSize: 20, color: Space.gold)),
            ),
          ],
        ]),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: ValueListenableBuilder(
            valueListenable: frame,
            // No name for what is next until the pawn stops: see above.
            builder: (_, __, ___) => BoardView(
              s: s,
              t: t,
              walking: !walk.still,
              // Whose piece the button looks for: mine, or whoever plays.
              team: s.members[myId]?.team ?? _rollTeam,
              // A click on the astronaut gets an answer.
              onMiss: (at, size) {
                final (spot, r) = astronautAt(size, frame.value / 60);
                if ((at - spot).distance < r * 1.6) {
                  astronautPoked = frame.value / 60;
                }
              },
              painter: (BoardCamera camera, int lit) => BoardPainter(
                  s, walk.t, frame.value / 60,
                  start: t('boardstart'),
                  end: t('boardend'),
                  die: s.win < 0 ? null : _dieNow(),
                  marks: _waiting ? _reach : const {},
                  tease: t('mindyours'),
                  camera: camera,
                  lit: lit),
            ),
          ),
        ),
      ),
      if (s.win >= 0)
        ValueListenableBuilder(
            valueListenable: frame, builder: (_, __, ___) => _die()),
      const SizedBox(height: 6),
    ]);
  }

  /// The turn is open: someone has to roll.
  bool get _waiting => s.rolling && walk.still;

  /// Who is rolling, or has just rolled.
  int get _rollTeam => !_waiting && s.over >= 0
      ? s.over
      : _waiting || s.mover < 0
          ? s.rollTeam
          : s.mover;

  DiePainter _dieNow() => DiePainter(_waiting ? 0 : s.dice[_rollTeam],
      walk.spin, frame.value / 60, Vint.teams[_rollTeam],
      calling: _waiting);

  /// The squares the team about to roll can get to, by the face of the die.
  Map<int, int> get _reach => {
        for (var n = 1; n <= 6; n++)
          landing(s.pos[s.first], n, s.squares - 1): n
      };

  /// The minigame [n] squares on. Past the end the team comes back from it.
  String _gameAt(int n) =>
      s.picked.elementAtOrNull(landing(s.pos[s.first], n, s.squares - 1)) ?? '';

  /// What each face of the die would bring: six little cards.
  Widget _faces() => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var n = 1; n <= 6; n++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
            decoration: BoxDecoration(
              color: Vint.paperLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Vint.ink, width: 2),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: Vint.teams[s.first], shape: BoxShape.circle),
                child: Text('$n',
                    style:
                        _title.copyWith(fontSize: 16, color: Vint.paperLight)),
              ),
              const SizedBox(width: 6),
              MiniIcon(_gameAt(n), 26),
              const SizedBox(width: 5),
              Text(t('m_${_gameAt(n)}'), style: _body.copyWith(fontSize: 14)),
            ]),
          ),
      ]);

  /// Under the board: whose turn it is and what each face of the die would
  /// bring; then where the die has taken the team; and after the minigame,
  /// who keeps the square.
  Widget _die() {
    final waiting = _waiting;
    final team = _rollTeam;
    final who = s.members[s.rollers[team]];
    final mine = waiting && who != null && who.id == myId;
    final Widget turn;
    if (mine) {
      turn = vButton(t('rollit'), onRoll,
          color: Vint.teams[team], size: 24, key: const Key('roll'));
    } else if (who != null && (s.rolling || !walk.still)) {
      turn = Row(mainAxisSize: MainAxisSize.min, children: [
        Text(t(waiting ? 'turnof' : 'rolls'),
            style: _starTitle.copyWith(fontSize: 22)),
        const SizedBox(width: 10),
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: memberChip(who, me: who.id == myId)),
        if (waiting && left() <= 10)
          Text('  ${left().ceil()}',
              style: _starTitle.copyWith(fontSize: 26, color: Space.pink)),
      ]);
    } else if (s.claim >= 0) {
      turn = Row(mainAxisSize: MainAxisSize.min, children: [
        MiniIcon(s.game, 54),
        const SizedBox(width: 12),
        Text(t('m_${s.game}'),
            style: _starTitle.copyWith(fontSize: 30, color: Space.gold)),
      ]);
    } else {
      turn = Text(
          s.round <= 1
              ? _fill('starts', [t('t${s.first}')])
              : s.lastRoundDone
                  ? t('final')
                  : '',
          style: _starTitle.copyWith(fontSize: 26, color: _teamGlow[s.first]));
    }
    final Widget below;
    if (waiting) {
      below = _faces();
    } else if (s.over >= 0 && walk.spin <= 0) {
      below = Text('${s.dice[s.over]}:  ${_fill('toofar', [t('t${s.over}')])}',
          style: _starBody.copyWith(fontSize: 18, color: _teamGlow[s.over]));
    } else if (s.claim >= 0 && walk.spin <= 0) {
      // Not before the die stops: it would spoil the surprise.
      below = Text(
          '${s.dice[s.claim]}:  '
          '${_fill('goesto', [t('t${s.claim}'), s.target])}',
          style: _starBody.copyWith(fontSize: 18, color: _teamGlow[s.claim]));
    } else {
      below = const SizedBox();
    }
    return SizedBox(
      height: 116,
      child: FittedBox(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 60, child: Center(child: turn)),
          SizedBox(height: 40, child: Center(child: below)),
        ]),
      ),
    );
  }

  Widget _intro() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_roundText,
                style: _starBody.copyWith(fontSize: 22, color: Space.moon)),
            const SizedBox(height: 8),
            MiniIcon(s.game, 120),
            const SizedBox(height: 8),
            Text(t('m_${s.game}'),
                textAlign: TextAlign.center,
                style: _starTitle.copyWith(fontSize: 64, color: Space.gold)),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: vCard(
                color: s.members[myId] == null
                    ? Vint.paperLight
                    : Vint.teams[s.members[myId]!.team.clamp(0, 1)],
                child: Text(t('h_${s.game}'),
                    textAlign: TextAlign.center,
                    style: _body.copyWith(
                        fontSize: 24,
                        color: s.members[myId] == null
                            ? Vint.ink
                            : Vint.paperLight)),
              ),
            ),
            const SizedBox(height: 20),
            KeyCaps(s.game, t, frame, older: s.age >= 13),
            const SizedBox(height: 14),
            Text(t('getready'), style: _starTitle.copyWith(fontSize: 28)),
            ValueListenableBuilder(
              valueListenable: frame,
              builder: (_, __, ___) => Text('${left().ceil()}',
                  style: _starTitle.copyWith(fontSize: 96, color: Space.aqua)),
            ),
          ]),
        ),
      );

  /// The two teams' averages, as two bars that grow.
  Widget teamBars({double height = 30}) {
    final a = s.avg(0), b = s.avg(1);
    final top = math.max(1.0, math.max(a, b));
    Widget bar(int team, double v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(
              width: 150,
              child: Text(t('t$team'),
                  style: _starTitle.copyWith(
                      fontSize: height * .62, color: _teamGlow[team])),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (.04 + .96 * v / top).clamp(0.0, 1.0),
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: Vint.teams[team],
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _teamGlow[team], width: 2.5),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 80,
              child: Text('${v.round()}',
                  textAlign: TextAlign.right,
                  style: _starTitle.copyWith(fontSize: height * .7)),
            ),
          ]),
        );
    return Column(
        mainAxisSize: MainAxisSize.min, children: [bar(0, a), bar(1, b)]);
  }

  Widget _rankList(List<Member> all, int show, {bool overall = false}) {
    final mine = all.indexWhere((m) => m.id == myId);
    final rows = [
      for (var i = 0; i < math.min(show, all.length); i++) i,
      if (mine >= show) mine,
    ];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (final i in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 44,
              child: Text('${i + 1}.',
                  textAlign: TextAlign.right,
                  style: _starTitle.copyWith(fontSize: 22)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: memberChip(all[i],
                  me: all[i].id == myId,
                  trailing: '${overall ? all[i].total : all[i].pts}'),
            ),
          ]),
        ),
    ]);
  }

  /// The minigame as the teacher's screen shows it: the clock, the teams
  /// and who is ahead.
  Widget _watch() => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(t('m_${s.game}'),
              style: _starTitle.copyWith(fontSize: 44, color: Space.gold)),
          ValueListenableBuilder(
            valueListenable: frame,
            builder: (_, __, ___) => Text(clockText(left()),
                style: _starTitle.copyWith(fontSize: 72)),
          ),
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: teamBars()),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(child: _rankList(s.ranking(), 10)),
          ),
        ]),
      );

  Widget _results() {
    final a = s.avg(0), b = s.avg(1);
    final win = a > b
        ? 0
        : b > a
            ? 1
            : 2;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Text('${t('results')} · ${t('m_${s.game}')}',
            textAlign: TextAlign.center,
            style: _starTitle.copyWith(fontSize: 34)),
        const SizedBox(height: 6),
        Text(win == 2 ? t('draw') : _fill('wins', [t('t$win')]),
            style: _starTitle.copyWith(
                fontSize: 46, color: win == 2 ? Space.star : _teamGlow[win])),
        // Whoever wins the minigame keeps the square it was played for; a
        // draw goes to the team that rolled.
        if (s.claim >= 0)
          Text(
              _fill('keeps', [
                t('t${win == 2 ? s.claim : win}'),
                s.target,
              ]),
              textAlign: TextAlign.center,
              style: _starBody.copyWith(
                  fontSize: 22, color: _teamGlow[win == 2 ? s.claim : win])),
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: teamBars(height: 36)),
        Text('(${t('average')} ${t('points')})',
            style: _starBody.copyWith(fontSize: 14, color: Space.moon)),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(child: _rankList(s.ranking(), 8)),
        ),
      ]),
    );
  }

  Widget _end() {
    final w = s.leader;
    final best = s.ranking(overall: true);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const SizedBox(height: 8),
        Text(w == 2 ? t('bothwin') : _fill('champions', [t('t$w')]),
            textAlign: TextAlign.center,
            style: _starTitle.copyWith(
                fontSize: 56, color: w == 2 ? Space.star : _teamGlow[w])),
        if (!s.finale)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const MiniIcon(finaleGame, 40),
            const SizedBox(width: 10),
            Flexible(
              child: Text(t('finalenext'),
                  style: _starTitle.copyWith(fontSize: 24, color: Space.gold)),
            ),
          ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var team = 0; team < 2; team++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: vCard(
                color: Vint.teams[team],
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Text('${t('t$team')}: ${s.pos[team]}',
                    style:
                        _title.copyWith(fontSize: 26, color: Vint.paperLight)),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        Text(t('best'), style: _starTitle.copyWith(fontSize: 28)),
        const SizedBox(height: 6),
        Expanded(
          child:
              SingleChildScrollView(child: _rankList(best, 5, overall: true)),
        ),
      ]),
    );
  }
}

/// What a minigame calls the key just pressed, if it has a name for it.
String? keyName(KeyEvent e) {
  final k = e.logicalKey;
  return k == LogicalKeyboardKey.arrowLeft
      ? 'left'
      : k == LogicalKeyboardKey.arrowRight
          ? 'right'
          : k == LogicalKeyboardKey.arrowUp
              ? 'up'
              : k == LogicalKeyboardKey.arrowDown
                  ? 'down'
                  : k == LogicalKeyboardKey.space
                      ? ' '
                      : k == LogicalKeyboardKey.enter ||
                              k == LogicalKeyboardKey.numpadEnter
                          ? 'enter'
                          : k == LogicalKeyboardKey.backspace
                              ? 'back'
                              : e.character?.toLowerCase();
}

String clockText(double seconds) {
  final s = seconds.ceil().clamp(0, 5999);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// The button that changes the language: CA, ES, EN.
Widget langButton(String lang, VoidCallback onTap) => GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Vint.paperLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Vint.ink, width: 2.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: CustomPaint(
                  size: const Size(30, 20), painter: FlagPainter(lang)),
            ),
            const SizedBox(width: 8),
            Text(lang.toUpperCase(), style: _title.copyWith(fontSize: 18)),
          ]),
        ),
      ),
    );

String nextLang(String lang) {
  final all = langNames.keys.toList();
  return all[(all.indexOf(lang) + 1) % all.length];
}

// ---------------------------------------------------------------------------
// The pupils' page

class PlayerScreen extends StatefulWidget {
  const PlayerScreen(
      {super.key,
      required this.settings,
      required this.link,
      required this.pid,
      this.secret,
      this.online = true,
      this.admin = false,
      this.saved,
      this.store});
  final Settings settings;
  final PartyLink link;
  final String pid;
  final String? secret;
  final bool online;

  /// The teacher's page: the same game, played like everyone else, plus the
  /// buttons that run it.
  final bool admin;
  final String? saved;
  final void Function(String json)? store;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late final PartyClient client;
  PartyHost? host; // only on the teacher's page
  final dino = DinoRun(); // the waiting room's game
  final _wall = Stopwatch()..start(); // real time, frames or no frames
  double _seen = 0; // when the last frame was counted
  late final Timer _pulse;
  bool _watching = false; // the teacher runs the game without playing
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final frame = ValueNotifier(0);
  final walk = BoardWalk();
  late final _name = TextEditingController(text: settings.name);

  Settings get settings => widget.settings;
  String t(String key) => tr(settings.uiLang, key);

  @override
  void initState() {
    super.initState();
    if (widget.admin) {
      host = PartyHost(widget.link, id: widget.pid, store: widget.store)
        ..addListener(() => setState(() {}))
        ..open(saved: widget.saved);
    }
    client = PartyClient(host?.seat() ?? widget.link,
        id: widget.pid, secret: widget.secret)
      ..lang = settings.uiLang
      ..text = t
      ..addListener(() => setState(() {}))
      ..connect();
    _ticker = createTicker((now) {
      final real = (now - _last).inMicroseconds / 1e6;
      final dt = math.min(real, .05);
      _last = now;
      host?.tick(dt);
      client.tick(dt);
      if (_idle) dino.tick(dt);
      // In real time: on a slow computer the pawns would still be walking,
      // with no button to roll, while the turn runs out.
      walk.tick(host?.state ?? client.state, math.min(real, 1));
      frame.value++;
      _seen = _wall.elapsedMicroseconds / 1e6;
    })
      ..start();
    // A browser stops drawing a tab that is not in front, and with it the
    // frames above. The game must go on all the same, most of all on the
    // teacher's page, which keeps everybody's time: a slow clock makes up
    // for whatever the frames did not count.
    _pulse = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = _wall.elapsedMicroseconds / 1e6;
      var missed = math.min(now - _seen, 90.0);
      if (missed < .5) return;
      _seen = now;
      for (; missed > 0; missed -= .1) {
        final dt = math.min(.1, missed);
        host?.tick(dt);
        client.tick(dt);
      }
      frame.value++;
    });
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _ticker.dispose();
    _pulse.cancel();
    client.close();
    host?.close();
    _name.dispose();
    super.dispose();
  }

  /// Rolls the die, if it is this player's turn and nothing is moving.
  void _roll() {
    if (client.canRoll && walk.still) client.roll();
  }

  bool _onKey(KeyEvent e) {
    if (_idle) {
      final jump = e.logicalKey == LogicalKeyboardKey.space ||
          e.logicalKey == LogicalKeyboardKey.arrowUp;
      if (jump && e is KeyDownEvent) dino.jump();
      return jump;
    }
    if (client.canReady &&
        (e.logicalKey == LogicalKeyboardKey.enter ||
            e.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      if (e is KeyDownEvent) client.ready();
      return true;
    }
    if (client.canRoll &&
        (e.logicalKey == LogicalKeyboardKey.space ||
            e.logicalKey == LogicalKeyboardKey.enter)) {
      if (e is KeyDownEvent) _roll();
      return true;
    }
    if (!client.playing) return false;
    if (e is! KeyDownEvent) return true;
    final name = keyName(e);
    if (name != null && name.isNotEmpty) client.key(name);
    return true;
  }

  void _join() {
    var name = _name.text.trim();
    if (name.isEmpty) {
      name = '${t(settings.animal)} ${100 + math.Random().nextInt(900)}';
    }
    if (name.length > 16) name = name.substring(0, 16);
    _name.text = name;
    settings
      ..name = name
      ..save();
    FocusManager.instance.primaryFocus?.unfocus();
    client.join(
        name: name,
        look: settings.animal,
        color: settings.color,
        ride: settings.vehicle,
        age: settings.age);
  }

  void _lang() {
    setState(() => settings.uiLang = nextLang(settings.uiLang));
    client.lang = settings.uiLang;
    settings.save();
  }

  @override
  Widget build(BuildContext context) {
    final h = host;
    final s = h?.state ?? client.state;
    final Widget body;
    if (!client.joined && !_watching) {
      body = _joinForm();
    } else if (s == null || s.phase == Phase.lobby) {
      body = h != null ? _lobby(h) : _waiting();
    } else if (s.phase == Phase.play && client.mini != null) {
      body = _play(s);
    } else {
      body = StageView(
          s: s,
          t: t,
          frame: frame,
          walk: walk,
          left: () => h != null ? h.state.left : client.left,
          onRoll: _roll,
          onReady: client.ready,
          myId: client.joined ? client.id : null);
    }
    // Once there are teams, the player's own is always in sight: a strip
    // along the top and an edge all round, in its colour.
    final mine = client.joined ? s?.members[client.id] : null;
    final team =
        mine != null && s!.phase != Phase.lobby ? mine.team.clamp(0, 1) : -1;
    final page = Column(children: [
      if (!widget.online) _note(t('noserver')),
      if (widget.online && !(h?.live ?? client.live)) _note(t('connecting')),
      if (team >= 0)
        Container(
          key: const Key('myteam'),
          width: double.infinity,
          color: Vint.teams[team],
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(t('yourteam').replaceFirst('{}', t('t$team')),
              textAlign: TextAlign.center,
              style: _title.copyWith(fontSize: 22, color: Vint.paperLight)),
        ),
      Expanded(child: body),
      if (h != null && (client.joined || _watching)) _controls(h),
    ]);
    // Everything floats in the galaxy: the way in, the board and whatever
    // comes between one minigame and the next.
    return Scaffold(
        body: galaxy(
            team < 0
                ? page
                : DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                        border: Border.all(color: Vint.teams[team], width: 7)),
                    child: page),
            frame));
  }

  /// In the waiting room, with nothing to run yet: time for the dinosaur.
  bool get _idle =>
      host == null &&
      client.joined &&
      (client.state?.phase ?? Phase.lobby) == Phase.lobby;

  Future<void> _newGame() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Vint.paperLight,
        content: Text(t('surenew'), style: _body.copyWith(fontSize: 20)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t('no'), style: _body.copyWith(fontSize: 18))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t('yes'),
                  style: _body.copyWith(fontSize: 18, color: Vint.red))),
        ],
      ),
    );
    if (sure == true) host?.newGame();
  }

  /// The minigames one by one, on this computer only. The room stays
  /// open underneath, and pupils can keep coming in.
  void _tryGames() {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => TryScreen(settings: settings, age: host!.state.age)));
  }

  Widget _stepper(
          String title, String value, VoidCallback less, VoidCallback more) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: _starBody.copyWith(fontSize: 18)),
        const SizedBox(width: 10),
        vButton('−', less, color: Vint.inkSoft, size: 18),
        SizedBox(
          width: 56,
          child: Text(value,
              textAlign: TextAlign.center,
              style: _starTitle.copyWith(fontSize: 26)),
        ),
        vButton('+', more, color: Vint.inkSoft, size: 18),
      ]);

  /// About how many minutes a game of [rounds] takes: the minigames, and
  /// the die, the instructions and the results of each.
  static int _minutes(int rounds, double each) =>
      (rounds * (each + introSeconds + resultsSeconds + boardSeconds + 12) / 60)
          .round();

  Widget _lobby(PartyHost h) {
    final s = h.state;
    final all = s.ranking();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Row(children: [
          Text(t('admin'), style: _starBody.copyWith(fontSize: 16)),
          const Spacer(),
          vButton(t('trygames'), _tryGames,
              color: Vint.blue, size: 16, key: const Key('trygames')),
          const SizedBox(width: 14),
          langButton(settings.uiLang, () {
            setState(() => settings.uiLang = nextLang(settings.uiLang));
            settings.save();
          }),
        ]),
      ),
      Text(t('joinat'), style: _starBody.copyWith(fontSize: 22)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: vCard(
          color: Vint.ink,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
          child: FittedBox(
            child: SelectableText(joinAddress,
                style: _title.copyWith(fontSize: 54, color: Vint.mustard)),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text('${all.length} ${t('players')}',
          key: const Key('count'), style: _starTitle.copyWith(fontSize: 34)),
      const SizedBox(height: 8),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in all)
                chip(m.name, lookOf(m.look, m.color, m.ride),
                    me: m.id == client.id),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(8),
        // What there is to set: how long the game is, and its level.
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 44,
          runSpacing: 8,
          children: [
            KeyedSubtree(
              key: const Key('rounds'),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _stepper(
                    t('rounds'),
                    '${s.rounds}',
                    // One at a time in the short games, then by fives.
                    () => h.setRounds(s.rounds <= 10
                        ? s.rounds - 1
                        : (s.rounds - 1) ~/ 5 * 5),
                    () => h.setRounds(
                        s.rounds < 10 ? s.rounds + 1 : (s.rounds ~/ 5 + 1) * 5)),
                const SizedBox(width: 12),
                Text(
                    t('roundstime').replaceFirst(
                        '{}', '${_minutes(s.rounds, s.dur)}'),
                    style: _starBody.copyWith(fontSize: 16, color: Space.gold)),
              ]),
            ),
            // Too few rounds for everyone to roll: a click sets enough.
            if (s.rounds < roundsForAll(all.length))
              vButton(
                  t('allroll')
                      .replaceFirst('{}', '${roundsForAll(all.length)}'),
                  () => h.setRounds(roundsForAll(all.length)),
                  color: Vint.blue,
                  size: 16,
                  key: const Key('allroll')),
            KeyedSubtree(
              key: const Key('agelevel'),
              child: _stepper(t('agelevel'), s.age >= 13 ? '13' : '9',
                  () => h.setAge(9), () => h.setAge(13)),
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _controls(PartyHost h) {
    final s = h.state;
    final label = switch (s.phase) {
      Phase.lobby => s.members.isEmpty ? t('needplayers') : t('start'),
      Phase.teams => t('toboard'),
      Phase.board => s.rolling
          ? t('rollfor').replaceFirst('{}', s.members[s.roller]?.name ?? '?')
          : s.welcome
              ? t('skipintro')
              : s.lastRoundDone
                  ? t('final')
                  : t('playgame'),
      Phase.intro => t('skipintro'),
      Phase.play => t('endgame'),
      Phase.results => t('toboard'),
      Phase.end => s.finale ? t('newgame') : t('m_$finaleGame'),
    };
    final can = (s.phase != Phase.lobby || s.members.isNotEmpty) && !h.resting;
    return Container(
      color: Vint.ink,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Row(children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
              color: h.live ? Vint.green : Vint.red, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
              !widget.online
                  ? t('noserver')
                  : h.live
                      ? '${h.connected} ${t('players')}'
                      : t('lostlink'),
              overflow: TextOverflow.ellipsis,
              style: _body.copyWith(fontSize: 16, color: Vint.paperLight)),
        ),
        const Spacer(),
        if (s.phase != Phase.lobby && (s.phase != Phase.end || !s.finale)) ...[
          vButton(t('newgame'), _newGame, color: Vint.inkSoft, size: 15),
          const SizedBox(width: 12),
        ],
        if (s.phase == Phase.teams) ...[
          vButton(t('shuffle'), h.shuffleTeams, color: Vint.blue, size: 20),
          const SizedBox(width: 12),
        ],
        vButton(label, can ? h.next : null,
            color: Vint.red, size: 26, key: const Key('next')),
      ]),
    );
  }

  Widget _note(String text) => Container(
        width: double.infinity,
        color: Vint.ink,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(text,
            textAlign: TextAlign.center,
            style: _body.copyWith(fontSize: 14, color: Vint.paperLight)),
      );

  Widget _pick(bool on, VoidCallback onTap, Widget child, {Key? key}) =>
      GestureDetector(
        key: key,
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Container(
            decoration: BoxDecoration(
              color: on ? Vint.mustard : Vint.paperLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Vint.ink, width: on ? 4 : 2),
            ),
            padding: const EdgeInsets.all(5),
            child: child,
          ),
        ),
      );

  Widget _joinForm() => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 860;
        // Who you are, and the way in: always in sight.
        final me = Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t('title'),
              style: _starTitle.copyWith(fontSize: wide ? 76 : 52)),
          Text(t('subtitle'),
              textAlign: TextAlign.center,
              style: _starBody.copyWith(fontSize: 20, color: Space.gold)),
          const SizedBox(height: 14),
          Text(t('yourname'), style: _starTitle.copyWith(fontSize: 26)),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: TextField(
              key: const Key('name'),
              controller: _name,
              maxLength: 16,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.words,
              style: _body.copyWith(fontSize: 26),
              onSubmitted: (_) => _join(),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Vint.ink, width: 2)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // How old they are: it decides the level of the whole game.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(t('yourage'), style: _starBody.copyWith(fontSize: 20)),
              const SizedBox(width: 12),
              vButton(
                  '−',
                  () => setState(() {
                        settings
                          ..age = (settings.age - 1).clamp(5, 18)
                          ..save();
                      }),
                  color: Vint.inkSoft,
                  size: 18,
                  key: const Key('age-less')),
              SizedBox(
                width: 60,
                child: Text('${settings.age}',
                    key: const Key('myage'),
                    textAlign: TextAlign.center,
                    style: _starTitle.copyWith(fontSize: 30)),
              ),
              vButton(
                  '+',
                  () => setState(() {
                        settings
                          ..age = (settings.age + 1).clamp(5, 18)
                          ..save();
                      }),
                  color: Vint.inkSoft,
                  size: 18,
                  key: const Key('age-more')),
            ]),
          ),
          CustomPaint(
              size: Size(wide ? 200 : 130, wide ? 160 : 104),
              painter: RiderIcon(playerLook(settings))),
          const SizedBox(height: 6),
          vButton(t('enter'), _join, size: 34, key: const Key('enter')),
          if (widget.admin)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: vButton(
                  t('justrun'), () => setState(() => _watching = true),
                  color: Vint.inkSoft, size: 17, key: const Key('justrun')),
            ),
        ]);
        final looks = vCard(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t('pickanimal'), style: _title.copyWith(fontSize: 22)),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in allLooks.keys)
                  _pick(
                    settings.animal == a,
                    () => setState(() => settings.animal = a),
                    CustomPaint(
                        size: const Size(60, 47),
                        painter: FaceIcon(
                            lookOf(a, settings.color, settings.vehicle))),
                    key: Key('animal-$a'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in vehicles)
                  _pick(
                    settings.vehicle == v,
                    () => setState(() => settings.vehicle = v),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(t(v), style: _body.copyWith(fontSize: 16)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in scooterColors)
                  _pick(
                    settings.color == c.toARGB32(),
                    () => setState(() => settings.color = c.toARGB32()),
                    Container(
                      width: 24,
                      height: 24,
                      decoration:
                          BoxDecoration(color: c, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ]),
        );
        return Stack(children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1100 : 560),
                child: wide
                    ? Row(children: [
                        Expanded(flex: 4, child: me),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: looks),
                      ])
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        me,
                        const SizedBox(height: 18),
                        looks,
                      ]),
              ),
            ),
          ),
          Positioned(
              top: 10, right: 12, child: langButton(settings.uiLang, _lang)),
        ]);
      });

  Widget _waiting() {
    final others = client.present.entries
        .where((e) => e.value['name'] != null)
        .toList()
      ..sort((a, b) => '${a.value['name']}'.compareTo('${b.value['name']}'));
    return Column(children: [
      const SizedBox(height: 14),
      Text(t('youarein').replaceFirst('{}', settings.name),
          textAlign: TextAlign.center,
          style: _starTitle.copyWith(fontSize: 42)),
      const SizedBox(height: 6),
      Text(
          client.hostHere || client.state != null
              ? t('waitteacher')
              : t('nohost'),
          textAlign: TextAlign.center,
          style: _starBody.copyWith(fontSize: 20, color: Space.gold)),
      const SizedBox(height: 8),
      // Something to do meanwhile: the dinosaur on the moon.
      Expanded(
        flex: 3,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Container(
              key: const Key('dino'),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0x66100B30),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Space.star.withAlpha(150), width: 2),
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: DinoPainter(dino, frame,
                    hint: t('dinohint'),
                    again: t('dinoagain'),
                    record: t('dinobest')),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text('${others.length} ${t('players')}',
          style: _starBody.copyWith(fontSize: 16)),
      const SizedBox(height: 6),
      Expanded(
        flex: 2,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in others)
                chip(
                    '${e.value['name'] ?? '?'}',
                    lookOf(
                        '${e.value['look']}',
                        (e.value['color'] as num?)?.toInt(),
                        '${e.value['ride']}'),
                    me: e.key == client.id),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(10),
        child: vButton(t('change'), () => setState(() => client.joined = false),
            color: Vint.inkSoft, size: 16),
      ),
    ]);
  }

  Widget _play(PartyState s) {
    final mini = client.mini!;
    final view = StageView(
        s: s,
        t: t,
        frame: frame,
        walk: walk,
        left: () => client.left,
        myId: client.id);
    return Column(children: [
      Container(
        color: Vint.teams[(s.members[client.id]?.team ?? 0).clamp(0, 1)],
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: ValueListenableBuilder(
          valueListenable: frame,
          builder: (_, __, ___) => Row(children: [
            Text(clockText(client.left),
                style: _title.copyWith(
                    fontSize: 34,
                    color: client.left < 10 ? Vint.mustard : Vint.paperLight)),
            Expanded(
              child: Text(t('m_${s.game}'),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: _title.copyWith(fontSize: 24, color: Vint.paperLight)),
            ),
            Text('${mini.score} ${t('points')}',
                key: const Key('score'),
                style: _title.copyWith(fontSize: 30, color: Vint.mustard)),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: view.teamBars(height: 16),
      ),
      Expanded(
        child: Stack(fit: StackFit.expand, children: [
          RepaintBoundary(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => client.touch('down', e.localPosition),
              onPointerMove: (e) => client.touch('move', e.localPosition),
              onPointerUp: (e) => client.touch('up', e.localPosition),
              onPointerCancel: (e) => client.touch('up', e.localPosition),
              onPointerHover: (e) => client.touch('hover', e.localPosition),
              child: MouseRegion(
                cursor: mini.hidesMouse
                    ? SystemMouseCursors.none
                    : MouseCursor.defer,
                child: CustomPaint(painter: MiniPainter(mini, frame))),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: frame,
            builder: (_, __, ___) => client.left > 0
                ? const SizedBox()
                : Container(
                    color: const Color(0xAA3B2A20),
                    alignment: Alignment.center,
                    child: Text(t('timeup'),
                        style: _title.copyWith(
                            fontSize: 110, color: Vint.paperLight)),
                  ),
          ),
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// The teacher's page: the key first, then the same game with its controls

class AdminScreen extends StatefulWidget {
  const AdminScreen(
      {super.key,
      required this.settings,
      required this.link,
      required this.pid,
      this.secret,
      this.online = true,
      this.pin = '',
      this.saved,
      this.store});
  final Settings settings;
  final PartyLink link;
  final String pid;
  final String? secret;
  final bool online;
  final String pin;
  final String? saved;
  final void Function(String json)? store;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _pin = TextEditingController();
  late bool _open = widget.pin.isEmpty;
  bool _bad = false;

  String t(String key) => tr(widget.settings.uiLang, key);

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _tryPin() => setState(() {
        _open = _pin.text.trim() == widget.pin;
        _bad = !_open;
      });

  @override
  Widget build(BuildContext context) => _open
      ? PlayerScreen(
          settings: widget.settings,
          link: widget.link,
          pid: widget.pid,
          secret: widget.secret,
          online: widget.online,
          admin: true,
          saved: widget.saved,
          store: widget.store)
      : Scaffold(body: galaxy(_gate()));

  Widget _gate() => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: vCard(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(t('admin'), style: _title.copyWith(fontSize: 30)),
              const SizedBox(height: 12),
              TextField(
                key: const Key('pin'),
                controller: _pin,
                autofocus: true,
                obscureText: true,
                textAlign: TextAlign.center,
                style: _body.copyWith(fontSize: 26),
                onSubmitted: (_) => _tryPin(),
                decoration: InputDecoration(
                  hintText: t('pin'),
                  errorText: _bad ? t('badpin') : null,
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              vButton(t('open'), _tryPin),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// The teacher tries the minigames out, one after another

class TryScreen extends StatefulWidget {
  const TryScreen(
      {super.key, required this.settings, this.age = 9, this.games});
  final Settings settings;
  final int age;

  /// The minigames to go through: all of them, unless told otherwise.
  final List<String>? games;

  @override
  State<TryScreen> createState() => _TryScreenState();
}

class _TryScreenState extends State<TryScreen>
    with SingleTickerProviderStateMixin {
  late final games = widget.games ?? minis.keys.toList();
  late int age = widget.age;
  int at = 0;
  Tryout? run; // the game on screen, once its room is ready
  int _starts = 0;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final frame = ValueNotifier(0);
  final _strip = ScrollController();

  Settings get settings => widget.settings;
  String t(String key) => tr(settings.uiLang, key);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((now) {
      final dt = math.min((now - _last).inMicroseconds / 1e6, .05);
      _last = now;
      run?.tick(dt);
      frame.value++;
    })
      ..start();
    HardwareKeyboard.instance.addHandler(_onKey);
    _start(0);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _ticker.dispose();
    _starts++;
    run?.close();
    _strip.dispose();
    super.dispose();
  }

  /// Opens minigame number [i], whatever was being played.
  Future<void> _start(int i) async {
    final mine = ++_starts;
    at = i % games.length;
    final old = run;
    setState(() => run = null);
    await old?.close();
    final next = Tryout(games[at]);
    await next.open(
        name: settings.name.isEmpty ? t(settings.animal) : settings.name,
        look: settings.animal,
        color: settings.color,
        ride: settings.vehicle,
        lang: settings.uiLang,
        age: age,
        text: t);
    // Another one was asked for meanwhile, or the page was left.
    if (mine != _starts || !mounted) {
      await next.close();
      return;
    }
    next.me.addListener(() {
      if (mine == _starts && mounted) setState(() {});
    });
    setState(() => run = next);
  }

  bool _onKey(KeyEvent e) {
    final r = run;
    if (r == null || !r.me.playing) return false;
    if (e is! KeyDownEvent) return true;
    final name = keyName(e);
    if (name != null && name.isNotEmpty) r.me.key(name);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final r = run, game = games[at];
    final mini = r?.me.mini;
    return Scaffold(
      body: galaxy(
          Column(children: [
            Container(
              width: double.infinity,
              color: Vint.ink,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: ValueListenableBuilder(
                valueListenable: frame,
                builder: (_, __, ___) => Row(children: [
                  Text(clockText(r?.me.left ?? 0),
                      style: _title.copyWith(
                          fontSize: 34, color: Vint.paperLight)),
                  Expanded(
                    child: Text('${at + 1}/${games.length} · ${t('m_$game')}',
                        key: const Key('trytitle'),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: _title.copyWith(
                            fontSize: 24, color: Vint.paperLight)),
                  ),
                  Text('${mini?.score ?? 0} ${t('points')}',
                      style:
                          _title.copyWith(fontSize: 30, color: Vint.mustard)),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                KeyCaps(game, t, frame, older: age >= 13, k: .42, words: false),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                      [
                        t('h_$game'),
                        if (cpuCount(game) > 0)
                          t('trycpu').replaceFirst('{}', '${cpuCount(game)}'),
                      ].join('  ·  '),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _starBody.copyWith(fontSize: 15)),
                ),
              ]),
            ),
            Expanded(
              child: mini == null || r == null
                  ? const SizedBox()
                  : Stack(fit: StackFit.expand, children: [
                      RepaintBoundary(
                        child: Listener(
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: (e) =>
                              r.me.touch('down', e.localPosition),
                          onPointerMove: (e) =>
                              r.me.touch('move', e.localPosition),
                          onPointerUp: (e) => r.me.touch('up', e.localPosition),
                          onPointerCancel: (e) =>
                              r.me.touch('up', e.localPosition),
                          onPointerHover: (e) =>
                              r.me.touch('hover', e.localPosition),
                          child: MouseRegion(
                cursor: mini.hidesMouse
                    ? SystemMouseCursors.none
                    : MouseCursor.defer,
                child: CustomPaint(painter: MiniPainter(mini, frame))),
                        ),
                      ),
                      ValueListenableBuilder(
                        valueListenable: frame,
                        builder: (_, __, ___) => r.me.left > 0
                            ? const SizedBox()
                            : Container(
                                color: const Color(0xAA3B2A20),
                                alignment: Alignment.center,
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(t('timeup'),
                                          style: _title.copyWith(
                                              fontSize: 90,
                                              color: Vint.paperLight)),
                                      for (final m in r.host.state.ranking())
                                        Text('${m.name}: ${m.pts}',
                                            style: _body.copyWith(
                                                fontSize: 22,
                                                color: Vint.paperLight)),
                                    ]),
                              ),
                      ),
                    ]),
            ),
            _games(),
            _bar(),
          ]),
          frame),
    );
  }

  /// Every minigame, to jump straight to one.
  Widget _games() => Container(
        color: Vint.paperDark,
        height: 40,
        child: ListView(
          controller: _strip,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          children: [
            for (var i = 0; i < games.length; i++)
              GestureDetector(
                key: Key('try-${games[i]}'),
                onTap: () => _start(i),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == at ? Vint.mustard : Vint.paperLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Vint.ink, width: 2),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      MiniIcon(games[i], 22),
                      const SizedBox(width: 6),
                      Text(t('m_${games[i]}'),
                          style: _body.copyWith(fontSize: 14)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _bar() => Container(
        width: double.infinity,
        color: Vint.ink,
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        child: Column(children: [
          Text(t('trynote'),
              overflow: TextOverflow.ellipsis,
              style: _body.copyWith(fontSize: 14, color: Vint.paperLight)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final a in const [9, 13])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: vButton(t('age').replaceFirst('{}', '$a'), () {
                    age = a;
                    _start(at);
                  },
                      color: age == a ? Vint.blue : Vint.inkSoft,
                      size: 15,
                      key: Key('tryage-$a')),
                ),
              const SizedBox(width: 30),
              vButton(t('tryend'), () => Navigator.of(context).pop(),
                  color: Vint.inkSoft, size: 15, key: const Key('tryend')),
              const SizedBox(width: 12),
              vButton(t('tryprev'), () => _start(at + games.length - 1),
                  color: Vint.blue, size: 18, key: const Key('tryprev')),
              const SizedBox(width: 8),
              vButton(t('tryagain'), () => _start(at),
                  color: Vint.blue, size: 18, key: const Key('tryagain')),
              const SizedBox(width: 12),
              vButton(t('trynext'), () => _start(at + 1),
                  color: Vint.red, size: 26, key: const Key('trynext')),
            ]),
          ),
        ]),
      );
}
