import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/network/api_failure.dart';
import 'package:social_commerce_app/features/stories/data/story_creation_repository.dart';
import 'package:social_commerce_app/features/stories/presentation/story_upload_queue_provider.dart';

class _FakeRepo implements StoryCreationRepository {
  _FakeRepo(this.failure);
  final ApiFailure failure;
  int calls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #uploadStoryMedia) {
      calls++;
      return Future<Never>.error(
        DioException(
          requestOptions: RequestOptions(path: '/stories/'),
          error: failure,
        ),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

ProviderContainer _container(_FakeRepo repo) {
  final ProviderContainer c = ProviderContainer(
    overrides: [storyCreationRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test(
    'storage_quota_exceeded is a terminal failure (no retry loop)',
    () async {
      final _FakeRepo repo = _FakeRepo(
        const AuthFailure(message: 'full', code: 'storage_quota_exceeded'),
      );
      final ProviderContainer c = _container(repo);
      final StoryUploadQueueNotifier n = c.read(
        storyUploadQueueProvider.notifier,
      );
      n.enqueueUpload(File('dummy.jpg'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final UploadTask task = c.read(storyUploadQueueProvider).single;
      expect(task.status, UploadTaskStatus.failed);
      expect(task.quotaExceeded, isTrue);
      expect(task.errorMessage, 'full');
      expect(repo.calls, 1);
    },
  );

  test('retryFailedTask is a no-op for quota failures', () async {
    final _FakeRepo repo = _FakeRepo(
      const AuthFailure(message: 'full', code: 'storage_quota_exceeded'),
    );
    final ProviderContainer c = _container(repo);
    final StoryUploadQueueNotifier n = c.read(
      storyUploadQueueProvider.notifier,
    );
    final String id = n.enqueueUpload(File('dummy.jpg'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    n.retryFailedTask(id);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repo.calls, 1);
    expect(
      c.read(storyUploadQueueProvider).single.status,
      UploadTaskStatus.failed,
    );
  });

  test('other server errors still use the retry/backoff path', () async {
    final _FakeRepo repo = _FakeRepo(
      const ServerFailure(message: 'oops', code: 'SERVER_ERROR'),
    );
    final ProviderContainer c = _container(repo);
    final StoryUploadQueueNotifier n = c.read(
      storyUploadQueueProvider.notifier,
    );
    final String id = n.enqueueUpload(File('dummy.jpg'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final UploadTask task = c.read(storyUploadQueueProvider).single;
    expect(task.status, UploadTaskStatus.retrying);
    expect(task.quotaExceeded, isFalse);
    n.cancel(id);
  });
}
