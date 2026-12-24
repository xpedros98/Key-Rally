import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'game.dart';
import 'hands.dart';
import 'lessons.dart';
import 'online.dart';
import 'painter.dart';
import 'settings.dart';
import 'strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  if (onlineConfigured) {
    try {
      await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    } catch (_) {
      // Solo races still work.
    }
  }
  runApp(RallyApp(settings: await Settings.load()));
}

class RallyApp extends StatelessWidget {
  const RallyApp({super.key, required this.settings, this.newLink});
  final Settings settings;

  /// How to reach the other players; Supabase when left out.
  final RoadLink Function()? newLink;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Joc Rally',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        fontFamily: 'Rubik',
        scaffoldBackgroundColor: Palette.panel,
        colorScheme: const ColorScheme.light(
          primary: Palette.wine,
          onPrimary: Palette.cream,
          surface: Palette.panel,
          onSurface: Palette.ink,
        ),
      ),
      home: GameScreen(settings: settings, newLink: newLink),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.settings, this.newLink});
  final Settings settings;
  final RoadLink Function()? newLink;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Game game = Game(widget.settings);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  Road? road; // set while on the online road
  late final TextEditingController _name =
      TextEditingController(text: settings.name);

  Settings get settings => game.settings;

  /// A small icon, drawn rather than taken from a font.
  Widget _glyph(String kind, double size, Color color) =>
      CustomPaint(size: Size.square(size), painter: GlyphPainter(kind, color));

  Color get _skyInk => skyInk(game.clock);
  bool get canGoOnline => widget.newLink != null || onlineConfigured;
  String t(String key) => strings[settings.uiLang]![key]!;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((now) {
      final dt = (now - _last).inMicroseconds / 1e6;
      _last = now;
      game.tick(math.min(dt, .05));
      road?.tick(math.min(dt, .05));
    })
      ..start();
    HardwareKeyboard.instance.addHandler(_onKey);
    WidgetsBinding.instance.addObserver(this);
    // The first visit asks for a name, once.
    if (settings.name.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _ticker.dispose();
    road?.leave();
    _name.dispose();
    game.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) game.pause();
  }

  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent) return false;
    if (e.logicalKey == LogicalKeyboardKey.escape &&
        game.racing &&
        !game.online) {
      game.mode == Mode.paused ? game.resume() : game.pause();
      return true;
    }
    if (game.mode != Mode.running) return false;
    // On the roads that never end, the arrows change the level.
    if (game.online &&
        (e.logicalKey == LogicalKeyboardKey.arrowUp ||
            e.logicalKey == LogicalKeyboardKey.arrowDown)) {
      game.changeLevel(e.logicalKey == LogicalKeyboardKey.arrowUp ? 1 : -1);
      return true;
    }
    if (e.logicalKey == LogicalKeyboardKey.enter ||
        e.logicalKey == LogicalKeyboardKey.numpadEnter) {
      game.fireRocket();
      return true;
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isMetaPressed || (keys.isControlPressed && !keys.isAltPressed)) {
      return false;
    }
    final c = e.character;
    if (c == null || c.isEmpty) return false;
    _press(c);
    return true;
  }

  String _randomName() {
    final r = math.Random();
    final a = allLooks.keys.elementAt(r.nextInt(allLooks.length));
    return '${t(a)} ${100 + r.nextInt(900)}';
  }

  void _saveName() {
    var name = _name.text.trim();
    if (name.isEmpty) name = _randomName();
    _name.text = name;
    settings.name = name;
    game.settingsChanged();
  }

  Future<void> _welcome() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        void done() {
          _saveName();
          Navigator.of(context).pop();
        }

        return AlertDialog(
          backgroundColor: Palette.panel,
          title: Text(t('welcome'),
              style: const TextStyle(
                  fontFamily: 'Lilita', fontSize: 30, color: Palette.wine)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t('askname'), style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            _nameField(autofocus: true, onDone: done),
          ]),
          actions: [_button(t('letsgo'), done, color: Palette.aqua)],
        );
      },
    );
  }

  /// The hand guide, coloured for the current lesson.
  Future<void> _showGuide() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.panel,
        title: Text(t('guidetitle'),
            style: const TextStyle(
                fontFamily: 'Lilita', fontSize: 30, color: Palette.wine)),
        content: SizedBox(
          width: 580,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AspectRatio(
                aspectRatio: 10.6 / 6.3,
                child: CustomPaint(
                  painter: HandGuide(
                    spanish: game.spanish,
                    active: game.lessonSet,
                    fresh: game.course
                        ? newKeys(settings.lesson, settings.wordLang)
                        : '',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 1; i <= 4; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: const BoxDecoration(
                              color: Palette.sun, shape: BoxShape.circle),
                          child: Text('$i',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Palette.ink)),
                        ),
                        Expanded(
                            child: Text(t('g$i'),
                                style: const TextStyle(fontSize: 16))),
                      ]),
                ),
            ]),
          ),
        ),
        actions: [
          _button(t('gok'), () => Navigator.of(context).pop(),
              color: Palette.aqua),
        ],
      ),
    );
    if (!settings.guideSeen) {
      settings.guideSeen = true;
      game.settingsChanged();
    }
  }

  /// Saves the name and, before the very first lesson, shows the hands.
  Future<void> _beforeStart() async {
    if (settings.name.isEmpty || _name.text.trim() != settings.name) {
      _saveName();
    }
    if (game.course && !settings.guideSeen) await _showGuide();
  }

  Future<void> _start() async {
    await _beforeStart();
    game.start();
  }

  /// Joins one of the two online races: the endless road or the circuit.
  /// They are separate, each with its own players, and entering starts it.
  Future<void> _goOnline({bool circuit = false}) async {
    await _beforeStart();
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final rnd = math.Random();
    const chars = 'abcdefghijkmnpqrstuvwxyz23456789';
    final id =
        List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
    final r = Road(
        widget.newLink?.call() ?? SupabaseLink(circuit ? 'circuit' : 'road'),
        game,
        circuit: circuit,
        myId: id,
        myName: settings.name,
        myLook: settings.animal,
        myColor: settings.color,
        myVehicle: settings.vehicle);
    setState(() => road = r);
    await r.join();
  }

  Future<void> _leaveOnline() async {
    final r = road;
    setState(() => road = null);
    game.toMenu();
    await r?.leave();
  }

  void _press(String key) {
    final before = game.wrong;
    game.press(key);
    if (game.wrong > before) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: game,
        builder: (context, _) => LayoutBuilder(builder: (context, box) {
          if (game.mode == Mode.menu) return _menu(box.maxWidth);
          return Column(children: [
            Expanded(child: _stage(box.maxWidth)),
            _panel(game.mode == Mode.finished
                ? _results()
                : _keyboard(box.maxHeight)),
          ]);
        }),
      ),
    );
  }

  Widget _panel(Widget child) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Palette.panel,
          border: Border(top: BorderSide(color: Palette.line, width: 6)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 940),
                child: child,
              ),
            ),
          ),
        ),
      );

  // ---------------------------------------------------------------- the race

  Widget _stage(double width) {
    final narrow = width < 640;
    return Stack(fit: StackFit.expand, clipBehavior: Clip.hardEdge, children: [
      CustomPaint(painter: ScenePainter(game)),
      Positioned(
        left: 16,
        right: 16,
        top: 10 + MediaQuery.of(context).padding.top,
        // Rebuilt every frame: the text follows the colour of the sky.
        child: AnimatedBuilder(
          animation: game.frame,
          builder: (context, _) =>
              Column(children: [_header(narrow), _hud(narrow)]),
        ),
      ),
      if (road != null)
        Positioned(
          right: 12,
          top: (narrow ? 210 : 132) +
              (road!.circuit ? 46 : 0) +
              MediaQuery.of(context).padding.top,
          child: AnimatedBuilder(
            animation: game.frame,
            builder: (context, _) => _ranking(narrow),
          ),
        ),
    ]);
  }

  /// The live ranking in the corner: top places, and yours if lower.
  Widget _ranking(bool narrow) {
    final all = road!.ranking;
    final mine = all.indexWhere((r) => r.id == road!.myId);
    final shown = narrow ? 3 : 8;
    Widget row(int i) {
      final r = all[i];
      final me = i == mine;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: me ? Palette.sun : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Palette.ink),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
                width: 24,
                child: Text('${i + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                  color: lookOf(r.look, r.color).scooter,
                  shape: BoxShape.circle,
                  border: Border.all(color: Palette.deep, width: 1.5)),
            ),
            SizedBox(
              width: narrow ? 90 : 120,
              child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            SizedBox(
                width: 58,
                child:
                    Text('${r.wpm} ${t('ppm')}', textAlign: TextAlign.right)),
            if (road!.circuit)
              SizedBox(
                  width: narrow ? 62 : 74,
                  child: Text(_lapsText((r.pos / lapLength).floor()),
                      textAlign: TextAlign.right)),
          ]),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xEEFFF4EA),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x332B071C), blurRadius: 8)],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
            fontSize: narrow ? 13 : 15,
            fontWeight: FontWeight.w600,
            color: Palette.ink),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 4),
                child: Text('${t('rank')} · ${all.length}',
                    style: const TextStyle(
                        fontFamily: 'Lilita', color: Palette.wine)),
              ),
              for (var i = 0; i < math.min(shown, all.length); i++) row(i),
              if (mine >= shown) ...[
                const Padding(
                    padding: EdgeInsets.only(left: 6), child: Text('…')),
                row(mine),
              ],
            ]),
      ),
    );
  }

  String _lapsText(int n) => '${math.max(0, n)} ${t(n == 1 ? 'lap' : 'laps')}';

  /// Over the race: the way home on the left, pause on the right. The
  /// language is chosen on the menu only.
  Widget _header(bool narrow) => ExcludeFocus(
        excluding: game.racing, // so space fires the turbo, not a button
        child: Row(children: [
          Tooltip(
            message: t('home'),
            child: TextButton(
              onPressed: road != null ? _leaveOnline : game.toMenu,
              style: TextButton.styleFrom(
                backgroundColor: Palette.deep,
                foregroundColor: Palette.cream,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _glyph('back', 22, Palette.cream),
                const SizedBox(width: 4),
                _glyph('home', 24, Palette.cream),
              ]),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: narrow && game.racing
                ? const SizedBox()
                : Text('Joc Rally',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: 'Lilita',
                        fontSize: narrow ? 28 : 42,
                        color: _skyInk)),
          ),
          if (road == null &&
              (game.mode == Mode.running || game.mode == Mode.paused))
            _button(t(game.mode == Mode.paused ? 'play' : 'pause'),
                game.mode == Mode.paused ? game.resume : game.pause,
                color: Palette.deep),
        ]),
      );

  Widget _hud(bool narrow) {
    final small =
        TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _skyInk);
    double at(double x) => (x / game.length).clamp(0.0, 1.0).toDouble() * 2 - 1;
    Widget dot(double x, Color color) => Align(
          alignment: Alignment(at(x), 0),
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Palette.deep, width: 4),
            ),
          ),
        );
    if (road != null) return _onlineHud(narrow, small);
    return Column(children: [
      const SizedBox(height: 8),
      SizedBox(
        height: 26,
        child: Stack(children: [
          Align(
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: _skyInk.withValues(alpha: .33),
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          dot(game.rivalPosition, rivalLooks[game.rival.id]!.scooter),
          dot(game.position, playerLook(settings).scooter),
        ]),
      ),
      const SizedBox(height: 4),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('${game.wpm} ${t('ppm')}', style: small),
        Text('${game.time.toStringAsFixed(1)} s', style: small),
        Text('${game.accuracy} %', style: small),
      ]),
      const SizedBox(height: 10),
      if (game.mode == Mode.countdown)
        _big('${math.max(1, game.countdown.ceil())}'),
      if (game.mode == Mode.paused) _big(t('pause')),
      if (game.mode == Mode.running) _word(narrow),
    ]);
  }

  /// The minimap of the whole road, from the last driver to the first.
  Widget _onlineHud(bool narrow, TextStyle small) {
    final r = road!;
    final all = r.ranking;
    final lo = all.map((d) => d.pos).reduce(math.min);
    final hi = math.max(all.map((d) => d.pos).reduce(math.max), lo + 30);
    double at(double x) =>
        ((x - lo) / (hi - lo)).clamp(0.0, 1.0).toDouble() * 2 - 1;
    Widget dot(Rider d, bool me) => Align(
          alignment: Alignment(at(d.pos), 0),
          child: Container(
            width: me ? 26 : 18,
            height: me ? 26 : 18,
            decoration: BoxDecoration(
              color: lookOf(d.look, d.color).scooter,
              shape: BoxShape.circle,
              border: Border.all(
                  color: me ? Palette.sun : Palette.deep, width: me ? 4 : 3),
            ),
          ),
        );
    final place = all.indexWhere((d) => d.id == r.myId) + 1;
    final note = switch (r.status) {
      RoadStatus.connecting => t('connecting'),
      RoadStatus.lost => t('lost'),
      RoadStatus.live => r.drivers.isEmpty ? t('alone') : null,
    };
    return Column(children: [
      const SizedBox(height: 8),
      if (r.circuit)
        // The circuit from above, with the lap you are on.
        SizedBox(
          width: 250,
          height: 72,
          child: CustomPaint(
              painter:
                  CircuitMap(all, r.myId, '${t('lapno')} ${game.laps + 1}')),
        )
      else
        SizedBox(
          height: 26,
          child: Stack(children: [
            Align(
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  color: _skyInk.withValues(alpha: .33),
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
            for (final d in r.drivers.values) dot(d, false),
            dot(all[place - 1], true),
          ]),
        ),
      const SizedBox(height: 4),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('${game.wpm} ${t('ppm')}', style: small),
        Text('$place / ${all.length}', style: small),
        Text('${game.accuracy} %', style: small),
      ]),
      if (note != null) Text(note, textAlign: TextAlign.center, style: small),
      const SizedBox(height: 10),
      if (game.mode == Mode.countdown)
        _big('${math.max(1, game.countdown.ceil())}'),
      if (game.mode == Mode.running) _word(narrow),
    ]);
  }

  Widget _big(String text) => Text(text,
      style: TextStyle(
          fontFamily: 'Lilita', fontSize: 96, height: 1, color: _skyInk));

  Widget _word(bool narrow) {
    final w = game.word;
    final i = game.index;
    final slip = game.skid > 0;
    final big = TextStyle(
        fontSize: narrow ? 40 : 60,
        fontWeight: FontWeight.w800,
        letterSpacing: 2,
        color: Palette.cream);
    final shown = game.maths
        // The answer stays hidden: you have to work it out.
        ? TextSpan(children: [
            TextSpan(text: '${game.question} = '),
            TextSpan(
                text: w.substring(0, i),
                style: const TextStyle(color: Palette.aqua)),
            const TextSpan(text: '?', style: TextStyle(color: Palette.sun)),
          ])
        : TextSpan(children: [
            TextSpan(
                text: w.substring(0, i),
                style: const TextStyle(color: Palette.aqua)),
            TextSpan(
                text: game.currentLetter,
                style: const TextStyle(
                    decoration: TextDecoration.underline,
                    decorationColor: Palette.sun,
                    decorationThickness: 2)),
            if (i + 1 < w.length) TextSpan(text: w.substring(i + 1)),
          ]);
    return Transform.translate(
      offset: Offset(slip ? math.sin(game.clock * 60) * 6 : 0, 0),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
          decoration: BoxDecoration(
            color: slip ? Palette.error : Palette.deep,
            borderRadius: BorderRadius.circular(18),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(shown, style: big),
          ),
        ),
        const SizedBox(height: 4),
        Text('${t('next')}${game.maths ? game.nextQuestion : game.nextWord}',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: _skyInk)),
        if (game.flashTime > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: Palette.sun,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(t(game.flash),
                  style: const TextStyle(
                      fontFamily: 'Lilita', fontSize: 24, color: Palette.ink)),
            ),
          ),
      ]),
    );
  }

  // ------------------------------------------------------------ the keyboard

  Widget _keyboard(double screenHeight) {
    final es = game.spanish;
    final ca = game.catalan;
    final rows = game.maths
        ? ['1234567890']
        : [
            'qwertyuiop',
            'asdfghjkl${es ? 'ñ' : ''}${ca ? 'ç' : ''}',
            'zxcvbnm${es ? '´' : ''}${ca ? '`' : ''}',
          ];
    // In maths the keyboard must not give the answer away.
    final next = game.maths ? '' : game.nextKey;
    final lesson = game.lessonSet;
    final finger = fingerFor(next);
    final keyHeight = (screenHeight * .062).clamp(34.0, 52.0).toDouble();
    final hint = game.maths
        ? t('answer')
        : next == '´' || next == '`'
            ? t(next == '´' ? 'accent' : 'grave')
            : '${next.toUpperCase()}: ${finger == null ? '' : t(finger)}';
    Color keyColour(String k) {
      if (k == next) {
        // In lessons the ring finger is yellow too, so use the full colour.
        return lesson == null ? Palette.sun : fingerColor(k) ?? Palette.sun;
      }
      if (lesson == null) return Palette.button;
      return lesson.contains(k) ? keyTint(k) : const Color(0xFFF6ECE6);
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (road != null) ...[_levelPicker(), const SizedBox(height: 8)],
      Text(hint, style: const TextStyle(color: Palette.inkSoft, fontSize: 16)),
      const SizedBox(height: 8),
      for (final row in rows)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final k in row.split(''))
            Flexible(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _press(k),
                child: Semantics(
                  button: true,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 62),
                    height: keyHeight,
                    margin: const EdgeInsets.fromLTRB(2, 0, 2, 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: keyColour(k),
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: const [
                        BoxShadow(color: Palette.shadow, offset: Offset(0, 4)),
                      ],
                    ),
                    child: Text(k,
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: lesson != null && k == next
                                ? Colors.white
                                : lesson == null || lesson.contains(k)
                                    ? Palette.ink
                                    : const Color(0xFFD5C2BD))),
                  ),
                ),
              ),
            ),
        ]),
      AnimatedBuilder(
        animation: game.frame,
        builder: (context, _) =>
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: _turboBar(keyHeight)),
          if (game.hasRocket) ...[
            const SizedBox(width: 8),
            _rocketButton(keyHeight),
          ],
        ]),
      ),
    ]);
  }

  /// On the roads that never end: step to an easier or a harder level
  /// without leaving the race.
  Widget _levelPicker() {
    final label = game.maths
        ? t('m${settings.mathLevel}')
        : game.course
            ? '${t('lesson')} ${settings.lesson + 1}/${game.levels} · '
                '${t(lessons[settings.lesson].fingers)}'
            : '${t('len')}: '
                '${settings.wordLength == 0 ? t('mix') : settings.wordLength}';
    Widget step(int by, String icon) {
      final can = by < 0 ? game.level > 0 : game.level < game.levels - 1;
      return Tooltip(
        message: t(by < 0 ? 'easier' : 'harder'),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => game.changeLevel(by),
          child: Semantics(
            button: true,
            enabled: can,
            child: Container(
              width: 48,
              height: 38,
              decoration: BoxDecoration(
                color: can ? Palette.sun : Palette.button,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: _glyph(icon, 24, can ? Palette.ink : Palette.shadow),
            ),
          ),
        ),
      );
    }

    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      step(-1, 'minus'),
      Flexible(
        child: Container(
          height: 38,
          constraints: const BoxConstraints(minWidth: 200),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Palette.button,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Palette.ink)),
        ),
      ),
      step(1, 'plus'),
    ]);
  }

  /// The rocket, once you have one: tap it or press Enter.
  Widget _rocketButton(double height) {
    final pulse = .5 + .5 * math.sin(game.clock * 8);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => game.fireRocket(),
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Color.lerp(const Color(0xFFE0483A), Palette.sun, pulse),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(t('rocket'),
            style: const TextStyle(
                fontFamily: 'Lilita', fontSize: 20, color: Palette.ink)),
      ),
    );
  }

  Widget _turboBar(double height) {
    final active = game.turbo > 0;
    final bright = active || game.turboReady;
    final level = active ? game.turbo / turboSeconds : game.charge;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => game.fireTurbo(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 460,
          height: height,
          color: Palette.button,
          child: Stack(fit: StackFit.expand, children: [
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: level.clamp(0.0, 1.0).toDouble(),
              child: ColoredBox(
                  color: bright ? Palette.aqua : const Color(0xFFF59A7E)),
            ),
            Center(
              child: Text(
                t(active
                    ? 'active'
                    : game.turboReady
                        ? 'ready'
                        : 'turbo'),
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Palette.ink),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- the menu

  /// A slim header, then two cards: who you are (light) and what you race
  /// (dark). Side by side on a wide screen, stacked on a phone.
  Widget _menu(double width) {
    if (width >= 900) {
      return SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(children: [
                _menuHeader(false),
                const SizedBox(height: 14),
                Expanded(
                  // Each card is as tall as what it holds, no taller.
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: _card(
                              title: 'pilot', scroll: true, child: _pilot()),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          flex: 6,
                          child: _card(
                              dark: true,
                              title: 'race',
                              scroll: true,
                              footer: _startButtons(),
                              child: _raceOptions(false)),
                        ),
                      ]),
                ),
              ]),
            ),
          ),
        ),
      );
    }
    // On a phone the start buttons stay in reach below the scrolling cards.
    return Column(children: [
      Expanded(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
            child: Column(children: [
              _menuHeader(true),
              const SizedBox(height: 12),
              _card(title: 'pilot', child: _pilot()),
              const SizedBox(height: 14),
              _card(
                  dark: true, title: 'race', child: _raceOptions(width >= 640)),
            ]),
          ),
        ),
      ),
      Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Palette.deep,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          // Lifts the bar off the dark card scrolling under it.
          boxShadow: [
            BoxShadow(
                color: Color(0x73000000),
                blurRadius: 16,
                offset: Offset(0, -4)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _startButtons(),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _menuHeader(bool narrow) => Row(children: [
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: 'Joc Rally',
                  style: TextStyle(
                      fontFamily: 'Lilita',
                      fontSize: narrow ? 26 : 32,
                      color: Palette.wine)),
              if (settings.name.isNotEmpty)
                TextSpan(
                    text: '   ${t('hello').replaceFirst('{}', settings.name)}'),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Palette.inkSoft),
          ),
        ),
        const SizedBox(width: 8),
        for (final lang in langNames.keys) _flag(lang),
      ]);

  /// One language of the game, as its flag; the current one is framed.
  Widget _flag(String lang) {
    final selected = lang == settings.uiLang;
    return Tooltip(
      message: langNames[lang]!,
      child: Semantics(
        button: true,
        selected: selected,
        label: langNames[lang]!,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            settings.uiLang = lang;
            game.settingsChanged();
          },
          child: Container(
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: selected ? Palette.wine : Colors.transparent,
                  width: 3),
            ),
            child: Opacity(
              opacity: selected ? 1 : .55,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: CustomPaint(
                    size: const Size(39, 26), painter: FlagPainter(lang)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A titled card. With [scroll] it scrolls inside when there is not room
  /// for all of it, keeping [footer] in view.
  Widget _card(
      {required String title,
      required Widget child,
      Widget? footer,
      bool dark = false,
      bool scroll = false}) {
    const pad = EdgeInsets.fromLTRB(18, 16, 18, 6);
    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t(title),
              style: TextStyle(
                  fontFamily: 'Lilita',
                  fontSize: 24,
                  color: dark ? Palette.sun : Palette.wine)),
          const SizedBox(height: 12),
          child,
        ]);
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: dark ? Palette.deep : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F2B071C), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (scroll)
            Flexible(child: SingleChildScrollView(padding: pad, child: body))
          else
            Padding(padding: pad, child: body),
          if (footer != null)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              decoration: const BoxDecoration(
                border:
                    Border(top: BorderSide(color: Palette.wineLight, width: 2)),
              ),
              child: footer,
            ),
        ]),
      ),
    );
  }

  /// The solo race first, the two online ones below it.
  Widget _startButtons() => Column(mainAxisSize: MainAxisSize.min, children: [
        _bigButton(t('go'), _start, width: double.infinity),
        const SizedBox(height: 8),
        if (canGoOnline)
          Row(children: [
            Expanded(child: _onlineButton(t('online'), _goOnline)),
            const SizedBox(width: 8),
            Expanded(
                child: _onlineButton(
                    t('circuit'), () => _goOnline(circuit: true))),
          ])
        else
          Text(t('noserver'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Palette.soft, fontSize: 14)),
      ]);

  Widget _onlineButton(String label, VoidCallback onTap) => SizedBox(
        height: 48,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: Palette.wineLight,
            foregroundColor: Palette.cream,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontFamily: 'Lilita', fontSize: 19),
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        ),
      );

  /// How many groups of race options are on show. They come one at a
  /// time, each when the one before it is answered, so the card never
  /// shows everything at once.
  int _shown = 1;
  void _reveal(int n) {
    if (_shown < n) _shown = n;
  }

  /// Everything about the race itself, a step at a time; [split] puts the
  /// distance and the record side by side.
  Widget _raceOptions(bool split) {
    final record = game.record;
    final steps = <Widget>[];
    // A row of choices as the next step: answering it reveals the one after.
    void pick<T>(String title, List<T> values, T current, void Function(T) set,
        String Function(T) label) {
      final next = steps.length + 2;
      steps.add(_group(
          title,
          _choices<T>(values, current, (v) {
            set(v);
            _reveal(next);
          }, label, dark: true),
          dark: true));
    }

    pick<String>('practice', ['words', 'math', 'lessons'], settings.practice,
        (v) {
      if (v != settings.practice) _shown = 1; // its own options, from the top
      settings.practice = v;
    }, (v) => t('p$v'));
    void language() => pick<String>('words', langNames.keys.toList(),
        settings.wordLang, (v) => settings.wordLang = v, (v) => langNames[v]!);
    switch (settings.practice) {
      case 'math':
        // The mix first: it is the most fun.
        pick<int>('ops', [3, 0, 1, 2], settings.mathLevel,
            (v) => settings.mathLevel = v, (v) => t('m$v'));
      case 'lessons':
        steps.add(_lessons(steps.length + 2));
        language();
      default:
        pick<int>('len', Game.wordLengths, settings.wordLength,
            (v) => settings.wordLength = v, (v) => v == 0 ? t('mix') : '$v');
        language();
    }
    // The last step: how far, with the record to beat and the accents.
    final distance = _group(
      'dist',
      _choices<int>([0, 1, 2], settings.distance, (v) => settings.distance = v,
          (v) => t('d$v'),
          dark: true),
      dark: true,
    );
    final best = _group(
      'best',
      Text(record == null ? t('none') : '$record ${t('ppm')}',
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w800, color: Palette.sun)),
      dark: true,
    );
    steps.add(Column(children: [
      if (split)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: distance),
          const SizedBox(width: 26),
          Expanded(child: best),
        ])
      else ...[
        distance,
        best,
      ],
      if (!game.maths)
        _toggle(t('strict'), settings.strict, (v) => settings.strict = v),
    ]));

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: Column(children: steps.take(_shown).toList()),
    );
  }

  /// The finger course: pick a lesson, see its keys, open the guide.
  Widget _lessons(int next) {
    final n = settings.lesson;
    final keys = newKeys(n, settings.wordLang).toUpperCase().split('');
    return _group(
      'lesson',
      dark: true,
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 0, runSpacing: 6, children: [
          for (var i = 0; i < lessons.length; i++)
            SizedBox(
              width: 52,
              height: 44,
              child: _choice(
                dark: true,
                selected: i == n,
                onTap: () {
                  settings.lesson = i;
                  _reveal(next);
                  game.settingsChanged();
                },
                child: Center(
                    child: Text('${i + 1}',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _ink(i == n, true)))),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Text(t('newkeys'),
              style: const TextStyle(fontSize: 16, color: Palette.cream)),
          for (final k in keys)
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(right: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: keyTint(k.toLowerCase()),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(k,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Palette.ink)),
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(t(lessons[n].fingers),
                style: const TextStyle(color: Palette.soft, fontSize: 15)),
          ),
        ]),
        const SizedBox(height: 10),
        _button(t('guide'), _showGuide, color: Palette.sun),
      ]),
    );
  }

  Widget _nameField({bool autofocus = false, VoidCallback? onDone}) =>
      TextField(
        controller: _name,
        autofocus: autofocus,
        maxLength: 18,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          filled: true,
          fillColor: Palette.button,
          hintText: t('namehint'),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onSubmitted: (_) => onDone == null ? _saveName() : onDone(),
        onTapOutside: (_) {
          if (onDone == null && _name.text.trim() != settings.name) {
            _saveName();
          }
        },
      );

  /// Your rider as it will look on the road, then name, animal, vehicle
  /// and colour. Every choice is in view: nothing scrolls sideways.
  Widget _pilot() {
    final current = playerLook(settings);
    void pick(VoidCallback change) {
      change();
      game.settingsChanged();
    }

    Widget tile(String id, Look look, bool selected, VoidCallback change,
            {bool face = false}) =>
        _choice(
          selected: selected,
          onTap: () => pick(change),
          child: Column(children: [
            Expanded(
              child: CustomPaint(
                  size: Size.infinite,
                  painter: face ? FaceIcon(look) : RiderIcon(look)),
            ),
            Text(t(id),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Palette.ink)),
            const SizedBox(height: 4),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 92,
          height: 92,
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          decoration: BoxDecoration(
            color: Palette.panel,
            borderRadius: BorderRadius.circular(22),
          ),
          child: CustomPaint(painter: RiderIcon(current)),
        ),
        const SizedBox(width: 14),
        Expanded(child: _nameField()),
        const SizedBox(width: 6),
        IconButton(
          tooltip: t('dice'),
          onPressed: () {
            _name.text = _randomName();
            _saveName();
          },
          style: IconButton.styleFrom(
            backgroundColor: Palette.button,
            foregroundColor: Palette.wine,
            minimumSize: const Size(44, 44),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: _glyph('dice', 26, Palette.wine),
        ),
      ]),
      const SizedBox(height: 12),
      _group(
        'animal',
        LayoutBuilder(builder: (context, box) {
          // Just the faces. One row when they all fit, otherwise two.
          final perRow = box.maxWidth >= allLooks.length * 62
              ? allLooks.length
              : (allLooks.length / 2).ceil();
          final w = (box.maxWidth / perRow).floorToDouble();
          return Wrap(runSpacing: 6, children: [
            for (final a in allLooks.keys)
              SizedBox(
                width: w,
                height: 66,
                child: tile(a, lookOf(a), a == settings.animal,
                    () => settings.animal = a,
                    face: true),
              ),
          ]);
        }),
      ),
      _group(
        'ride',
        SizedBox(
          height: 74,
          child: Row(children: [
            for (final v in vehicles)
              Expanded(
                child: tile(v, lookOf(settings.animal, settings.color, v),
                    v == settings.vehicle, () => settings.vehicle = v),
              ),
          ]),
        ),
      ),
      _group(
        'colour',
        LayoutBuilder(builder: (context, box) {
          // One row when they all fit, otherwise two even ones.
          final n = scooterColors.length;
          final perRow = box.maxWidth >= n * 40 ? n : (n / 2).ceil();
          final cell = math.min(48.0, (box.maxWidth / perRow).floorToDouble());
          return Wrap(children: [
            for (final col in scooterColors)
              Semantics(
                button: true,
                selected: col == current.scooter,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => pick(() => settings.color = col.toARGB32()),
                  child: Container(
                    width: cell - 4,
                    height: cell - 4,
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: col == current.scooter
                              ? Palette.ink
                              : Colors.transparent,
                          width: 3),
                    ),
                    child: DecoratedBox(
                      decoration:
                          BoxDecoration(color: col, shape: BoxShape.circle),
                      child: col == current.scooter
                          ? Center(
                              child: _glyph(
                                  'check',
                                  20,
                                  col.computeLuminance() > .45
                                      ? Palette.ink
                                      : Colors.white))
                          : null,
                    ),
                  ),
                ),
              ),
          ]);
        }),
      ),
    ]);
  }

  Widget _group(String title, Widget child, {bool dark = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t(title),
                  style: TextStyle(
                      color: dark ? Palette.soft : Palette.inkSoft,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              child,
            ],
          ),
        ),
      );

  Widget _choices<T>(
      List<T> values, T current, void Function(T) set, String Function(T) label,
      {bool dark = false}) {
    return Row(children: [
      for (final v in values)
        Expanded(
          child: _choice(
            dark: dark,
            selected: v == current,
            onTap: () {
              set(v);
              game.settingsChanged();
            },
            child: SizedBox(
              height: 44,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label(v),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _ink(v == current, dark))),
                ),
              ),
            ),
          ),
        ),
    ]);
  }

  /// A checkbox row for the dark card.
  Widget _toggle(String label, bool value, void Function(bool) set) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Semantics(
          checked: value,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              set(!value);
              game.settingsChanged();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
              child: Row(children: [
                _glyph(value ? 'boxChecked' : 'box', 26,
                    value ? Palette.aqua : Palette.soft),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style:
                          const TextStyle(fontSize: 16, color: Palette.cream)),
                ),
              ]),
            ),
          ),
        ),
      );

  /// Text colour on a choice: the dark card's idle choices are dark too.
  Color _ink(bool selected, bool dark) =>
      dark && !selected ? Palette.cream : Palette.ink;

  Widget _choice(
      {required bool selected,
      required VoidCallback onTap,
      required Widget child,
      bool dark = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? Palette.sun
              : dark
                  ? Palette.wineLight
                  : Palette.button,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: selected && !dark
                ? const BorderSide(color: Palette.ink, width: 2.5)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: child),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- the results

  Widget _results() {
    final missed = game.topMissed;
    final stats = [
      ['${game.wpm}', t('wpm')],
      ['${game.accuracy}%', t('acc')],
      [game.time.toStringAsFixed(1), t('time')],
      ['${game.bestStreak}', t('streak')],
    ];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(game.won ? t('win') : '${t('lose')}${t(game.rival.id)}',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontFamily: 'Lilita', fontSize: 40, color: Palette.wine)),
      const SizedBox(height: 6),
      Text(
          (game.isRecord ? t('rec') : '') +
              (missed.isEmpty
                  ? t('clean')
                  : '${t('miss')}${missed.join(', ')}.'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16)),
      const SizedBox(height: 14),
      Row(children: [
        for (final s in stats)
          Expanded(
            child: Column(children: [
              Text(s[0],
                  style: const TextStyle(fontFamily: 'Lilita', fontSize: 34)),
              Text(s[1],
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Palette.inkSoft, fontSize: 14)),
            ]),
          ),
      ]),
      const SizedBox(height: 16),
      _bigButton(t('again'), game.start, autofocus: true),
      const SizedBox(height: 10),
      _button(t('back'), game.toMenu),
    ]);
  }

  // ----------------------------------------------------------------- buttons

  Widget _button(String label, VoidCallback onTap,
          {Color color = Palette.button}) =>
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: color,
          foregroundColor: color == Palette.deep ? Palette.cream : Palette.ink,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
              fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      );

  Widget _bigButton(String label, VoidCallback onTap,
          {bool autofocus = false, double width = 360}) =>
      SizedBox(
        width: width,
        height: 56,
        child: TextButton(
          autofocus: autofocus,
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: Palette.aqua,
            foregroundColor: Palette.deep,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontFamily: 'Lilita', fontSize: 25),
          ),
          child: Text(label),
        ),
      );
}
