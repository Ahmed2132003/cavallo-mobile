/// Part AN1: fires a reel's view event exactly once per player session, when
/// the playback position first reaches
/// [ViewEventTracker.minReelWatchMs].
///
/// The reel player reports its position on every controller tick; this class
/// decides when that position is worth an event, so the rule lives in one
/// place and can be unit-tested without a player, a network or a widget tree.
library;

import 'dart:async';

import '../data/view_event_tracker.dart';

class ReelWatchReporter {
  ReelWatchReporter({required this.reelId, required this.record});

  final int reelId;

  /// Sends the event. The tracker never throws, so nothing here can fail.
  final Future<void> Function(int watchMs) record;

  bool _fired = false;

  /// Whether this session has already sent its event.
  bool get fired => _fired;

  /// Feed every playback position tick here. Positions below the minimum
  /// watch time do nothing; the first one at or above it sends one event and
  /// every later tick is ignored.
  void onPosition(Duration position) {
    if (_fired) return;
    final int watchMs = position.inMilliseconds;
    if (watchMs < ViewEventTracker.minReelWatchMs) return;
    _fired = true;
    unawaited(record(watchMs));
  }

  /// Allows one more event. Called when the reel is opened again.
  void reset() => _fired = false;
}
