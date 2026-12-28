import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/settings.dart';
import 'package:joc_rally/space.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('the dinosaur runs, and a rock left alone ends the run', () {
    final d = DinoRun(random: math.Random(1));
    while (!d.down) {
      d.tick(1 / 60);
      expect(d.clock, lessThan(30));
    }
    expect(d.best, d.score);
    expect(d.best, greaterThan(0));
  });

  test('jumping in time clears the rocks; a second jump works in the air', () {
    final d = DinoRun(random: math.Random(1));
    for (var i = 0; i < 60 * 25 && !d.down; i++) {
      // Jump when a rock on the ground is close; stay down for comets.
      final near = d.hurdles.any((h) =>
          h.fly == 0 && h.x > DinoRun.me && h.x - DinoRun.me < d.speed * .2);
      if (near && d.y == 0) d.jump();
      d.tick(1 / 60);
    }
    expect(d.down, isFalse);
    expect(d.score, greaterThan(300));

    final e = DinoRun()..jump();
    e.tick(.2);
    final first = e.vy;
    e.jump();
    expect(e.vy, greaterThan(first));
    expect(e.jumps, 2);
    e.jump(); // no third one
    expect(e.jumps, 2);
  });

  test('after a crash, space starts a new run and the record stays', () {
    final d = DinoRun(random: math.Random(2));
    while (!d.down) {
      d.tick(1 / 60);
    }
    final best = d.best;
    d.jump(); // too soon: still tumbling
    expect(d.down, isTrue);
    for (var i = 0; i < 40; i++) {
      d.tick(1 / 60);
    }
    d.jump();
    expect(d.down, isFalse);
    expect(d.score, 0);
    expect(d.best, best);
  });

  test('the galaxy and the dinosaur draw at any size', () {
    final d = DinoRun(random: math.Random(3));
    for (final size in const [
      Size(1280, 720),
      Size(360, 640),
      Size(900, 200)
    ]) {
      for (var t = 0.0; t < 12; t += 1.7) {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec);
        paintGalaxy(c, size, t);
        d
          ..tick(.3)
          ..paint(c, size, hint: 'a', again: 'b', record: 'c');
        rec.endRecording();
      }
    }
  });

  testWidgets('in the waiting room the space bar makes the dinosaur jump',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final hub = LocalHub();
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: PartyApp(
            settings: Settings()..name = 'Laia',
            newLink: hub.link,
            pid: 'me',
            pin: '')));
    await _shot(tester, key, 'galaxy_join');
    expect(find.byKey(const Key('dino')), findsNothing);
    await tester.tap(find.byKey(const Key('enter')));
    await tester.pump();
    expect(find.byKey(const Key('dino')), findsOneWidget);
    final painter = tester
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const Key('dino')),
            matching: find.byType(CustomPaint)))
        .painter as DinoPainter;
    final dino = painter.run;
    await tester.pump(const Duration(milliseconds: 100));
    expect(dino.travelled, greaterThan(0));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 50));
    expect(dino.y, greaterThan(0));
    await _shot(tester, key, 'galaxy_waiting');

    // Once the teacher starts, the dinosaur stops taking the keys.
    final host = PartyHost(hub.link(), random: math.Random(1));
    await host.open();
    host.next();
    await tester.pump();
    expect(find.byKey(const Key('dino')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}

/// Saves a picture of the page when SHOTS names a folder; otherwise nothing.
Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await tester.runAsync(() async {
    for (final (family, files) in [
      ('Lilita', ['LilitaOne-Regular.ttf']),
      ('Rubik', ['Rubik-Regular.ttf', 'Rubik-SemiBold.ttf'])
    ]) {
      final l = FontLoader(family);
      for (final f in files) {
        l.addFont(Future.value(
            ByteData.view(File('assets/fonts/$f').readAsBytesSync().buffer)));
      }
      await l.load();
    }
  });
  await tester.pump();
  await tester.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage();
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}
