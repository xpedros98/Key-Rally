import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/painter.dart';
import 'package:joc_rally/strings.dart';

Future<ui.Image> _render(int w, int h, void Function(Canvas c) paint) {
  final rec = ui.PictureRecorder();
  paint(Canvas(rec));
  return rec.endRecording().toImage(w, h);
}

void main() {
  test('every character has a name in every language', () {
    for (final lang in strings.keys) {
      for (final id in allLooks.keys) {
        expect(strings[lang]![id], isNotNull, reason: '$lang $id');
      }
    }
  });

  testWidgets('every character lines up, in every style and vehicle',
      (tester) async {
    await tester.runAsync(() async {
      for (final id in allLooks.keys) {
        for (final style in CharStyle.values) {
          for (final ride in vehicles) {
            // One pixel per unit; the wheels touch y = 200, x = 100.
            final img = await _render(
                200,
                220,
                (c) => drawRider(c, lookOf(id, null, ride), 100, 200, 1, 0, 0,
                    RideMood.normal,
                    style: style));
            final px = (await img.toByteData())!;
            bool solid(int x, int y) =>
                px.getUint8((y * 200 + x) * 4 + 3) > 200;
            final why = '$id $style $ride';
            // The head is solid on the shared eye line, and nothing is cut.
            for (var x = 72; x < 110; x++) {
              expect(solid(x, 72), isTrue, reason: '$why at $x');
            }
            var top = 0;
            while (
                ![for (var x = 0; x < 200; x++) solid(x, top)].contains(true)) {
              top++;
            }
            expect(top, inInclusiveRange(20, 62), reason: why);
            img.dispose();
          }
        }
      }
    });
  });

  // CHARACTERS_SHEET=some.png draws them all, to look at.
  final sheet = Platform.environment['CHARACTERS_SHEET'];
  testWidgets('sheet', (tester) async {
    await tester.runAsync(() async {
      const papers = [
        0xFF8A3B52,
        0xFFF3E3C3,
        0xFFF5E9CF,
        0xFFF6E3BC,
        0xFF8CCBEA
      ];
      final n = allLooks.length;
      final img = await _render(n * 120, 5 * 125 + 70, (c) {
        for (final s in CharStyle.values) {
          final y = s.index * 125.0;
          c.drawRect(Rect.fromLTWH(0, y, n * 120, 125),
              Paint()..color = Color(papers[s.index]));
          for (final (i, id) in allLooks.keys.indexed) {
            drawRider(c, lookOf(id, null, vehicles[i % 3]), 62.0 + i * 120,
                y + 118, .62, 0, .3, RideMood.normal,
                style: s);
          }
        }
        for (final (i, id) in allLooks.keys.indexed) {
          c.save();
          c.translate(i * 120 + 27, 634);
          FaceIcon(lookOf(id)).paint(c, const Size(66, 52));
          c.restore();
        }
      });
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File(sheet!).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }, skip: sheet == null);
}
