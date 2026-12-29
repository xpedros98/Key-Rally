import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:math' as math;

import 'package:joc_rally/group.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_group.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/settings.dart';
import 'package:joc_rally/tryout.dart';
import 'package:shared_preferences/shared_preferences.dart';

void paint(MiniGame g) {
  final rec = ui.PictureRecorder();
  g.paint(Canvas(rec), const Size(1000, 600));
  rec.endRecording().dispose();
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('games played alone get no company, the others enough of it', () {
    expect(cpuCount('maths'), 0);
    expect(cpuCount('blocks'), 0);
    for (final e in minPlayers.entries) {
      expect(cpuCount(e.key) + 1, greaterThanOrEqualTo(e.value),
          reason: e.key);
    }
    for (final g in groupRules.keys) {
      expect(cpuCount(g), greaterThan(0), reason: g);
    }
  });

  test('every minigame can be tried from start to finish', () async {
    for (final g in minis.keys) {
      for (final age in [9, 13]) {
        final run = Tryout(g, random: math.Random(7));
        await run.open(name: 'Teacher', look: 'fox', age: age);
        await Future<void>.value();
        expect(run.host.state.phase, Phase.play, reason: g);
        expect(run.host.state.game, g);
        expect(run.me.mini, isNotNull, reason: g);
        expect(run.cpus.length, cpuCount(g));
        var frames = 0;
        while (!run.over && frames < 20 * 700) {
          run.tick(.05);
          if (frames++ % 40 == 0) {
            paint(run.me.mini!);
            await Future<void>.value();
          }
        }
        expect(run.over, isTrue, reason: g);
        // Nothing goes on by itself afterwards: the results stay.
        for (var i = 0; i < 20 * 30; i++) {
          run.tick(.05);
        }
        expect(run.host.state.phase, Phase.results, reason: g);
        paint(run.me.mini!);
        await run.close();
      }
    }
  });

  test('the computer plays the games played together', () async {
    for (final g in ['bomb', 'tug', 'sea', 'race', 'course']) {
      final run = Tryout(g, random: math.Random(3));
      await run.open(name: 'Teacher', look: 'fox');
      for (var i = 0; i < 20 * 60; i++) {
        run.tick(.05);
        if (i % 20 == 0) await Future<void>.value();
      }
      expect(run.cpus.first.mini, isA<GroupMini>(), reason: g);
      final pts = [
        for (final m in run.host.state.members.values)
          if (m.id != 'me') m.pts
      ];
      expect(pts.any((p) => p > 0), isTrue, reason: '$g $pts');
      await run.close();
    }
  });

  testWidgets('the teacher goes from one minigame to the next and leaves',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = Settings()..name = 'Teacher';
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => TryScreen(
                                  settings: settings,
                                  games: const ['maths', 'sea', 'blocks']))),
                      child: const Text('go')),
                ))));
    await tester.tap(find.text('go'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    String title() =>
        tester.widget<Text>(find.byKey(const Key('trytitle'))).data!;
    expect(title(), startsWith('1/3'));
    await tester.tap(find.byKey(const Key('trynext')));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(title(), startsWith('2/3'));
    expect(find.textContaining('3'), findsWidgets);
    await tester.tap(find.byKey(const Key('tryprev')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(title(), startsWith('1/3'));
    await tester.tap(find.byKey(const Key('tryage-13')));
    await tester.tap(find.byKey(const Key('try-blocks')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(title(), startsWith('3/3'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('tryend')));
    await tester.pumpAndSettle();
    expect(find.byType(TryScreen), findsNothing);
    expect(find.text('go'), findsOneWidget);
  });
}
