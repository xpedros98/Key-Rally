import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/minigames.dart';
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
    host.tick(3); // the pawns take their places
    expect(s.rolling, isTrue);
    expect(pupils.where((p) => p.canRoll).length, 1);
    for (final p in pupils.where((p) => !p.canRoll)) {
      p.roll();
      // Not even with a message made by hand.
      p.link.sendUp({'id': p.id, 'roll': 1, 'turn': s.round});
    }
    expect(s.rolled, 0);
    final one = pupils.firstWhere((p) => p.canRoll);
    final team = s.members[one.id]!.team;
    one
      ..roll()
      ..roll()
      ..roll();
    // One roll a round: the team walks to its square and plays for it.
    expect(s.rolling, isFalse);
    expect(s.claim, team);
    expect(s.dice[team], inInclusiveRange(1, 6));
    expect(s.dice[1 - team], 0);
    expect(s.pos[team], s.dice[team]);
    expect(s.target, s.pos[team]);
    expect(s.pos[1 - team], 0);
    expect(s.game, s.picked[s.target]);
    expect(pupils.where((p) => p.canRoll), isEmpty);
  });

  test('a team each time, and everyone rolls once before anyone again',
      () async {
    final (host, pupils) = await after(6);
    final who = <String>[], teams = <int>[];
    for (var i = 0; i < 6; i++) {
      host.tick(3);
      final p = pupils.firstWhere((p) => p.canRoll);
      who.add(p.id);
      teams.add(host.state.members[p.id]!.team);
      p.roll();
      round(host); // its minigame, over at once
    }
    expect(who.toSet().length, 6);
    for (var i = 1; i < teams.length; i++) {
      expect(teams[i], 1 - teams[i - 1]);
    }
  });

  test('whoever wins the minigame keeps the square', () async {
    final (host, _) = await after(2);
    final s = host.state;

    /// A round: [roller] rolls, and [winner] (2 for a draw) wins the game.
    int play(int winner) {
      host
        ..tick(3)
        ..roll();
      final at = s.target;
      host
        ..next() // the instructions
        ..next() // the minigame
        ..next(); // the results, with everyone's last score in
      for (final m in s.members.values) {
        m.pts = m.team == winner ? 90 : 0;
      }
      host.next(); // back to the board
      return at;
    }

    final a = s.first, b = 1 - a;
    // The team that rolled loses: back it goes, and the winners take the
    // square.
    final first = play(b);
    expect(s.pos[a], 0);
    expect(s.pos[b], first);
    expect(s.first, b);
    // A draw goes to whoever rolled.
    final second = play(2);
    expect(second, greaterThan(first));
    expect(s.pos[b], second);
    expect(s.pos[a], 0);
    // The winners keep their own square if it is further on.
    final third = play(b);
    expect(s.pos[a], 0);
    expect(s.pos[b], math.max(second, third));
    // And the team that rolled stays on its square when it wins.
    host.state.first = a;
    final fourth = play(a);
    expect(s.pos[a], fourth);
  });

  test('nobody can hold the game up', () async {
    final (host, pupils) = await after(4);
    host.tick(3);
    for (var i = 0; i < 24; i++) {
      host.tick(1);
    }
    expect(host.state.rolled, 0);
    host.tick(1.5);
    expect(host.state.rolled, 2); // it rolled by itself
    round(host);
    host.tick(3);
    // This one goes away: after a short wait a teammate rolls instead.
    final gone = pupils.firstWhere((p) => p.canRoll)..close();
    for (var t = 0.0; t < leaveSeconds + awaySeconds + .5; t += .5) {
      host.tick(.5);
    }
    final s = host.state;
    expect(s.rolling, isTrue);
    expect(s.roller, isNot(gone.id));
    expect(s.members[s.roller]!.team, s.members[gone.id]!.team);
    expect(s.members[gone.id]!.turns, 0); // still theirs when they are back
  });

  test('everyone rolls, with few rounds, a turn missed and a late arrival',
      () async {
    for (var seed = 0; seed < 20; seed++) {
      final hub = LocalHub();
      final host = PartyHost(hub.link(), random: math.Random(seed));
      await host.open();
      final pupils = <PartyClient>[];
      Future<void> come() async {
        final p = PartyClient(hub.link(), id: 'p${pupils.length}');
        await p.connect();
        await p.join(name: 'P', look: 'fox');
        pupils.add(p);
      }

      for (var i = 0; i < 7; i++) {
        await come();
      }
      host
        ..setRounds(2)
        ..next();
      expect(host.state.rounds, 9);
      final s = host.state;
      final slow = <String>{};
      for (var i = 0; i < 400 && s.phase != Phase.end; i++) {
        if (s.round == 8 && pupils.length == 7) await come();
        if (s.rolling) {
          host.tick(3);
          final p = pupils.firstWhere((p) => p.canRoll);
          // The last ones miss their first turn.
          if (s.round >= 6 && slow.add(p.id)) {
            host.roll();
          } else {
            p.roll();
          }
          expect(s.rolling, isFalse);
        } else {
          host.next();
        }
      }
      expect(s.phase, Phase.end);
      for (final m in s.members.values) {
        expect(m.rolls, greaterThan(0), reason: '$seed ${m.id}');
      }
    }
  });

  test('a turn missed once comes back, but not for ever', () {
    final m = Member('a');
    expect((m..missed = 1).turns, 0);
    expect((m..missed = 2).turns, 1);
    expect(roundsForAll(6), 7);
    expect(roundsForAll(7), 9);
  });

  test('a reload of the teacher\'s page keeps the turn', () async {
    final (host, _) = await after(4);
    host.tick(3);
    var s = PartyState.fromJson(host.state.toJson());
    expect(s.rolling, isTrue);
    expect(s.roller, host.state.roller);
    host.roll();
    s = PartyState.fromJson(host.state.toJson());
    expect(s.rolling, isFalse);
    expect(s.claim, host.state.claim);
    expect(s.target, host.state.target);
    expect(s.dice, host.state.dice);
    expect(s.game, host.state.game);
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
    host
      ..tick(leaveSeconds)
      ..tick(2);
    expect(host.state.phase, Phase.intro);
  });

  test('once started, the game goes on by itself to the end', () async {
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(3));
    await host.open();
    final pupils = <PartyClient>[];
    for (var i = 0; i < 4; i++) {
      final p = PartyClient(hub.link(), id: 'p$i');
      await p.connect();
      await p.join(name: 'P$i', look: 'fox');
      pupils.add(p);
    }
    host
      ..setMinutes(.5)
      ..next() // the teacher starts the game
      ..next(); // and shows the board
    for (final p in pupils) {
      p.ready();
    }
    // From here on nobody presses anything: not the teacher, not the
    // pupils, whose dice roll by themselves when they take too long.
    final phases = <Phase>{};
    for (var t = 0.0; t < 3 * 3600 && host.state.phase != Phase.end; t += .5) {
      host.tick(.5);
      phases.add(host.state.phase);
    }
    expect(host.state.phase, Phase.end);
    expect(phases, containsAll([Phase.intro, Phase.play, Phase.results]));
    expect(host.state.played.length, greaterThan(4));
  });

  test('past the last square a team comes back from it', () async {
    expect(landing(3, 4), 7);
    expect(landing(boardSquares - 3, 2), boardSquares - 1);
    expect(landing(boardSquares - 3, 5), boardSquares - 4);
    expect(landing(boardSquares - 1, 6), boardSquares - 7);
    final (host, _) = await after(2);
    final s = host.state;
    const last = boardSquares - 1;
    var back = 0, onto = 0;
    // With a die that is only luck: the rule of the path, not the pace
    // the game keeps.
    host.planned = false;
    for (var i = 0; i < 80; i++) {
      s
        ..phase = Phase.board
        ..first = 0
        ..rolled = 0
        ..claim = -1
        ..target = -1
        ..round = 1
        ..pos = [last - 2, 5];
      host
        ..tick(6)
        ..roll();
      // It always moves, and always plays for the square it comes to.
      expect(s.claim, 0);
      expect(s.target, landing(last - 2, s.dice[0]));
      expect(s.pos[0], s.target);
      expect(s.game, s.picked[s.target]);
      expect(s.arrived, isFalse); // even on the last square: not yet
      s.dice[0] > 2 ? back++ : onto++;
      if (s.dice[0] > 2) expect(s.target, lessThan(last));
    }
    expect(back, greaterThan(20));
    expect(onto, greaterThan(5));
    // The exact number, and then the minigame won: that is the end.
    host.planned = true;
    for (final m in s.members.values) {
      m.rolls = 1; // or there would be more rounds, for them to roll
    }
    while (s.target != last) {
      s
        ..first = 0
        ..rolled = 0
        ..claim = -1
        ..target = -1
        ..round = s.rounds - 1 // nobody arrives before the last round
        ..pos = [last - 1, 5];
      host
        ..tick(6)
        ..roll();
    }
    host
      ..next()
      ..next()
      ..next();
    for (final m in s.members.values) {
      m.pts = m.team == 0 ? 50 : 0;
    }
    host.next();
    expect(s.arrived, isTrue);
    expect(s.rolling, isFalse);
    host.next();
    expect(s.phase, Phase.end);
    expect(s.leader, 0);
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
    final counts = <int>[], orders = <String>{};
    var there = 0;
    for (var n = 0; n < 200; n++) {
      host.next();
      final s = host.state;
      while (s.phase != Phase.end) {
        if (s.phase == Phase.results) {
          for (final m in s.members.values) {
            m.pts = r.nextInt(500);
          }
        }
        host
          ..next()
          ..tick(rollRest);
      }
      expect(s.arrived || s.round >= s.rounds, isTrue);
      if (s.arrived) there++;
      // No repeats while there are minigames nobody has played.
      // (The rounds that teach come round again by design.)
      final taught = lessons.expand((l) => l).toSet();
      final early =
          s.played.skip(1).take(20).where((g) => !taught.contains(g)).toList();
      expect(early.toSet().length, early.length);
      counts.add(s.played.length);
      orders.add(s.played.take(5).join(','));
      host.newGame();
    }
    counts.sort();
    // ignore: avoid_print
    print('minigames ${counts.first}-${counts[100]}-${counts.last}, '
        'got to the end $there of 200');
    expect(there, greaterThan(150));
    expect(orders.length, greaterThan(150));
  });

  test('every minigame comes up: in one long game, or in a few short ones',
      () async {
    final all = minis.keys.toSet()..remove(finaleGame); // kept for the end
    for (var seed = 0; seed < 20; seed++) {
      for (final (rounds, games) in [(35, 1), (40, 1), (20, 2), (10, 6)]) {
        String? kept;
        final seen = <String>{};
        for (var n = 0; n < games; n++) {
          // Another day: the page is opened again each time, and once more
          // in the middle of the game.
          late PartyHost host;
          Future<void> open(int i) async {
            final hub = LocalHub();
            host = PartyHost(hub.link(),
                random: math.Random(seed * 100 + n * 10 + i),
                store: (j) => kept = j);
            await host.open(saved: kept);
            for (var i = 0; i < 6; i++) {
              final p = PartyClient(hub.link(), id: 'p$i');
              await p.connect();
              await p.join(name: 'P$i', look: 'fox');
            }
          }

          await open(0);
          host
            ..setRounds(rounds)
            ..next();
          for (final m in host.state.members.values) {
            m.rolls = 1; // nobody rolls here: no more rounds for that
          }
          var again = false;
          while (host.state.phase != Phase.end) {
            if (!again &&
                host.state.round == rounds ~/ 2 &&
                host.state.phase == Phase.results) {
              again = true;
              await open(1);
            }
            host
              ..next()
              ..tick(rollRest);
          }
          seen.addAll(host.state.played);
          expect(host.state.played.length, rounds);
          host.newGame();
        }
        expect(all.difference(seen), isEmpty, reason: '$rounds rounds');
      }
    }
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
      await frames(3.2); // the pawns take their places
      final mine = host.state.roller == 'me';
      expect(
          find.byKey(const Key('roll')), mine ? findsOneWidget : findsNothing);
      await shoot('${byKey}_0_ask');
      expect(host.state.rolled, 0);
      if (!mine) {
        other.roll();
      } else if (byKey) {
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
      } else {
        await tester.tap(find.byKey(const Key('roll')), warnIfMissed: false);
      }
      expect(host.state.rolled, 2);
      await frames(.6);
      await shoot('${byKey}_0_spin');
      expect(find.byKey(const Key('roll')), findsNothing);
      await frames(4.2);
      await shoot('${byKey}_0_done');
    }
    // A team each time: one roll each.
    expect(host.state.members['me']!.rolls, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
