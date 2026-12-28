import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A room of [n], with the first minigame just over.
Future<(PartyHost, List<PartyClient>)> after(int n) async {
  final hub = LocalHub();
  final host = PartyHost(hub.link(), random: math.Random(2));
  await host.open();
  final pupils = <PartyClient>[];
  for (var i = 0; i < n; i++) {
    final p = PartyClient(hub.link(), id: 'p$i');
    await p.connect();
    await p.join(name: 'P$i', look: 'fox');
    pupils.add(p);
  }
  host
    ..next()
    ..next();
  round(host);
  return (host, pupils);
}

/// A minigame that ends at once, up to the first roll.
void round(PartyHost host) => host
  ..next()
  ..next()
  ..next()
  ..next();

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('only whoever has the turn rolls, and only once', () async {
    final (host, pupils) = await after(6);
    final s = host.state;
    expect(s.rolling, isTrue);
    expect(pupils.where((p) => p.canRoll).length, 1);
    for (final p in pupils.where((p) => !p.canRoll)) {
      p.roll();
      // Not even with a message made by hand.
      p.link.sendUp({'id': p.id, 'roll': 1, 'turn': 2});
    }
    expect(s.rolled, 0);
    final one = pupils.firstWhere((p) => p.canRoll);
    final team = s.members[one.id]!.team;
    one
      ..roll()
      ..roll()
      ..roll();
    expect(s.rolled, 1);
    expect(s.dice[team], inInclusiveRange(1, 6));
    expect(s.dice[1 - team], 0);
    expect(s.pos[1 - team], 0);
    // The other team is next, but not until the pawn has stopped.
    final two = pupils.firstWhere((p) => p.canRoll);
    expect(s.members[two.id]!.team, 1 - team);
    two.roll();
    expect(s.rolled, 1);
    host.tick(rollRest);
    two.roll();
    expect(s.rolled, 2);
    expect(s.rolling, isFalse);
  });

  test('everyone rolls once before anyone rolls again', () async {
    final (host, pupils) = await after(6);
    final who = <String>[];
    for (var i = 0; i < 3; i++) {
      if (i > 0) round(host);
      for (var t = 0; t < 2; t++) {
        final p = pupils.firstWhere((p) => p.canRoll);
        who.add(p.id);
        p.roll();
        host.tick(rollRest);
      }
    }
    expect(who.toSet().length, 6);
  });

  test('the winners roll first and get two more squares', () async {
    final (host, _) = await after(2);
    host.state
      ..phase = Phase.results
      ..round = 1
      ..members['p0']!.pts = 0
      ..members['p1']!.pts = 90;
    host.next();
    final s = host.state;
    final w = s.members['p1']!.team;
    expect(s.win, w);
    expect(s.first, w);
    host
      ..roll()
      ..tick(rollRest)
      ..roll();
    expect(s.steps[w], s.dice[w] + 2);
    expect(s.steps[1 - w], s.dice[1 - w]);
  });

  test('nobody can hold the game up', () async {
    final (host, pupils) = await after(4);
    for (var i = 0; i < 24; i++) {
      host.tick(1);
    }
    expect(host.state.rolled, 0);
    host
      ..tick(1)
      ..tick(rollRest);
    expect(host.state.rolled, 1);
    // The next one goes away: a short wait is enough.
    pupils.firstWhere((p) => p.canRoll).close();
    host
      ..tick(1)
      ..tick(1)
      ..tick(1)
      ..tick(1);
    expect(host.state.rolled, 2);
  });

  test('a reload of the teacher\'s page keeps the turn', () async {
    final (host, _) = await after(4);
    host.roll();
    final s = PartyState.fromJson(host.state.toJson());
    expect(s.rolling, isTrue);
    expect(s.roller, host.state.roller);
    expect(s.dice, host.state.dice);
    expect(s.mover, host.state.first);
  });

  test('whoever leaves does not stop the start', () async {
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(2))..open();
    final pupils = [
      for (var i = 0; i < 3; i++) PartyClient(hub.link(), id: '$i')
    ];
    for (final p in pupils) {
      await p.connect();
      await p.join(name: 'P', look: 'fox');
    }
    host
      ..next()
      ..next();
    pupils[0]
      ..ready()
      ..ready();
    pupils[1].ready();
    host.tick(2);
    expect(host.state.welcome, isTrue);
    expect(host.state.ready, ['0', '1']);
    await pupils[2].close();
    host.tick(2);
    expect(host.state.phase, Phase.intro);
  });

  test('a game ends at the last square, and no two are alike', () async {
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(5))..open();
    for (var i = 0; i < 10; i++) {
      final p = PartyClient(hub.link(), id: 'p$i');
      await p.connect();
      await p.join(name: 'P$i', look: 'fox');
    }
    final r = math.Random(1);
    final counts = <int>[], used = <int>[];
    var there = 0;
    for (var n = 0; n < 200; n++) {
      host.next();
      final s = host.state;
      final squares = <int>{};
      while (s.phase != Phase.end) {
        if (s.phase == Phase.play) {
          for (final m in s.members.values) {
            m.pts = r.nextInt(500);
          }
        }
        host
          ..next()
          ..tick(rollRest);
        squares.addAll(s.pos);
      }
      expect(s.arrived || s.round == s.rounds, isTrue);
      if (s.arrived) there++;
      expect(s.played.toSet().length, s.played.length);
      counts.add(s.played.length);
      used.add(squares.length);
      host.newGame();
    }
    counts.sort();
    used.sort();
    // ignore: avoid_print
    print('minigames ${counts.first}-${counts[100]}-${counts.last}, '
        'squares used ${used.first}-${used[100]}-${used.last}, '
        'got to the end $there of 200');
    expect(used.last, lessThan(boardSquares * .6));
  });

  final shots = Platform.environment['MINI_SHOTS'];
  testWidgets('a player rolls with the button or the space bar',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (shots != null) {
      for (final f in {
        'Lilita': 'LilitaOne-Regular',
        'Rubik': 'Rubik-ExtraBold'
      }.entries) {
        final bytes = File('assets/fonts/${f.value}.ttf').readAsBytesSync();
        await (FontLoader(f.key)
              ..addFont(Future.value(ByteData.sublistView(bytes))))
            .load();
      }
    }
    final edge = GlobalKey();
    Future<void> shoot(String name) async {
      if (shots == null) return;
      await tester.runAsync(() async {
        final box =
            edge.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await box.toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$shots/dice_$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(1))..open();
    await tester.pumpWidget(RepaintBoundary(
        key: edge,
        child: PartyApp(
            settings: Settings(), newLink: hub.link, pid: 'me', pin: '')));
    await tester.enterText(find.byKey(const Key('name')), 'Laia');
    await tester.tap(find.byKey(const Key('enter')));
    final other = PartyClient(hub.link(), id: 'other');
    await other.connect();
    await other.join(name: 'Marc', look: 'owl');
    host
      ..next()
      ..next();
    Future<void> frames(double seconds) async {
      for (var t = 0.0; t < seconds; t += .05) {
        host.tick(.05);
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    // The welcome: nothing starts until everyone has pressed Enter.
    await frames(1.5);
    await shoot('welcome_ask');
    expect(host.state.welcome, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await frames(2);
    await shoot('welcome_ready');
    expect(host.state.ready, ['me']);
    expect(host.state.welcome, isTrue);
    other.ready();
    await frames(1.5);
    expect(host.state.phase, Phase.intro);
    expect(openers, contains(host.state.game));
    await shoot('welcome_intro');
    host.state
      ..phase = Phase.board
      ..played = [];

    for (final byKey in [false, true]) {
      round(host);
      for (var i = 0; i < 2; i++) {
        await frames(.2);
        final mine = host.state.roller == 'me';
        expect(find.byKey(const Key('roll')),
            mine ? findsOneWidget : findsNothing);
        await shoot('${byKey}_${i}_ask');
        final before = host.state.rolled;
        if (!mine) {
          other.roll();
        } else if (byKey) {
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
        } else {
          await tester.tap(find.byKey(const Key('roll')), warnIfMissed: false);
        }
        expect(host.state.rolled, before + 1);
        await frames(.6);
        await shoot('${byKey}_${i}_spin');
        expect(find.byKey(const Key('roll')), findsNothing);
        await frames(4.2);
        await shoot('${byKey}_${i}_done');
      }
    }
    expect(host.state.members['me']!.rolls, 2);
    await tester.pumpWidget(const SizedBox());
  });
}
