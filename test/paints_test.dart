import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_paints.dart';

/// Set to a folder to get a picture of some of it.
final shots = Platform.environment['MINI_SHOTS'];

void main() {
  test('paints: colours look different and every text is there', () {
    final names = recipes.keys.toList();
    for (final a in names) {
      expect(nameOf(recipes[a]!), a);
      for (final b in names) {
        if (a == b) continue;
        final x = mixOf(recipes[a]!), y = mixOf(recipes[b]!);
        final far = (x.r - y.r).abs() + (x.g - y.g).abs() + (x.b - y.b).abs();
        expect(far * 255, greaterThan(35), reason: '$a and $b');
      }
    }
    expect(sameMix([2, 2, 0, 0, 0], recipes['orange']!), isTrue);
    for (final s in paintsStrings.values) {
      expect(s.keys.toSet(), paintsStrings['ca']!.keys.toSet());
      expect(s.keys, containsAll(names));
    }
  });

  test('paints: a wrong mix says why', () {
    final g = PaintsMini(1, MiniCtx());
    expect(g.advice([1, 0, 0, 0, 0], 'orange'), contains('falta groc'));
    expect(g.advice([1, 1, 1, 0, 0], 'orange'), contains('sobra blau'));
    expect(
        g.advice([1, 0, 1, 0, 0], 'indigo'), contains('més blau que vermell'));
    expect(g.advice([2, 1, 0, 0, 0], 'orange'), contains('mateixa quantitat'));
  });

  testWidgets('paints: every picture can be painted', (tester) async {
    for (final f in ['LilitaOne-Regular:Lilita', 'Rubik-ExtraBold:Rubik']) {
      final l = FontLoader(f.split(':')[1])
        ..addFont(Future.value(ByteData.view(
            File('assets/fonts/${f.split(':')[0]}.ttf')
                .readAsBytesSync()
                .buffer)));
      await l.load();
    }
    for (final (age, width) in [(9, 1100.0), (13, 800.0)]) {
      for (var seed = 0; seed < 8; seed++) {
        final g = PaintsMini(seed, MiniCtx(age: age));
        void run(double s) {
          for (var i = 0; i < s * 30; i++) {
            g.tick(1 / 30);
          }
        }

        Future<void> shoot(String name) => tester.runAsync(() async {
              final rec = ui.PictureRecorder();
              g.paint(Canvas(rec), Size(width, 495));
              final pic = rec.endRecording();
              if (shots != null && seed == 1) {
                final img = await pic.toImage(width.round(), 495);
                final d = await img.toByteData(format: ui.ImageByteFormat.png);
                File('$shots/paints_${age}_$name.png')
                    .writeAsBytesSync(d!.buffer.asUint8List());
              }
              pic.dispose();
            });
        void click(Offset at) => g.touch('down', g.onSheet(at) * (495 / 450));

        await shoot('start');
        run(3.6);
        await shoot('demo');
        expect(g.patches[3].painted, isTrue);
        expect(g.score, 0); // the example gives no points
        run(2);
        expect(g.demo, isFalse);
        for (var level = 0; level < 6; level++) {
          expect(g.level, level);
          for (var i = 0; i < g.patches.length; i++) {
            final p = g.patches[i], need = recipes[p.want]!;
            if (i == 2) {
              // A wrong mix first, and then the glass.
              final before = g.score;
              for (final pot in [0, 0, 0, 1]) {
                click(g.potAt(pot));
              }
              click(g.tagAt(i));
              expect(p.painted, isFalse);
              expect(g.score, before);
              run(.6);
              await shoot('${level}a');
              click(g.glassAt);
              expect(g.drops, isEmpty);
            }
            for (var k = 0; k < need.length; k++) {
              for (var n = 0; n < need[k]; n++) {
                click(g.potAt(k));
              }
            }
            expect(g.mix, need);
            final before = g.score;
            click(g.tagAt(i));
            expect(p.painted, isTrue, reason: '${p.want}, part $i of $level');
            expect(g.score, greaterThan(before));
          }
          run(1.3);
          await shoot('${level}b');
          run(1.5);
        }
      }
    }
  });
}
