import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joc_rally/group.dart';
import 'package:joc_rally/group_strings.dart';
import 'package:joc_rally/minigames.dart';
import 'package:joc_rally/minigames_group.dart';
import 'package:joc_rally/minigames_live.dart';
import 'package:joc_rally/painter.dart';
import 'package:joc_rally/minigames_wall.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/tryout.dart';

const names = [
  'Laia', 'Marc', 'Aisha', 'Jordi', 'Kenji', //
  'Paula', 'Nil', 'Sara', 'Pol', 'Emma',
];

/// A room of [n] already playing [game], with the instructions skipped.
Future<(PartyHost, List<PartyClient>)> playing(String game,
    {int n = 10, int age = 9, double minutes = 2.5}) async {
  final hub = LocalHub();
  final host = PartyHost(hub.link(), random: math.Random(4));
  await host.open();
  final pupils = <PartyClient>[];
  final looks = allLooks.keys.toList();
  for (var i = 0; i < n; i++) {
    final p = PartyClient(hub.link(), id: 'p$i');
    await p.connect();
    await p.join(name: names[i % 10], look: looks[i % looks.length]);
    pupils.add(p);
  }
  host
    ..setAge(age)
    ..setMinutes(minutes)
    ..next();
  host.state.game = game;
  host
    ..next()
    ..next()
    ..next();
  expect(host.state.phase, Phase.play);
  return (host, pupils);
}

/// Time goes by, and messages arrive.
Future<void> pass(PartyHost host, List<PartyClient> pupils, double seconds,
    [void Function(double t)? each]) async {
  for (var t = 0.0; t < seconds; t += .05) {
    host.tick(.05);
    for (final p in pupils) {
      p.tick(.05);
    }
    each?.call(t);
    await Future<void>.value();
  }
}

/// Someone who plays the obstacle course well: looks at what comes next
/// and does the right thing in time.
void courseBot(CourseMini m) {
  final next = m.things
      .where((t) => !t.done && t.kind != Hurdle.star)
      .fold<Thing?>(null, (a, t) => a == null || t.z < a.z ? t : a);
  if (next == null) return;
  final away = next.z - m.dist, time = away / m.speed;
  switch (next.kind) {
    case Hurdle.block:
      if (time < 1.2 && next.lanes & (1 << m.lane) != 0) {
        final free = [0, 1, 2].firstWhere((l) => next.lanes & (1 << l) == 0);
        m.key(free < m.lane ? 'left' : 'right');
      }
    case Hurdle.wall:
    case Hurdle.hole:
      if (time < .2) m.key(' ');
    case Hurdle.bar:
      if (time < .3) m.key('down');
    case Hurdle.swing:
      if (time < .9) {
        final ball = m.swingX(next, time);
        var best = m.lane;
        for (var l = 0; l < 3; l++) {
          if ((CourseMini.lanes[l] - ball).abs() >
              (CourseMini.lanes[best] - ball).abs() + .2) {
            best = l;
          }
        }
        if (best != m.lane) m.key(best < m.lane ? 'left' : 'right');
      }
    case Hurdle.star:
      break;
  }
}

void paint(MiniGame g, Size size) {
  final rec = ui.PictureRecorder();
  g.paint(Canvas(rec), size);
  rec.endRecording().dispose();
}

/// What a decent player does in each game, once every twentieth of a second.
void bot(PartyClient p, math.Random r) {
  final m = p.mini;
  if (m is BombMini) {
    if (m.word.isNotEmpty && r.nextDouble() < .1) m.key(m.word[m.at]);
  } else if (m is TugMini) {
    if (m.word.isNotEmpty && r.nextDouble() < .14) m.key(m.word[m.at]);
  } else if (m is ChoiceMini) {
    if (m.choice < 0 && !m.shown && r.nextDouble() < .02) {
      m.key('${1 + r.nextInt(math.max(1, m.options))}');
    }
  } else if (m is SeaMini) {
    if (m.sum.isNotEmpty) {
      if (r.nextDouble() < .03) m.answer.split('').forEach(m.key);
    } else if (m.ready && r.nextDouble() < .05) {
      m.key(String.fromCharCode(97 + r.nextInt(m.size)));
      m.key('${r.nextInt(10)}');
    }
  } else if (m is RaceMini) {
    if (r.nextDouble() < .1) m.key(m.currentLetter);
  } else if (m is CourseMini) {
    courseBot(m);
  } else if (m is WallMini || m is TeamTowerMini) {
    cpuPlay(p, r);
  } else if (m is DrawMini) {
    if (m.drawing) {
      m.touch('down', Offset(300 + r.nextDouble() * 200, 200));
      m.touch('move', Offset(300 + r.nextDouble() * 200, 300));
      if (r.nextInt(4) == 0) m.touch('up', Offset.zero);
    } else if (m.left < 18 && r.nextDouble() < .01) {
      m.word.split('').forEach(m.key);
      m.key('enter');
    }
  }
}

final shots = Platform.environment['MINI_SHOTS'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every text and word exists in every language', () {
    final ca = groupStrings['ca']!.keys.toSet();
    for (final lang in ['ca', 'es', 'en']) {
      expect(groupStrings[lang]!.keys.toSet(), ca, reason: lang);
      expect(alikePairs[lang]!.length, alikeCount, reason: lang);
      expect(drawWords[lang]!.length, drawCount, reason: lang);
      expect(drawWords[lang]!.toSet().length, drawCount, reason: lang);
    }
    for (final id in groupMinis.keys) {
      expect(ca, containsAll(['m_$id', 'h_$id']));
    }
  });

  test('a whole round of each, on every screen size, with sane points',
      () async {
    for (final id in groupRules.keys) {
      for (final age in [9, 13]) {
        final (host, pupils) = await playing(id, age: age);
        final r = math.Random(2);
        var frame = 0;
        var ended = false;
        final extra = (extraSeconds[id] ?? 0.0) +
            (age == 13 ? olderExtra[id] ?? 0.0 : youngerExtra[id] ?? 0.0);
        await pass(host, pupils, 149 + extra, (t) {
          // Battleships ends as soon as a fleet is sunk.
          if (host.state.phase != Phase.play && t < 140 + extra) ended = true;
          if (ended || host.state.phase != Phase.play) return;
          if (frame++ % 40 == 0) {
            for (final p in pupils) {
              paint(p.mini!, const Size(400, 700));
              paint(p.mini!, const Size(1600, 300));
              paint(p.mini!, const Size(960, 540));
            }
          }
          for (final p in pupils) {
            bot(p, r);
          }
        });
        if (ended) {
          expect(id, 'sea');
          continue;
        }
        final a = host.state.avg(0), b = host.state.avg(1);
        // ignore: avoid_print
        print('$id $age: ${a.round()} ${b.round()}');
        for (final v in [a, b]) {
          expect(v, inInclusiveRange(200, 6000), reason: '$id $age');
        }
        expect(pupils.first.mini!.score, pupils.first.mine!.pts);
        await pass(host, pupils, 2);
        expect(host.state.phase, Phase.results);
        // (A bomb may still go off in the very last second.)
        expect(host.state.avg(0), greaterThanOrEqualTo(a - 80));
        expect(pupils.first.state!.group, isNull);
        host.next();
        expect(host.state.phase, Phase.board);
      }
    }
  });

  test('any keys and clicks at any time do no harm', () async {
    const keys = [
      'left',
      'right',
      ' ',
      'enter',
      'back',
      'a',
      'h',
      'z',
      '1',
      '9'
    ];
    for (final id in groupMinis.keys) {
      final (host, pupils) = await playing(id, n: 5, age: 13);
      final r = math.Random(3);
      await pass(host, pupils, 60, (_) {
        for (final p in pupils) {
          p.key(keys[r.nextInt(keys.length)]);
          p.touch(['down', 'move', 'up', 'hover'][r.nextInt(4)],
              Offset(r.nextDouble() * 960, r.nextDouble() * 540));
        }
        if (r.nextInt(20) == 0) {
          // (A short game may be over by now.)
          final m = pupils[r.nextInt(5)].mini;
          if (m != null) paint(m, const Size(960, 540));
        }
      });
      for (final p in pupils) {
        expect(p.mini?.score ?? 0, greaterThanOrEqualTo(0));
      }
    }
  });

  test('only games with enough players are picked', () async {
    final hub = LocalHub();
    final host = PartyHost(hub.link())..open();
    PartyClient(hub.link(), id: 'a')
      ..connect()
      ..join(name: 'A', look: 'fox');
    host
      ..setRounds(12)
      ..next();
    for (final id in host.state.picked) {
      expect(minPlayers[id], isNull, reason: id);
    }
  });

  test('a reload of the teacher\'s page in the middle of a game', () async {
    String? kept;
    final host = PartyHost(LocalHub().link(), store: (j) => kept = j)..open();
    host.state
      ..phase = Phase.board
      ..game = 'sea'
      ..rounds = 1;
    host
      ..next()
      ..next();
    final again = PartyHost(LocalHub().link());
    await again.open(saved: kept);
    again
      ..tick(1)
      ..tick(1);
    expect(again.state.phase, Phase.play);
    expect(again.state.group, isNotNull);
  });

  test('bomb: enough words throw it, and it goes off on its holders', () async {
    final (host, _) = await playing('bomb');
    final g = BombRules(1, host.state);
    final first = g.holder;
    final hot = g.team(first), cold = g.team(1 - first);
    expect(g.need, 3);
    g.move(cold.first, {'w': 1});
    expect(g.done, 0);
    for (var i = 0; i < 3; i++) {
      g.move(hot[i], {'w': 1});
    }
    expect(g.holder, 1 - first);
    final before = cold[1].pts, lucky = hot[4].pts;
    g.tick(30);
    expect(cold[1].pts, math.max(0, before - 50));
    expect(hot[4].pts, lucky + 60);
  });

  test('tug: the team that keeps the beat wins', () async {
    final (host, _) = await playing('tug');
    final g = TugRules(1, host.state);
    for (var i = 0; i < 100 && g.won < 0; i++) {
      for (final m in g.team(1)) {
        g.move(m, {'p': 2});
      }
      g.tick(.5);
    }
    expect(g.won, 1);
    expect(g.heats, [0, 1]);
  });

  test('alike: the majority of each team scores', () async {
    final (host, _) = await playing('alike');
    final g = AlikeRules(1, host.state);
    final red = g.team(0), blue = g.team(1);
    for (var i = 0; i < 5; i++) {
      g.move(red[i], {'n': 0, 'v': i < 2 ? 0 : 1});
      g.move(blue[i], {'n': 0, 'v': 0});
    }
    expect(g.view()['v'], isNull); // secret until the end
    g.tick(9);
    // The more of the team chose like you, the more points.
    expect([for (final m in red) m.pts], [63, 63, 125, 125, 125]);
    expect([for (final m in blue) m.pts], List.filled(5, AlikeRules.most));
  });

  test('thieves: whoever opens the same chest shares it', () async {
    final (host, _) = await playing('thieves');
    final g = ThievesRules(1, host.state);
    final all = g.everyone;
    g
      ..move(all[0], {'n': 0, 'v': 0})
      ..move(all[1], {'n': 0, 'v': 1})
      ..move(all[2], {'n': 0, 'v': 1})
      ..tick(9);
    expect(all[0].pts, g.chests[0]);
    expect(all[1].pts, (g.chests[1] / 2).round());
    expect(all[3].pts, 0);
  });

  test('sea: ships do not touch, and a team sinks them together', () async {
    for (var seed = 0; seed < 200; seed++) {
      final s = Sea(10, const [5, 4, 3, 3, 2, 2], math.Random(seed));
      expect({for (final ship in s.ships) ...ship}.length, 19);
    }
    final (host, _) = await playing('sea');
    final g = SeaRules(1, host.state)..run(SeaRules.longestPlace + 1);
    final red = g.team(0);
    final ship = g.seas[1].ships.last;
    g.move(red[0], {'c': ship[0], 'k': 0});
    expect(red[0].pts, 45);
    g.move(red[1], {'c': ship[0], 'k': 0}); // again: nothing
    expect(red[1].pts, 0);
    g.move(red[1], {'c': ship[1], 'k': 0});
    // What the team wins together is shared out among its players.
    final each = (SeaRules.shipPrize / red.length).round();
    expect(red[1].pts, 45 + each);
    expect(red[2].pts, each);
    for (final c in {for (final s in g.seas[1].ships) ...s}) {
      g.run(2); // the cannon loads between shots
      g.move(red[3], {'c': c, 'k': 0});
    }
    expect(g.beaten, [1, 0]);
    // The fleet is down: the game is over and nothing more is shot.
    expect(g.over, isTrue);
    final shots = g.seas[1].shots.length;
    g.move(red[4], {'c': 0, 'k': 0});
    expect(g.seas[1].shots.length, shots);
  });

  test('draw: the lines reach the team, and guesses score', () async {
    expect(plainWord('Avió'), plainWord('AVIO'));
    expect(guessed(drawWords['en']!.indexOf('ice cream'), 'icecream'), isTrue);
    expect(guessed(0, 'lluna'), isFalse);
    final (host, pupils) = await playing('draw');
    for (final p in pupils) {
      paint(p.mini!, const Size(960, 540));
    }
    final red = pupils.where((p) => p.mine!.team == 0).toList();
    final artist = red.firstWhere((p) => (p.mini! as DrawMini).drawing);
    final mate = red.firstWhere((p) => p != artist);
    artist
      ..touch('down', const Offset(400, 200))
      ..touch('move', const Offset(500, 200))
      ..touch('move', const Offset(500, 300))
      ..touch('up', const Offset(500, 300))
      ..touch('down', const Offset(400, 300))
      ..touch('move', const Offset(450, 300))
      ..touch('up', const Offset(450, 300));
    await pass(host, pupils, 1.5);
    final seen = (mate.mini! as DrawMini).lines[0];
    final mine = (artist.mini! as DrawMini).mine;
    expect([for (final l in seen) l.points.length], [3, 2]);
    expect((seen[0].points[1] - mine[0].points[1]).distance, lessThan(.002));

    mate
      ..key('z')
      ..key('enter');
    await pass(host, pupils, 1);
    expect(mate.mine!.pts, 0);
    (mate.mini! as DrawMini).word.split('').forEach(mate.key);
    mate.key('enter');
    await pass(host, pupils, 1);
    expect(mate.mine!.pts, greaterThan(90));
    expect(artist.mine!.pts, 83);
  });

  test('draw: everyone gets a turn', () async {
    final (host, pupils) = await playing('draw');
    final drew = <String>{};
    await pass(host, pupils, 149, (_) {
      for (final p in pupils) {
        if ((p.mini as DrawMini?)?.drawing ?? false) drew.add(p.id);
      }
    });
    // A few drawings in a game, and never the same hand twice in a team.
    expect(drew.length, inInclusiveRange(DrawRules.drawings * 2, 10));
  });

  test('friend: a click on the right one scores, on another does not',
      () async {
    final (_, pupils) = await playing('friend', age: 13);
    final g = pupils.first.mini! as FriendMini;
    expect(names, contains(g.name));
    for (var i = 0; i < 30; i++) {
      g.paint(Canvas(ui.PictureRecorder()), const Size(800, 450));
      final o = g.crowd[g.wanted];
      final before = g.score;
      g.pointer('down', Offset(o.x * 800, o.y - 35));
      expect(g.score, greaterThan(before));
    }
  });

  test('stop: the closer, the more points', () {
    final g = StopMini(1, MiniCtx());
    while (g.time < g.target - .01) {
      g.tick(.01);
    }
    g.key(' ');
    expect(g.score, 250);
    for (var i = 0; i < 300; i++) {
      g.tick(.01);
    }
    expect(g.stopped, isFalse);
  });

  testWidgets('pictures of every game', (t) async {
    for (final f in {'Lilita': 'LilitaOne-Regular', 'Rubik': 'Rubik-ExtraBold'}
        .entries) {
      final bytes = File('assets/fonts/${f.value}.ttf').readAsBytesSync();
      await (FontLoader(f.key)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
    for (final id in [...groupMinis.keys, ...liveMinis.keys]) {
      final age = id == 'sea' ? 13 : 9;
      final (host, pupils) = await playing(id, age: age);
      final r = math.Random(2);
      for (final (name, seconds) in [('a', 7.0), ('b', 5.0), ('c', 14.0)]) {
        await pass(host, pupils, seconds, (_) {
          for (final p in pupils) {
            paint(p.mini!, const Size(960, 540));
            bot(p, r);
          }
        });
        for (var i = 0; i < 2; i++) {
          final mini = i == 0
              ? pupils.first.mini!
              : pupils
                  .firstWhere(
                      (p) =>
                          p.mini is DrawMini && (p.mini! as DrawMini).drawing,
                      orElse: () => pupils.last)
                  .mini!;
          await t.runAsync(() async {
            final rec = ui.PictureRecorder();
            mini.paint(Canvas(rec), const Size(960, 540));
            final img = await rec.endRecording().toImage(960, 540);
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$shots/${id}_$name$i.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
          });
        }
      }
    }
  }, skip: shots == null);
}
