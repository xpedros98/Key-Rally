import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/party_strings.dart';
import 'package:joc_rally/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A room with a teacher and [n] pupils already in it.
Future<(PartyHost, List<PartyClient>)> room(int n, {int seed = 1}) async {
  final hub = LocalHub();
  final host = PartyHost(hub.link(), random: math.Random(seed));
  await host.open();
  final pupils = <PartyClient>[];
  for (var i = 0; i < n; i++) {
    final p = PartyClient(hub.link(), id: 'p$i');
    await p.connect();
    await p.join(name: 'Pupil $i', look: 'fox');
    pupils.add(p);
  }
  return (host, pupils);
}

void tickAll(PartyHost host, List<PartyClient> pupils, double seconds) {
  for (var t = 0.0; t < seconds; t += .05) {
    host.tick(.05);
    for (final p in pupils) {
      p.tick(.05);
    }
  }
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('pupils wait in the room until the teacher starts', () async {
    final (host, pupils) = await room(5);
    expect(host.state.phase, Phase.lobby);
    expect(host.state.members.length, 5);
    expect(pupils.first.state!.phase, Phase.lobby);
    expect(pupils.first.hostHere, isTrue);
    host.next();
    expect(pupils.first.state!.phase, Phase.teams);
  });

  test('nobody in the room: the game does not start', () async {
    final (host, _) = await room(0);
    host.next();
    expect(host.state.phase, Phase.lobby);
  });

  test('two teams at random, as even as can be', () async {
    final (host, pupils) = await room(7);
    host.next();
    final s = pupils.last.state!;
    expect((s.team(0).length - s.team(1).length).abs(), 1);
    expect(s.team(0).length + s.team(1).length, 7);
    // A minigame on every square, all of them somewhere on the board.
    expect(s.picked.length, boardSquares);
    expect(s.picked.toSet(),
        minis.keys.where((g) => !retired.contains(g)).toSet());
  });

  test('a whole game: the opening, rounds on the board, a winner', () async {
    final (host, pupils) = await room(4);
    host
      ..planned = false
      ..setMinutes(.5)
      ..next(); // teams
    void maths() => host.state.picked = List.filled(boardSquares, 'maths');
    maths();
    host.state.game = 'maths';
    host.next(); // board
    for (var round = 0; round < 5; round++) {
      expect(host.state.phase, Phase.board);
      expect(host.state.round, round);
      if (round > 0) {
        // One team rolls and walks to a square: its minigame is next.
        tickAll(host, pupils, 3.1);
        expect(host.state.rolling, isTrue);
        pupils.firstWhere((p) => p.canRoll).roll();
        expect(host.state.rolling, isFalse);
        expect(host.state.steps[host.state.claim], inInclusiveRange(1, 6));
        tickAll(host, pupils, rollRest + .1);
      }
      host.next(); // instructions
      expect(pupils.first.state!.phase, Phase.intro);
      tickAll(host, pupils, introSeconds + .2);
      expect(host.state.phase, Phase.play);
      expect(pupils.first.mini, isNotNull);
      // Team 0 scores, team 1 does nothing.
      for (final p in pupils) {
        if (p.mine!.team == 0) p.mini!.score = 100 + round;
      }
      tickAll(host, pupils, 31);
      expect(host.state.phase, Phase.results);
      expect(host.state.avg(0), 100 + round);
      expect(host.state.avg(1), 0);
      host.next(); // back to the board: the winners keep the square
      expect(host.state.win, 0);
      maths();
    }
    // Team 0 won every square that was played for.
    expect(host.state.pos[0], greaterThan(0));
    expect(host.state.pos[1], 0);
    host.state
      ..round = host.state.rounds // the rounds have run out
      ..rolled = 2;
    host.next();
    final end = pupils.first.state!;
    expect(end.phase, Phase.end);
    expect(end.leader, 0);
    expect(end.ranking(overall: true).first.total, 5 * 100 + 10);
  });

  test('the teacher can end a minigame early and the scores still count',
      () async {
    final (host, pupils) = await room(2);
    host.next();
    host.state.game = 'maths';
    host
      ..next()
      ..next()
      ..next(); // skips the instructions
    expect(host.state.phase, Phase.play);
    tickAll(host, pupils, 1);
    pupils[0].mini!.score = 55;
    host.next();
    expect(host.state.phase, Phase.results);
    tickAll(host, pupils, 1.5);
    expect(host.state.members['p0']!.pts, 55);
    expect(pupils[1].state!.members['p0']!.pts, 55);
  });

  test('whoever arrives late joins the smaller team', () {
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(3))..open();
    for (var i = 0; i < 3; i++) {
      PartyClient(hub.link(), id: 'p$i')
        ..connect()
        ..join(name: 'P$i', look: 'cat');
    }
    host.next();
    final small = host.state.team(0).length < host.state.team(1).length ? 0 : 1;
    PartyClient(hub.link(), id: 'late')
      ..connect()
      ..join(name: 'Late', look: 'owl');
    expect(host.state.members['late']!.team, small);
  });

  test('whoever leaves stays on their team, marked as away', () async {
    final (host, pupils) = await room(4);
    host.next();
    pupils[2].close();
    // Not at once: a connection that blinks changes nothing.
    host.tick(1);
    expect(host.state.members['p2']!.on, isTrue);
    host.tick(leaveSeconds);
    expect(host.state.members.length, 4);
    expect(host.state.members['p2']!.on, isFalse);
    expect(host.connected, 3);
  });

  test('no number in the code is too big for a browser', () {
    // In a browser 1 << 32 is 0, and Random.nextInt(0) stops the page
    // before it starts. The tests here would never notice.
    final shift = RegExp(r'<<\s*(\d+)');
    for (final f in Directory('lib').listSync().whereType<File>()) {
      for (final m in shift.allMatches(f.readAsStringSync())) {
        expect(int.parse(m[1]!), lessThan(32), reason: '${f.path}: ${m[0]}');
      }
    }
  });

  test('every square of the board holds a minigame', () async {
    final (host, _) = await room(4);
    host.next();
    final s = host.state;
    expect(s.picked.length, boardSquares);
    expect(s.picked.every(minis.containsKey), isTrue);
    // As many different ones as there are, before any comes twice. (They
    // are laid along the path by scene, so twins stand side by side.)
    final some = math.min(minis.length, boardSquares);
    expect(s.picked.toSet().length, greaterThan(some - 14));
    // A short game is played on a short board.
    expect(squaresFor(5), lessThan(squaresFor(30)));
    expect(squaresFor(30), boardSquares);
  });

  test('a reload of the teacher\'s page keeps the game', () {
    String? kept;
    final hub = LocalHub();
    final host =
        PartyHost(hub.link(), random: math.Random(1), store: (j) => kept = j)
          ..open();
    PartyClient(hub.link(), id: 'a')
      ..connect()
      ..join(name: 'A', look: 'fox');
    host
      ..next()
      ..next();
    final again = PartyHost(LocalHub().link())..open(saved: kept);
    expect(again.state.phase, Phase.board);
    expect(again.state.members['a']!.name, 'A');
    expect(again.state.picked, host.state.picked);
  });

  test('every minigame runs, takes keys and draws', () {
    const keys = [
      'a', 'e', 's', 'r', 'n', 'o', '1', '2', '3', '4', '7', ' ', //
      'left', 'right', 'up', 'down', 'enter', 'back',
    ];
    for (final id in minis.keys) {
      for (final lang in ['ca', 'es', 'en']) {
        final r = math.Random(7);
        final g = makeMini(id, 42, MiniCtx(lang: lang));
        for (var i = 0; i < 60 * 40; i++) {
          g.tick(1 / 60);
          if (i % 9 == 0) g.key(keys[r.nextInt(keys.length)]);
          if (i % 300 == 0) {
            final rec = ui.PictureRecorder();
            g.paint(Canvas(rec), const Size(900, 500));
            rec.endRecording();
          }
        }
        expect(g.score, greaterThanOrEqualTo(0), reason: '$id $lang');
      }
    }
  });

  test('a new game prefers the minigames the last one did not use', () async {
    final (host, _) = await room(4);
    List<String> game() {
      host
        ..setRounds(14)
        ..next();
      while (host.state.played.length < 10) {
        host.state.pos = [0, 0]; // nobody gets to the end
        host
          ..next()
          ..tick(rollRest);
      }
      return host.state.played;
    }

    // The rounds that teach come round again by design; the minigames
    // for fun do not repeat, and a new game brings other ones.
    final taught = lessons.expand((l) => l).toSet();
    List<String> fun(List<String> played) =>
        played.skip(1).where((g) => !taught.contains(g)).toList();
    final first = fun(game());
    expect(first.toSet().length, first.length); // no repeats
    host.newGame();
    // (but for the one that every game opens the board with)
    expect(fun(game()).toSet().intersection(first.toSet())..remove(firstGame),
        isEmpty);
  });

  test('the older level asks harder sums', () {
    final r = math.Random(1);
    var big = 0;
    for (var i = 0; i < 200; i++) {
      final (answer, question) = sumFor(r, true);
      final n =
          RegExp(r'\d+').allMatches(question).map((m) => int.parse(m[0]!));
      if (n.any((x) => x > 20)) big++;
      expect(int.parse(answer), greaterThanOrEqualTo(0));
    }
    expect(big, greaterThan(100));
  });

  test('a big class talks more slowly, to stay under the server limit', () {
    // Messages a second: the teacher's state reaches everyone, and each
    // player's batch of moves counts twice.
    double load(int n) => n / stateBeat(n) + 2 * n / moveBeat(n);
    for (var n = 1; n <= 60; n++) {
      expect(load(n), lessThan(80), reason: '$n players');
    }
    expect(stateBeat(6), .4); // a small group keeps the quick pace
    expect(moveBeat(6), .4);
    expect(stateBeat(30), closeTo(.67, .01));
    expect(moveBeat(30), 2);
  });

  test('the same seed gives everyone the same game', () {
    for (final id in ['maths', 'quiz', 'anagram', 'memory']) {
      final a = makeMini(id, 5, MiniCtx()), b = makeMini(id, 5, MiniCtx());
      expect(_describe(a), _describe(b), reason: id);
    }
  });

  test('right answers score in the thinking games', () {
    final m = MathsMini(1, MiniCtx());
    for (var i = 0; i < 5; i++) {
      m.answer.split('').forEach(m.key);
    }
    expect(m.score, greaterThan(200));

    final a = AnagramMini(1, MiniCtx());
    a.word.split('').forEach(a.key);
    expect(a.score, greaterThan(0));

    final q = QuizMini(1, MiniCtx());
    q.key('${q.right + 1}');
    expect(q.score, greaterThan(40));

    final s = MemoryMini(1, MiniCtx());
    while (s.watching) {
      s.tick(.05);
    }
    for (final i in List.of(s.seq)) {
      s.key(['up', 'left', 'down', 'right'][i]);
    }
    expect(s.score, 45);
    expect(s.seq.length, 4);
  });

  test('every text exists in every language', () {
    final ca = partyStrings['ca']!.keys.toSet();
    for (final lang in ['es', 'en']) {
      expect(partyStrings[lang]!.keys.toSet(), ca, reason: lang);
    }
    for (final id in minis.keys) {
      for (final lang in ['ca', 'es', 'en']) {
        expect(tr(lang, 'm_$id'), isNot('m_$id'), reason: '$id $lang');
        expect(tr(lang, 'h_$id'), isNot('h_$id'), reason: '$id $lang');
      }
    }
  });

  testWidgets('a pupil types a name, picks an animal and waits',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(1))..open();
    await tester.pumpWidget(
        PartyApp(settings: Settings(), newLink: hub.link, pid: 'me', pin: ''));
    await tester.enterText(find.byKey(const Key('name')), 'Laia');
    await tester.tap(find.byKey(const Key('animal-panda')));
    await tester.tap(find.byKey(const Key('enter')));
    await tester.pump();
    expect(find.textContaining('Laia'), findsWidgets);
    expect(host.state.members['me']!.name, 'Laia');
    expect(host.state.members['me']!.look, 'panda');

    host.next();
    await tester.pump();
    expect(find.text('Els equips'), findsOneWidget);
    host.next();
    await tester.pump();
    expect(find.text('Prem ENTER per començar!'), findsOneWidget);
    host
      ..next()
      ..next();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('score')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the teacher sees who joins and starts the game', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final hub = LocalHub();
    await tester.pumpWidget(PartyApp(
        settings: Settings(), newLink: hub.link, admin: true, pin: ''));
    await tester.tap(find.byKey(const Key('justrun')));
    await tester.pump();
    expect(find.text('0 jugadors'), findsWidgets);
    for (var i = 0; i < 3; i++) {
      PartyClient(hub.link(), id: 'p$i')
        ..connect()
        ..join(name: 'Nen $i', look: 'frog');
    }
    await tester.pump();
    expect(find.text('3 jugadors'), findsWidgets);
    expect(find.text('Nen 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('next')));
    await tester.pump();
    expect(find.text('Els equips'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the teacher\'s page asks for the key when there is one',
      (tester) async {
    final hub = LocalHub();
    await tester.pumpWidget(PartyApp(
        settings: Settings(), newLink: hub.link, admin: true, pin: '4321'));
    expect(find.byKey(const Key('next')), findsNothing);
    await tester.enterText(find.byKey(const Key('pin')), '1111');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Clau incorrecta'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pin')), '4321');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.byKey(const Key('pin')), findsNothing);
    expect(find.byKey(const Key('enter')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the teacher plays too, on a team, and still runs the game',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final hub = LocalHub();
    await tester.pumpWidget(PartyApp(
        settings: Settings(),
        newLink: hub.link,
        admin: true,
        pin: '',
        pid: 'teacher'));
    final pupil = PartyClient(hub.link(), id: 'p1');
    await pupil.connect();
    await pupil.join(name: 'Nen', look: 'frog');
    await tester.enterText(find.byKey(const Key('name')), 'Mestre');
    await tester.tap(find.byKey(const Key('enter')));
    await tester.pump();
    expect(find.text('2 jugadors'), findsWidgets);
    // The pupils see the teacher as one more player.
    expect(pupil.state!.members['teacher']!.name, 'Mestre');
    expect(pupil.hostHere, isTrue);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('next')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 100));
    // Playing the minigame, with the button to end it still there.
    expect(find.byKey(const Key('score')), findsOneWidget);
    expect(find.byKey(const Key('next')), findsOneWidget);
    expect(pupil.state!.phase, Phase.play);
    await tester.pumpWidget(const SizedBox());
  });
}

String _describe(MiniGame g) => switch (g) {
      MathsMini m => m.question,
      QuizMini q => '${q.question}${q.options}',
      AnagramMini a => '${a.word}${a.tiles}',
      MemoryMini m => '${m.seq}',
      _ => '',
    };
