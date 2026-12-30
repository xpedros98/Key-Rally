import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/painter.dart';

/// Someone who jumps at whatever comes, planks too, without looking where
/// it will land.
void play(JumpMini g) {
  const me = 150.0;
  final reach = g.speed * .28;
  for (final t in g.things) {
    if (t.hit || t.x + t.w < me - 30) continue;
    final ahead = t.x - me;
    switch (t.kind) {
      case JumpKind.log:
      case JumpKind.stack:
        if (ahead < reach + 30 && ahead > 0) g.key(' ');
      case JumpKind.pond:
        // Over it in one jump, unless a plank goes across.
        final plank = g.things.any((p) =>
            p.kind == JumpKind.platform &&
            p.x <= t.x &&
            p.x + p.w >= t.x + t.w);
        if (!plank && ahead < 34 && ahead > -10) g.key(' ');
      case JumpKind.platform:
        if (ahead < g.speed * .5 && ahead > 0) g.key(' ');
      case JumpKind.bird:
        if (ahead < 130 && ahead > -40 && g.grounded) g.key('down');
      case JumpKind.star:
        break;
    }
  }
}

/// How long the rider can keep out of trouble from height [y] on something
/// solid, [t] seconds from now and up to [until], if every move is well
/// chosen; and the key that takes right now, if any. [duck] is how much
/// longer it stays down.
(double, String?) ahead(JumpMini g, double y, double duck, double t,
    double until, Map<(int, int, int), (double, String?)> known) {
  const me = 150.0, dt = .02;
  final here = ((t * 50).round(), y.round(), (duck * 50).round());
  if (known[here] case final it?) return it;
  var best = -1.0;
  String? first;
  for (final move in [null, if (g.ctx.older) 'down', ' ']) {
    var h = y, v = move == ' ' ? 560.0 : 0.0, at = t, end = until;
    var low = move == 'down' ? .6 : (move == ' ' ? 0.0 : duck);
    while (at < until) {
      at += dt;
      low = math.max(0, low - dt);
      double left(JumpThing o) =>
          o.x - (g.speed + (o.kind == JumpKind.bird ? o.fly : 0)) * at;
      var support = 0.0;
      for (final o in g.things) {
        if (o.kind == JumpKind.platform &&
            me > left(o) - 12 &&
            me < left(o) + o.w + 12 &&
            h >= o.up - 1 &&
            o.up > support) {
          support = o.up;
        }
      }
      v -= 1500 * dt;
      h += v * dt;
      if (h <= support) {
        h = support;
        v = 0;
      }
      final tall = low > 0 ? 41 : 73;
      final hit = g.things.any((o) {
        final x = left(o);
        if (o.hit || x >= me + 32 || x + o.w <= me - 32) return false;
        return switch (o.kind) {
          JumpKind.log ||
          JumpKind.stack =>
            o.up == 0 ? h < o.h - 7 : (h - o.up).abs() < 1,
          JumpKind.pond => h <= 0 && me > x + 12 && me < x + o.w - 12,
          JumpKind.bird => h < o.up + o.h / 2 + 1 && h + tall > o.up,
          _ => false,
        };
      });
      if (hit) {
        end = at;
        break;
      }
      if (v == 0 && at - t >= .1) {
        end = ahead(g, h, low, at, until, known).$1; // it can choose again
        break;
      }
    }
    if (end > best + .001) (best, first) = (end, move);
    if (best >= until) break;
  }
  return known[here] = (best, first);
}

/// Someone who plays well: looks at what is coming, and jumps or ducks when
/// not doing it would end badly.
void playWell(JumpMini g) {
  if (g.fall != JumpFall.none || !g.grounded) return;
  final move = ahead(g, g.y, g.duck, 0, 1.4, {}).$2;
  if (move != null) g.key(move);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the others ride along as ghosts, ahead or behind', () {
    var ahead = 40;
    final g = JumpMini(
        1,
        MiniCtx(
            rivals: () => [
                  (
                    id: 'a',
                    name: 'Ada',
                    look: lookOf('owl'),
                    team: 1,
                    ahead: ahead,
                    show: null
                  )
                ]));
    g.tick(.05);
    expect(g.ghosts.of('a')!.ahead, 40);
    ahead = -20;
    for (var i = 0; i < 200; i++) {
      g.tick(.05);
    }
    expect(g.ghosts.of('a')!.ahead, closeTo(-20, 1));
    final rec = ui.PictureRecorder();
    g.paint(Canvas(rec), const Size(900, 450)); // and they can be drawn
    rec.endRecording();
  });

  test('at 9 no water and no stacks; at 13 everything comes along', () {
    final young = JumpMini(1, MiniCtx()), old = JumpMini(1, MiniCtx(age: 13));
    final kinds = <JumpKind>{}, oldKinds = <JumpKind>{};
    for (var i = 0; i < 20 * 90; i++) {
      young.tick(.05);
      old.tick(.05);
      kinds.addAll(young.things.map((t) => t.kind));
      oldKinds.addAll(old.things.map((t) => t.kind));
    }
    // Logs, steps to climb with their stars, and a bird that flies high.
    expect(kinds, contains(JumpKind.log));
    expect(kinds, isNot(contains(JumpKind.pond)));
    expect(kinds, isNot(contains(JumpKind.stack)));
    expect(oldKinds, JumpKind.values.toSet());
  });

  test('coming down on a bird is a jump, not a fall', () {
    final g = JumpMini(1, MiniCtx())..tick(.01);
    g.things
      ..clear()
      ..add(JumpThing(JumpKind.bird, 140, 60, 30, up: 40, fly: 0));
    g
      ..y = 90
      ..vy = -100;
    final was = g.score;
    for (var i = 0; i < 20 && g.vy <= 0; i++) {
      g.tick(.01);
    }
    expect(g.vy, greaterThan(400));
    expect(g.fall, JumpFall.none);
    expect(g.score, greaterThanOrEqualTo(was + 15));
  });

  test('a fall takes its time, costs points and ends back on the wheels', () {
    final g = JumpMini(2, MiniCtx());
    while (g.fall == JumpFall.none) {
      g.tick(.02);
    }
    expect(g.fall, JumpFall.trip);
    for (var i = 0; i < 10; i++) {
      g.tick(.02);
    }
    final slow = g.pace;
    expect(slow, lessThan(g.speed));
    g.key(' '); // no jumping while down
    expect(g.vy, 0);
    var t = 0.0;
    while (g.fall != JumpFall.none) {
      g.tick(.02);
      t += .02;
    }
    expect(t, closeTo(JumpMini.fallSeconds - .2, .05));
    expect(g.pace, g.speed);
  });

  test('played well it can be done, at both levels', () {
    for (final age in [9, 13]) {
      var falls = 0, total = 0;
      for (var seed = 0; seed < 6; seed++) {
        final g = JumpMini(seed, MiniCtx(age: age));
        var was = JumpFall.none;
        for (var i = 0; i < 50 * 90; i++) {
          playWell(g);
          g.tick(.02);
          if (g.fall != JumpFall.none && was == JumpFall.none) falls++;
          was = g.fall;
        }
        total += g.score;
        expect(g.score, greaterThan(age == 13 ? 900 : 1200),
            reason: '$age $seed');
      }
      // ignore: avoid_print
      print('age $age: $falls falls, ${total ~/ 6} points');
      expect(falls, lessThan(6));
    }
  });

  test('a plank carries the rider over the pond under it', () {
    for (var seed = 0; seed < 40; seed++) {
      final g = JumpMini(seed, MiniCtx(age: 13));
      for (var i = 0; i < 50 * 60; i++) {
        play(g);
        g.tick(.02);
        if (g.support > 0 && g.grounded) {
          expect(g.y, g.support);
          return;
        }
      }
    }
    fail('never stood on a plank');
  });

  testWidgets('pictures', (tester) async {
    final l = FontLoader('Lilita')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/LilitaOne-Regular.ttf')
              .readAsBytesSync()
              .buffer)));
    await l.load();
    await tester.runAsync(() async {
      var n = 0;
      Future<void> shot(JumpMini g) async {
        final rec = ui.PictureRecorder();
        g.paint(Canvas(rec), const Size(1000, 450));
        final pic = rec.endRecording();
        if (Platform.environment['SHOTS'] == '1') {
          final img = await pic.toImage(1000, 450);
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('build/jump_${n++}.png')
              .writeAsBytesSync(d!.buffer.asUint8List());
        }
        pic.dispose();
      }

      // A fall, moment by moment.
      final g = JumpMini(2, MiniCtx());
      while (g.fall == JumpFall.none) {
        g.tick(.02);
      }
      for (var i = 0; i < 8; i++) {
        await shot(g);
        for (var k = 0; k < 8; k++) {
          g.tick(.02);
        }
      }
      // The older ones' path, played well and played by nobody.
      for (final hands in [true, false]) {
        final o = JumpMini(3, MiniCtx(age: 13));
        for (var i = 0; i < 50 * 40; i++) {
          if (hands) play(o);
          o.tick(.02);
          if (i % 250 == 249) await shot(o);
        }
      }
    });
  });
}
