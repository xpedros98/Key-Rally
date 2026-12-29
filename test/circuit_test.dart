import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_live.dart';
import 'package:joc_rally/tryout.dart';

bool crosses(Offset a, Offset b, Offset c, Offset d) {
  double side(Offset p, Offset q, Offset r) =>
      (q.dx - p.dx) * (r.dy - p.dy) - (q.dy - p.dy) * (r.dx - p.dx);
  return side(a, b, c) * side(a, b, d) < 0 && side(c, d, a) * side(c, d, b) < 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every circuit is a loop that never crosses itself', () {
    final seen = <String>{};
    for (var seed = 0; seed < 300; seed++) {
      final p = circuitShape(seed, points: 120);
      expect(
          p.every((q) => q.dx.abs() <= 1.0001 && q.dy.abs() <= 1.0001), isTrue);
      for (var i = 0; i < p.length; i++) {
        for (var j = i + 2; j < p.length; j++) {
          if (i == 0 && j == p.length - 1) continue;
          expect(
              crosses(p[i], p[(i + 1) % p.length], p[j], p[(j + 1) % p.length]),
              isFalse,
              reason: 'seed $seed');
        }
        // Never so close to the middle that the road would fold over.
        expect(p[i].distance, greaterThan(.3), reason: 'seed $seed');
      }
      seen.add(p.take(30).map((q) => q.dx.toStringAsFixed(2)).join());
    }
    expect(seen.length, greaterThan(290)); // a new one every time
    expect(circuitShape(5), circuitShape(5)); // and the same for everyone
  });

  test('a stretch has two or four keys that take turns', () {
    final r = math.Random(2);
    for (final older in [false, true]) {
      for (final lang in ['ca', 'es', 'en']) {
        for (final keys in fingerStages(older, lang)) {
          expect(keys.length, anyOf(2, 4));
          expect(keys.split('').toSet().length, keys.length);
          if (lang == 'en') expect(keys.contains('ñ'), isFalse);
          for (var n = 0; n < 20; n++) {
            final d = fingerDrill(r, keys);
            expect(d.length, RaceMini.stretch);
            expect(d.split('').toSet(), keys.split('').toSet());
            for (var i = 2; i < d.length; i++) {
              // Never the same key three times running.
              expect(d.substring(i - 2, i + 1).split('').toSet().length,
                  greaterThan(1));
              if (keys.length == 4) expect(d[i], isNot(d[i - 1]));
            }
          }
        }
        if (older) {
          expect(fingerStages(older, lang).every((k) => k.length == 4), isTrue);
        }
      }
    }
  });

  test('right keys drive, a wrong one spins, ten in a row push', () {
    final g = RaceMini(3, MiniCtx());
    expect(g.keys, 'fj');
    for (var i = 0; i < 9; i++) {
      g.key(g.currentLetter);
    }
    expect(g.pos, 9);
    g.key(g.currentLetter);
    expect(g.pos, 10 + RaceMini.push);
    final before = g.pos;
    g.key(g.currentLetter == 'f' ? 'j' : 'f');
    expect(g.pos, before);
    expect(g.streak, 0);
    g.key(g.currentLetter); // still spinning
    expect(g.pos, before);
    g.tick(RaceMini.spin + .05);
    g.key('left'); // not a letter: nothing happens
    expect(g.stall, 0);
    g.key(g.currentLetter);
    expect(g.pos, before + 1);
    // On and on: new stretches, new keys, laps.
    for (var i = 0; i < 190; i++) {
      g.key(g.currentLetter);
    }
    expect(g.laps, greaterThan(3));
    expect(g.keys, isNot('fj'));
    // Everyone with the same seed gets the same letters.
    final a = RaceMini(9, MiniCtx()), b = RaceMini(9, MiniCtx());
    for (var i = 0; i < 80; i++) {
      expect(a.currentLetter, b.currentLetter);
      a.key(a.currentLetter);
      b.key(b.currentLetter);
    }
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
      var n = 0;
      for (final age in [9, 13]) {
        final run = Tryout('race', random: math.Random(age));
        await run.open(name: 'Mestre', look: 'fox', age: age);
        final m = run.me.mini! as RaceMini;
        for (var i = 0; i < 20 * 14; i++) {
          run.tick(.05);
          if (i % 6 == 0) m.key(m.currentLetter);
          if (i % 20 == 0) await Future<void>.value();
        }
        if (age == 13) m.key('z');
        run.tick(.2);
        for (final size in const [Size(1100, 495), Size(560, 450)]) {
          final rec = ui.PictureRecorder();
          m.paint(Canvas(rec), size);
          final pic = rec.endRecording();
          if (Platform.environment['SHOTS'] == '1') {
            final img =
                await pic.toImage(size.width.round(), size.height.round());
            final d = await img.toByteData(format: ui.ImageByteFormat.png);
            File('build/race_${n++}.png')
                .writeAsBytesSync(d!.buffer.asUint8List());
          }
          pic.dispose();
        }
        await run.close();
      }
    });
  });
}
