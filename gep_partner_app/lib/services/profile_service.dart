import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:gep_partner_app/core/api_config.dart';
import '../core/network/api_client.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getMe() async {
    final res = await ApiClient.instance.get('users/me');
    return res;
  }

  static Future<Map<String, dynamic>> getProfileDetails() async {
    final res = await ApiClient.instance.get('profile-details');
    return res;
  }

  static Future<bool> updateUser({
    required String userId,
    String? firstName,
    String? lastName,
    String? email,
    String? username,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (firstName != null) payload['first_name'] = firstName;
      if (lastName != null) payload['last_name'] = lastName;
      if (email != null) payload['email'] = email;
      if (username != null) payload['username'] = username;
      debugPrint('API URL: ${ApiConfig.baseUrl}/users/$userId');
      final Response res = await ApiClient.instance.dio.put(
        '${ApiConfig.baseUrl}/users/$userId',
        data: payload,
      );
      final body = res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
      return body['success'] == true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> savePersonalInfo({
    required String dob,
    String? fullName,
    String? mobile,
    String? alternateMobile,
    String? email,
    String? gender,
    String? phone,
    String? address,
    String? cityCode,
    String? pincode,
    String? qualification,
  }) async {
    try {
      final payload = <String, dynamic>{
        'date_of_birth': dob,
      };
      if (fullName != null) payload['full_name'] = fullName;
      if (mobile != null) payload['mobile'] = mobile;
      if (alternateMobile != null) payload['alternate_mobile'] = alternateMobile;
      if (email != null) payload['email'] = email;
      if (gender != null) payload['gender'] = gender;
      
      // Map frontend fields to backend expected fields
      if (phone != null) payload['phone_number'] = phone;
      if (address != null) payload['address'] = address;
      if (cityCode != null) payload['city_code'] = cityCode;
      if (pincode != null) payload['pincode'] = pincode;
      if (qualification != null) payload['highest_qualification'] = qualification;

      final res = await ApiClient.instance.post('gep/save-personal-info', data: payload);
      return res['success'] == true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      debugPrint('API URL: ${ApiConfig.rootUrl}/auth/change-password');
      final res = await ApiClient.instance.dio.post(
        '${ApiConfig.rootUrl}/auth/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
          'confirm_password': newPassword,
        },
      );
      final body = res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
      return body['success'] == true;
    } catch (e) {
      
      return false;
    }
  }
}
