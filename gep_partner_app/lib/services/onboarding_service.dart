import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';

class OnboardingService {
  static final ApiClient _apiClient = ApiClient();

  static Future<Map<String, dynamic>> savePersonalInfo(Map<String, dynamic> personalInfo) async {
    try {
      final response = await _apiClient.post('onboarding/personal-info', data: personalInfo);
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> uploadKycDocuments(Map<String, File> files) async {
    try {
      Map<String, dynamic> uploadData = {};
      for (var entry in files.entries) {
        String fileName = entry.value.path.split('/').last;
        uploadData[entry.key] = await MultipartFile.fromFile(entry.value.path, filename: fileName);
      }
      
      FormData formData = FormData.fromMap(uploadData);

      final response = await _apiClient.post('onboarding/upload-docs', data: formData);
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> sendOtp() async {
    try {
      final response = await _apiClient.post('onboarding/send-otp', data: {});
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> verifyOtp(String otp) async {
    try {
      final response = await _apiClient.post('onboarding/verify-otp', data: {"otp": otp});
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> acceptTerms() async {
    try {
      final response = await _apiClient.post('onboarding/accept-terms', data: {});
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getOnboardingStatus() async {
    try {
      final response = await _apiClient.get('onboarding/status');
      return response['data'] ?? {};
    } catch (e) {
      rethrow;
    }
  }

  static Future<List<dynamic>> getAdminKycList() async {
    try {
      final response = await _apiClient.get('admin/kyc-list');
      return response['data'] ?? [];
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getAdminKycDetail(String userId) async {
    try {
      final response = await _apiClient.get('admin/kyc-detail/$userId');
      return response['data'] ?? {};
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> approveDocument(String docId) async {
    try {
      final response = await _apiClient.post('admin/approve-doc', data: {
        "doc_id": docId,
      });
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> rejectDocument(String docId, String reason) async {
    try {
      final response = await _apiClient.post('admin/reject-doc', data: {
        "doc_id": docId,
        "reason": reason,
      });
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> approveKyc(String userId) async {
    try {
      final response = await _apiClient.post('admin/approve', data: {
        "partner_id": userId,
      });
      return response;
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> rejectKyc(String userId, Map<String, String> reasons) async {
    try {
      final response = await _apiClient.post('admin/reject', data: {
        "partner_id": userId,
        "reasons": reasons,
      });
      return response;
    } catch (e) {
      rethrow;
    }
  }
}
