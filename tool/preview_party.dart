// Try the whole board game on one computer, with bots as pupils and no
// Supabase:
//   flutter run -d chrome -t tool/preview_party.dart
// You are the teacher: join (or just run the game) and press the buttons.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/minigames_group.dart';
import 'package:joc_rally/party.dart';
import 'package:joc_rally/settings.dart';

const _bots = {
  'Laia': 'panda',
  'Marc': 'bear',
  'Aisha': 'mouse',
  'Jordi': 'owl',
  'Kenji': 'cat',
  'Paula': 'frog',
  'Nil': 'rabbit',
  'Sara': 'fox',
  'Pol': 'panda',
};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hub = LocalHub();
  final r = math.Random();
  var n = 0;
  for (final e in _bots.entries) {
    final link = hub.link();
    final id = 'bot${n++}';
    final skill = 6 + r.nextDouble() * 14; // points a second
    var round = -1, points = 0.0, playing = false;
    final client = PartyClient(link, id: id);
    client.addListener(() {
      final s = client.state;
      if (s == null) return;
      playing = s.phase == Phase.play;
      if (playing && s.round != round) {
        round = s.round;
        points = 0;
      }
    });
    await client.connect();
    // They walk in one by one, like a class does.
    Timer(Duration(milliseconds: 600 * n), () {
      client.join(name: e.key, look: e.value);
    });
    Timer.periodic(const Duration(seconds: 2), (_) {
      if (!playing || client.mini is GroupMini) return;
      points += skill * 2 * (.6 + r.nextDouble() * .8);
      link.sendUp({'id': id, 'round': round, 'p': points.round()});
    });
    // And they roll the die when it is their turn.
    Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (client.canReady && r.nextDouble() < .2) client.ready();
      if (client.canRoll && r.nextDouble() < .3) client.roll();
    });
    // The games played together: they really play them.
    Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!playing || client.mini is! GroupMini) return;
      client.tick(.05);
      _play(client, r);
    });
  }
  runApp(PartyApp(
      settings: await Settings.load(),
      newLink: hub.link,
      admin: true,
      pin: '',
      pid: 'teacher',
      online: false));
}

/// A bot's turn, twenty times a second.
void _play(PartyClient p, math.Random r) {
  final m = p.mini;
  if (m is BombMini) {
    if (m.word.isNotEmpty && r.nextDouble() < .08) m.key(m.word[m.at]);
  } else if (m is TugMini) {
    final n = m.beat.round();
    if ((m.beat - n).abs() < .06 && r.nextDouble() < .6) {
      m.key(n.isEven ? 'left' : 'right');
    }
  } else if (m is ChoiceMini) {
    if (m.choice < 0 && !m.shown && m.options > 0 && r.nextDouble() < .015) {
      m.choose(r.nextInt(m.options));
    }
  } else if (m is SeaMini) {
    if (m.sum.isNotEmpty) {
      if (r.nextDouble() < .01) m.answer.split('').forEach(m.key);
    } else if (m.ready && r.nextDouble() < .015) {
      m.fire(r.nextInt(m.size * m.size));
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
