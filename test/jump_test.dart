import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/painter.dart';

/// Someone who plays well: jumps what must be jumped, ducks under birds.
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

/// How long the rider can keep out of trouble from [y] and [vy], [t]
/// seconds from now, up to [until], if every jump is well chosen; and
/// whether that takes a jump right now. Only what comes at 9: logs, planks
/// and birds.
(double, bool) ahead(JumpMini g, double y, double vy, double t, double until) {
  const me = 150.0, dt = .02;
  var best = -1.0;
  var first = false;
  for (final jump in [false, true]) {
    var h = y, v = jump ? 560.0 : vy, at = t, end = until;
    while (at < until) {
      at += dt;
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
      final hit = g.things.any((o) =>
          !o.hit &&
          left(o) < me + 32 &&
          left(o) + o.w > me - 32 &&
          (o.kind == JumpKind.log && h < o.h - 7 ||
              o.kind == JumpKind.bird &&
                  h < o.up + o.h / 2 + 1 &&
                  h + 73 > o.up));
      if (hit) {
        end = at;
        break;
      }
      if (v == 0 && at - t >= .1) {
        end = ahead(g, h, v, at, until).$1; // down: it can choose again
        break;
      }
    }
    if (end > best + .001) (best, first) = (end, jump);
    if (best >= until) break;
  }
  return (best, first);
}

/// Someone of 9 who plays well: looks at what is coming, and jumps when
/// not jumping would end badly.
void playYoung(JumpMini g) {
  if (g.fall == JumpFall.none && g.grounded && ahead(g, g.y, 0, 0, 1.4).$2) {
    g.key(' ');
  }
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
    expect(g.ghosts['a'], 40);
    ahead = -20;
    for (var i = 0; i < 200; i++) {
      g.tick(.05);
    }
    expect(g.ghosts['a'], closeTo(-20, 1));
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
          age == 13 ? play(g) : playYoung(g);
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
      expect(falls, lessThan(age == 13 ? 40 : 6));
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
