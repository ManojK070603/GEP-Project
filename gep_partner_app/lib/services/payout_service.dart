import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';

class PayoutService {
  static Future<Map<String, dynamic>> getPayout() async {
    debugPrint('API URL: payout');
    final res = await ApiClient.instance.get("payout");
    if (res['success'] == true && res['data'] != null) {
      return Map<String, dynamic>.from(res['data']);
    }
    return {};
  }

  static Future<Map<String, dynamic>> getDashboardSummary() async {
    final res = await ApiClient.instance.get('admin/payouts/dashboard-summary');
    if (res['success'] == true && res['data'] != null) {
      return Map<String, dynamic>.from(res['data']);
    }
    return {};
  }

  static Future<Map<String, dynamic>> getChartsData() async {
    final res = await ApiClient.instance.get('admin/payouts/charts');
    if (res['success'] == true && res['data'] != null) {
      return Map<String, dynamic>.from(res['data']);
    }
    return {};
  }

  static Future<List<dynamic>> getTopPartners() async {
    final res = await ApiClient.instance.get('admin/payouts/top-partners');
    if (res['success'] == true && res['data'] != null) {
      return List.from(res['data']['partners'] ?? []);
    }
    return [];
  }

  static Future<List<dynamic>> getPartners() async {
    final res = await ApiClient.instance.get('admin/payouts/partners');
    if (res['success'] == true && res['data'] != null) {
      return List.from(res['data']['partners'] ?? []);
    }
    return [];
  }

  static Future<List<dynamic>> getEligibilityQueue() async {
    final res = await ApiClient.instance.get('admin/payouts/eligibility-queue');
    if (res['success'] == true && res['data'] != null) {
      return List.from(res['data']['queue'] ?? []);
    }
    return [];
  }

  static Future<Map<String, dynamic>> createReward(Map<String, dynamic> data) async {
    final res = await ApiClient.instance.post('admin/payouts/create-reward', data: data);
    return res;
  }

  static Future<Map<String, dynamic>> createManualPayout(Map<String, dynamic> data) async {
    final res = await ApiClient.instance.post('admin/payouts/manual-payout', data: data);
    return res;
  }

  static Future<List<dynamic>> getPendingPayouts() async {
    final res = await ApiClient.instance.get('admin/payouts/pending');
    if (res['success'] == true && res['data'] != null) {
      return List.from(res['data']['requests'] ?? []);
    }
    return [];
  }

  static Future<List<dynamic>> getApprovedPayouts() async {
    final res = await ApiClient.instance.get('admin/payouts/approved');
    if (res['success'] == true && res['data'] != null) {
      return List.from(res['data']['requests'] ?? []);
    }
    return [];
  }

  static Future<List<dynamic>> getPaidPayouts() async {
    final res = await ApiClient.instance.get('admin/payouts/paid');
    if (res['success'] == true && res['data'] != null) {
      return List.from(res['data']['requests'] ?? []);
    }
    return [];
  }

  static Future<Map<String, dynamic>> approvePayout(String payoutId, {String? adminNotes}) async {
    return await ApiClient.instance.post('admin/payouts/$payoutId/approve', data: {'admin_notes': adminNotes ?? 'Approved by admin'});
  }

  static Future<Map<String, dynamic>> rejectPayout(String payoutId, {String? adminNotes}) async {
    return await ApiClient.instance.post('admin/payouts/$payoutId/reject', data: {'admin_notes': adminNotes ?? 'Rejected by admin'});
  }

  static Future<Map<String, dynamic>> markAsPaid(String payoutId, {String? adminNotes}) async {
    return await ApiClient.instance.post('admin/payouts/$payoutId/mark-paid', data: {'admin_notes': adminNotes ?? 'Marked as paid'});
  }
}
