import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/stories/presentation/story_upload_queue_provider.dart';
import 'package:social_commerce_app/features/stories/presentation/story_upload_status_banner.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

class _SeededQueue extends StoryUploadQueueNotifier {
  _SeededQueue(this.seed);
  final List<UploadTask> seed;

  @override
  List<UploadTask> build() => seed;
}

UploadTask _failed(String id, {bool quota = false}) => UploadTask(
  id: id,
  mediaFile: File('x.jpg'),
  attempt: 1,
  status: UploadTaskStatus.failed,
  cancelToken: CancelToken(),
  errorMessage: 'msg',
  quotaExceeded: quota,
);

Widget _app(List<UploadTask> tasks) {
  return ProviderScope(
    overrides: [
      storyUploadQueueProvider.overrideWith(() => _SeededQueue(tasks)),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: StoryUploadStatusBanner()),
    ),
  );
}

void main() {
  testWidgets('quota-failed task hides retry but keeps discard', (
    tester,
  ) async {
    await tester.pumpWidget(_app([_failed('q', quota: true)]));
    await tester.pump();
    expect(
      find.byKey(const Key('storyUploadStatusBanner_retry_q')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('storyUploadStatusBanner_discard_q')),
      findsOneWidget,
    );
  });

  testWidgets('ordinary failed task still shows retry', (tester) async {
    await tester.pumpWidget(_app([_failed('n')]));
    await tester.pump();
    expect(
      find.byKey(const Key('storyUploadStatusBanner_retry_n')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('storyUploadStatusBanner_discard_n')),
      findsOneWidget,
    );
  });

  testWidgets('mixed queue: only the quota row loses retry', (tester) async {
    await tester.pumpWidget(_app([_failed('q', quota: true), _failed('n')]));
    await tester.pump();
    expect(
      find.byKey(const Key('storyUploadStatusBanner_retry_q')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('storyUploadStatusBanner_retry_n')),
      findsOneWidget,
    );
  });
}
