import 'package:supabase_flutter/supabase_flutter.dart';

import 'party.dart';

/// Set these when building, for example:
///   flutter run -d chrome --dart-define-from-file=supabase.json
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get onlineConfigured => supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

/// The party over Supabase Realtime, with no database tables.
///
/// Everybody joins the channel [room]: it carries who is connected and the
/// teacher's state. Scores go up on a second channel that only the teacher
/// joins; the pupils post to it over HTTP, so a score is delivered once and
/// not to the whole class.
class SupabaseParty extends PartyLink {
  static const room = 'party';
  static const up = 'party-up';

  RealtimeChannel? _channel;
  RealtimeChannel? _up;
  bool _host = false;

  @override
  Future<void> connect(String id, {required bool host}) async {
    _host = host;
    final client = Supabase.instance.client;
    final ch =
        client.channel(room, opts: RealtimeChannelConfig(key: id, self: false));
    _channel = ch;
    void heard(Map<String, dynamic> m) {
      final p = m['payload'];
      onUp?.call(p is Map ? Map<String, dynamic>.from(p) : m);
    }

    ch.onPresenceSync((_) {
      final all = <String, Map<String, dynamic>>{};
      for (final s in ch.presenceState()) {
        if (s.presences.isEmpty) continue;
        all[s.key] = Map<String, dynamic>.from(s.presences.last.payload);
      }
      onPresence?.call(all);
    }).onBroadcast(
        event: 'state',
        callback: (m) {
          final p = m['payload'];
          onState?.call(p is Map ? Map<String, dynamic>.from(p) : m);
        });
    if (host) ch.onBroadcast(event: 'up', callback: heard);
    ch.subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        onStatus?.call(true);
      } else if (status == RealtimeSubscribeStatus.channelError ||
          status == RealtimeSubscribeStatus.timedOut ||
          status == RealtimeSubscribeStatus.closed) {
        onStatus?.call(false);
      }
    });
    final scores = client.channel(up);
    _up = scores;
    if (host) {
      scores.onBroadcast(event: 'up', callback: heard).subscribe();
    }
  }

  @override
  Future<void> track(Map<String, dynamic> me) async => _channel?.track(me);

  @override
  Future<void> sendState(Map<String, dynamic> state) async {
    if (!_host) return;
    await _channel?.sendBroadcastMessage(event: 'state', payload: state);
  }

  bool _httpWorks = false;
  bool _viaRoom = false;

  /// What goes up by HTTP is not arriving: from now on it goes to the
  /// room, where the teacher's page listens too. Everyone in the room is
  /// sent it, so it costs a message for each pupil: [slow] tells the game
  /// to send less often.
  @override
  void doubt() => _viaRoom = true;

  @override
  bool get slow => _viaRoom;

  @override
  Future<void> sendUp(Map<String, dynamic> msg) async {
    if (_viaRoom) {
      try {
        await _channel?.sendBroadcastMessage(event: 'up', payload: msg);
      } catch (_) {}
      return;
    }
    try {
      // Never wait for ever: the next scores must be able to go out.
      await _up!
          .httpSend(event: 'up', payload: msg)
          .timeout(const Duration(seconds: 3));
      _httpWorks = true;
    } catch (_) {
      // A server with no HTTP door: send it to the room, where only the
      // teacher listens. But once that door has worked, a failure means the
      // server is busy, and a message to the whole room would make it worse:
      // this one is dropped and the next one carries the newer score.
      if (_httpWorks) return;
      try {
        await _channel?.sendBroadcastMessage(event: 'up', payload: msg);
      } catch (_) {}
    }
  }

  @override
  Future<void> close() async {
    final client = Supabase.instance.client;
    final ch = _channel, scores = _up;
    _channel = _up = null;
    if (ch != null) {
      try {
        await ch.untrack();
      } catch (_) {}
      await client.removeChannel(ch);
    }
    if (scores != null) await client.removeChannel(scores);
  }
}
