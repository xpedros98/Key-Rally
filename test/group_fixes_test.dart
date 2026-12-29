// What a pupil's page would never send, and what happens when a class is
// not the tidy one the games were made for.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/group.dart';
import 'package:joc_rally/group_strings.dart';
import 'package:joc_rally/minigames_group.dart';
import 'package:joc_rally/party.dart';

/// A room of [n] already playing [game], and a line to send the teacher's
/// page anything at all.
Future<(PartyHost, List<PartyClient>, PartyLink)> playing(String game,
    {int n = 10, int age = 9}) async {
  final hub = LocalHub();
  final host = PartyHost(hub.link(), random: math.Random(4));
  await host.open();
  final pupils = <PartyClient>[];
  for (var i = 0; i < n; i++) {
    final p = PartyClient(hub.link(), id: 'p$i');
    await p.connect();
    await p.join(name: 'P$i', look: 'fox');
    pupils.add(p);
  }
  host
    ..setAge(age)
    ..next();
  host.state.game = game;
  host
    ..next()
    ..next()
    ..next();
  expect(host.state.phase, Phase.play);
  expect(host.state.game, game);
  final raw = hub.link();
  await raw.connect('raw', host: false);
  return (host, pupils, raw);
}

Future<void> pass(
    PartyHost host, List<PartyClient> pupils, double seconds) async {
  for (var t = 0.0; t < seconds; t += .05) {
    host.tick(.05);
    for (final p in pupils) {
      p.tick(.05);
    }
    await Future<void>.value();
  }
}

/// A line whose first way up is broken: nothing arrives until [doubt].
class _Deaf extends LocalLink {
  _Deaf(super.hub);
  bool other = false;

  @override
  void doubt() => other = true;

  @override
  bool get slow => other;

  @override
  Future<void> sendUp(Map<String, dynamic> msg) async {
    if (other) await super.sendUp(msg);
  }
}

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  test('a thousand moves in one message score like a few', () async {
    for (final (game, move, most) in [
      ('tug', {'p': 8}, 28 * 4),
      ('bomb', {'w': 1}, 8 * 35),
    ]) {
      final (host, _, raw) = await playing(game);
      final round = host.state.round;
      await raw.sendUp({
        'id': 'p0',
        'round': round,
        'm': List.filled(1000, move),
      });
      expect(host.state.members['p0']!.pts, lessThanOrEqualTo(most),
          reason: game);
      expect(host.state.members['p0']!.pts, greaterThan(0), reason: game);
    }
  });

  test('sea: the cannon loads on the teacher\'s page too', () async {
    final (host, _, _) = await playing('sea');
    final g = SeaRules(1, host.state)..run(SeaRules.placeSeconds + 1);
    final me = g.team(0).first;
    for (var c = 0; c < 64; c++) {
      g.move(me, {'c': c, 'k': g.beaten[0]});
    }
    expect(g.seas[1].shots.length, lessThanOrEqualTo(4)); // what was saved up
    final before = g.seas[1].shots.length;
    g.run(10);
    for (var c = 0; c < 64; c++) {
      g.move(me, {'c': c, 'k': g.beaten[0]});
    }
    expect(g.seas[1].shots.length - before, lessThanOrEqualTo(4));
    expect(g.seas[1].shots.length, greaterThan(before));
  });

  test('a move that makes no sense does no harm, and the next ones count',
      () async {
    for (final game in groupRules.keys) {
      final (host, _, raw) = await playing(game);
      final round = host.state.round;
      for (final bad in <Object?>[
        {'p': 'x'},
        {'p': 1e999},
        {'v': 'x', 'n': 0},
        {'c': 'x', 'k': 0},
        {'c': double.nan},
        {'s': 7, 'n': 0},
        {'g': [], 'n': 0},
        {'w': {}},
        7,
        null,
      ]) {
        await raw.sendUp({
          'id': 'p0',
          'round': round,
          'p': 'x',
          'm': [bad],
        });
      }
      await raw.sendUp({'id': 'p0', 'round': round, 'm': 'x'});
      await raw.sendUp({'id': 7, 'round': round, 'm': []});
      expect(host.state.phase, Phase.play, reason: game);
    }
    // A bad one first does not lose the good one after it.
    final (host, _, raw) = await playing('tug');
    await raw.sendUp({
      'id': 'p0',
      'round': host.state.round,
      'm': [
        {'p': 'x'},
        {'p': 2},
      ],
    });
    expect(host.state.members['p0']!.pts, 8);
  });

  test('nobody gives themselves points, not even just after the game',
      () async {
    final (host, pupils, raw) = await playing('alike');
    final round = host.state.round;
    await raw.sendUp({'id': 'p0', 'round': round, 'p': 99999});
    expect(host.state.members['p0']!.pts, 0);
    host.next(); // the teacher ends it
    expect(host.state.phase, Phase.results);
    await raw.sendUp({'id': 'p0', 'round': round, 'p': 99999});
    await pass(host, pupils, 6);
    await raw.sendUp({'id': 'p0', 'round': round, 'p': 99999});
    expect(host.state.members['p0']!.pts, lessThan(1000));
  });

  test('moves still on their way when time runs out are counted', () async {
    final (host, pupils, raw) = await playing('tug');
    final round = host.state.round;
    host.next();
    expect(host.state.phase, Phase.results);
    await raw.sendUp({
      'id': 'p0',
      'round': round,
      'm': [
        {'p': 2},
      ],
    });
    expect(host.state.members['p0']!.pts, 8);
    await pass(host, pupils, 1.5);
    expect(pupils[3].state!.members['p0']!.pts, 8); // and everyone hears
    await pass(host, pupils, 5);
    await raw.sendUp({
      'id': 'p0',
      'round': round,
      'm': [
        {'p': 2},
      ],
    });
    expect(host.state.members['p0']!.pts, 8); // too late now
  });

  group('draw', () {
    /// The rules of a drawing game for teams of [red] and [blue] players.
    Future<(DrawRules, PartyState)> rules(int red, int blue) async {
      final (host, _, _) = await playing('draw', n: red + blue);
      final s = host.state;
      final all = s.members.values.toList();
      for (var i = 0; i < all.length; i++) {
        all[i].team = i < red ? 0 : 1;
      }
      return (DrawRules(3, s), s);
    }

    String right(DrawRules g) => drawWords['ca']![g.word];

    test('one against one: no flashing turns, the clock just runs', () async {
      final (g, _) = await rules(1, 1);
      expect(g.drawer, ['', '']);
      for (var t = 0.0; t < 10; t += .05) {
        g.run(.05);
      }
      expect(g.turn, 0);
      expect(g.shown, isFalse);
    });

    test('a player alone guesses the other team\'s drawing', () async {
      final (g, s) = await rules(2, 1);
      final alone = s.team(1).single;
      expect(g.playing(0), isTrue);
      expect(g.playing(1), isFalse);
      final artist = s.members[g.drawer[0]]!;
      g.move(artist, {'n': 0, 's': '0abcdefgh'});
      // What the lonely team is sent is the reds' drawing.
      final view = jsonDecode(jsonEncode(g.view())) as Map<String, dynamic>;
      expect((view['i'] as List)[1]['s'], ['0abcdefgh']);
      g.move(alone, {'n': 0, 'g': right(g)});
      expect(alone.pts, greaterThan(90));
      expect(artist.pts, 0); // it was not for them
      // Both guessers are done once the reds' one has it too.
      final mate = s.team(0).firstWhere((m) => m.id != artist.id);
      g.move(mate, {'n': 0, 'g': right(g)});
      g.run(.05);
      expect(g.shown, isTrue);
    });

    test('a drawer who leaves hands the pen on, after a moment', () async {
      final (g, s) = await rules(3, 3);
      final first = g.drawer[0];
      g.move(s.members[first]!, {'n': 0, 's': '0abcdefgh'});
      s.members[first]!.on = false;
      g.run(1);
      expect(g.drawer[0], first); // connections blink
      s.members[first]!.on = true;
      g.run(1);
      s.members[first]!.on = false;
      for (var t = 0.0; t < DrawRules.penWait + .2; t += .05) {
        g.run(.05);
      }
      expect(g.drawer[0], isNot(first));
      expect(s.members[g.drawer[0]]!.on, isTrue);
      expect(g.strokes[0], isEmpty); // a clean sheet for the new hand
      expect(g.shown, isFalse);
      expect(g.turn, 0);
    });

    test('a team left with one player stops drawing and guesses', () async {
      final (g, s) = await rules(2, 2);
      final leaver = s.team(1).firstWhere((m) => m.id != g.drawer[1]);
      leaver.on = false;
      g.run(.05);
      expect(g.playing(1), isFalse);
      expect(g.playing(0), isTrue);
    });

    test('only what is new of a drawing travels, and all of it now and then',
        () async {
      final (g, s) = await rules(3, 3);
      final artist = s.members[g.drawer[0]]!;
      Map<String, dynamic> ink() =>
          (jsonDecode(jsonEncode(g.view())) as Map<String, dynamic>)['i'][0]
              as Map<String, dynamic>;
      expect(ink()['f'], 1); // the first one is whole
      g.move(artist, {'n': 0, 's': '0${'ab' * 200}'});
      final a = ink();
      expect(a['f'], isNull);
      expect(a['s'], ['0${'ab' * 200}']);
      g.move(artist, {'n': 0, 's': '+${'cd' * 10}'});
      g.move(artist, {'n': 0, 's': '1${'ef' * 10}'});
      final b = ink();
      expect(b['a'], 0);
      expect(b['o'], 401);
      expect(b['s'], ['cd' * 10, '1${'ef' * 10}']);
      expect(ink()['s'], ['']); // nothing new: next to nothing travels
      g.run(DrawRules.wholeEvery + .1);
      final whole = ink();
      expect(whole['f'], 1);
      expect(whole['s'], ['0${'ab' * 200}${'cd' * 10}', '1${'ef' * 10}']);
    });

    test('a page that missed a message shows the drawing again soon', () async {
      final (host, pupils, _) = await playing('draw');
      // Drawn once, so that each page knows where its sheet is.
      for (final p in pupils) {
        final rec = ui.PictureRecorder();
        p.mini!.paint(Canvas(rec), const Size(960, 540));
        rec.endRecording();
      }
      final red = pupils.where((p) => p.mine!.team == 0).toList();
      final artist = red.firstWhere((p) => (p.mini! as DrawMini).drawing);
      final mate = red.firstWhere((p) => p != artist);
      void line(double y) => artist
        ..touch('down', Offset(400, y))
        ..touch('move', Offset(500, y))
        ..touch('move', Offset(560, y))
        ..touch('up', Offset(560, y));
      line(200);
      await pass(host, pupils, 1.5);
      final seen = mate.mini! as DrawMini;
      expect(seen.lines[0].length, 1);
      // The mate hears nothing for a while: a line goes by unseen.
      final hear = mate.link.onState;
      mate.link.onState = null;
      line(240);
      await pass(host, pupils, 1.5);
      mate.link.onState = hear;
      line(280);
      await pass(host, pupils, DrawRules.wholeEvery + 1.5);
      expect(seen.lines[0].length, 3);
      expect([for (final l in seen.lines[0]) l.points.length], [3, 3, 3]);
      // Someone who has just arrived sees it all too.
      final late = pupils
          .firstWhere((p) => p.mine!.team == 0 && p != artist && p != mate);
      expect((late.mini! as DrawMini).lines[0].length, 3);
    });
  });

  test('draw: small and uneven classes play and draw their screens', () async {
    for (final n in [1, 2, 3, 5]) {
      final (host, pupils, _) = await playing('draw', n: n);
      for (var i = 0; i < 12; i++) {
        await pass(host, pupils, 1);
        for (final p in pupils) {
          final rec = ui.PictureRecorder();
          p.mini!.paint(Canvas(rec), const Size(960, 540));
          rec.endRecording();
          p
            ..touch('down', const Offset(400, 220))
            ..touch('move', const Offset(480, 260))
            ..touch('up', const Offset(480, 260))
            ..key('a')
            ..key('enter');
        }
        if (i == 5 && n > 2) pupils.first.close(); // someone leaves
      }
      expect(host.state.phase, Phase.play, reason: '$n players');
    }
  });

  test('nobody plays in the name of another', () async {
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(4));
    await host.open();
    final laia = PartyClient(hub.link(), id: 'laia', secret: 'only-laia');
    await laia.connect();
    await laia.join(name: 'Laia', look: 'fox');
    final other = PartyClient(hub.link(), id: 'marc');
    await other.connect();
    await other.join(name: 'Marc', look: 'cat');
    host
      ..next()
      ..next();
    expect(host.state.welcome, isTrue);
    laia.ready(); // the first signed message ties the key to her
    expect(host.state.ready, ['laia']);
    final raw = hub.link();
    await raw.connect('raw', host: false);
    // Somebody says "ready" for Marc: fine, nobody has spoken for him yet...
    await raw.sendUp({'id': 'marc', 'ready': 1, 'key': 'stolen'});
    expect(host.state.ready, ['laia', 'marc']);
    // ...but from then on Marc is whoever said it first, and Laia is Laia.
    host.next();
    host.state.game = 'maths';
    host.next();
    expect(host.state.phase, Phase.play);
    final round = host.state.round;
    await raw.sendUp({'id': 'laia', 'round': round, 'p': 999});
    await raw
        .sendUp({'id': 'laia', 'round': round, 'p': 999, 'key': 'a guess'});
    expect(host.state.members['laia']!.pts, 0);
    await raw
        .sendUp({'id': 'laia', 'round': round, 'p': 50, 'key': 'only-laia'});
    expect(host.state.members['laia']!.pts, 50);
  });

  test('a choice lost on the way is sent again, and a late one in time',
      () async {
    final (host, pupils, _) = await playing('alike');
    final p = pupils.first, mini = p.mini! as ChoiceMini;
    // The first message never arrives.
    final up = p.link as LocalLink;
    final hub = up.hub;
    await pass(host, pupils, .5);
    hub.lose = true;
    p.key('1');
    await pass(host, pupils, 1);
    hub.lose = false;
    expect(mini.choice, 0);
    expect(host.state.group!['c'], 0);
    await pass(host, pupils, GroupMini.again + .5);
    expect(host.state.group!['c'], 1); // it went again by itself
    // A choice goes at once, not with the next slow batch.
    final q = pupils[1];
    q.key('2');
    await pass(host, pupils, .2);
    expect(host.state.group!['c'], 2);
  });

  test('alike: what arrived is what shows, and small teams win nothing',
      () async {
    final (host, pupils, _) = await playing('alike');
    final p = pupils.first, mini = p.mini! as ChoiceMini;
    final hub = (p.link as LocalLink).hub;
    await pass(host, pupils, .5);
    hub.lose = true;
    p.key('1');
    await pass(host, pupils, ChoiceRules.askSeconds + 1);
    hub.lose = false;
    await pass(host, pupils, 1);
    expect(mini.shown, isTrue);
    expect(mini.choice, -1); // it never got there, and the page says so

    // Chosen at random, a team of 2 and a team of 12 average the same.
    double average(int size) {
      final r = math.Random(size);
      var sum = 0.0;
      for (var game = 0; game < 4000; game++) {
        final party = PartyState();
        for (var i = 0; i < size; i++) {
          party.members['m$i'] = Member('m$i');
        }
        final g = AlikeRules(1, party);
        for (final m in party.members.values) {
          g.move(m, {'n': 0, 'v': r.nextInt(2)});
        }
        g.settle();
        sum += party.avg(0);
      }
      return sum / 4000;
    }

    expect(average(1), AlikeRules.alone);
    expect(average(2), closeTo(125, 6));
    expect(average(12), closeTo(125, 6));
  });

  test('bomb: small teams need their fair share of words', () {
    int need(int size) {
      final party = PartyState();
      for (var i = 0; i < size * 2; i++) {
        party.members['m$i'] = Member('m$i')..team = i % 2;
      }
      return BombRules(1, party).need;
    }

    expect([for (var n = 1; n <= 6; n++) need(n)], [1, 1, 2, 2, 3, 4]);
  });

  test('thieves: whoever left takes none of the chest', () async {
    final (host, _, _) = await playing('thieves');
    final g = ThievesRules(1, host.state);
    final all = g.everyone;
    g
      ..move(all[0], {'n': 0, 'v': 0})
      ..move(all[1], {'n': 0, 'v': 0});
    all[1].on = false;
    g.run(ChoiceRules.askSeconds);
    expect(all[0].pts, g.chests[0]); // all of it
  });

  test('tug: the last pulls are not lost when time runs out', () async {
    final (host, pupils, _) = await playing('tug');
    final p = pupils.first, mini = p.mini! as TugMini;
    // Wait for a beat and hit it.
    await pass(host, pupils, .3);
    for (var i = 0; i < 200 && p.mine!.pts == 0 && mini.combo == 0; i++) {
      p.key(mini.beat.round().isEven ? 'left' : 'right');
      await pass(host, pupils, .05);
    }
    expect(mini.combo, greaterThan(0));
    host.next(); // time is up right now
    await pass(host, pupils, 1.5);
    expect(host.state.members[p.id]!.pts, greaterThan(0));
  });

  test('sea: a shot on its way is not fired twice', () async {
    final (host, pupils, _) = await playing('sea');
    final p = pupils.first, mini = p.mini! as SeaMini;
    await pass(host, pupils, SeaRules.placeSeconds + 1); // the fleets go in
    mini.fire(5);
    expect(mini.out.length + mini.flying.length, greaterThan(0));
    expect(mini.flying.containsKey(5), isTrue);
    final sent = mini.out.length;
    mini
      ..load = 0
      ..fire(5); // again, before the answer
    expect(mini.out.length, sent);
    await pass(host, pupils, 3);
    expect(mini.flying, isEmpty); // the sea shows it now
  });

  group('draw, the small things', () {
    test('a piece of line lost on the way only leaves a gap', () async {
      final (host, _, _) = await playing('draw');
      final g = DrawRules(3, host.state);
      final artist = host.state.members[g.drawer[0]]!;
      g
        ..move(artist, {'n': 0, 'k': 1, 'i': 2, 's': 'aabb'})
        ..move(artist, {'n': 0, 'k': 1, 'i': 2, 's': 'ccdd'})
        // The first piece of line 2 never arrives.
        ..move(artist, {'n': 0, 'k': 2, 'i': 0, 's': 'eeff'})
        ..move(artist, {'n': 0, 'k': 3, 'i': 1, 's': 'gghh'});
      expect(g.strokes[0], ['2aabbccdd', '0eeff', '1gghh']);
    });

    test(
        'everyone draws once before anyone draws twice, whoever comes and '
        'goes', () async {
      final (host, _, _) = await playing('draw', n: 6);
      final s = host.state;
      final g = DrawRules(3, s);
      final drew = <String>[];
      for (var turn = 0; turn < 3; turn++) {
        drew.add(g.drawer[0]);
        // Somebody blinks out and in between turns.
        final other = s.team(0).firstWhere((m) => m.id != g.drawer[0]);
        other.on = false;
        g.run(g.left + .1);
        other.on = true;
        g.run(DrawRules.showSeconds + .1);
      }
      expect(drew.toSet().length, 3);
    });

    test('the drawer is told how much ink is left', () async {
      final (host, _, _) = await playing('draw');
      final g = DrawRules(3, host.state);
      final artist = host.state.members[g.drawer[0]]!;
      g.move(artist, {'n': 0, 'k': 1, 'i': 0, 's': 'ab' * 1500});
      final used = g.view()['u'] as List;
      expect(used[0], 50);
      expect(used[1], 0);
    });
  });

  test('a reload of the teacher\'s page brings a different game', () async {
    final (host, _, _) = await playing('draw');
    final before = host.state.group!['w'];
    final kept = host.state.toJson();
    var same = 0;
    for (var i = 0; i < 6; i++) {
      final again = PartyHost(LocalHub().link(), random: math.Random(i));
      await again.open(saved: jsonEncode(kept..['left'] = 100.0 + i * 7));
      for (var t = 0.0; t < 3; t += .05) {
        again.tick(.05); // until it tells everyone how the new game goes
      }
      if (again.state.group?['w'] == before) same++;
    }
    expect(same, lessThan(3));
  });

  test('a teacher\'s page left behind for a while catches up', () async {
    final (host, pupils, _) = await playing('maths');
    final left = host.state.left;
    // Many seconds at once, as when the browser wakes the tab up.
    for (var missed = 12.0; missed > 0; missed -= .1) {
      host.tick(.1);
    }
    expect(host.state.left, closeTo(left - 12, .2));
    expect(pupils.first.state!.left, closeTo(left - 12, 2.1));
  });

  test('scores that do not arrive find another way', () async {
    final hub = LocalHub();
    final host = PartyHost(hub.link(), random: math.Random(4));
    await host.open();
    final link = _Deaf(hub);
    final p = PartyClient(link, id: 'p0');
    await p.connect();
    await p.join(name: 'P', look: 'fox');
    host
      ..next()
      ..next();
    // "Ready" goes nowhere, until the page tries the other way.
    p.ready();
    await pass(host, [p], 1);
    expect(host.state.ready, isEmpty);
    await pass(host, [p], PartyClient.patience + 1);
    expect(link.other, isTrue);
    // (the game starts by itself: everyone here is ready now)
    host.state.game = 'maths';
    await pass(host, [p], 3);
    while (host.state.phase != Phase.play) {
      host.next();
    }
    // The same with the points of a minigame.
    link.other = false;
    await pass(host, [p], .5);
    p.mini!.score = 70;
    await pass(host, [p], 4);
    expect(host.state.members['p0']!.pts, 0);
    await pass(host, [p], PartyClient.patience + 3);
    expect(link.other, isTrue);
    expect(host.state.members['p0']!.pts, 70);
  });

  test('sea: a bigger team gets no more for each player', () async {
    // The same shots, by a team of 2 and by a team of 6.
    double average(int size) {
      final party = PartyState();
      for (var i = 0; i < size + 2; i++) {
        party.members['m$i'] = Member('m$i')..team = i < size ? 0 : 1;
      }
      final g = SeaRules(5, party)..run(SeaRules.placeSeconds + 1);
      final cells = [for (final ship in g.seas[1].ships) ...ship];
      final team = g.team(0);
      for (var i = 0; i < cells.length; i++) {
        g.run(2);
        g.move(team[0], {'c': cells[i], 'k': 0});
      }
      expect(g.beaten[0], 1);
      // What they all shared, for each player.
      final shared = team.last.pts;
      return shared.toDouble();
    }

    // Shared out: each one's part shrinks as the team grows, so that more
    // hands sinking more ships come to the same for each.
    expect(average(2) / average(6), closeTo(3, .2));
  });
}
