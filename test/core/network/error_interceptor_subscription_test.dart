import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/network/api_failure.dart';
import 'package:social_commerce_app/core/network/interceptors/error_interceptor.dart';
import 'package:social_commerce_app/core/network/subscription_required_bus.dart';

DioException _err(int status, Object? data) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response<Object?>(
      requestOptions: req,
      statusCode: status,
      data: data,
    ),
  );
}

class _CapturingHandler extends ErrorInterceptorHandler {
  _CapturingHandler(this._completer);
  final Completer<DioException> _completer;

  @override
  void next(DioException err) => _completer.complete(err);
}

Future<DioException> _run(DioException e) async {
  final completer = Completer<DioException>();
  ErrorInterceptor().onError(e, _CapturingHandler(completer));
  return completer.future;
}

Map<String, Object?> _body(String code) => {
  'error': {'code': code, 'message': 'locked'},
};

void main() {
  test('subscription_required signals the bus once (any status)', () async {
    var signals = 0;
    void listener() => signals++;
    SubscriptionRequiredBus.instance.addListener(listener);
    addTearDown(
      () => SubscriptionRequiredBus.instance.removeListener(listener),
    );
    await _run(_err(403, _body('SUBSCRIPTION_REQUIRED')));
    await _run(_err(402, _body('subscription_required')));
    expect(signals, 2);
  });

  test('403 subscription_required keeps its AuthFailure mapping', () async {
    final out = await _run(_err(403, _body('SUBSCRIPTION_REQUIRED')));
    expect(out.error, isA<AuthFailure>());
  });

  test('other 403 codes still map to AuthFailure and do not signal', () async {
    var signals = 0;
    void listener() => signals++;
    SubscriptionRequiredBus.instance.addListener(listener);
    addTearDown(
      () => SubscriptionRequiredBus.instance.removeListener(listener),
    );
    final out = await _run(_err(403, _body('PERMISSION_DENIED')));
    expect(out.error, isA<AuthFailure>());
    expect(signals, 0);
  });
}
