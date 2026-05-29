import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/api_config.dart';
import 'package:gep_partner_app/app/app.dart';
import 'package:gep_partner_app/features/auth/login_screen.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await TokenStorage.getAccessToken();
        
        if (token != null && token.isNotEmpty) {
          options.headers["Authorization"] = "Bearer $token";
          
          debugPrint('REQUEST TO: ${options.path}');
          debugPrint('TOKEN: ${token.substring(0, token.length > 20 ? 20 : token.length)}...');
        }
        return handler.next(options);
      },
      onResponse: (response, handler) {
        handler.next(response);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          debugPrint('Session expired, logging out');
          await TokenStorage.clear();
          
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Session expired. Please login again.'),
                duration: Duration(seconds: 3),
              ),
            );
            
            navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }
        }
        handler.next(error);
      },
    ));
  }

  static final ApiClient instance = ApiClient._internal();
  factory ApiClient() => instance;
  late final Dio _dio;
  
  Dio get dio => _dio;

  Map<String, dynamic> _normalize(Response res) {
    if (res.data is Map<String, dynamic>) {
      final Map<String, dynamic> body = res.data;
      return {
        'success': body['success'] == true,
        'message': body['message'] ?? '',
        'data': body['data'],
        'errors': body['errors'],
        'statusCode': res.statusCode ?? 0,
      };
    }
    
    // Handle cases where response might not be a map
    return {
      'success': res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300,
      'message': 'Response received with status ${res.statusCode}',
      'data': res.data,
      'statusCode': res.statusCode ?? 0,
    };
  }

  Future<Map<String, dynamic>> _handleError(DioException e) async {
    debugPrint('API Error: ${e.message} at ${e.requestOptions.path}');
    
    String message = 'An unexpected error occurred';
    dynamic errors;
    int statusCode = e.response?.statusCode ?? 0;

    if (e.response?.data is Map<String, dynamic>) {
      final body = e.response!.data as Map<String, dynamic>;
      message = body['message'] ?? body['error'] ?? message;
      errors = body['errors'];
    } else if (e.type == DioExceptionType.connectionTimeout) {
      message = 'Connection timed out';
    } else if (e.type == DioExceptionType.receiveTimeout) {
      message = 'Server not responding';
    } else if (e.type == DioExceptionType.connectionError) {
      message = 'No internet connection';
    }

    return {
      'success': false,
      'message': message,
      'errors': errors,
      'statusCode': statusCode,
    };
  }

  Future<Map<String, dynamic>> post(String path, {dynamic data, Map<String, dynamic>? query}) async {
    try {
      final Response res = await _dio.post(path, data: data, queryParameters: query);
      return _normalize(res);
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final Response res = await _dio.delete(path);
      return _normalize(res);
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final Response res = await _dio.get(path, queryParameters: query);
      return _normalize(res);
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? data, Map<String, dynamic>? query}) async {
    try {
      final Response res = await _dio.put(path, data: data, queryParameters: query);
      return _normalize(res);
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? data, Map<String, dynamic>? query}) async {
    try {
      final Response res = await _dio.patch(path, data: data, queryParameters: query);
      return _normalize(res);
    } on DioException catch (e) {
      return _handleError(e);
    }
  }
}
