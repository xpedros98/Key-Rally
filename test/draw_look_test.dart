import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames_group.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/tryout.dart';

Future<void> shot(DrawMini m, String name,
    [Size size = const Size(1100, 495)]) async {
  final rec = ui.PictureRecorder();
  m.paint(Canvas(rec), size);
  final pic = rec.endRecording();
  if (Platform.environment['SHOTS'] == '1') {
    final img = await pic.toImage(size.width.round(), size.height.round());
    final d = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/draw_$name.png').writeAsBytesSync(d!.buffer.asUint8List());
  }
  pic.dispose();
}

void main() {
  testWidgets('draw: each turn says who draws and who guesses', (tester) async {
    for (final f in ['LilitaOne-Regular:Lilita', 'Rubik-Regular:Rubik']) {
      final l = FontLoader(f.split(':')[1]);
      l.addFont(Future.value(ByteData.view(
          File('assets/fonts/${f.split(':')[0]}.ttf')
              .readAsBytesSync()
              .buffer)));
      await l.load();
    }
    await tester.runAsync(() async {
      final run = Tryout('draw', random: math.Random(2));
      await run.open(name: 'Mestre', look: 'fox');
      Future<void> go(double s) async {
        for (var i = 0; i < s * 20; i++) {
          run.tick(.05);
          if (i % 5 == 0) await Future<void>.value();
        }
      }

      await go(.5);
      final all =
          [run.me, ...run.cpus].map((p) => p.mini! as DrawMini).toList();
      final drawer = all.firstWhere((m) => m.drawing);
      final guesser = all
          .firstWhere((m) => !m.drawing && m.team == drawer.team && !m.shown);
      // The turn opens with the card, on both kinds of page.
      expect(drawer.intro, greaterThan(0));
      expect(guesser.intro, greaterThan(0));
      expect(guesser.artist?.id, drawer.me);
      await shot(drawer, 'intro_draw');
      await shot(guesser, 'intro_guess');
      await shot(guesser, 'intro_narrow', const Size(420, 450));
      // It goes away by itself...
      await go(DrawMini.introSeconds);
      expect(drawer.intro, 0);
      await shot(drawer, 'empty_draw');
      await shot(guesser, 'empty_guess');
      // ...and whoever tries the other one's job is told so.
      drawer.key('a');
      guesser.pointer('down', const Offset(500, 200));
      expect(guesser.typed, '');
      await shot(drawer, 'hint_draw');
      await shot(guesser, 'hint_guess');
      guesser.key('g');
      expect(guesser.typed, 'g');
      await go(6);
      await shot(drawer, 'draw');
      await shot(guesser, 'guess');
      // The next turn brings the card back, and a key puts it away.
      while (run.host.state.phase == Phase.play &&
          (all.first.number('n') == 0 || all.first.shown)) {
        await go(.5);
      }
      final next = all.firstWhere((m) => !m.drawing);
      expect(next.intro, greaterThan(0));
      next.key('x');
      expect(next.intro, 0);
      await run.close();
    });
  });
}
