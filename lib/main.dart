import 'dart:math' as math;

import 'package:flutter/gestures.dart';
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
    if (game.mode != Mode.running) return false;
    // The road never ends, so the arrows change the level on the way.
    if (e.logicalKey == LogicalKeyboardKey.arrowUp ||
        e.logicalKey == LogicalKeyboardKey.arrowDown) {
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

  /// Joins the road everyone shares and starts riding. [circuit] only
  /// changes how this player sees it: as a loop with laps, not a line.
  Future<void> _goOnline({bool circuit = false}) async {
    await _beforeStart();
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final rnd = math.Random();
    const chars = 'abcdefghijkmnpqrstuvwxyz23456789';
    final id =
        List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
    final r = Road(
        widget.newLink?.call() ??
            (onlineConfigured ? SupabaseLink() : NoLink()),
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

  /// The keys, the turbo and the rocket on screen are for fingers on a
  /// touch screen. With a mouse they do nothing: you play on the keyboard.
  void Function(PointerDownEvent) _touch(VoidCallback act) => (e) {
        if (e.kind != PointerDeviceKind.mouse) act();
      };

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
            _panel(_keyboard(box.maxHeight)),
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

  /// Over the race: the way home. The language is chosen on the menu only.
  Widget _header(bool narrow) => ExcludeFocus(
        excluding: game.racing, // so space fires the turbo, not a button
        child: Row(children: [
          Tooltip(
            message: t('home'),
            child: TextButton(
              onPressed: _leaveOnline,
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
        ]),
      );

  /// The minimap of the whole road, from the last driver to the first, or
  /// the circuit from above.
  Widget _hud(bool narrow) {
    final small =
        TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _skyInk);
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
    final note = !canGoOnline
        ? t('noserver')
        : switch (r.status) {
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
      _levelPicker(),
      const SizedBox(height: 8),
      Text(hint, style: const TextStyle(color: Palette.inkSoft, fontSize: 16)),
      const SizedBox(height: 8),
      for (final row in rows)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final k in row.split(''))
            Flexible(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _touch(() => _press(k)),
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

  /// Steps to an easier or a harder level without leaving the road.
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

  /// The rocket, once you have one: press Enter, or tap it on a touch screen.
  Widget _rocketButton(double height) {
    final pulse = .5 + .5 * math.sin(game.clock * 8);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _touch(game.fireRocket),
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
      onPointerDown: _touch(game.fireTurbo),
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

  /// The menu is two pages, one after the other: who you are, then what
  /// you race.
  int _page = 0;

  void _toRace() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (settings.name.isEmpty || _name.text.trim() != settings.name) {
      _saveName();
    }
    setState(() => _page = 1);
  }

  /// A slim header and one card with its way forward: the button to the
  /// next page, or the two tracks. On a phone that stays in reach below
  /// the scrolling card.
  Widget _menu(double width) {
    final pilot = _page == 0;
    final wide = width >= 900;
    final forward = pilot
        ? _bigButton(t('forward'), _toRace, width: double.infinity)
        : _tracks();
    final card = _card(
        dark: !pilot,
        title: pilot ? 'pilot' : 'race',
        scroll: wide,
        footer: wide ? forward : null,
        child: pilot ? _pilot() : _raceOptions());
    if (wide) {
      return SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(children: [
                _menuHeader(false),
                const SizedBox(height: 14),
                // The card is as tall as what it holds, no taller.
                Expanded(
                    child: Align(alignment: Alignment.topCenter, child: card)),
              ]),
            ),
          ),
        ),
      );
    }
    return Column(children: [
      Expanded(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
            child: Column(children: [
              _menuHeader(true),
              const SizedBox(height: 12),
              card,
            ]),
          ),
        ),
      ),
      Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Palette.deep,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          // Lifts the bar off the card scrolling under it.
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
                child: forward,
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _menuHeader(bool narrow) => Row(children: [
        if (_page == 1) ...[
          Tooltip(
            message: t('pilot'),
            child: TextButton(
              onPressed: () => setState(() => _page = 0),
              style: TextButton.styleFrom(
                backgroundColor: Palette.deep,
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _glyph('back', 22, Palette.cream),
            ),
          ),
          const SizedBox(width: 10),
        ],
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
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: dark ? Palette.wineLight : Palette.button,
                        width: 2)),
              ),
              child: footer,
            ),
        ]),
      ),
    );
  }

  /// The two ways to ride, as pictures: tapping one starts the race. Both
  /// are the same shared road, so everybody plays together.
  Widget _tracks() => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(t('track'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Palette.soft)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _track(false)),
          const SizedBox(width: 10),
          Expanded(child: _track(true)),
        ]),
      ]);

  Widget _track(bool circuit) => Semantics(
        button: true,
        child: Material(
          color: Palette.aqua,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _goOnline(circuit: circuit),
            child: SizedBox(
              height: 140,
              child: Column(children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: CustomPaint(
                        size: Size.infinite, painter: TrackIcon(circuit)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(t(circuit ? 'circuit' : 'online'),
                        style: const TextStyle(
                            fontFamily: 'Lilita',
                            fontSize: 20,
                            color: Palette.deep)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  /// How many groups of race options are on show. They come one at a
  /// time, each when the one before it is answered, so the card never
  /// shows everything at once.
  int _shown = 1;
  void _reveal(int n) {
    if (_shown < n) _shown = n;
  }

  /// What to practise, a step at a time. It only changes how this player
  /// moves forward: words, sums and lessons all ride the same road.
  Widget _raceOptions() {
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
    if (!game.maths) {
      steps.add(
          _toggle(t('strict'), settings.strict, (v) => settings.strict = v));
    }

    return Column(children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: Column(children: steps.take(_shown).toList()),
      ),
      _handsTip(),
    ]);
  }

  /// Whatever you practise: a keyboard with both hands in place and a short
  /// reminder to use every finger. Tapping it opens the whole guide.
  Widget _handsTip() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Semantics(
          button: true,
          child: Material(
            color: Palette.panel,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _showGuide,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  Expanded(
                    flex: 5,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: AspectRatio(
                        aspectRatio: 10.6 / 6.3,
                        child: CustomPaint(
                          painter: HandGuide(
                              spanish: game.spanish, active: game.lessonSet),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 4,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(t('allfingers'),
                              style: const TextStyle(
                                  fontFamily: 'Lilita',
                                  fontSize: 22,
                                  height: 1.1,
                                  color: Palette.wine)),
                          const SizedBox(height: 6),
                          Text(t('guide'),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                  color: Palette.inkSoft)),
                        ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );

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

  Widget _bigButton(String label, VoidCallback onTap, {double width = 360}) =>
      SizedBox(
        width: width,
        height: 56,
        child: TextButton(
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
