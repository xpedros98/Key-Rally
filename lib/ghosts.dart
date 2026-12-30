// The others playing the same minigame at the same time, seen alongside as
// ghosts. They are company, not a scoreboard: a few of them, always about
// where this player is, and never so far in front that there is no hope.
import 'dart:math' as math;

import 'minigames.dart';

/// One of the others while they ride along.
class Ghost {
  Ghost(this.who, this.slot) : ahead = who.ahead.toDouble();
  Rival who;

  /// A place of its own among the ghosts, kept while it is here: so that
  /// several with the same points do not stand on top of one another.
  final int slot;

  /// Points in front of this player, eased between one message and the next.
  double ahead;

  /// How much of it is there, from 0 to 1: they fade in and out.
  double seen = 0;
  bool leaving = false;

  /// [ahead] as a distance: the real order, but the more points the less
  /// each one counts, up to [front] ahead and [back] behind. [half] points
  /// go about half of the way.
  double gap(double front, double back, double half) =>
      (ahead >= 0 ? front : back) * ahead / (ahead.abs() + half);
}

/// The few who ride along: the closest in points. Whoever is chosen stays
/// until they are gone or have got much further away than somebody else.
class Ghosts {
  Ghosts([this.most = 4]);
  final int most;
  final all = <Ghost>[];
  double _asked = 9;

  static const _fade = .7; // seconds to come or go

  /// Call every frame. [fits] says who can be shown at all.
  void tick(double dt, List<Rival> Function()? rivals,
      {bool Function(Rival r)? fits}) {
    _asked += dt;
    if (_asked >= .3) {
      _asked = 0;
      _choose([
        for (final r in rivals?.call() ?? const <Rival>[])
          if (fits == null || fits(r)) r
      ]);
    }
    for (final g in all) {
      g.ahead += (g.who.ahead - g.ahead) * math.min(1.0, dt * 1.2);
      g.seen = (g.seen + (g.leaving ? -dt : dt) / _fade).clamp(0.0, 1.0);
    }
    all.removeWhere((g) => g.leaving && g.seen <= 0);
  }

  void _choose(List<Rival> here) {
    final byId = {for (final r in here) r.id: r};
    for (final g in all) {
      final r = byId.remove(g.who.id);
      if (r == null) {
        g.leaving = true;
      } else {
        g.who = r;
      }
    }
    final others = byId.values.toList()
      ..sort((a, b) => a.ahead.abs().compareTo(b.ahead.abs()));
    if (others.isEmpty) return;
    if (all.length >= most && !all.any((g) => g.leaving)) {
      // One at a time, and only when it is worth it.
      final far = all.reduce(
          (a, b) => a.who.ahead.abs() >= b.who.ahead.abs() ? a : b);
      if (far.who.ahead.abs() > others.first.ahead.abs() * 2 + 40) {
        far.leaving = true;
      }
    }
    for (final r in others) {
      if (all.length >= most) break;
      final taken = {for (final g in all) g.slot};
      var slot = 0;
      while (taken.contains(slot)) {
        slot++;
      }
      all.add(Ghost(r, slot));
    }
  }

  void clear() => all.clear();

  Ghost? of(String id) {
    for (final g in all) {
      if (g.who.id == id) return g;
    }
    return null;
  }
}
