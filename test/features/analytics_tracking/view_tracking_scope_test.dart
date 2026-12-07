import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/analytics_tracking/data/view_event_tracker.dart';
import 'package:social_commerce_app/features/analytics_tracking/presentation/view_tracking_scope.dart';

/// Part AN1: `ViewTrackingScope` is what makes the product and post detail
/// screens record a view at all. These tests pin the two things that matter:
/// it fires once when the screen opens, and a different item (a different
/// key) records its own view.
class _RecordingTracker extends ViewEventTracker {
  _RecordingTracker() : super(dio: Dio());

  final List<String> calls = <String>[];

  @override
  Future<ViewRecordResult> record({
    required ViewTargetType type,
    required int targetId,
    int? watchMs,
  }) async {
    calls.add('${type.name}:$targetId');
    return ViewRecordResult.recorded;
  }
}

Widget _app(
  ViewEventTracker tracker, {
  required Key key,
  required ViewTargetType targetType,
  required int targetId,
}) {
  return ProviderScope(
    overrides: [viewEventTrackerProvider.overrideWithValue(tracker)],
    child: MaterialApp(
      home: ViewTrackingScope(
        key: key,
        targetType: targetType,
        targetId: targetId,
        child: const Text('detail'),
      ),
    ),
  );
}

void main() {
  testWidgets('records one product view when the screen opens', (
    tester,
  ) async {
    final tracker = _RecordingTracker();

    await tester.pumpWidget(
      _app(
        tracker,
        key: const ValueKey<String>('view-product-7'),
        targetType: ViewTargetType.product,
        targetId: 7,
      ),
    );
    await tester.pumpAndSettle();

    expect(tracker.calls, <String>['product:7']);
  });

  testWidgets('records one post view when the screen opens', (tester) async {
    final tracker = _RecordingTracker();

    await tester.pumpWidget(
      _app(
        tracker,
        key: const ValueKey<String>('view-post-11'),
        targetType: ViewTargetType.post,
        targetId: 11,
      ),
    );
    await tester.pumpAndSettle();

    expect(tracker.calls, <String>['post:11']);
  });

  testWidgets('a rebuild of the same scope does not record again', (
    tester,
  ) async {
    final tracker = _RecordingTracker();

    await tester.pumpWidget(
      _app(
        tracker,
        key: const ValueKey<String>('view-product-7'),
        targetType: ViewTargetType.product,
        targetId: 7,
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _app(
        tracker,
        key: const ValueKey<String>('view-product-7'),
        targetType: ViewTargetType.product,
        targetId: 7,
      ),
    );
    await tester.pumpAndSettle();

    expect(tracker.calls, <String>['product:7']);
  });

  testWidgets('opening another item records its own view', (tester) async {
    final tracker = _RecordingTracker();

    await tester.pumpWidget(
      _app(
        tracker,
        key: const ValueKey<String>('view-product-7'),
        targetType: ViewTargetType.product,
        targetId: 7,
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _app(
        tracker,
        key: const ValueKey<String>('view-product-8'),
        targetType: ViewTargetType.product,
        targetId: 8,
      ),
    );
    await tester.pumpAndSettle();

    expect(tracker.calls, <String>['product:7', 'product:8']);
  });
}
