import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';

class LeadsService {
  static Future<bool> createLead({
    required String name,
    required String mobile,
    required String email,
    String? city,
    String? highestQualification,
    String? timeDedication,
    String? currentOccupation,
    String? collegeName,
    String? levelOfStudy,
    String? cgpa,
    String? graduationYear,
    List<String>? country,
    String? intake,
    String? budget,
    String leadType = "GEP",
  }) async {
    try {
      final payload = {
        "name": name,
        "email": email,
        "phone": mobile,
        "college_name": collegeName,
        "level_of_study": levelOfStudy,
        "cgpa": cgpa != null ? double.tryParse(cgpa) : null,
        "graduation_year": graduationYear != null ? int.tryParse(graduationYear) : null,
        "country": country?.join(","),
        "intake": intake,
        "budget": budget,
        "leadType": leadType,
        "city": city ?? "N/A",
      };

      debugPrint("CREATE LEAD REQUEST PAYLOAD:");
      debugPrint(const JsonEncoder.withIndent('  ').convert(payload));

      final response = await ApiClient.instance.post('leads', data: payload);
      
      debugPrint("CREATE LEAD RESPONSE BODY:");
      debugPrint(const JsonEncoder.withIndent('  ').convert(response));
      
      return true;
    } catch (e) {
      debugPrint('Error in LeadsService.createLead: $e');
      return false;
    }
  }

  static Future<bool> updateLead({
    required String id,
    required String name,
    required String mobile,
    required String email,
    String? city,
    String? highestQualification,
    String? timeDedication,
    String? currentOccupation,
  }) async {
    try {
      final payload = {
        "name": name,
        "email": email,
        "mobile": mobile,
        "city": city,
        "current_occupation": currentOccupation,
        "highest_qualification": highestQualification,
      };

      debugPrint("UPDATE LEAD PAYLOAD:");
      debugPrint(jsonEncode(payload));

      await ApiClient.instance.put('leads/$id', data: payload);
      return true;
    } catch (e) {
      debugPrint('Error in LeadsService.updateLead: $e');
      return false;
    }
  }

  static Future<bool> deleteLead({
    required String id,
  }) async {
    try {
      debugPrint("DELETE LEAD ID: $id");
      await ApiClient.instance.delete('leads/$id');
      return true;
    } catch (e) {
      debugPrint('Error in LeadsService.deleteLead: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> listLeads({
    String? stageName,
    String? search,
  }) async {
    try {
      debugPrint('API URL: leads');
      final response = await ApiClient.instance.get(
        'leads',
        query: {
          if (stageName != null) 'stage_name': stageName,
          if (search != null) 'search': search,
        },
      );
      debugPrint('API RESPONSE: $response');
      final data = response['data'];
      if (data == null) {
        return [];
      }
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      if (data is Map && data['leads'] is List) {
        return List<Map<String, dynamic>>.from(data['leads']);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getGepLeads({
    String? sort,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? stages,
  }) async {
    try {
      final query = <String, dynamic>{"lead_type": "GEP"};
      if (sort != null) query["sort"] = sort;
      if (startDate != null) query["start_date"] = startDate.toIso8601String();
      if (endDate != null) query["end_date"] = endDate.toIso8601String();
      if (stages != null && stages.isNotEmpty) query["stages"] = stages.join(",");

      final response = await ApiClient.instance.get(
        'leads',
        query: query,
      );
      debugPrint('GEP LEADS RESPONSE: $response');
      final data = response['data'];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      if (data is Map && data['leads'] is List) {
        return List<Map<String, dynamic>>.from(data['leads']);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.getGepLeads: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> listMyLeads({
    String? stageName,
    String? search,
  }) async {
    try {
      debugPrint('API URL: leads/my');
      final response = await ApiClient.instance.get(
        'leads/my',
        query: {
          if (stageName != null) "stage_name": stageName,
          if (search != null) "search": search
        },
      );
      debugPrint('API RESPONSE: $response');
      final data = response['data'];
      if (data == null) {
        return [];
      }
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      if (data is Map && data['leads'] is List) {
        return List<Map<String, dynamic>>.from(data['leads']);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.listMyLeads: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> listMyStudentLeads({
    String? stageName,
    String? search,
  }) async {
    try {
      debugPrint('API URL: leads/my/student');
      final response = await ApiClient.instance.get(
        'leads/my/student',
        query: {
          if (stageName != null) "stage_name": stageName,
          if (search != null) "search": search
        },
      );
      final data = response['data'];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.listMyStudentLeads: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> listMyGepLeads({
    String? stageName,
    String? search,
  }) async {
    try {
      debugPrint('API URL: leads/my/gep');
      final response = await ApiClient.instance.get(
        'leads/my/gep',
        query: {
          if (stageName != null) "stage_name": stageName,
          if (search != null) "search": search
        },
      );
      final data = response['data'];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.listMyGepLeads: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getPipelineStages() async {
    try {
      debugPrint('API URL: pipeline/stages');
      final response = await ApiClient.instance.get('pipeline/stages');
      debugPrint('API RESPONSE: $response');
      if (response['success'] == true && response['data'] is List) {
        return List<Map<String, dynamic>>.from(response['data']);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.getPipelineStages: $e');
      return [];
    }
  }

  static Future<bool> updateLeadStage({
    required String leadId,
    required String stageName,
    String? note,
  }) async {
    try {
      debugPrint('API URL: leads/$leadId/stage');
      final data = <String, dynamic>{
        "stage": stageName
      };
      if (note != null && note.isNotEmpty) {
        data["note"] = note;
      }
      await ApiClient.instance.dio.put(
        'leads/$leadId/stage',
        data: data
      );

      return true;
    } catch (e) {
      debugPrint('Error in LeadsService.updateLeadStage: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> getLeadsStats() async {
    try {
      debugPrint('API URL: leads/stats');
      final response = await ApiClient.instance.get('leads/stats');
      debugPrint('API RESPONSE: $response');
      return response;
    } catch (e) {
      debugPrint('Error in LeadsService.getLeadsStats: $e');
      return {};
    }
  }

  static Future<List<Map<String, dynamic>>> getCounsellingStudents() async {
    try {
      final response = await ApiClient.instance.get(
        'leads',
        query: {
          'stage_name': 'Counselling',
          'lead_type': 'STUDENT',
        },
      );
      final data = response['data'];
      if (data == null) return [];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      if (data is Map && data['leads'] is List) {
        return List<Map<String, dynamic>>.from(data['leads']);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.getCounsellingStudents: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> getLeadDetails(String leadId) async {
    try {
      final response = await ApiClient.instance.get('leads/$leadId/details');
      return response;
    } catch (e) {
      debugPrint('Error in LeadsService.getLeadDetails: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> listAllContacts({
    String? search,
    String? leadType,
  }) async {
    try {
      debugPrint('API URL: contacts/all');
      final response = await ApiClient.instance.get(
        'contacts/all',
        query: {
          if (search != null) 'search': search,
          if (leadType != null) 'lead_type': leadType,
        },
      );
      final data = response['data'];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      debugPrint('Error in LeadsService.listAllContacts: $e');
      return [];
    }
  }
}
