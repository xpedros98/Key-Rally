import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_extra.dart';

const keys = [
  'left', 'right', 'up', 'down', ' ', 'enter', 'back', //
  '0', '1', '2', '3', '4', '9', 'a', 'e', 's', 'z',
];

MiniCtx ctx(int age, [String lang = 'ca']) => MiniCtx(age: age, lang: lang);

void run(MiniGame g, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    g.tick(1 / 60);
  }
}

void paint(MiniGame g, Size size) {
  final rec = ui.PictureRecorder();
  g.paint(Canvas(rec), size);
  rec.endRecording().dispose();
}

/// Set to a folder to get a picture of every game in it.
final shots = Platform.environment['MINI_SHOTS'];

Future<void> shoot(WidgetTester t, MiniGame g, String name) async {
  if (shots == null) return;
  await t.runAsync(() async {
    final rec = ui.PictureRecorder();
    g.paint(Canvas(rec), const Size(960, 540));
    final img = await rec.endRecording().toImage(960, 540);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every game has a title and instructions in every language', () {
    for (final lang in ['ca', 'es', 'en']) {
      final texts = extraStrings[lang]!;
      expect(texts.keys.toSet(), extraStrings['ca']!.keys.toSet());
      for (final id in extraMinis.keys) {
        expect(texts['m_$id'], isNotEmpty);
        expect(texts['h_$id'], isNotEmpty);
      }
    }
  });

  test('any keys at any time, at both ages, in every language and size', () {
    for (final id in minis.keys) {
      for (final age in [9, 13]) {
        for (final lang in ['ca', 'es', 'en']) {
          final g = makeMini(id, 7, ctx(age, lang));
          final r = math.Random(1);
          for (var i = 0; i < 150 * 30; i++) {
            g.tick(1 / 30);
            if (i % 5 == 0) g.key(keys[r.nextInt(keys.length)]);
            if (i % 300 == 0) {
              paint(g, const Size(1280, 720));
              paint(g, const Size(400, 700));
              paint(g, const Size(1600, 300));
            }
          }
          expect(g.score, greaterThanOrEqualTo(0), reason: '$id $age $lang');
        }
      }
    }
  });

  test('the same seed gives the same game', () {
    CountMini count() => CountMini(5, ctx(9));
    expect(count().things, count().things);
    expect(MazeMini(5, ctx(13)).open, MazeMini(5, ctx(13)).open);
    expect(SnakeMini(5, ctx(9)).word, SnakeMini(5, ctx(9)).word);
    expect(PairsMini(5, ctx(13)).cards, PairsMini(5, ctx(13)).cards);
  });

  test('count: the right number scores, a wrong one does not', () {
    final g = CountMini(1, ctx(9));
    expect(g.things.where((t) => t.kind == g.asked).length, g.count);
    '${g.count}'.split('').forEach(g.key);
    expect(g.score, 50 + 5 * g.count);
    final before = g.score;
    run(g, 1);
    '${g.count == 9 ? 8 : g.count + 1}'.split('').forEach(g.key);
    if (g.count < 9) expect(g.score, lessThan(before));
  });

  test('ink: the ink counts, not the word', () {
    for (final age in [9, 13]) {
      final g = InkMini(1, ctx(age));
      for (var i = 0; i < 20; i++) {
        final before = g.score;
        expect(g.order[g.answer], g.ink);
        g.key('${g.answer + 1}');
        expect(g.score, greaterThan(before));
        run(g, .5);
      }
      final before = g.score;
      g.key('${(g.answer + 1) % 4 + 1}');
      expect(g.score, lessThan(before));
    }
  });

  test('maze: every maze can be solved with the arrows', () {
    const names = ['up', 'left', 'down', 'right'];
    for (final age in [9, 13]) {
      final g = MazeMini(3, ctx(age));
      for (var n = 1; n <= 12; n++) {
        // The way back from the sun, by breadth.
        final toward = <int, int>{g.goal: -1};
        final queue = [g.goal];
        while (queue.isNotEmpty) {
          final cell = queue.removeAt(0);
          for (var d = 0; d < 4; d++) {
            if (g.open[cell] & (1 << d) == 0) continue;
            final to = cell + [-g.cols, -1, g.cols, 1][d];
            if (toward.containsKey(to)) continue;
            toward[to] = (d + 2) % 4;
            queue.add(to);
          }
        }
        expect(toward.length, g.cols * g.rows);
        for (var i = 0; i < 500 && g.done < n; i++) {
          g.key(names[toward[g.at]!]);
        }
        expect(g.done, n);
        run(g, 1);
      }
    }
  });

  test('snake: the letters in order make the word', () {
    final g = SnakeMini(2, ctx(9));
    final first = g.word;
    expect(g.letters.where((l) => first.contains(l.ch)).length, first.length);
    for (var i = 0; i < 20000 && g.solved == 0; i++) {
      final h = g.body.first;
      final to = g.letters.firstWhere((l) => l.ch == g.word[g.at]).cell;
      if (h.$1 != to.$1) {
        g.key(to.$1 > h.$1 ? 'right' : 'left');
        if (g.dir.$1 != 0 && (to.$1 - h.$1).sign != g.dir.$1) g.key('up');
      } else {
        g.key(to.$2 > h.$2 ? 'down' : 'up');
        if (g.dir.$2 != 0 && (to.$2 - h.$2).sign != g.dir.$2) g.key('left');
      }
      g.tick(1 / 60);
    }
    expect(g.solved, 1);
    expect(g.word, isNot(first));
  });

  test('tower: a floor on top is kept whole, one in the air is lost', () {
    final g = TowerMini(1, ctx(9));
    for (var i = 0; i < 3; i++) {
      while ((g.x - g.floors.last.x).abs() > 5) {
        g.tick(1 / 240);
      }
      g.key(' ');
    }
    expect(g.score, 96);
    expect(g.floors.length, 4);
    expect(g.width, 200);
    g.key(' '); // at the edge, over nothing
    expect(g.score, 76);
    expect(g.floors.length, 1);
  });

  test('pairs: every card has just one twin, and sums match answers', () {
    for (final age in [9, 13]) {
      final g = PairsMini(4, ctx(age));
      for (var board = 0; board < 6; board++) {
        for (var i = 0; i < 12; i++) {
          if (g.found.contains(i)) continue;
          final twins = [
            for (var j = 0; j < 12; j++)
              if (j != i && g.cards[j].pair == g.cards[i].pair) j
          ];
          expect(twins.length, 1);
          g.cursor = i;
          g.key(' ');
          g.cursor = twins.single;
          g.key(' ');
          expect(g.found, containsAll([i, twins.single]));
        }
        expect(g.found.length, 12);
        run(g, 1);
        expect(g.boards, board + 1);
      }
    }
  });

  test('gap: the lost letters bring the word back', () {
    for (final age in [9, 13]) {
      final g = GapMini(6, ctx(age));
      for (var i = 0; i < 40; i++) {
        final before = g.score;
        while (g.hole >= 0) {
          g.key(g.word[g.hole]);
        }
        expect(g.score, greaterThan(before), reason: g.word);
        run(g, .6);
      }
    }
  });

  test('dance: on time scores, out of time does not', () {
    const lanes = ['left', 'down', 'up', 'right'];
    for (final age in [9, 13]) {
      final g = DanceMini(6, ctx(age));
      g.key('left');
      expect(g.score, 0);
      for (var i = 0; i < 60 * 150; i++) {
        g.tick(1 / 60);
        while (g.notes.isNotEmpty && g.notes.first.t <= g.clock) {
          g.key(lanes[g.notes.first.lane]);
        }
      }
      expect(g.streak, greaterThan(100));
      // Comparable with the other games: 15 to 30 points a second.
      expect(g.score / 150, inInclusiveRange(13, 32));
    }
  });

  testWidgets('pictures of every game', (t) async {
    for (final f in {
      'Lilita': 'LilitaOne-Regular',
      'Rubik': 'Rubik-ExtraBold'
    }.entries) {
      final bytes = File('assets/fonts/${f.value}.ttf').readAsBytesSync();
      await (FontLoader(f.key)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
    for (final age in [9, 13]) {
      for (final id in minis.keys) {
        final g = makeMini(id, age * 3, ctx(age));
        run(g, id == 'dance' || !extraMinis.containsKey(id) ? 3.6 : .9);
        if (g is TowerMini) {
          for (var i = 0; i < 6; i++) {
            while ((g.x - g.floors.last.x).abs() > 9) {
              g.tick(1 / 240);
            }
            g.key(' ');
          }
          run(g, .6);
        }
        if (g is PairsMini) {
          for (var i = 0; i < 4; i++) {
            g.cursor = i;
            g.key(' ');
          }
        }
        await shoot(t, g, '$id$age');
      }
    }
    final g = CountMini(3, ctx(9));
    run(g, 8);
    await shoot(t, g, 'count_ask');
  }, skip: shots == null);
}
