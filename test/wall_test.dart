import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames_blocks.dart';
import 'package:joc_rally/minigames_wall.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/tryout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a box takes bricks, lets them rest and sweeps full rows', () {
    final b = BrickBox(8, 6);
    final bar = brickCells(8, 0); // four in a row
    expect(b.rest(bar, 0, 0), 5);
    for (final (dx, dy) in bar) {
      b.cells[(5 + dy) * 8 + dx] = 1;
    }
    expect(b.rest(bar, 0, 5), 4); // on top of the other, not inside it
    expect(b.sweep(), 0);
    for (final (dx, dy) in bar) {
      b.cells[(5 + dy) * 8 + 4 + dx] = 2;
    }
    expect(b.sweep(), 1);
    expect(b.cells.every((c) => c == 0), isTrue);
    final again = BrickBox(8, 6)..unpack((b..cells[3] = 5).pack());
    expect(again.cells, b.cells);
    // Turned four times, a brick is itself again.
    for (var k = 0; k < BlocksMini.shapes.length; k++) {
      expect(brickCells(k, 4).toSet(), brickCells(k, 0).toSet());
    }
  });

  test('a team fills one box together, and a row is everybody\'s', () async {
    final run = Tryout('wall', random: math.Random(1));
    await run.open(name: 'Teacher', look: 'fox');
    final all = [run.me, ...run.cpus];
    for (var i = 0; i < 20 * 80; i++) {
      run.tick(.05);
      // The teacher plays like the others.
      if (i % 3 == 0) cpuPlay(run.me, math.Random(i));
      if (i % 10 == 0) await Future<void>.value();
    }
    final g = run.host.state.group!;
    final rows = (g['r'] as List).cast<int>();
    expect(rows[0] + rows[1], greaterThan(0), reason: '$rows');
    // Teammates see the very same box.
    for (final t in [0, 1]) {
      final boxes = [
        for (final p in all)
          if ((p.mini! as WallMini).team == t) (p.mini! as WallMini).box.pack()
      ];
      expect(boxes.toSet().length, 1);
    }
    // And they share the rows: nobody in a team that cleared one has
    // only the points of their own bricks.
    for (final m in run.host.state.members.values) {
      if (rows[m.team] > 0) expect(m.pts, greaterThan(40), reason: m.name);
    }
    await run.close();
  });

  test('what comes over the network cannot break the box', () async {
    final run = Tryout('wall', random: math.Random(2));
    await run.open(name: 'Teacher', look: 'fox');
    run.tick(.05);
    final link = run.hub.link();
    await link.connect('x', host: false);
    for (final m in <Map<String, dynamic>>[
      {'l': 'no', 'k': 1},
      {
        'l': [99, 0, 0, 0],
        'k': 1
      },
      {
        'l': [0, 0, 9999, -9999],
        'k': 2
      },
      {
        'l': [0, 0, double.nan, 0],
        'k': 3
      },
      {
        'p': [1, 2, 3]
      },
      {
        'p': [1, 2, 3, 'x']
      },
    ]) {
      await link.sendUp({
        'id': 'me',
        'round': run.host.state.round,
        'm': [m]
      });
    }
    run.tick(.5);
    expect(run.host.state.phase, Phase.play);
    await run.close();
  });

  testWidgets('pictures', (tester) async {
    for (final f in ['LilitaOne-Regular:Lilita', 'Rubik-Regular:Rubik']) {
      final l = FontLoader(f.split(':')[1]);
      l.addFont(Future.value(ByteData.view(
          File('assets/fonts/${f.split(':')[0]}.ttf')
              .readAsBytesSync()
              .buffer)));
      await l.load();
    }
    await tester.runAsync(() async {
      final run = Tryout('wall', random: math.Random(3));
      await run.open(name: 'Mestre', look: 'fox');
      for (var i = 0; i < 20 * 45; i++) {
        run.tick(.05);
        if (i % 4 == 0) cpuPlay(run.me, math.Random(i));
        if (i % 10 == 0) await Future<void>.value();
      }
      var n = 0;
      for (final size in const [Size(1100, 495), Size(420, 450)]) {
        final rec = ui.PictureRecorder();
        run.me.mini!.paint(Canvas(rec), size);
        final pic = rec.endRecording();
        if (Platform.environment['SHOTS'] == '1') {
          final img =
              await pic.toImage(size.width.round(), size.height.round());
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('build/wall_${n++}.png')
              .writeAsBytesSync(d!.buffer.asUint8List());
        }
        pic.dispose();
      }
      await run.close();
    });
  });
}
