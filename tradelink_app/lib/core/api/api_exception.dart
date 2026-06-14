import 'package:dio/dio.dart';
import '../error/app_error.dart';

/// Maps Dio exceptions to typed [AppError]s.
AppError mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const TimeoutError();

    case DioExceptionType.badResponse:
      final status = e.response?.statusCode ?? 0;
      if (status == 401) return const UnauthorizedError();
      final message = _extractMessage(e.response?.data) ??
          'Server error ($status)';
      return ServerError(statusCode: status, message: message);

    case DioExceptionType.connectionError:
      return const NetworkError();

    default:
      return UnknownError(e.message ?? 'Unknown error');
  }
}

String? _extractMessage(dynamic data) {
  if (data is Map<String, dynamic>) {
    return data['message'] as String?;
  }
  return null;
}
