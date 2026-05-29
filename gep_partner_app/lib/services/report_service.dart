import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:gep_partner_app/core/api_config.dart';
import 'package:gep_partner_app/services/cloudinary_service.dart';

class ReportService {
  Future<bool> submitReport(Map<String, dynamic> data, {File? imageFile}) async {
    try {
      if (imageFile != null) {
        debugPrint("Uploading image to Cloudinary... File path: ${imageFile.path}");
        final imageUrl = await CloudinaryService.uploadFile(imageFile);
        if (imageUrl != null) {
          data['image_url'] = imageUrl;
          debugPrint("Cloudinary Upload Success: $imageUrl");
        } else {
          debugPrint("Cloudinary Upload Failed. Check CloudinaryService settings.");
        }
      }

      final url = Uri.parse('${ApiConfig.baseUrl}/reports');
      debugPrint("API URL: $url");
      debugPrint("Payload: ${jsonEncode(data)}");
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        debugPrint("Report Submitted successfully: ${response.body}");
        return true;
      } else {
        debugPrint("Failed to submit report. Status: ${response.statusCode}, Body: ${response.body}");
        throw Exception('Failed to submit report: ${response.body}');
      }
    } catch (e) {
      debugPrint("Error submitting report: $e");
      rethrow;
    }
  }

  Future<List<dynamic>> getReports() async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/reports');
      debugPrint("API URL: $url");

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        // The backend returns success_response with data field
        return decoded['data'] as List<dynamic>;
      } else {
        debugPrint("Failed to fetch reports. Status: ${response.statusCode}, Body: ${response.body}");
        throw Exception('Failed to fetch reports');
      }
    } catch (e) {
      debugPrint("Error fetching reports: $e");
      rethrow;
    }
  }

  Future<bool> updateReport(String id, Map<String, dynamic> data, {File? imageFile}) async {
    try {
      if (imageFile != null) {
        debugPrint("Uploading image to Cloudinary... File path: ${imageFile.path}");
        final imageUrl = await CloudinaryService.uploadFile(imageFile);
        if (imageUrl != null) {
          data['image_url'] = imageUrl;
          debugPrint("Cloudinary Upload Success: $imageUrl");
        } else {
          debugPrint("Cloudinary Upload Failed. Check CloudinaryService settings.");
        }
      }

      final url = Uri.parse('${ApiConfig.baseUrl}/reports/$id');
      debugPrint("API URL: $url");
      debugPrint("Payload: ${jsonEncode(data)}");
      
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        debugPrint("Report Updated successfully: ${response.body}");
        return true;
      } else {
        debugPrint("Failed to update report. Status: ${response.statusCode}, Body: ${response.body}");
        throw Exception('Failed to update report: ${response.body}');
      }
    } catch (e) {
      debugPrint("Error updating report: $e");
      rethrow;
    }
  }
}
