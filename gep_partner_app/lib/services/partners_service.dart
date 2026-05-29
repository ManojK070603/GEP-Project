import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';

class PartnersService {
  static Future<List<Map<String, dynamic>>> listPartners() async {
    try {
      debugPrint('API URL: partners');
      final res = await ApiClient.instance.get("partners");
      debugPrint('API RESPONSE: $res');
      if (res['success'] == true && res['data'] is List) {
        return List<Map<String, dynamic>>.from(res['data']);
      }
      return [];
    } catch (e) {
      debugPrint('Error in PartnersService.listPartners: $e');
      return [];
    }
  }

  static Future<bool> deletePartner(String id) async {
    final res = await ApiClient.instance.delete("users/$id");
    return res['success'] == true;
  }

  static Future<bool> reinvitePartner(String id) async {
    final res = await ApiClient.instance.post("reinvite-user", data: {"user_id": id});
    return res['success'] == true;
  }

  static Future<bool> createPartnership(Map<String, dynamic> data) async {
    try {
      debugPrint('API URL: partnerships');
      final res = await ApiClient.instance.post("partnerships", data: data);
      debugPrint('API RESPONSE: $res');
      return res['success'] == true;
    } catch (e) {
      debugPrint('Error in PartnersService.createPartnership: $e');
      return false;
    }
  }
}
