// Try the shared race (seen as endless road or circuit) with bots, no
// Supabase needed:
//   flutter run -d chrome -t tool/preview_online.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:joc_rally/main.dart';
import 'package:joc_rally/online.dart';
import 'package:joc_rally/settings.dart';

class BotLink extends RoadLink {
  final bots = <String, Map<String, dynamic>>{
    'b1': {'name': 'Laia', 'look': 'panda', 'color': 0xFF26C6F0, 'pos': 30},
    'b2': {'name': 'Marc', 'look': 'bear', 'color': 0xFFF0B429, 'pos': 22},
    'b3': {'name': 'Aisha', 'look': 'mouse', 'pos': 14},
    'b4': {'name': 'Jordi el Ràpid', 'look': 'owl', 'pos': 6},
    'b5': {'name': 'Kenji', 'look': 'cat', 'color': 0xFFE2457D, 'pos': 2},
  };
  final speeds = {'b1': 3.2, 'b2': 2.6, 'b3': 2.9, 'b4': 3.6, 'b5': 2.4};
  @override
  Future<void> connect(String myId) async {
    onStatus!(true);
    onDrivers!(bots);
    Timer.periodic(const Duration(seconds: 1), (_) {
      bots.forEach((id, b) {
        b['pos'] = (b['pos'] as num) +
            speeds[id]! * (.8 + math.Random().nextDouble() * .4);
        onMove!({'id': id, 'pos': b['pos'], 'wpm': (speeds[id]! * 12).round()});
      });
    });
  }

  @override
  Future<void> announce(Map<String, dynamic> me) async {}
  @override
  Future<void> move(Map<String, dynamic> update) async {}
  @override
  Future<void> close() async {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final fresh = Uri.base.queryParameters['fresh'] != null;
  final s = Settings();
  if (!fresh) {
    s
      ..name = 'Xavi'
      ..animal = 'fox';
  }
  final q = Uri.base.queryParameters;
  s
    ..practice = q['practice'] ?? 'words'
    ..lesson = int.tryParse(q['lesson'] ?? '') ?? 0
    ..mathLevel = int.tryParse(q['math'] ?? '') ?? 0;
  runApp(RallyApp(settings: s, newLink: BotLink.new));
}
