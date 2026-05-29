import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  static const String cloudName = "dqy0z4rib";
  static const String uploadPreset = "gep_upload";

  static Future<String?> uploadFile(File file) async {
    try {
      final dio = Dio();

      final url = "https://api.cloudinary.com/v1_1/dqy0z4rib/upload";

      debugPrint("Uploading to Cloudinary...");
      debugPrint('API URL: $url');

      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(file.path),
        "upload_preset": uploadPreset,
      });

      final response = await dio.post(url, data: formData);

      debugPrint(response.data.toString());

      return response.data["secure_url"];
    } catch (e) {
      debugPrint("Cloudinary upload error: $e");
      return null;
    }
  }
}
