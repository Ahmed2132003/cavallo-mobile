import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/analytics_tracking/data/view_event_tracker.dart';
import 'package:social_commerce_app/features/analytics_tracking/presentation/reel_watch_reporter.dart';

/// Part AN1: the reel view threshold rule. The reporter is plain Dart on
/// purpose, so the "one event per open, only after the minimum watch time"
/// contract is testable without a player, a widget tree or a network.
void main() {
  const int minMs = ViewEventTracker.minReelWatchMs;

  late List<int> sent;
  late ReelWatchReporter reporter;

  setUp(() {
    sent = <int>[];
    reporter = ReelWatchReporter(
      reelId: 42,
      record: (int watchMs) async => sent.add(watchMs),
    );
  });

  test('sends nothing below the minimum watch time', () async {
    reporter.onPosition(Duration.zero);
    reporter.onPosition(const Duration(milliseconds: minMs - 1));
    await Future<void>.delayed(Duration.zero);

    expect(sent, isEmpty);
    expect(reporter.fired, isFalse);
  });

  test('sends exactly one event when the position reaches the threshold',
      () async {
    reporter.onPosition(const Duration(milliseconds: minMs));
    reporter.onPosition(const Duration(milliseconds: minMs + 1500));
    reporter.onPosition(const Duration(seconds: 30));
    await Future<void>.delayed(Duration.zero);

    expect(sent, <int>[minMs]);
    expect(reporter.fired, isTrue);
  });

  test('a position that jumps past the threshold still sends one event',
      () async {
    reporter.onPosition(const Duration(seconds: 12));
    await Future<void>.delayed(Duration.zero);

    expect(sent, <int>[12000]);
  });

  test('reset allows exactly one more event (reel opened again)', () async {
    reporter.onPosition(const Duration(seconds: 4));
    await Future<void>.delayed(Duration.zero);
    reporter.reset();
    reporter.onPosition(const Duration(seconds: 5));
    reporter.onPosition(const Duration(seconds: 6));
    await Future<void>.delayed(Duration.zero);

    expect(sent, <int>[4000, 5000]);
  });
}
