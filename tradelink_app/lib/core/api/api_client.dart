export '../error/app_error.dart';

import 'package:dio/dio.dart';
import '../../config/app_config.dart';
import '../../config/constants.dart';
import '../storage/storage_service.dart';
import 'api_exception.dart';

/// Callback invoked when the server returns 401 — used to force logout.
typedef UnauthorizedCallback = void Function();

class ApiClient {
  ApiClient._(this._dio, this._storage);

  final Dio _dio;
  final StorageService _storage;
  UnauthorizedCallback? _onUnauthorized;

  static ApiClient? _instance;

  static ApiClient init(StorageService storage) {
    if (_instance != null) return _instance!;

    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.instance.apiBaseUrl,
        connectTimeout: const Duration(seconds: apiTimeoutSeconds),
        receiveTimeout: const Duration(seconds: apiTimeoutSeconds),
        sendTimeout: const Duration(seconds: apiTimeoutSeconds),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    final client = ApiClient._(dio, storage);
    client._setupInterceptors();
    _instance = client;
    return client;
  }

  void setUnauthorizedCallback(UnauthorizedCallback cb) {
    _onUnauthorized = cb;
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (AppConfig.instance.isDevelopment) {
            // ignore: avoid_print
            print('→ ${options.method} ${options.path}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (AppConfig.instance.isDevelopment) {
            // ignore: avoid_print
            print('← ${response.statusCode} ${response.requestOptions.path}');
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await _storage.clearSession();
            _onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  // ─── HTTP helpers ──────────────────────────────────────────────────────────

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.delete<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}

/// Convenience extension to unwrap Dio response data safely.
extension ResponseX on Response {
  Map<String, dynamic> get jsonData => data as Map<String, dynamic>;
  List<dynamic> get jsonList => data as List<dynamic>;
}

