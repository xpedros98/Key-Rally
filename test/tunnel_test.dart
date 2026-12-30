import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_tunnel.dart';
import 'package:joc_rally/painter.dart';

/// Set to a folder to get a picture of some of it.
final shots = Platform.environment['MINI_SHOTS'];

void main() {
  /// Goes the short way to the nearest lane that the next row leaves free,
  /// pressing five times a second at most, like anyone would.
  void Function() player(TunnelMini g) {
    var last = -1.0;
    return () {
      final next = g.rows.where((r) => !r.passed).firstOrNull;
      if (next == null || g.clock - last < .2) return;
      final shut = {for (final h in next.hazards) ...h.lanes};
      for (var d = 0; d <= ring ~/ 2; d++) {
        for (final k in [1, -1]) {
          if (shut.contains((g.lane + d * k) % ring)) continue;
          if (d > 0) {
            g.key(k > 0 ? 'right' : 'left');
            last = g.clock;
          }
          return;
        }
      }
      fail('a row with no way through');
    };
  }

  test('tunnel: played well nobody crashes; staying put does not pay', () {
    for (final age in [9, 13]) {
      for (var seed = 0; seed < 12; seed++) {
        final g = TunnelMini(seed, MiniCtx(age: age));
        final idle = TunnelMini(seed, MiniCtx(age: age));
        final play = player(g);
        var crashes = 0, idleCrashes = 0;
        for (var i = 0; i < 90 * 50; i++) {
          play();
          var was = g.clean;
          g.tick(.02);
          if (g.clean < was) crashes++;
          was = idle.clean;
          idle.tick(.02);
          if (idle.clean < was) idleCrashes++;
        }
        expect(crashes, lessThanOrEqualTo(age == 9 ? 1 : 3),
            reason: '$age $seed');
        expect(idleCrashes, greaterThan(8));
        expect(g.score, greaterThan(idle.score * 2));
      }
    }
  });

  test('tunnel: the lanes go all the way round', () {
    final g = TunnelMini(1, MiniCtx());
    for (var i = 0; i < ring; i++) {
      g.key('left');
    }
    expect(g.lane, -ring);
    expect(g.show, 0);
    g.key('left');
    expect(g.show, ring - 1);
  });

  testWidgets('tunnel: pictures', (tester) async {
    for (final age in [9, 13]) {
      final g = TunnelMini(
          3,
          MiniCtx(
              age: age,
              rivals: () => [
                    (
                      id: 'a',
                      name: 'Ada',
                      look: lookOf('owl'),
                      team: 1,
                      ahead: 4,
                      show: 3
                    )
                  ]));
      final play = player(g);
      for (var n = 0; n < 6; n++) {
        for (var i = 0; i < (n == 0 ? 2 : 14.3) * 50; i++) {
          if (n < 5) play();
          g.tick(.02);
        }
        await tester.runAsync(() async {
          final rec = ui.PictureRecorder();
          g.paint(Canvas(rec), const Size(1000, 495));
          final pic = rec.endRecording();
          if (shots != null) {
            final img = await pic.toImage(1000, 495);
            final d = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$shots/tunnel_${age}_$n.png')
                .writeAsBytesSync(d!.buffer.asUint8List());
          }
          pic.dispose();
        });
      }
    }
  });
}
