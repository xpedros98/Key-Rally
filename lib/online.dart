import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'game.dart';

/// Set these when building, for example:
///   flutter run -d chrome --dart-define-from-file=supabase.json
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get onlineConfigured => supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

/// Letters between a new driver and the last one on the road.
const spawnGap = 6.0;

/// Seconds between position updates. Each one costs a Supabase message per
/// receiver, so keep it low; the others are animated in between.
const sendEvery = 1.0;

/// How the road talks to the other players. [SupabaseLink] in the app,
/// a fake in the tests.
abstract class RoadLink {
  /// Who is on the road: id to {name, look, pos}. Called on every change.
  void Function(Map<String, Map<String, dynamic>> drivers)? onDrivers;

  /// One driver moved: {id, pos, wpm}.
  void Function(Map<String, dynamic> update)? onMove;

  /// Connected (true) or lost (false).
  void Function(bool live)? onStatus;

  Future<void> connect(String myId);
  Future<void> announce(Map<String, dynamic> me);
  Future<void> move(Map<String, dynamic> update);
  Future<void> close();
}

/// No server: you ride the road by yourself.
class NoLink extends RoadLink {
  @override
  Future<void> connect(String myId) async => onStatus?.call(true);
  @override
  Future<void> announce(Map<String, dynamic> me) async {}
  @override
  Future<void> move(Map<String, dynamic> update) async {}
  @override
  Future<void> close() async {}
}

class SupabaseLink extends RoadLink {
  /// One channel for everybody, however each player sees the road.
  static const room = 'road';
  RealtimeChannel? _channel;

  @override
  Future<void> connect(String myId) async {
    final client = Supabase.instance.client;
    final ch = client.channel(room,
        opts: RealtimeChannelConfig(key: myId, self: false));
    _channel = ch;
    ch
        .onPresenceSync((_) {
          final drivers = <String, Map<String, dynamic>>{};
          for (final s in ch.presenceState()) {
            if (s.presences.isEmpty) continue;
            drivers[s.key] =
                Map<String, dynamic>.from(s.presences.last.payload);
          }
          onDrivers?.call(drivers);
        })
        .onBroadcast(
            event: 'move',
            callback: (m) {
              final p = m['payload'];
              onMove?.call(p is Map ? Map<String, dynamic>.from(p) : m);
            })
        .subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            onStatus?.call(true);
          } else if (status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut ||
              status == RealtimeSubscribeStatus.closed) {
            onStatus?.call(false);
          }
        });
  }

  @override
  Future<void> announce(Map<String, dynamic> me) async => _channel?.track(me);

  @override
  Future<void> move(Map<String, dynamic> update) async =>
      _channel?.sendBroadcastMessage(event: 'move', payload: update);

  @override
  Future<void> close() async {
    final ch = _channel;
    _channel = null;
    if (ch == null) return;
    try {
      await ch.untrack();
    } catch (_) {}
    await Supabase.instance.client.removeChannel(ch);
  }
}

/// Another player, as this device sees them.
class Driver extends Rider {
  Driver(super.id, super.name, super.look, double pos) : reported = pos {
    this.pos = pos;
  }

  double reported; // last position they sent
  double speed = 0; // letters per second, guessed from their updates
  double since = 0; // seconds since their last update
  bool heard = false; // had an update, not just the join message
}

enum RoadStatus { connecting, live, lost }

/// The shared online race: who is on it, where, and the ranking. Everyone
/// connected rides the same road. [circuit] only changes how this player
/// sees it: as a loop where laps are counted instead of a straight line.
class Road extends ChangeNotifier {
  Road(this.link, this.game,
      {required this.myId,
      required this.myName,
      this.circuit = false,
      this.myLook = 'fox',
      this.myColor,
      this.myVehicle = 'scooter'});

  final RoadLink link;
  final Game game;
  final String myId;
  final String myName;
  final String myLook;
  final int? myColor;
  final String myVehicle;
  final bool circuit;

  RoadStatus status = RoadStatus.connecting;
  final Map<String, Driver> drivers = {};
  bool _placed = false;
  double _sinceSend = 0;
  double _lastSent = double.nan;

  /// An animal for a player who did not say, the same on every screen.
  static String lookFor(String id) {
    const looks = ['frog', 'rabbit', 'owl'];
    return looks[id.codeUnits.fold<int>(0, (a, c) => a * 31 + c) % 3];
  }

  Future<void> join() async {
    link
      ..onStatus = (live) {
        status = live ? RoadStatus.live : RoadStatus.lost;
        notifyListeners();
      }
      ..onDrivers = _drivers
      ..onMove = _move;
    game.others = drivers.values;
    game.startOnline(circuit: circuit);
    await link.connect(myId);
  }

  Future<void> leave() async {
    await link.close();
    drivers.clear();
  }

  /// Where a newcomer starts: just behind the last driver.
  double get spawnPoint {
    if (drivers.isEmpty) return 0;
    return drivers.values.map((d) => d.pos).reduce(math.min) - spawnGap;
  }

  void _drivers(Map<String, Map<String, dynamic>> all) {
    drivers.removeWhere((id, _) => !all.containsKey(id));
    var newcomer = false;
    all.forEach((id, p) {
      if (id == myId || drivers.containsKey(id)) return;
      newcomer = true;
      final pos = (p['pos'] as num?)?.toDouble() ?? 0;
      drivers[id] =
          Driver(id, '${p['name'] ?? '?'}', '${p['look'] ?? lookFor(id)}', pos)
            ..color = (p['color'] as num?)?.toInt()
            ..vehicle = '${p['ride'] ?? 'scooter'}';
    });
    // Someone new only knows where we started, so tell them where we are.
    if (newcomer && _placed) _send();
    notifyListeners();
  }

  void _move(Map<String, dynamic> m) {
    final d = drivers[m['id']];
    if (d == null) return;
    final pos = (m['pos'] as num).toDouble();
    if (d.heard) {
      final v = (pos - d.reported) / math.max(d.since, .2);
      d.speed = d.speed * .5 + v.clamp(0.0, 20.0) * .5;
    }
    d.reported = pos;
    d.since = 0;
    d.heard = true;
    d.wpm = (m['wpm'] as num?)?.toInt() ?? d.wpm;
    notifyListeners();
  }

  /// Call every frame.
  void tick(double dt) {
    for (final d in drivers.values) {
      d.since += dt;
      // Guess where they are now, for up to two seconds without news.
      final guess = d.reported + d.speed * math.min(d.since, 2.0);
      d.pos += (guess - d.pos) * math.min(1.0, dt * 4);
    }
    if (game.mode != Mode.running) return;
    if (!_placed) {
      // The countdown gave time to hear where everyone is.
      _placed = true;
      game.placeAt(spawnPoint);
      link.announce({
        'name': myName,
        'look': myLook,
        'color': myColor,
        'ride': myVehicle,
        'pos': game.target,
      });
      _send();
    }
    _sinceSend += dt;
    if (_sinceSend >= sendEvery && game.target != _lastSent) _send();
  }

  void _send() {
    _sinceSend = 0;
    _lastSent = game.target;
    link.move({'id': myId, 'pos': game.target, 'wpm': game.wpm});
  }

  /// Everyone on the road, first place first. The player has id [myId].
  List<Rider> get ranking {
    final me = Rider(myId, myName, myLook)
      ..color = myColor
      ..vehicle = myVehicle
      ..pos = game.position
      ..wpm = game.wpm;
    return [me, ...drivers.values]..sort((a, b) => b.pos.compareTo(a.pos));
  }
}
