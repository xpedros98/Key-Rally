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
    final g = SeaRules(1, host.state);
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

  test('sea: a bigger team gets no more for each player', () async {
    // The same shots, by a team of 2 and by a team of 6.
    double average(int size) {
      final party = PartyState();
      for (var i = 0; i < size + 2; i++) {
        party.members['m$i'] = Member('m$i')..team = i < size ? 0 : 1;
      }
      final g = SeaRules(5, party);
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
