// Try the whole board game on one computer, with bots as pupils and no
// Supabase:
//   flutter run -d chrome -t tool/preview_party.dart
// You are the teacher: join (or just run the game) and press the buttons.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:joc_rally/main.dart';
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
    link.onState = (j) {
      final s = PartyState.fromJson(j);
      playing = s.phase == Phase.play;
      if (playing && s.round != round) {
        round = s.round;
        points = 0;
      }
    };
    await link.connect(id, host: false);
    // They walk in one by one, like a class does.
    Timer(Duration(milliseconds: 600 * n), () {
      link.track({'name': e.key, 'look': e.value});
    });
    Timer.periodic(const Duration(seconds: 2), (_) {
      if (!playing) return;
      points += skill * 2 * (.6 + r.nextDouble() * .8);
      link.sendUp({'id': id, 'round': round, 'p': points.round()});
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
