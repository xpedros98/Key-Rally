import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/board.dart';
import 'package:joc_rally/board_scene.dart';
import 'package:joc_rally/painter.dart';
import 'package:joc_rally/party.dart';

void main() {
  test('each team has its own piece', () {
    expect(teamPieces.toSet().length, 2);
    for (final p in teamPieces) {
      expect(allLooks, contains(p));
    }
  });

  test('the stones keep their distance on any screen', () {
    for (final size in const [
      Size(1000, 560),
      Size(1260, 480),
      Size(1880, 860),
      Size(760, 700),
      Size(380, 560),
    ]) {
      final l = BoardLayout(size);
      expect(l.stones.length, boardSquares);
      for (var i = 0; i < boardSquares; i++) {
        final at = l.stones[i];
        expect((Offset.zero & size).deflate(l.step * .5).contains(at), isTrue,
            reason: '$size: stone $i is cut');
        for (var j = i + 1; j < boardSquares; j++) {
          expect((l.stones[j] - at).distance, greaterThan(l.step * .85),
              reason: '$size: stones $i and $j touch');
        }
      }
    }
  });

  // BOARD_SHOTS=some/folder keeps the pictures, to look at.
  final out = Platform.environment['BOARD_SHOTS'];
  testWidgets('the board paints with the pieces anywhere', (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('Lilita')
        ..addFont(Future.value(ByteData.view(
            File('assets/fonts/LilitaOne-Regular.ttf')
                .readAsBytesSync()
                .buffer)));
      await font.load();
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
            .paint(Canvas(rec), const Size(1240, 560));
        final img = await rec.endRecording().toImage(1240, 560);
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
