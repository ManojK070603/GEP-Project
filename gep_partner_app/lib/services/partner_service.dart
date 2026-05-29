import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';

class PartnerService {
  static Future<bool> createPartner({
    required String name,
    required String email,
    required String mobile,
    String? city,
    String? qualification,
    String? occupation,
    String? timeDedication,
  }) async {
    try {
      final payload = {
        "first_name": name.split(' ')[0],
        "last_name": name.contains(' ') ? name.substring(name.indexOf(' ') + 1) : '',
        "email": email,
        "phone": mobile,
        "city_code": city?.substring(0, 3).toUpperCase() ?? "DEF",
        "highest_qualification": qualification,
        "occupation": occupation,
        "time_dedication": timeDedication,
        "role": "gep_user",
      };

      debugPrint("CREATE PARTNER PAYLOAD: $payload");

      await ApiClient.instance.post('create-user', data: payload);
      return true;
    } catch (e) {
      debugPrint('Error in PartnerService.createPartner: $e');
      return false;
    }
  }
}
