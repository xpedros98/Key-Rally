import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/board.dart';
import 'package:joc_rally/painter.dart';
import 'package:joc_rally/party.dart';

void main() {
  test('each team has its own piece', () {
    expect(teamPieces.toSet().length, 2);
    for (final p in teamPieces) {
      expect(allLooks, contains(p));
    }
  });

  // BOARD_SHOTS=some/folder keeps the pictures, to look at.
  final out = Platform.environment['BOARD_SHOTS'];
  testWidgets('the board paints with the pieces anywhere', (tester) async {
    await tester.runAsync(() async {
      for (final (name, from, to, move) in [
        ('start', [0, 0], [0, 0], 1.0),
        ('shared', [10, 8], [14, 14], 1.0),
        ('walking', [7, 22], [12, 27], .5),
        ('end', [44, 46], [49, 49], 1.0),
      ]) {
        final s = PartyState()
          ..from = from
          ..pos = to;
        final rec = ui.PictureRecorder();
        BoardPainter(s, move, .3, start: 'INICI', end: 'FINAL')
            .paint(Canvas(rec), const Size(1000, 560));
        final img = await rec.endRecording().toImage(1000, 560);
        if (out != null) {
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/board_$name.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
        img.dispose();
      }
    });
  });
}
