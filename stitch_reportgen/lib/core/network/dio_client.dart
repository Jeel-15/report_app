import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../storage/secure_storage.dart';

class DioClient {
  DioClient._();

  static Dio? _instance;

  static Dio get instance {
    _instance ??= _createDio();
    return _instance!;
  }

  static Dio _createDio() {
    final baseUrl = dotenv.env['BASE_URL'] ?? 'http://10.0.2.2:5000';

    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    dio.interceptors.add(_AuthInterceptor());
    dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
    ));

    return dio;
  }

  static void reset() {
    _instance = null;
  }
}

class _AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStorageService.getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err);
  }
}

String parseError(DioException e) {
  if (e.response != null) {
    final data = e.response!.data;
    if (data is Map && data.containsKey('error')) {
      return data['error'].toString();
    }
    if (data is Map && data.containsKey('message')) {
      return data['message'].toString();
    }
    if (e.response!.statusCode == 401) return 'Session expired. Please login again.';
    if (e.response!.statusCode == 403) return 'You do not have permission.';
    if (e.response!.statusCode == 404) return 'Resource not found.';
    if (e.response!.statusCode != null && e.response!.statusCode! >= 500) {
      return 'Server error. Please try again.';
    }
  }
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.receiveTimeout) {
    return 'Connection timed out. Check your internet.';
  }
  if (e.type == DioExceptionType.connectionError) {
    return 'No internet connection.';
  }
  return 'Something went wrong. Please try again.';
}
