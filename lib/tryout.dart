// Trying the minigames out from the teacher's page: one game at a time, on
// this computer only, with players moved by the computer wherever a game
// needs company.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'group.dart';
import 'minigames.dart';
import 'minigames_extra.dart';
import 'minigames_group.dart';
import 'minigames_live.dart';
import 'minigames_tunnel.dart';
import 'minigames_wall.dart';
import 'party.dart';

/// What the computer's players look like, in the order they come in.
const cpuLooks = ['robot', 'owl', 'frog'];

/// The minigames that need, or are better with, someone else in the room.
bool playedTogether(String game) =>
    groupMinis.containsKey(game) || liveMinis.containsKey(game);

/// How many players the computer adds to try [game] out: enough for the
/// ones that need four in the room, and none for those played alone.
int cpuCount(String game) => playedTogether(game)
    ? math.max(cpuLooks.length, (minPlayers[game] ?? 0) - 1)
    : const {'jump', 'tower', 'tunnel', 'maze'}.contains(game)
        ? cpuLooks.length // the ghosts that ride along
        : 0;

/// One minigame being tried out: a room of its own with the teacher, the
/// computer's players and nobody else. Nothing leaves this computer.
class Tryout {
  Tryout(this.game, {math.Random? random}) : _r = random ?? math.Random();

  final String game;
  final math.Random _r;
  final hub = LocalHub();
  late final PartyHost host;
  late final PartyClient me;
  final cpus = <PartyClient>[];
  double _since = 0;
  bool closed = false;

  Future<void> open(
      {required String name,
      required String look,
      int? color,
      String ride = 'scooter',
      String lang = 'ca',
      int age = 9,
      String Function(String key)? text}) async {
    host = PartyHost(hub.link(), random: _r, id: 'me');
    await host.open();
    host.setAge(age);
    me = PartyClient(host.seat(), id: 'me')..lang = lang;
    if (text != null) me.text = text;
    await me.connect();
    await me.join(name: name, look: look, color: color, ride: ride);
    for (var i = 0; i < cpuCount(game); i++) {
      final c = PartyClient(hub.link(), id: 'cpu$i')..lang = lang;
      if (text != null) c.text = text;
      await c.connect();
      await c.join(name: 'CPU ${i + 1}', look: cpuLooks[i % cpuLooks.length]);
      cpus.add(c);
    }
    host.tryGame(game);
  }

  /// Call every frame.
  void tick(double dt) {
    if (closed) return;
    host.tick(dt);
    me.tick(dt);
    for (final c in cpus) {
      c.tick(dt);
    }
    // The computer's players think twenty times a second.
    _since += dt;
    while (_since >= .05) {
      _since -= .05;
      for (final c in cpus) {
        if (c.playing) cpuPlay(c, _r);
      }
    }
  }

  bool get over => host.state.phase != Phase.play;

  Future<void> close() async {
    if (closed) return;
    closed = true;
    for (final c in cpus) {
      await c.close();
    }
    await me.close();
    await host.close();
  }
}

/// A turn of one of the computer's players, twenty times a second: a
/// decent rival, not an unbeatable one.
void cpuPlay(PartyClient p, math.Random r) {
  final m = p.mini;
  if (m is SeaMini) {
    if (m.placing) {
      // A few moves, then down it goes wherever there is room.
      if (m.shipNow == null) return;
      final x = r.nextDouble();
      if (x < .06) {
        m.key(const ['left', 'right', 'up', 'down', ' '][r.nextInt(5)]);
      } else if (x < .09) {
        m.key('enter');
      }
      return;
    }
    if (m.sum.isNotEmpty) {
      if (r.nextDouble() < .012) m.answer.split('').forEach(m.key);
    } else if (m.ready && r.nextDouble() < .02) {
      m.fire(r.nextInt(m.size * m.size));
    }
  } else if (m is RaceMini) {
    if (r.nextDouble() < .09) m.key(m.currentLetter);
  } else if (m is CourseMini) {
    // Good, but it nods off now and then.
    if (r.nextDouble() < .93) cpuCourse(m);
  } else if (m is JumpMini) {
    if (r.nextDouble() < .9) cpuJump(m);
  } else if (m is TeamTowerMini) {
    cpuTower(m.inner, r);
  } else if (m is TowerMini) {
    cpuTower(m, r);
  } else if (m is TunnelMini) {
    if (r.nextDouble() < .3) cpuTunnel(m);
  } else if (m is MazeMini) {
    if (r.nextDouble() < .07) cpuMaze(m, r);
  } else if (m is WallMini) {
    // Towards the column where the brick falls deepest, then down.
    if (m.piece.isEmpty || r.nextDouble() > .22) return;
    var best = m.px, deep = m.landingAt();
    for (var x = 0; x < m.box.wide; x++) {
      if (!m.box.fits(m.piece, x, m.py)) continue;
      final y = m.landingAt(x);
      if (y > deep) {
        deep = y;
        best = x;
      }
    }
    if (best != m.px) {
      m.key(best < m.px ? 'left' : 'right');
    } else if (r.nextDouble() < .1) {
      m.key('up');
    } else {
      m.key(' ');
    }
  } else if (m is DrawMini) {
    if (m.shown) return;
    if (m.drawing) {
      // No artist: a curl here and there.
      if (r.nextDouble() > .02) return;
      final x = .2 + r.nextDouble() * .6, y = .25 + r.nextDouble() * .5;
      final size = .05 + r.nextDouble() * .15;
      m.send({
        'n': m.number('n'),
        's': '${r.nextInt(5)}${[
          for (var i = 0; i <= 14; i++)
            packPoint(Offset(x + size * math.cos(i * .45),
                y + size * 1.6 * math.sin(i * .45)))
        ].join()}',
      });
    } else if (m.left < 14 && r.nextDouble() < .006) {
      m.word.split('').forEach(m.key);
      m.key('enter');
    }
  }
}

/// The pagoda: drops the floor when it is about over the top one, and
/// misses now and then.
void cpuTower(TowerMini m, math.Random r) {
  if (m.floors.isEmpty) return;
  if ((m.x - m.floors.last.x).abs() < 9 && r.nextDouble() < .5) m.key(' ');
  if (r.nextDouble() < .004) m.key(' ');
}

/// The tunnel: the short way to the nearest lane that the next row leaves
/// free.
void cpuTunnel(TunnelMini m) {
  final next = m.rows.where((x) => !x.passed).firstOrNull;
  if (next == null || next.at - m.gone > m.speed * .9) return;
  final shut = {for (final h in next.hazards) ...h.lanes};
  for (var d = 0; d <= ring ~/ 2; d++) {
    for (final way in const [1, -1]) {
      if (shut.contains((m.lane + d * way) % ring)) continue;
      if (d > 0) m.key(way > 0 ? 'right' : 'left');
      return;
    }
  }
}

/// The maze: along the good way, and now and then a wrong turn.
void cpuMaze(MazeMini m, math.Random r) {
  const ways = ['up', 'left', 'down', 'right'];
  final i = m.route.indexOf(m.at);
  if (i < 0 || i + 1 >= m.route.length || r.nextDouble() < .15) {
    m.key(ways[r.nextInt(4)]);
    return;
  }
  final step = m.route[i + 1] - m.at;
  m.key(step == 1
      ? 'right'
      : step == -1
          ? 'left'
          : step > 0
              ? 'down'
              : 'up');
}

/// The log jump: over the logs and the ponds, under the birds.
void cpuJump(JumpMini m) {
  for (final t in m.things) {
    final ahead = t.x - 150;
    if (t.hit || ahead < -10) continue;
    switch (t.kind) {
      case JumpKind.log:
      case JumpKind.stack:
        if (ahead < m.speed * .28 + 30) m.key(' ');
      case JumpKind.pond:
        if (ahead < 34) m.key(' ');
      case JumpKind.bird:
        if (ahead < 130 && m.grounded) m.key('down');
      case JumpKind.platform:
      case JumpKind.star:
        break;
    }
  }
}

/// The obstacle course: looks at what comes next and does the right thing
/// in time.
void cpuCourse(CourseMini m) {
  final next = m.things
      .where((t) => !t.done && t.kind != Hurdle.star)
      .fold<Thing?>(null, (a, t) => a == null || t.z < a.z ? t : a);
  if (next == null) return;
  final away = next.z - m.dist, time = away / m.speed;
  switch (next.kind) {
    case Hurdle.block:
      if (time < 1.2 && next.lanes & (1 << m.lane) != 0) {
        final free = [0, 1, 2]
            .firstWhere((l) => next.lanes & (1 << l) == 0, orElse: () => -1);
        if (free >= 0) m.key(free < m.lane ? 'left' : 'right');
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
