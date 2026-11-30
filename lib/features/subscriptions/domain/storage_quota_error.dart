import 'package:dio/dio.dart';

import '../../../core/network/api_failure.dart';

const String kStorageQuotaExceededCode = 'storage_quota_exceeded';

ApiFailure? _unwrapFailure(Object? error) => switch (error) {
  DioException(error: final ApiFailure f) => f,
  ApiFailure() => error,
  _ => null,
};

/// True when [error] (a DioException wrapping an ApiFailure, or an ApiFailure)
/// carries the backend `storage_quota_exceeded` code (case-insensitive).
bool isStorageQuotaExceeded(Object? error) {
  final String? code = _unwrapFailure(error)?.code;
  return code != null && code.trim().toLowerCase() == kStorageQuotaExceededCode;
}
