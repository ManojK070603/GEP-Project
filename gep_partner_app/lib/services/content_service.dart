import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';

class ContentService {
  final Dio _dio = ApiClient().dio;

  Future<void> uploadContent({
    required File file,
    required String title,
    required String type,
  }) async {
    FormData formData = FormData.fromMap({
      "file": await MultipartFile.fromFile(file.path),
      "title": title,
      "type": type,
    });

    debugPrint('API URL: learning/upload');
    await _dio.post(
      "learning/upload",
      data: formData,
    );
  }

  Future<List<dynamic>> getContent() async {
    debugPrint('API URL: learning');
    final res = await _dio.get("learning");
    // Ensure we handle the normalized response structure from ApiClient
    return res.data is List ? res.data : (res.data?['data'] ?? []);
  }
}
