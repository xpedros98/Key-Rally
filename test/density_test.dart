import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_density.dart';

/// Set to a folder to get a picture of some rounds in it.
final shots = Platform.environment['MINI_SHOTS'];

void main() {
  testWidgets('balance: more materials each round, decimals by age',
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
      final g = DensityMini(5, MiniCtx(age: age));
      final start = age == 13 ? 4 : 3;
      for (var round = 0; round < 8; round++) {
        final kinds = {for (final p in g.pieces) p.m}.length;
        expect(kinds, (start + round).clamp(0, 7));
        final tenths = g.pieces.any((p) => p.hg % 5 != 0);
        final halves = g.pieces.any((p) => p.hg % 10 != 0);
        expect(tenths, age == 13 && round >= 3);
        expect(halves, round >= (age == 13 ? 1 : 3));
        expect(g.answer.fold(0, (a, b) => a + b.hg), g.target);
        expect(g.target, inInclusiveRange(1, 160));
        for (final p in g.answer) {
          expect(g.solved, round);
          g.put(p);
        }
        expect(g.solved, round + 1);
        for (var i = 0; i < 60; i++) {
          g.tick(1 / 30);
        }
        await tester.runAsync(() async {
          final rec = ui.PictureRecorder();
          g.paint(Canvas(rec), const Size(1100, 495));
          final pic = rec.endRecording();
          if (shots != null) {
            final img = await pic.toImage(1100, 495);
            final d = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$shots/density_${age}_$round.png')
                .writeAsBytesSync(d!.buffer.asUint8List());
          }
          pic.dispose();
        });
        for (var i = 0; i < 90; i++) {
          g.tick(1 / 30);
        }
      }
    }
  });
}
