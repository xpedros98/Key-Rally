import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_wires.dart';

/// Set to a folder to get a picture of some boards in it.
final shots = Platform.environment['MINI_SHOTS'];

void main() {
  void run(WiresMini g, double seconds) {
    for (var i = 0; i < seconds * 30; i++) {
      g.tick(1 / 30);
    }
  }

  Future<void> shoot(WidgetTester tester, WiresMini g, String name) =>
      tester.runAsync(() async {
        final rec = ui.PictureRecorder();
        g.paint(Canvas(rec), const Size(1100, 495));
        final pic = rec.endRecording();
        if (shots != null) {
          final img = await pic.toImage(1100, 495);
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$shots/wires_$name.png')
              .writeAsBytesSync(d!.buffer.asUint8List());
        }
        pic.dispose();
      });

  testWidgets('wires: the example lights up and every board can be done',
      (tester) async {
    for (final f in ['LilitaOne-Regular:Lilita', 'Rubik-ExtraBold:Rubik']) {
      final l = FontLoader(f.split(':')[1])
        ..addFont(Future.value(ByteData.view(
            File('assets/fonts/${f.split(':')[0]}.ttf')
                .readAsBytesSync()
                .buffer)));
      await l.load();
    }
    for (final age in [9, 13]) {
      for (var seed = 0; seed < 25; seed++) {
        final g = WiresMini(seed, MiniCtx(age: age));
        final shot = seed == 3;
        run(g, 1.8);
        if (shot) await shoot(tester, g, '${age}_demo');
        run(g, 2.2);
        expect(g.cells.any((c) => c.lit), isTrue);
        expect(g.score, 0); // the example gives no points
        run(g, 1.5);
        expect(g.demo, isFalse);
        for (var level = 0; level < 9; level++) {
          expect(g.level, level);
          run(g, 1);
          expect(g.cells.any((c) => c.lit), isFalse);
          g.paint(Canvas(ui.PictureRecorder()), const Size(1100, 495));
          if (shot) await shoot(tester, g, '${age}_${level}a');
          final before = g.score;
          for (var i = 0; i < g.cells.length; i++) {
            final c = g.cells[i];
            if (c.goal == null) continue;
            final at = g.centre(i) * (495 / 450);
            if (c.part == Part.toggle) {
              g.touch('down', at);
              expect(c.closed, isTrue);
            }
            while (c.mask != c.goal) {
              g.touch('down', at);
            }
          }
          run(g, 2);
          expect(g.cells.where((c) => c.part == Part.bulb).every((c) => c.lit),
              isTrue);
          expect(g.score, greaterThanOrEqualTo(before + 35));
          if (shot) await shoot(tester, g, '${age}_${level}b');
          for (var i = 0; g.level == level && i < 120; i++) {
            g.tick(1 / 30);
          }
        }
      }
    }
  });
}
