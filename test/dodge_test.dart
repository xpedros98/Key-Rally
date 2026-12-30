import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';

/// Set to a folder to get a picture of the bales in it.
final shots = Platform.environment['MINI_SHOTS'];

void main() {
  /// A game with a bale across the lane of the player.
  DodgeMini withBale() {
    final g = DodgeMini(1, MiniCtx())..straw = 1;
    g.key('up');
    return g;
  }

  /// Runs [g] with nothing else coming down.
  void run(DodgeMini g, double seconds, {bool Function()? until}) {
    for (var i = 0; i < seconds * 60; i++) {
      g.things.removeWhere((t) => t.y < 0);
      g.tick(1 / 60);
      if (until != null && until()) return;
    }
  }

  void send(DodgeMini g, Falls what) =>
      g.things.add((lane: g.lane, y: 100, what: what));

  test('two shots to start with, and a bale goes across the lane', () {
    final g = withBale();
    expect(g.quiver, 2);
    expect(g.straw, 0);
    expect(g.bales.keys, [g.lane]);
    run(g, 3);
    expect(g.bales[g.lane]!.life, Bale.whole); // nothing burns by itself
  });

  test('a bale stops a fire and burns for four seconds', () {
    final g = withBale();
    send(g, Falls.fire);
    run(g, 2, until: () => g.bales[g.lane]!.flames == 1);
    expect(g.things.where((t) => t.y > 0), isEmpty);
    run(g, 3.8);
    expect(g.bales, isNotEmpty);
    expect(g.hurt, 0);
    run(g, .4);
    expect(g.bales, isEmpty);
  });

  test('water puts out one flame: shot at it or fallen on it', () {
    for (final shot in [true, false]) {
      final g = withBale();
      send(g, Falls.fire);
      run(g, 2, until: () => g.bales[g.lane]!.flames == 1);
      run(g, 1);
      shot ? g.key(' ') : send(g, Falls.water);
      run(g, 1);
      final b = g.bales[g.lane]!;
      expect(b.flames, 0);
      expect(b.life, inExclusiveRange(1.5, 3.1));
      final left = b.life;
      run(g, 2);
      expect(b.life, left);
      // With two flames, one lot of water is not enough.
      b.flames = 2;
      send(g, Falls.water);
      run(g, 2, until: () => b.flames < 2);
      expect(b.flames, 1);
    }
  });

  testWidgets('a picture of the bales', (tester) async {
    final g = withBale()
      ..quiver = 3
      ..straw = 1;
    g.tick(.01);
    g.bales[0] = Bale(-1)
      ..flames = 2
      ..life = 1.6;
    g.bales[g.lane]!
      ..flames = 1
      ..life = 3;
    for (final (i, what) in Falls.values.indexed) {
      g.things.add((lane: i * 2 % 5, y: 90, what: what));
    }
    g.things.add((lane: 3, y: 150, what: Falls.straw));
    for (var i = 0; i < 12; i++) {
      g.tick(1 / 60);
    }
    await tester.runAsync(() async {
      final rec = ui.PictureRecorder();
      g.paint(Canvas(rec), const Size(1100, 495));
      final pic = rec.endRecording();
      if (shots != null) {
        final img = await pic.toImage(1100, 495);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$shots/dodge.png').writeAsBytesSync(d!.buffer.asUint8List());
      }
      pic.dispose();
    });
  });
}
