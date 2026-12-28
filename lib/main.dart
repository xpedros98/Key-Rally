import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'board.dart';
import 'minigames.dart';
import 'minigames_extra.dart';
import 'painter.dart';
import 'party.dart';
import 'party_strings.dart';
import 'party_supabase.dart';
import 'settings.dart';
import 'strings.dart';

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
  runApp(PartyApp(
    settings: settings,
    admin: adminUrl,
    newLink: newLink,
    pid: pid,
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
      this.online = true,
      this.pin = adminPin,
      this.saved,
      this.store});

  final Settings settings;
  final PartyLink Function() newLink;
  final bool admin;
  final String pid;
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
                online: online,
                pin: pin,
                saved: saved,
                store: store)
            : PlayerScreen(
                settings: settings, link: newLink(), pid: pid, online: online),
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

Widget sheet(Widget child) => Stack(children: [
      const Positioned.fill(child: CustomPaint(painter: PaperPainter())),
      SafeArea(child: child),
    ]);

/// Walks the pawns each time the board comes back with a new move.
class BoardWalk {
  String _seen = '';
  double t = 1;

  void tick(PartyState? s, double dt) {
    if (s == null || s.phase != Phase.board) return;
    final now = '${s.round}:${s.pos}';
    if (now != _seen) {
      _seen = now;
      t = 0;
    }
    t = math.min(1, t + dt / 3.2);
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
      this.myId});

  final PartyState s;
  final String Function(String) t;
  final ValueNotifier<int> frame;
  final BoardWalk walk;
  final double Function() left;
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
      Text(t('teams'), style: _title.copyWith(fontSize: 44)),
      if (mine != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_fill('yourteam', [t('t${mine.team}')]),
              style:
                  _title.copyWith(fontSize: 26, color: Vint.teams[mine.team])),
        ),
      const SizedBox(height: 6),
      Expanded(
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_teamColumn(0), _teamColumn(1)]),
      ),
    ]);
  }

  Widget _board() {
    final lines = <Widget>[];
    if (s.win >= 0) {
      lines.add(Text(s.win == 2 ? t('draw') : _fill('wins', [t('t${s.win}')]),
          style: _title.copyWith(
              fontSize: 26, color: s.win == 2 ? Vint.ink : Vint.teams[s.win])));
      for (var team = 0; team < 2; team++) {
        final extra = s.bonus[team] > 0
            ? '  ${t('wind')}'
            : s.bonus[team] < 0
                ? '  ${t('puddle')}'
                : '';
        lines.add(Text('${_fill('moves', [t('t$team'), s.steps[team]])}$extra',
            style: _body.copyWith(fontSize: 17, color: Vint.teams[team])));
      }
    }
    return Column(children: [
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(
            s.lastRoundDone
                ? t('final')
                : _fill('round', [s.round + 1, s.rounds]),
            style: _title.copyWith(fontSize: 34)),
        if (!s.lastRoundDone && s.game.isNotEmpty) ...[
          const SizedBox(width: 18),
          Flexible(
            child: Text('${t('nextgame')}: ${t('m_${s.game}')}',
                overflow: TextOverflow.ellipsis,
                style: _body.copyWith(fontSize: 20, color: Vint.red)),
          ),
        ],
      ]),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: ValueListenableBuilder(
            valueListenable: frame,
            builder: (_, __, ___) => CustomPaint(
              size: Size.infinite,
              painter: BoardPainter(s, walk.t, frame.value / 60,
                  start: t('boardstart'), end: t('boardend')),
            ),
          ),
        ),
      ),
      ...lines,
      const SizedBox(height: 6),
    ]);
  }

  Widget _intro() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_fill('round', [s.round + 1, s.rounds]),
                style: _body.copyWith(fontSize: 22, color: Vint.inkSoft)),
            const SizedBox(height: 4),
            Text(t('m_${s.game}'),
                textAlign: TextAlign.center,
                style: _title.copyWith(fontSize: 64, color: Vint.red)),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: vCard(
                child: Text(t('h_${s.game}'),
                    textAlign: TextAlign.center,
                    style: _body.copyWith(fontSize: 24)),
              ),
            ),
            const SizedBox(height: 22),
            Text(t('getready'), style: _title.copyWith(fontSize: 28)),
            ValueListenableBuilder(
              valueListenable: frame,
              builder: (_, __, ___) => Text('${left().ceil()}',
                  style: _title.copyWith(fontSize: 96, color: Vint.blue)),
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
                  style: _title.copyWith(
                      fontSize: height * .62, color: Vint.teams[team])),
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
                      border: Border.all(color: Vint.ink, width: 2.5),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 80,
              child: Text('${v.round()}',
                  textAlign: TextAlign.right,
                  style: _title.copyWith(fontSize: height * .7)),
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
                  style: _title.copyWith(fontSize: 22)),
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
              style: _title.copyWith(fontSize: 44, color: Vint.red)),
          ValueListenableBuilder(
            valueListenable: frame,
            builder: (_, __, ___) =>
                Text(clockText(left()), style: _title.copyWith(fontSize: 72)),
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
            textAlign: TextAlign.center, style: _title.copyWith(fontSize: 34)),
        const SizedBox(height: 6),
        Text(win == 2 ? t('draw') : _fill('wins', [t('t$win')]),
            style: _title.copyWith(
                fontSize: 46, color: win == 2 ? Vint.ink : Vint.teams[win])),
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: teamBars(height: 36)),
        Text('(${t('average')} ${t('points')})',
            style: _body.copyWith(fontSize: 14, color: Vint.inkSoft)),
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
            style: _title.copyWith(
                fontSize: 56, color: w == 2 ? Vint.ink : Vint.teams[w])),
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
        Text(t('best'), style: _title.copyWith(fontSize: 28)),
        const SizedBox(height: 6),
        Expanded(
          child:
              SingleChildScrollView(child: _rankList(best, 5, overall: true)),
        ),
      ]),
    );
  }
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
      this.online = true,
      this.admin = false,
      this.saved,
      this.store});
  final Settings settings;
  final PartyLink link;
  final String pid;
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
    client = PartyClient(host?.seat() ?? widget.link, id: widget.pid)
      ..lang = settings.uiLang
      ..text = t
      ..addListener(() => setState(() {}))
      ..connect();
    _ticker = createTicker((now) {
      final dt = math.min((now - _last).inMicroseconds / 1e6, .05);
      _last = now;
      host?.tick(dt);
      client.tick(dt);
      walk.tick(host?.state ?? client.state, dt);
      frame.value++;
    })
      ..start();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _ticker.dispose();
    client.close();
    host?.close();
    _name.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent e) {
    if (!client.playing) return false;
    if (e is! KeyDownEvent) return true;
    final k = e.logicalKey;
    final name = k == LogicalKeyboardKey.arrowLeft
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
        ride: settings.vehicle);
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
          myId: client.joined ? client.id : null);
    }
    return Scaffold(
      body: sheet(Column(children: [
        if (!widget.online) _note(t('noserver')),
        if (widget.online && !(h?.live ?? client.live)) _note(t('connecting')),
        Expanded(child: body),
        if (h != null && (client.joined || _watching)) _controls(h),
      ])),
    );
  }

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

  Widget _stepper(
          String title, String value, VoidCallback less, VoidCallback more) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: _body.copyWith(fontSize: 18)),
        const SizedBox(width: 10),
        vButton('−', less, color: Vint.inkSoft, size: 18),
        SizedBox(
          width: 56,
          child: Text(value,
              textAlign: TextAlign.center,
              style: _title.copyWith(fontSize: 26)),
        ),
        vButton('+', more, color: Vint.inkSoft, size: 18),
      ]);

  Widget _lobby(PartyHost h) {
    final s = h.state;
    final all = s.ranking();
    final minutes = s.dur / 60;
    final long = (5 + s.rounds * (s.dur + 100) / 60).round();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Row(children: [
          Text(t('admin'),
              style: _body.copyWith(fontSize: 16, color: Vint.inkSoft)),
          const Spacer(),
          langButton(settings.uiLang, () {
            setState(() => settings.uiLang = nextLang(settings.uiLang));
            settings.save();
          }),
        ]),
      ),
      Text(t('joinat'), style: _body.copyWith(fontSize: 22)),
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
          key: const Key('count'), style: _title.copyWith(fontSize: 34)),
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
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 30,
          runSpacing: 8,
          children: [
            _stepper(
                t('rounds'),
                '${s.rounds}',
                () => h.setRounds(s.rounds - 1),
                () => h.setRounds(s.rounds + 1)),
            _stepper(
                t('minutes'),
                minutes == minutes.roundToDouble()
                    ? '${minutes.round()}'
                    : minutes.toStringAsFixed(1),
                () => h.setMinutes(minutes - .5),
                () => h.setMinutes(minutes + .5)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(t('level'), style: _body.copyWith(fontSize: 18)),
              const SizedBox(width: 10),
              for (final age in const [9, 13])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: vButton(
                      t('age').replaceFirst('{}', '$age'), () => h.setAge(age),
                      color: s.age == age ? Vint.blue : Vint.inkSoft,
                      size: 18,
                      key: Key('age-$age')),
                ),
            ]),
            Text(t('aboutlong').replaceFirst('{}', '$long'),
                style: _body.copyWith(fontSize: 16, color: Vint.inkSoft)),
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
      Phase.board => s.lastRoundDone ? t('final') : t('playgame'),
      Phase.intro => t('skipintro'),
      Phase.play => t('endgame'),
      Phase.results => t('toboard'),
      Phase.end => t('newgame'),
    };
    final can = s.phase != Phase.lobby || s.members.isNotEmpty;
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
        if (s.phase != Phase.lobby && s.phase != Phase.end) ...[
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
          Text(t('title'), style: _title.copyWith(fontSize: wide ? 68 : 48)),
          Text(t('subtitle'),
              textAlign: TextAlign.center,
              style: _body.copyWith(fontSize: 20, color: Vint.red)),
          const SizedBox(height: 14),
          Text(t('yourname'), style: _title.copyWith(fontSize: 26)),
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
          textAlign: TextAlign.center, style: _title.copyWith(fontSize: 46)),
      const SizedBox(height: 6),
      Text(
          client.hostHere || client.state != null
              ? t('waitteacher')
              : t('nohost'),
          textAlign: TextAlign.center,
          style: _body.copyWith(fontSize: 20, color: Vint.red)),
      const SizedBox(height: 10),
      CustomPaint(
          size: const Size(190, 150), painter: RiderIcon(playerLook(settings))),
      const SizedBox(height: 10),
      Text('${others.length} ${t('players')}',
          style: _body.copyWith(fontSize: 16, color: Vint.inkSoft)),
      const SizedBox(height: 8),
      Expanded(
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
        color: Vint.ink,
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
            child: CustomPaint(painter: MiniPainter(mini, frame)),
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
      this.online = true,
      this.pin = '',
      this.saved,
      this.store});
  final Settings settings;
  final PartyLink link;
  final String pid;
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
          online: widget.online,
          admin: true,
          saved: widget.saved,
          store: widget.store)
      : Scaffold(body: sheet(_gate()));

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
