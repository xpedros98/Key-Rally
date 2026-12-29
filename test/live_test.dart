import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart' show tr;
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_live.dart';
import 'package:joc_rally/party.dart';

import 'group_test.dart' show courseBot, playing, pass;

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  test('the two games have their texts and a place among the rest', () {
    for (final id in liveMinis.keys) {
      expect(minis.containsKey(id), isTrue);
      for (final lang in ['ca', 'es', 'en']) {
        expect(tr(lang, 'm_$id'), isNot('m_$id'));
        expect(tr(lang, 'h_$id'), isNot('h_$id'));
      }
    }
    for (final lang in ['ca', 'es', 'en']) {
      expect(tr(lang, 'coursekeys'), isNot('coursekeys'));
      expect(tr(lang, 'rocketkey'), isNot('rocketkey'));
    }
  });

  test('nobody gets further than anyone could run', () {
    final party = PartyState();
    final m = party.members['a'] = Member('a');
    final g = CourseRules(1, party);
    g.move(m, {'x': 100000});
    expect(g.where['a'], lessThanOrEqualTo(34 * 6));
    final first = g.where['a']!;
    g.run(1);
    g.move(m, {'x': 100000});
    expect(g.where['a']! - first, lessThanOrEqualTo(34.5));
    g
      ..move(m, {'x': 'far'})
      ..move(m, {'x': double.nan})
      ..move(m, {'x': -5})
      ..move(m, {});
    expect(m.pts, (g.where['a']! * g.worth).round());
  });

  test('race: typing moves you, and the others see it', () async {
    final (host, pupils) = await playing('race', n: 4);
    final fast = pupils[0], slow = pupils[1];
    final r = math.Random(1);
    await pass(host, pupils, 20, (_) {
      if (r.nextDouble() < .2)
        fast.key((fast.mini! as RaceMini).game.currentLetter);
      if (r.nextDouble() < .03)
        slow.key((slow.mini! as RaceMini).game.currentLetter);
    });
    final a = fast.mini! as RaceMini, b = slow.mini! as RaceMini;
    expect(a.mine, greaterThan(b.mine + 20));
    expect(host.state.members[fast.id]!.pts,
        greaterThan(host.state.members[slow.id]!.pts));
    // The slow one sees the fast one ahead, about where it really is.
    expect(b.seen[fast.id]!.shown, closeTo(a.mine, 12));
    expect(b.order.first.$1, fast.id);
    expect(a.order.first.$1, fast.id);
    expect(b.game.others.length, 3);
  });

  test('course: the same for everyone, and it can be run clean', () async {
    final x = CourseMini(7, MiniCtx()), y = CourseMini(7, MiniCtx());
    for (var i = 0; i < 600; i++) {
      x.tick(.05);
      y.tick(.05);
      courseBot(x);
    }
    // The same obstacles in the same places, whoever runs.
    expect(
        [for (final t in x.things) '${t.z.round()}${t.kind.name}']
            .join()
            .isNotEmpty,
        isTrue);
    final ahead = x.things.where((t) => t.z > x.dist + 5).take(6);
    for (final t in ahead) {
      expect(
          y.things.any((o) => o.z == t.z && o.kind == t.kind) ||
              t.z > y.dist + 100,
          isTrue);
    }
    // Someone who plays well hardly ever trips; someone who does nothing
    // trips all the time, and gets less far.
    expect(x.hits, lessThan(4));
    expect(y.hits, greaterThan(4));
    expect(x.dist, greaterThan(y.dist + 20));
    expect(x.stars, greaterThanOrEqualTo(0));
  });

  test('course: every obstacle has a way past, for both ages', () {
    for (final age in [9, 13]) {
      for (var seed = 0; seed < 6; seed++) {
        final g = CourseMini(seed, MiniCtx(age: age));
        for (var i = 0; i < 20 * 90; i++) {
          g.tick(.05);
          courseBot(g);
        }
        // A whole minigame of it: the odd slip, no more.
        expect(g.hits, lessThan(8), reason: 'age $age seed $seed');
        expect(g.dist, greaterThan(700), reason: 'age $age seed $seed');
      }
    }
  });

  test('course: jump, duck and lanes do what they say', () {
    final g = CourseMini(1, MiniCtx());
    g
      ..key('left')
      ..key('left')
      ..key('left');
    expect(g.lane, 0);
    g
      ..key('right')
      ..key('right')
      ..key('right');
    expect(g.lane, 2);
    g.key(' ');
    g.tick(.2);
    expect(g.y, greaterThan(.5));
    g.key(' '); // no second jump in the air
    g.key('down'); // but down brings you to the ground at once
    g.tick(.2);
    expect(g.y, 0);
    expect(g.duck, greaterThan(0));
  });

  test('both draw on any screen, alone or in company', () async {
    for (final id in liveMinis.keys) {
      final (host, pupils) = await playing(id, n: id == 'race' ? 5 : 3);
      for (var i = 0; i < 6; i++) {
        await pass(host, pupils, 2, (_) {
          for (final p in pupils.skip(1)) {
            final m = p.mini;
            if (m is CourseMini) courseBot(m);
            if (m is RaceMini) m.key(m.game.currentLetter);
          }
        });
        for (final size in const [
          Size(960, 540),
          Size(400, 700),
          Size(1600, 300)
        ]) {
          final rec = ui.PictureRecorder();
          pupils.first.mini!.paint(Canvas(rec), size);
          rec.endRecording().dispose();
        }
      }
    }
  });
}

// (see blocks_test.dart for the falling blocks)
