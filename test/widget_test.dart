import 'package:flutter_test/flutter_test.dart';
import 'dart:math' as math;

import 'package:joc_rally/game.dart';
import 'package:joc_rally/lessons.dart';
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
}
