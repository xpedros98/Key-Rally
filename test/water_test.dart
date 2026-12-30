import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_water.dart';

/// Set to a folder to get a picture of some of it.
final shots = Platform.environment['MINI_SHOTS'];

void main() {
  void run(WaterMini g, double seconds) {
    for (var i = 0; i < seconds * 50; i++) {
      g.tick(.02);
    }
  }

  void line(WaterMini g, Offset a, Offset b, {bool letGo = true}) {
    g.pointer('down', a);
    for (var i = 1; i <= 20; i++) {
      g.pointer('move', Offset.lerp(a, b, i / 20)!);
    }
    if (letGo) g.pointer('up', b);
  }

  test('water: it comes out when the pencil is let go of', () {
    final g = WaterMini(1, MiniCtx());
    run(g, 20);
    expect(g.poured, 0);
    line(g, const Offset(300, 250), const Offset(420, 300), letGo: false);
    run(g, 3);
    expect(g.poured, 0);
    g.pointer('up', const Offset(420, 300));
    run(g, 1);
    expect(g.poured, greaterThan(0));
  });

  test('water: starting again, or losing it all, leaves the level as it was',
      () {
    final g = WaterMini(4, MiniCtx())..level = 3;
    run(g, .1);
    final before = (
      g.sx,
      g.tx,
      '${g.rocks}',
      g.bars.map((b) => b.mid).toList().toString()
    );
    line(g, const Offset(20, 390), const Offset(90, 390));
    run(g, 1);
    g.key('r');
    expect(g.strokes, isEmpty);
    expect(g.ink, 0);
    run(g, 1);
    expect(g.poured, 0);
    // No guide at all where the water is: it is lost.
    g.key(' ');
    for (var i = 0; i < 1000 && g.misses == 0; i++) {
      g.tick(.02);
    }
    expect(g.misses, 1);
    run(g, 4);
    expect(g.level, 3);
    expect(g.released, isFalse);
    expect((
      g.sx,
      g.tx,
      '${g.rocks}',
      g.bars.map((b) => b.mid).toList().toString()
    ), before);
  });

  testWidgets('water: pictures, and the button', (tester) async {
    for (final f in ['LilitaOne-Regular:Lilita', 'Rubik-ExtraBold:Rubik']) {
      final l = FontLoader(f.split(':')[1])
        ..addFont(Future.value(ByteData.view(
            File('assets/fonts/${f.split(':')[0]}.ttf')
                .readAsBytesSync()
                .buffer)));
      await l.load();
    }
    for (final (n, width) in [(0, 1000.0), (2, 880.0)]) {
      final g = WaterMini(7 + n, MiniCtx())..level = n;
      Future<void> shoot(String name) => tester.runAsync(() async {
            final rec = ui.PictureRecorder();
            g.paint(Canvas(rec), Size(width, 450));
            final pic = rec.endRecording();
            if (shots != null) {
              final img = await pic.toImage(width.round(), 450);
              final d = await img.toByteData(format: ui.ImageByteFormat.png);
              File('$shots/water_${n}_$name.png')
                  .writeAsBytesSync(d!.buffer.asUint8List());
            }
            pic.dispose();
          });
      await shoot('x');
      run(g, .1);
      await shoot('a');
      line(g, Offset(g.sx - g.dir * 30, 130), Offset(g.tx, 330));
      run(g, 1.6);
      await shoot('b');
      expect(g.poured, greaterThan(0));
      g.pointer('down', Offset(g.dir > 0 ? width - 135 : 135, 31));
      expect(g.poured, 0);
      expect(g.strokes, isEmpty);
    }
  });
}
