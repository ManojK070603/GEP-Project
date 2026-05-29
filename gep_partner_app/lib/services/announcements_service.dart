import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';

class AnnouncementsService {
  static Future<List<Map<String, dynamic>>> listAnnouncements() async {
    debugPrint('API URL: announcements');
    final res = await ApiClient.instance.get("announcements");
    if (res['success'] == true && res['data'] is List) {
      return List<Map<String, dynamic>>.from(res['data']);
    }
    return [];
  }

  static Future<bool> createAnnouncement(Map<String, dynamic> data) async {
    debugPrint('API URL: announcements');
    final res = await ApiClient.instance.post("announcements", data: data);
    return res['success'] == true;
  }
}
