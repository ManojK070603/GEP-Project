import 'package:gep_partner_app/core/network/api_client.dart';

class PerformanceService {
  final ApiClient _apiClient = ApiClient();

  /// GET /api/performance/all
  /// Fetch performance data for all users (Admin).
  Future<Map<String, dynamic>> getAllPerformance() async {
    return await _apiClient.get('performance/all');
  }

  /// GET /api/performance
  /// Fetch performance dashboard data for the current user.
  Future<Map<String, dynamic>> getPerformance() async {
    return await _apiClient.get('performance');
  }

  /// GET /api/reports
  /// Fetch all activity reports.
  Future<Map<String, dynamic>> getReports() async {
    return await _apiClient.get('reports');
  }
}
