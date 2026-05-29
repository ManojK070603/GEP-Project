import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/network/token_storage.dart';

import '../core/api_config.dart';

class AuthService {
  static Future<(bool, String, bool, String?, Map<String, dynamic>?)> login({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('AuthService.login called');
      debugPrint("FULL URL: ${ApiConfig.baseUrl}/auth/login");
      final response = await ApiClient.instance.post(
        "auth/login",
        data: {
          "login": email,
          "password": password,
        },
      );
      debugPrint('API call successful');

      final Map<String, dynamic> data =
          Map<String, dynamic>.from(response["data"]);
      final access = data["access_token"];
      final Map<String, dynamic>? user =
          data["user"] is Map<String, dynamic> ? Map<String, dynamic>.from(data["user"]) : null;
      final String? role = user?["role"]?.toString();
      final bool firstTime = user?["first_time"] == true;
      final String? kycStatus = user?["kyc_status"]?.toString();

      if (access == null) {
        return (false, "Token missing in response", false, null, null);
      }

      await TokenStorage.saveTokens(
        accessToken: access,
        refreshToken: null,
      );
      if (role != null) {
        await TokenStorage.saveUserRole(role);
      }

      return (true, "Login successful", firstTime, kycStatus, user);
    } catch (e) {
      debugPrint('Error in AuthService.login: $e');
      return (false, "Login failed", false, null, null);
    }
  }

  static Future<Map<String, dynamic>> setPassword(String token, String password) async {
    try {
      debugPrint('API URL: set-password');
      final response = await ApiClient.instance.post(
        "set-password",
        data: {
          "token": token,
          "password": password,
        },
      );
      return response;
    } catch (e) {
      debugPrint('Error in AuthService.setPassword: $e');
      return {"success": false, "message": e.toString()};
    }
  }

  static Future<Map<String, dynamic>?> getMe() async {
    try {
      final response = await ApiClient.instance.get("users/me");
      return response["data"];
    } catch (e) {
      debugPrint('Error in AuthService.getMe: $e');
      return null;
    }
  }

  static Future<bool> sendOtp() async {
    try {
      final res = await ApiClient.instance.post('partner/send-otp');
      return res['success'] == true;
    } catch (e) {
      debugPrint('Error in AuthService.sendOtp: $e');
      return false;
    }
  }

  static Future<bool> verifyOtp(String otp) async {
    try {
      final res = await ApiClient.instance.post('partner/verify-otp', data: {'otp': otp});
      return res['success'] == true;
    } catch (e) {
      debugPrint('Error in AuthService.verifyOtp: $e');
      return false;
    }
  }

  static Future<String> validateInvite({
    required String token,
    required String email,
  }) async {
    try {
      debugPrint('API URL: validate-invite');
      final res = await ApiClient.instance.get(
        "validate-invite",
        query: {"token": token, "email": email},
      );
      debugPrint("API RESPONSE: $res"); // Debug log for full API response

      String status = "INVALID";

      // Safely access the 'status' field directly from the top-level response
      if (res.containsKey('status')) {
        status = res['status'].toString().toUpperCase();
      }

      debugPrint("STATUS: $status"); // Debug log for extracted status
      
      // Normalize common statuses to match what the gate expects
      if (status == 'ALREADY_USED' || status == 'USED') return 'USED';
      if (status == 'ALREADY_SET') return 'ALREADY_SET';
      if (status == 'EXPIRED') return 'EXPIRED';
      if (status == 'VALID') return 'VALID';
      
      return 'INVALID';
    } catch (e) {
      debugPrint('Error in AuthService.validateInvite: $e');
      return "INVALID";
    }
  }

  static Future<Map<String, dynamic>?> currentUser() async {
    try {
      debugPrint('API URL: users/me');
      final res = await ApiClient.instance.get('users/me');
      if (res['success'] == true && res['data'] is Map<String, dynamic>) {
        return Map<String, dynamic>.from(res['data']);
      }
      return null;
    } catch (e) {
      
      return null;
    }
  }

  static Future<Map<String, dynamic>?> loginWithToken(String token) async {
    try {
      debugPrint('API URL: auth/login-token');
      final res = await ApiClient.instance.post('auth/login-token', data: {'token': token});
      if (res['success'] == true && res['data'] is Map<String, dynamic>) {
        return Map<String, dynamic>.from(res['data']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> loginWithInvite({
    required String token,
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('API URL: auth/login-invite');
      final res = await ApiClient.instance.post('auth/login-invite', data: {
        'token': token,
        'email': email,
        'password': password,
      });
      if (res['success'] == true && res['data'] is Map<String, dynamic>) {
        final data = Map<String, dynamic>.from(res['data']);
        final access = data['access_token'];
        if (access != null) {
          await TokenStorage.saveTokens(accessToken: access, refreshToken: null);
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('Error in AuthService.loginWithInvite: $e');
      return false;
    }
  }

  static Future<void> logout() async {
    await TokenStorage.clear();
  }

  static Future<bool> isAdmin() async {
    final token = await TokenStorage.getAccessToken();
    if (token == null) return false;

    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;

      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final data = jsonDecode(payload);

      return data["is_superuser"] == true;
    } catch (e) {
      
      return false;
    }
  }
}
