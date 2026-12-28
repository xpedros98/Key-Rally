import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:math' as math;

import 'package:joc_rally/game.dart';
import 'package:joc_rally/lessons.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/online.dart';
import 'package:joc_rally/settings.dart';
import 'package:joc_rally/strings.dart';
import 'package:joc_rally/words.dart';
import 'package:shared_preferences/shared_preferences.dart';

void startRace(Game g) {
  g.start();
  while (g.mode == Mode.countdown) {
    g.tick(.05);
  }
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('fast, clean typing wins and sets a record', () {
    final g = Game(Settings());
    startRace(g);
    while (g.mode == Mode.running) {
      g.press(g.currentLetter);
      for (var i = 0; i < 4; i++) {
        g.tick(.05);
      }
    }
    expect(g.won, isTrue);
    expect(g.isRecord, isTrue);
    expect(g.accuracy, 100);
  });

  test('typing nothing loses', () {
    final g = Game(Settings());
    startRace(g);
    while (g.mode == Mode.running) {
      g.tick(.05);
    }
    expect(g.won, isFalse);
  });

  test('25 correct letters charge the turbo and a mistake ends it', () {
    final g = Game(Settings());
    startRace(g);
    for (var i = 0; i < lettersForTurbo; i++) {
      g.press(g.currentLetter);
    }
    expect(g.turboReady, isTrue);
    g.press(' ');
    expect(g.turbo, greaterThan(0));
    g.press(g.currentLetter == 'q' ? 'w' : 'q');
    expect(g.turbo, 0);
    expect(g.wrong, 1);
  });

  test('accents count only when required', () {
    final g = Game(Settings());
    startRace(g);
    g.word = 'árbol';
    g.press('a');
    expect(g.wrong, 0);

    g.settings.strict = true;
    g.word = 'árbol';
    g.index = 0;
    g.press('a');
    expect(g.wrong, 1);
    g.press('´');
    g.press('a');
    expect(g.index, 1);
  });

  test('Catalan: the grave accent and ç', () {
    final g = Game(Settings());
    startRace(g);
    g.word = 'plaça';
    g.index = 3;
    expect(g.nextKey, 'ç');
    g.press('c'); // counts unless accents are required
    expect(g.wrong, 0);

    g.settings.strict = true;
    g.word = 'cafè';
    g.index = 3;
    expect(g.nextKey, '`');
    g.press('´'); // the wrong accent
    g.press('e');
    expect(g.wrong, 1);
    g.word = 'plaça';
    g.index = 3;
    g.press('c');
    expect(g.wrong, 2);
    g.press('ç');
    g.word = 'cafè';
    g.index = 3;
    g.press('`');
    expect(g.nextKey, 'e');
    g.press('e');
    expect(g.wrong, 2);
  });

  test('the game opens in Catalan, with words for every length', () {
    final s = Settings();
    expect(s.uiLang, 'ca');
    expect(s.wordLang, 'ca');
    expect(strings['ca']!.keys.toSet(), strings['es']!.keys.toSet());
    expect(strings['ca']!.keys.toSet(), strings['en']!.keys.toSet());
    final words = wordLists['ca']!.trim().split(RegExp(r'\s+'));
    expect(words.toSet().length, words.length, reason: 'no repeated words');
    for (var n = 3; n <= 8; n++) {
      expect(words.where((w) => w.length == n).length, greaterThan(12),
          reason: '$n letters');
    }
  });

  testWidgets('the menu opens and a race starts', (tester) async {
    await tester.pumpWidget(RallyApp(settings: Settings()..name = 'Ana'));
    await tester.pump();
    expect(find.text('El teu pilot'), findsOneWidget); // first, who you are
    expect(find.text('Carretera infinita'), findsNothing);
    await tester.tap(find.text('Següent'));
    await tester.pump();
    expect(find.text('La cursa'), findsOneWidget); // then, what you race
    // The hands on the keyboard show whatever you practise.
    expect(find.text('Aprofita tots els dits, vailet!'), findsOneWidget);
    await tester.tap(find.text('Aprofita tots els dits, vailet!'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Col·loca les mans'), findsOneWidget);
    await tester.tap(find.text('Entesos!'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Animal'), findsNothing);
    await tester.tap(find.byTooltip('El teu pilot')); // and back again
    await tester.pump();
    expect(find.text('Animal'), findsOneWidget);
    await tester.tap(find.text('Següent'));
    await tester.pump();
    // No server here: the road still opens, to ride alone.
    await tester.tap(find.text('Carretera infinita'));
    await tester.pump();
    expect(find.text('Turbo'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the keys on screen answer to touch, not to the mouse',
      (tester) async {
    await tester.pumpWidget(RallyApp(settings: Settings()..name = 'Ana'));
    await tester.pump();
    await tester.tap(find.text('Següent'));
    await tester.pump();
    await tester.tap(find.text('Carretera infinita'));
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 50)); // the countdown
    }
    Future<void> allKeys(PointerDeviceKind kind) async {
      for (final k in 'qwertyuiop'.split('')) {
        await tester.tap(find.text(k), kind: kind);
      }
      await tester.pump(const Duration(milliseconds: 50));
    }

    await allKeys(PointerDeviceKind.mouse);
    expect(find.text('100 %'), findsOneWidget); // nothing was typed
    await allKeys(PointerDeviceKind.touch);
    expect(find.text('100 %'), findsNothing); // some of those were wrong
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the first visit asks for a name, once', (tester) async {
    final settings = Settings();
    await tester.pumpWidget(RallyApp(settings: settings));
    await tester.pump();
    expect(find.text('Hola, pilot!'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'Laia');
    await tester.tap(find.text('Som-hi!'));
    await tester.pump(const Duration(seconds: 1)); // the game never settles
    expect(find.text('Hola, pilot!'), findsNothing);
    expect(settings.name, 'Laia');
    await tester.pumpWidget(const SizedBox());
  });

  test('maths: the question hides an answer typed with digits', () {
    final g = Game(Settings()
      ..practice = 'math'
      ..mathLevel = 2);
    startRace(g);
    expect(g.question, contains('×'));
    final parts = g.question.split(' × ').map(int.parse).toList();
    expect(g.word, '${parts[0] * parts[1]}');
    final first = g.word;
    for (final d in first.split('')) {
      g.press(d);
    }
    expect(g.wrong, 0);
    expect(g.word, isNot(same(first)));
  });

  test('every maths level gives right answers', () {
    final r = math.Random(1);
    for (var level = 0; level < 4; level++) {
      for (var i = 0; i < 200; i++) {
        final (answer, q) = mathProblem(r, level);
        final m = RegExp(r'^(\d+) (.) (\d+)$').firstMatch(q)!;
        final a = int.parse(m[1]!), b = int.parse(m[3]!);
        final want = switch (m[2]) {
          '+' => a + b,
          '−' => a - b,
          '×' => a * b,
          _ => a ~/ b,
        };
        expect(int.parse(answer), want, reason: q);
        expect(want, greaterThanOrEqualTo(0));
        if (m[2] == '÷') expect(a % b, 0);
      }
    }
  });

  test('a lesson only asks for its own keys', () {
    for (final (lesson, lang) in [
      (0, 'ca'),
      (3, 'ca'),
      (9, 'ca'),
      (0, 'es'),
      (3, 'en'),
      (5, 'es'),
    ]) {
      final g = Game(Settings()
        ..practice = 'lessons'
        ..lesson = lesson
        ..wordLang = lang);
      final keys = lessonKeys(lesson, lang);
      startRace(g);
      for (var i = 0; i < 300; i++) {
        expect(g.word.split('').every(keys.contains), isTrue,
            reason: '${g.word} in lesson ${lesson + 1}');
        while (g.index < g.word.length - 1) {
          g.press(g.currentLetter);
        }
        g.press(g.currentLetter);
      }
    }
    expect(lessonKeys(0, 'ca'), {'f', 'j'});
    expect(lessonKeys(3, 'ca'), contains('ñ')); // its home key
    expect(lessonKeys(9, 'ca'), contains('ç'));
    expect(lessonKeys(9, 'es'), isNot(contains('ç')));
    expect(lessonKeys(9, 'en'), isNot(contains('ñ')));
  });

  group('objects on the road', () {
    Game race() {
      final g = Game(Settings()..distance = 2, random: math.Random(3));
      startRace(g);
      return g;
    }

    test('a box ahead gives a shield, the turbo or a plane', () {
      final g = race();
      g.rivalPosition = -100; // well ahead: no rocket
      g.target = boxAt(0);
      g.tick(.05);
      expect(g.nextBox, 1);
      expect(g.shield == shieldHits || g.turboReady || g.plane > 0, isTrue);
      expect(g.flashTime, greaterThan(0));
    });

    test('a plane flies ahead for a few seconds, then lands', () {
      final g = race();
      g.rivalPosition = -100;
      Game? flying;
      for (var seed = 0; seed < 20 && flying == null; seed++) {
        final t = Game(Settings()..distance = 2, random: math.Random(seed));
        startRace(t);
        t.rivalPosition = -100;
        t.target = boxAt(0);
        t.tick(.05);
        if (t.plane > 0) flying = t;
      }
      expect(flying, isNotNull);
      final from = flying!.target;
      expect(flying.prize, 'plane');
      for (var i = 0; i < 20; i++) {
        flying.tick(.05);
      }
      expect(flying.flight, 1); // up in the air
      for (var i = 0; i < 80; i++) {
        flying.tick(.05);
      }
      expect(flying.plane, 0);
      expect(flying.flight, 0);
      expect(flying.target - from, closeTo(planeSeconds * planeSpeed, .2));
      g.dispose();
    });

    test('at the tail a box gives a rocket that flies past the leader', () {
      final g = race();
      g.rivalPosition = boxAt(2) + 5;
      g.target = boxAt(0);
      g.tick(.05);
      expect(g.hasRocket, isTrue);
      g.fireRocket();
      expect(g.hasRocket, isFalse);
      for (var i = 0; i < 50; i++) {
        g.tick(.05);
      }
      expect(g.rocket, 0);
      expect(g.target, greaterThan(g.rivalPosition - 2));
      expect(g.nextBox, greaterThan(2)); // flew over two boxes...
      expect(g.hasRocket, isFalse); // ...without opening them
      expect(g.shield, 0);
    });

    test('stuck at the tail, a rocket arrives by itself', () {
      final g = race();
      g.rivalPosition = 30;
      for (var i = 0; i < (tailSeconds / .05) + 2; i++) {
        g.tick(.05);
      }
      expect(g.hasRocket, isTrue);
    });

    test('a shield takes mistakes without a skid', () {
      final g = race();
      for (var i = 0; i < 5; i++) {
        g.press(g.currentLetter);
      }
      g.shield = 1;
      g.press(g.currentLetter == 'q' ? 'w' : 'q');
      expect(g.skid, 0);
      expect(g.streak, 5);
      expect(g.wrong, 1); // still counted: accuracy stays honest
      g.press(g.currentLetter == 'q' ? 'w' : 'q');
      expect(g.skid, greaterThan(0));
    });
  });

  testWidgets('the hand guide opens before the first lesson', (tester) async {
    final settings = Settings()
      ..name = 'Ana'
      ..practice = 'lessons';
    await tester.pumpWidget(RallyApp(settings: settings));
    await tester.pump();
    await tester.tap(find.text('Següent'));
    await tester.pump();
    await tester.tap(find.text('Carretera infinita'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Col·loca les mans'), findsOneWidget);
    await tester.tap(find.text('Entesos!'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(settings.guideSeen, isTrue);
    expect(find.text('Turbo'), findsOneWidget); // the race started
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the menu offers both tracks and the circuit opens',
      (tester) async {
    for (final size in [const Size(1200, 900), const Size(390, 800)]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      await tester.pumpWidget(RallyApp(
          key: UniqueKey(),
          settings: Settings()..name = 'Ana',
          newLink: FakeLink.new));
      await tester.pump();
      await tester.tap(find.text('Següent'));
      await tester.pump();
      expect(find.text('Carretera infinita'), findsOneWidget);
      await tester.tap(find.text('Circuit de voltes'));
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 50)); // the countdown
      }
      expect(find.text('0 voltes'), findsOneWidget); // in the ranking
      expect(find.byTooltip('Torna al menú inicial'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
    tester.view.reset();
  });

  group('online road', () {
    Road road(RoadLink link, {String id = 'me'}) => Road(link, Game(Settings()),
        myId: id, myName: 'Jo', myLook: 'cat', myVehicle: 'bike');

    Future<void> race(Road r,
        [Map<String, Map<String, dynamic>>? others]) async {
      await r.join();
      if (others != null) r.link.onDrivers!(others);
      while (r.game.mode == Mode.countdown) {
        r.game.tick(.05);
        r.tick(.05);
      }
      r.tick(.05); // takes its place on the road
    }

    test('a newcomer starts just behind the last driver', () async {
      final link = FakeLink();
      final r = road(link);
      await race(r, {
        'a': {'name': 'A', 'look': 'frog', 'pos': 40},
        'b': {'name': 'B', 'look': 'owl', 'pos': 12},
      });
      expect(r.game.target, 12 - spawnGap);
      expect(link.announced!['pos'], 12 - spawnGap);
      expect(link.announced!['look'], 'cat');
      expect(link.announced!['ride'], 'bike');
    });

    test('alone, you start at zero', () async {
      final r = road(FakeLink());
      await race(r);
      expect(r.game.target, 0);
    });

    test('the ranking follows the road and drops those who leave', () async {
      final link = FakeLink();
      final r = road(link);
      await race(r, {
        'a': {'name': 'A', 'pos': 5},
        'b': {'name': 'B', 'pos': 30},
      });
      for (var i = 0; i < 60; i++) {
        link.onMove!({'id': 'a', 'pos': 50 + i * .1, 'wpm': 40});
        r.tick(.05);
      }
      expect(r.ranking.map((d) => d.name), ['A', 'B', 'Jo']);
      expect(r.ranking.first.wpm, 40);
      link.drivers({
        'b': {'name': 'B', 'pos': 30}
      });
      expect(r.ranking.map((d) => d.name), ['B', 'Jo']);
    });

    test('positions go out at most once a second, and only when moving',
        () async {
      final link = FakeLink();
      final r = road(link);
      await race(r);
      final before = link.moves.length;
      for (var i = 0; i < 40; i++) {
        r.game.tick(.05);
        r.tick(.05); // two seconds standing still
      }
      expect(link.moves.length, before);
      for (var i = 0; i < 40; i++) {
        r.game.press(r.game.currentLetter);
        r.game.tick(.05);
        r.tick(.05); // two seconds typing
      }
      expect(link.moves.length - before, inInclusiveRange(1, 2));
    });

    test('a newcomer is told where we are', () async {
      final link = FakeLink();
      final r = road(link);
      await race(r);
      final before = link.moves.length;
      link.drivers({
        'n': {'name': 'N', 'pos': -6}
      });
      expect(link.moves.length, before + 1);
    });

    test('the circuit is the same road, with its laps counted', () async {
      final link = FakeLink();
      final r =
          Road(link, Game(Settings()), circuit: true, myId: 'me', myName: 'Jo');
      await race(r, {
        'a': {'name': 'A', 'pos': lapLength * 3 + 40},
        'b': {'name': 'B', 'pos': lapLength + 10},
      });
      expect(r.game.circuit, isTrue);
      // Behind the last driver, like everyone else on the road.
      expect(r.game.target, lapLength + 10 - spawnGap);
      expect(r.game.laps, 1);
      while (r.game.target < lapLength * 2 + 1) {
        r.game.press(r.game.currentLetter);
        r.game.tick(.05);
      }
      expect(r.game.laps, 2);
      expect(r.game.flash, 'lapdone');
      expect(r.game.mode, Mode.running); // no finish line here either
      expect(r.ranking.map((d) => d.name), ['A', 'Jo', 'B']);

      // The rocket goes past the leader, as it does on the straight road.
      r.game.hasRocket = true;
      r.game.fireRocket();
      for (var i = 0; i < 60; i++) {
        r.game.tick(.05);
      }
      expect(r.game.target, greaterThan(lapLength * 3 + 40));
    });

    test('without a server you ride the road alone', () async {
      final r = road(NoLink());
      await r.join();
      expect(r.status, RoadStatus.live);
      expect(r.ranking.map((d) => d.name), ['Jo']);
    });

    test('the level changes without leaving the road', () async {
      final r = Road(
          FakeLink(),
          Game(Settings()
            ..practice = 'lessons'
            ..lesson = 0),
          myId: 'me',
          myName: 'Jo');
      await race(r);
      final g = r.game;
      g.press(g.currentLetter);
      final at = g.target;
      expect(g.changeLevel(-1), isFalse); // already the first
      expect(g.changeLevel(1), isTrue);
      expect(g.settings.lesson, 1);
      expect(g.mode, Mode.running);
      expect(g.target, at); // nothing lost
      expect(g.index, 0); // a fresh word, from the new keys
      final keys = lessonKeys(1, 'ca');
      for (var i = 0; i < 40; i++) {
        expect(g.word.split('').every(keys.contains), isTrue);
        while (g.index < g.word.length - 1) {
          g.press(g.currentLetter);
        }
        g.press(g.currentLetter);
      }
      g.settings.practice = 'words';
      g.settings.wordLength = 8;
      expect(g.changeLevel(1), isTrue);
      expect(g.settings.wordLength, 0); // all lengths is the last level
      expect(g.changeLevel(1), isFalse);
    });

    test('the endless road does not count laps', () async {
      final r = road(FakeLink());
      await race(r);
      r.game.placeAt(lapLength * 2);
      expect(r.game.circuit, isFalse);
      expect(r.game.laps, 0);
    });

    test('the online road has no finish line', () async {
      final r = road(FakeLink());
      await race(r);
      for (var i = 0; i < 400; i++) {
        r.game.press(r.game.currentLetter);
        r.game.tick(.05);
      }
      expect(r.game.mode, Mode.running);
      expect(r.game.target, greaterThan(distances.last));
    });
  });
}

class FakeLink extends RoadLink {
  Map<String, dynamic>? announced;
  final moves = <Map<String, dynamic>>[];
  void drivers(Map<String, Map<String, dynamic>> d) => onDrivers!(d);

  @override
  Future<void> connect(String myId) async => onStatus!(true);
  @override
  Future<void> announce(Map<String, dynamic> me) async => announced = me;
  @override
  Future<void> move(Map<String, dynamic> update) async => moves.add(update);
  @override
  Future<void> close() async {}
}
