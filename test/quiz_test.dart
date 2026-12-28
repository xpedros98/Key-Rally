import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart' show tr;
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/quiz_bank.dart';

void main() {
  test('hundreds of questions, in every language and level, all well made', () {
    for (final lang in ['ca', 'es', 'en']) {
      for (final older in [false, true]) {
        final bank = QuizBank(math.Random(3), lang: lang, older: older);
        final topics = <String>{}, seen = <String>{};
        for (var i = 0; i < 600; i++) {
          final q = bank.next();
          final why = '$lang ${older ? 13 : 9}: ${q.question} ${q.options}';
          topics.add(q.topic);
          seen.add(q.question);
          expect(q.question.trim(), isNotEmpty, reason: why);
          expect(q.question.contains('{}'), isFalse, reason: why);
          expect(q.options.length, inInclusiveRange(2, 4), reason: why);
          expect(q.options.toSet().length, q.options.length, reason: why);
          expect(q.options.every((o) => o.trim().isNotEmpty), isTrue,
              reason: why);
          expect(q.right, inInclusiveRange(0, q.options.length - 1),
              reason: why);
          expect(quizTopics.containsKey(q.topic), isTrue, reason: why);
          final picture = q.picture;
          if (picture != null) {
            final rec = ui.PictureRecorder();
            picture(Canvas(rec), const Rect.fromLTWH(0, 0, 220, 112));
            rec.endRecording();
          }
        }
        // English has no "English" lessons; the rest have every topic.
        expect(topics.length, lang == 'en' ? 8 : 9, reason: '$lang $topics');
        expect(seen.length, greaterThan(150), reason: '$lang $older');
      }
    }
  });

  test('the same question is not asked twice in a row of sixty', () {
    final bank = QuizBank(math.Random(8), lang: 'ca', older: false);
    final asked = <String>[];
    for (var i = 0; i < 60; i++) {
      final q = bank.next();
      asked.add('${q.question}|${q.options[q.right]}');
    }
    expect(asked.toSet().length, greaterThan(56));
  });

  test('the older class gets harder questions than the younger', () {
    int big(bool older) {
      final bank = QuizBank(math.Random(5), lang: 'ca', older: older);
      var n = 0;
      for (var i = 0; i < 400; i++) {
        final q = bank.next();
        if (q.topic != 'maths') continue;
        final m = RegExp(r'\d+').allMatches(q.question);
        if (m.any((x) => int.parse(x[0]!) > 20)) n++;
      }
      return n;
    }

    expect(big(true), greaterThan(big(false) * 1.5));
  });

  test('a right answer scores, faster scores more, and a streak adds up', () {
    final q = QuizMini(4, MiniCtx());
    q.key('${q.right + 1}');
    final first = q.score;
    expect(first, 100);
    q.tick(1.1);
    q.tick(6); // thinking for half the time
    q.key('${q.right + 1}');
    expect(q.score - first, 40 + 30 + 10);
    expect(q.streak, 2);
    q.tick(1.1);
    q.key('${(q.right + 1) % q.options.length + 1}'); // wrong
    expect(q.streak, 0);
    expect(q.score, first + 80);
  });

  testWidgets('pictures of the questions', (t) async {
    final shots = Platform.environment['MINI_SHOTS'];
    if (shots == null) return;
    for (final f in {'Lilita': 'LilitaOne-Regular', 'Rubik': 'Rubik-ExtraBold'}
        .entries) {
      final bytes = File('assets/fonts/${f.value}.ttf').readAsBytesSync();
      await t.runAsync(() => (FontLoader(f.key)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load());
    }
    final got = <String>{};
    for (var seed = 0; seed < 60 && got.length < 14; seed++) {
      final older = seed.isOdd;
      final g = QuizMini(seed,
          MiniCtx(lang: 'ca', age: older ? 13 : 9, t: (k) => tr('ca', k)));
      for (var i = 0; i < 14; i++) {
        final kind = '${g.item.topic}${g.item.picture == null ? '' : 'P'}'
            '${g.options.length}${g.item.wide ? 'W' : ''}'
            '${g.question.length > 44 ? 'L' : ''}';
        if (got.add(kind)) {
          g.tick(2.5);
          final rec = ui.PictureRecorder();
          g.paint(Canvas(rec), const Size(960, 540));
          final pic = rec.endRecording();
          await t.runAsync(() async {
            final img = await pic.toImage(960, 540);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$shots/quiz_${got.length.toString().padLeft(2, '0')}_$kind.png')
                .writeAsBytesSync(data!.buffer.asUint8List());
          });
        }
        g.key('${g.right + 1}');
        g.tick(1.2);
      }
    }
  });
}
