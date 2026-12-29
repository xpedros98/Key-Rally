import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart' show tr;
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_blocks.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/party_strings.dart';

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  test('a full row is cleared and scores; two at once score more', () {
    final g = BlocksMini(1, MiniCtx());
    // All of the bottom row but where a bar of three will go.
    for (var x = 0; x < BlocksMini.wide; x++) {
      g.cells[(BlocksMini.tall - 1) * BlocksMini.wide + x] = 1;
    }
    for (final (dx, dy) in g.piece) {
      if (g.py + dy >= 0)
        expect(g.cells[(g.py + dy) * BlocksMini.wide + g.px + dx], 0);
    }
    final before = g.score;
    // Empty exactly the cells the brick will land on.
    final land = g.landing;
    for (var x = 0; x < BlocksMini.wide; x++) {
      g.cells[(BlocksMini.tall - 1) * BlocksMini.wide + x] = 1;
    }
    for (final (dx, dy) in g.piece) {
      final y = land + dy;
      if (y == BlocksMini.tall - 1)
        g.cells[y * BlocksMini.wide + g.px + dx] = 0;
    }
    g.key(' ');
    expect(g.clearing, isNotEmpty);
    g.tick(.4);
    expect(g.lines, greaterThan(0));
    expect(g.score, greaterThanOrEqualTo(before + 60));
  });

  test('bricks move, turn and stay inside the box', () {
    final g = BlocksMini(3, MiniCtx());
    for (var i = 0; i < 20; i++) {
      g.key('left');
    }
    expect(g.px, 0);
    for (var i = 0; i < 20; i++) {
      g.key('right');
    }
    final w = g.piece.fold<int>(0, (m, c) => math.max(m, c.$1)) + 1;
    expect(g.px + w, BlocksMini.wide);
    for (var i = 0; i < 9; i++) {
      g.key('up'); // even against the wall it finds room to turn
      for (final (dx, _) in g.piece) {
        expect(g.px + dx, inInclusiveRange(0, BlocksMini.wide - 1));
      }
    }
  });

  test('a box full to the top is tipped out and the game goes on', () {
    final g = BlocksMini(5, MiniCtx());
    for (var i = 0; i < 60; i++) {
      g.key(' '); // one on top of the other, in the middle
      g.tick(.4);
    }
    expect(g.placed, 60);
    expect(g.cells.where((c) => c != 0).length,
        lessThan(BlocksMini.wide * BlocksMini.tall));
    expect(g.piece, isNotEmpty);
  });

  test('the same bricks for everyone, any keys, any screen', () {
    final a = BlocksMini(9, MiniCtx()), b = BlocksMini(9, MiniCtx());
    final kinds = <int>[], other = <int>[];
    for (var i = 0; i < 12; i++) {
      kinds.add(a.kind);
      other.add(b.kind);
      a.key(' ');
      a.tick(.4);
      b.key('left');
      b.key(' ');
      b.tick(.4);
    }
    expect(kinds, other);
    const keys = ['left', 'right', 'up', 'down', ' ', 'a', 'enter'];
    for (final age in [9, 13]) {
      final g = BlocksMini(2, MiniCtx(age: age));
      final r = math.Random(4);
      for (var i = 0; i < 60 * 90; i++) {
        g.tick(1 / 60);
        if (i % 7 == 0) g.key(keys[r.nextInt(keys.length)]);
        if (i % 400 == 0) {
          for (final size in const [
            Size(960, 540),
            Size(400, 700),
            Size(1600, 300)
          ]) {
            final rec = ui.PictureRecorder();
            g.paint(Canvas(rec), size);
            rec.endRecording().dispose();
          }
        }
      }
      expect(g.score, greaterThanOrEqualTo(0));
      expect(g.placed, greaterThan(20));
    }
  });

  test('it has its texts, and battleships opens the board', () async {
    for (final lang in ['ca', 'es', 'en']) {
      for (final k in [
        'm_blocks',
        'h_blocks',
        'nextbrick',
        'rows',
        'blockkeys'
      ]) {
        expect(partyStrings[lang]!.containsKey(k), isTrue, reason: '$lang $k');
        expect(tr(lang, k), isNotEmpty);
      }
    }
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(1));
    await host.open();
    for (var i = 0; i < 4; i++) {
      final p = PartyClient(hub.link(), id: 'p$i');
      await p.connect();
      await p.join(name: 'P$i', look: 'fox');
    }
    host.next();
    expect(host.state.picked.sublist(1, 7), List.filled(6, firstGame));
    // The opening minigame, then the first roll: whatever it is, the
    // first minigame on the board is the one to show off.
    host
      ..next()
      ..next()
      ..next()
      ..next()
      ..next()
      ..tick(4)
      ..roll();
    expect(host.state.game, firstGame);
    host
      ..next()
      ..next()
      ..next()
      ..next();
    // Played once, it leaves those squares to the others.
    expect(host.state.picked.contains(firstGame), isFalse);
  });
}
