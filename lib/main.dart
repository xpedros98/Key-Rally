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
  bool get canGoOnline => widget.newLink != null || onlineConfigured;
  String t(String key) => strings[settings.uiLang]![key]!;
  String get _nextLang {
    final all = langNames.keys.toList();
    return all[(all.indexOf(settings.uiLang) + 1) % all.length];
  }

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
          final stage = _stage(box.maxWidth);
          if (game.mode == Mode.menu) {
            return Column(children: [
              SizedBox(
                  height: (box.maxHeight * .4).clamp(200.0, 460.0).toDouble(),
                  child: stage),
              Expanded(child: _panel(_menu(box.maxWidth))),
            ]);
          }
          return Column(children: [
            Expanded(child: stage),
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
        child: Column(children: [
          _header(narrow),
          if (game.mode != Mode.menu)
            AnimatedBuilder(
              animation: game.frame,
              builder: (context, _) => _hud(narrow),
            ),
        ]),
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

  Widget _header(bool narrow) => ExcludeFocus(
        excluding: game.racing, // so space fires the turbo, not a button
        child: Row(children: [
          Expanded(
            child: narrow && game.racing
                ? const SizedBox()
                : Text('Joc Rally',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: 'Lilita',
                        fontSize: narrow ? 28 : 42,
                        color: Palette.deep)),
          ),
          if (road != null) ...[
            _button(t('leave'), _leaveOnline, color: Palette.deep),
            const SizedBox(width: 8),
          ] else if (game.mode == Mode.running || game.mode == Mode.paused) ...[
            _button(t(game.mode == Mode.paused ? 'play' : 'pause'),
                game.mode == Mode.paused ? game.resume : game.pause,
                color: Palette.deep),
            const SizedBox(width: 8),
          ],
          // Shows the language the next tap switches to.
          _button(langNames[_nextLang]!, () {
            settings.uiLang = _nextLang;
            game.settingsChanged();
          }, color: Palette.deep),
        ]),
      );

  Widget _hud(bool narrow) {
    const small = TextStyle(
        fontSize: 16, fontWeight: FontWeight.w600, color: Palette.deep);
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
                color: const Color(0x552B071C),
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
                  color: const Color(0x552B071C),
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
      style: const TextStyle(
          fontFamily: 'Lilita', fontSize: 96, height: 1, color: Palette.deep));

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
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Palette.deep)),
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

  Widget _menu(double width) {
    final wide = width >= 640;
    final record = game.record;
    final length = _group(
      'len',
      _choices<int>([3, 4, 5, 6, 7, 8, 0], settings.wordLength,
          (v) => settings.wordLength = v, (v) => v == 0 ? t('mix') : '$v'),
    );
    final language = _group(
      'words',
      _choices<String>(langNames.keys.toList(), settings.wordLang,
          (v) => settings.wordLang = v, (v) => langNames[v]!),
    );
    final distance = _group(
      'dist',
      _choices<int>([0, 1, 2], settings.distance, (v) => settings.distance = v,
          (v) => t('d$v')),
    );
    final best = _group(
      'best',
      Text(record == null ? t('none') : '$record ${t('ppm')}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
    );
    Widget pair(Widget a, Widget b) => wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: a),
            const SizedBox(width: 26),
            Expanded(child: b),
          ])
        : Column(children: [a, b]);

    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          child: Column(children: [
            _pilot(wide),
            _group(
                'practice',
                _choices<String>(
                    ['words', 'math', 'lessons'],
                    settings.practice,
                    (v) => settings.practice = v,
                    (v) => t('p$v'))),
            if (settings.practice == 'words') pair(length, language),
            if (settings.practice == 'math')
              _group(
                  'ops',
                  _choices<int>([0, 1, 2, 3], settings.mathLevel,
                      (v) => settings.mathLevel = v, (v) => t('m$v'))),
            if (settings.practice == 'lessons') ...[
              _lessons(),
              language,
            ],
            _group('rival', _rivalCards()),
            pair(distance, best),
            if (!game.maths)
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  value: settings.strict,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(t('strict')),
                  onChanged: (v) {
                    settings.strict = v ?? false;
                    game.settingsChanged();
                  },
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            _bigButton(t('go'), _start),
            if (canGoOnline) ...[
              _bigButton(t('online'), _goOnline),
              _bigButton(t('circuit'), () => _goOnline(circuit: true)),
            ] else
              Text(t('noserver'),
                  style: const TextStyle(color: Palette.inkSoft, fontSize: 14)),
          ]),
    ]);
  }

  /// The finger course: pick a lesson, see its keys, open the guide.
  Widget _lessons() {
    final n = settings.lesson;
    final keys = newKeys(n, settings.wordLang).toUpperCase().split('');
    return _group(
      'lesson',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 0, runSpacing: 6, children: [
          for (var i = 0; i < lessons.length; i++)
            SizedBox(
              width: 52,
              height: 44,
              child: _choice(
                selected: i == n,
                onTap: () {
                  settings.lesson = i;
                  game.settingsChanged();
                },
                child: Center(
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Palette.ink))),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Text(t('newkeys'), style: const TextStyle(fontSize: 16)),
          for (final k in keys)
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(right: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: keyTint(k.toLowerCase()),
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(color: Palette.shadow, offset: Offset(0, 3)),
                ],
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
                style: const TextStyle(color: Palette.inkSoft, fontSize: 15)),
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

  /// Name, animal and scooter colour.
  Widget _pilot(bool wide) {
    final current = playerLook(settings);
    return _group(
      'pilot',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _nameField(),
        const SizedBox(height: 10),
        SizedBox(
          height: 92,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final a in allLooks.keys)
              SizedBox(
                width: 84,
                child: _choice(
                  selected: a == settings.animal,
                  onTap: () {
                    settings.animal = a;
                    game.settingsChanged();
                  },
                  child: Column(children: [
                    Expanded(
                      child: CustomPaint(
                          size: Size.infinite,
                          painter: RiderIcon(
                              lookOf(a, settings.color, settings.vehicle))),
                    ),
                    Text(t(a),
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Palette.ink)),
                    const SizedBox(height: 4),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 92,
          child: Row(children: [
            for (final v in vehicles)
              Expanded(
                child: _choice(
                  selected: v == settings.vehicle,
                  onTap: () {
                    settings.vehicle = v;
                    game.settingsChanged();
                  },
                  child: Column(children: [
                    Expanded(
                      child: CustomPaint(
                          size: Size.infinite,
                          painter: RiderIcon(
                              lookOf(settings.animal, settings.color, v))),
                    ),
                    Text(t(v),
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Palette.ink)),
                    const SizedBox(height: 4),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final col in scooterColors)
            Semantics(
              button: true,
              selected: col == current.scooter,
              child: GestureDetector(
                onTap: () {
                  settings.color = col.toARGB32();
                  game.settingsChanged();
                },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: col,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color:
                            col == current.scooter ? Palette.ink : Colors.white,
                        width: col == current.scooter ? 4 : 2),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _group(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t(title),
                  style: const TextStyle(color: Palette.inkSoft, fontSize: 16)),
              const SizedBox(height: 6),
              child,
            ],
          ),
        ),
      );

  Widget _choices<T>(List<T> values, T current, void Function(T) set,
      String Function(T) label) {
    return Row(children: [
      for (final v in values)
        Expanded(
          child: _choice(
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
                          color: Palette.ink)),
                ),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _rivalCards() {
    return Row(children: [
      for (var i = 0; i < rivals.length; i++)
        Expanded(
          child: _choice(
            selected: i == settings.rival,
            onTap: () {
              settings.rival = i;
              game.settingsChanged();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: DefaultTextStyle.merge(
                textAlign: TextAlign.center,
                style: TextStyle(color: Palette.ink),
                child: Column(children: [
                  SizedBox(
                    height: 84,
                    width: double.infinity,
                    child: CustomPaint(
                        painter: RiderIcon(rivalLooks[rivals[i].id]!)),
                  ),
                  const SizedBox(height: 4),
                  Text(t(rivals[i].id),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(t('s$i'), style: const TextStyle(fontSize: 14)),
                  Text('${rivals[i].wpm} ${t('ppm')}',
                      style: const TextStyle(fontSize: 14)),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _choice(
      {required bool selected,
      required VoidCallback onTap,
      required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? Palette.sun : Palette.button,
          borderRadius: BorderRadius.circular(12),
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
          {bool autofocus = false}) =>
      SizedBox(
        width: 360,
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
