import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/group.dart';
import 'package:joc_rally/minigames_group.dart';
import 'package:joc_rally/sea_art.dart';
import 'package:joc_rally/tryout.dart';

void paint(SeaMini m, [Size size = const Size(1100, 495)]) {
  final rec = ui.PictureRecorder();
  m.paint(Canvas(rec), size);
  rec.endRecording().dispose();
}

Future<(Tryout, SeaMini)> sea({int age = 9}) async {
  final run = Tryout('sea', random: math.Random(4));
  await run.open(name: 'Teacher', look: 'fox', age: age);
  run.tick(.05);
  await Future<void>.value();
  return (run, run.me.mini! as SeaMini);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the ships of a board are found whole, lying either way', () {
    for (final n in [8, 10]) {
      final s = Sea(
          n,
          n == 10 ? const [5, 4, 3, 3, 2, 2] : const [4, 3, 3, 2, 2],
          math.Random(n));
      final found = hullsIn(s.fleet, n, (ch) => ch == '1');
      expect(found.length, s.ships.length);
      for (final h in found) {
        final cells = [
          for (var i = 0; i < h.len; i++) h.at + i * (h.flat ? 1 : n)
        ];
        expect(
            s.ships.any((ship) =>
                ship.toSet().containsAll(cells) && ship.length == cells.length),
            isTrue);
      }
    }
    expect(hullsIn('short', 8, (ch) => true), isEmpty);
  });

  test('the game opens with the lesson, which ends by itself', () async {
    final (run, m) = await sea();
    expect(m.teach, isTrue);
    for (var i = 0; i < 20 * (SeaMini.lessonSeconds + .5); i++) {
      if (i % 4 == 0) paint(m); // every moment of it can be painted
      m.tick(.05);
    }
    expect(m.teach, isFalse);
    paint(m);
    paint(m, const Size(560, 450));
    await run.close();
  });

  test('a key ends the lesson and already counts', () async {
    final (run, m) = await sea();
    m.key('b');
    expect(m.teach, isFalse);
    expect(m.column, 1);
    m.key('3');
    expect(m.flying.keys, [2 * m.size + 1]);
    await run.close();
  });

  test('a click ends the lesson too, and every state can be painted', () async {
    for (final age in [9, 13]) {
      final (run, m) = await sea(age: age);
      m.pointer('down', const Offset(2, 2)); // nowhere on the board
      expect(m.teach, isFalse);
      for (var k = 0; k < 70; k++) {
        for (var i = 0; i < 34; i++) {
          run.tick(.05);
        }
        if (m.sum.isNotEmpty) m.answer.split('').forEach(m.key);
        m.fire((k * 7 + 3) % (m.size * m.size));
        await Future<void>.value();
        m.pointer('hover', Offset(150.0 + k * 3, 120.0 + k * 2));
        paint(m);
        if (k.isEven) m.key('c');
      }
      expect(m.score, greaterThan(0));
      await run.close();
    }
  });
}
