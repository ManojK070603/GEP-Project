import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/leads_service.dart';
import '../../utils/datetime_utils.dart';
import 'counselling_student_details_screen.dart';

class AdminCounsellingStudentsScreen extends StatefulWidget {
  const AdminCounsellingStudentsScreen({super.key});

  @override
  State<AdminCounsellingStudentsScreen> createState() => _AdminCounsellingStudentsScreenState();
}

class _AdminCounsellingStudentsScreenState extends State<AdminCounsellingStudentsScreen> {
  List<Map<String, dynamic>> _allLeads = [];
  List<Map<String, dynamic>> _filteredLeads = [];
  bool _isLoading = true;
  bool _isFetching = false;
  DateTime? _lastFetchTime;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchLeads();
  }

  bool _isMeetingCompleted(String? meetingDateStr) {
    if (meetingDateStr == null || meetingDateStr.isEmpty) {
      return false;
    }
    try {
      final meetingDateTime = DateTime.parse(meetingDateStr);
      return meetingDateTime.isBefore(DateTime.now());
    } catch (e) {
      return false;
    }
  }

  Future<void> _fetchLeads() async {
    if (_isFetching) return;
    
    final now = DateTime.now();
    if (_lastFetchTime != null && 
        now.difference(_lastFetchTime!).inSeconds < 5) {
      return;
    }
    
    debugPrint("fetchLeads called");
    _isFetching = true;
    _lastFetchTime = now;
    try {
      final leads = await LeadsService.getCounsellingStudents();
      if (mounted) {
        // Sort the leads: upcoming first (nearest on top), completed last
        final sortedLeads = List<Map<String, dynamic>>.from(leads);
        sortedLeads.sort((a, b) {
          final aMeetingDate = a['meeting_date'];
          final bMeetingDate = b['meeting_date'];
          
          final aHasMeeting = aMeetingDate != null && aMeetingDate.isNotEmpty;
          final bHasMeeting = bMeetingDate != null && bMeetingDate.isNotEmpty;
          
          if (!aHasMeeting && !bHasMeeting) {
            return 0;
          } else if (!aHasMeeting) {
            return 1;
          } else if (!bHasMeeting) {
            return -1;
          }
          
          try {
            final aDate = DateTime.parse(aMeetingDate!);
            final bDate = DateTime.parse(bMeetingDate!);
            
            final aCompleted = aDate.isBefore(DateTime.now());
            final bCompleted = bDate.isBefore(DateTime.now());
            
            if (aCompleted != bCompleted) {
              return aCompleted ? 1 : -1;
            }
            
            return aDate.compareTo(bDate);
          } catch (e) {
            return 0;
          }
        });
        
        setState(() {
          _allLeads = sortedLeads;
          _filteredLeads = sortedLeads;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching leads: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } finally {
      _isFetching = false;
    }
  }

  void _filterLeads(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredLeads = _allLeads;
      } else {
        _filteredLeads = _allLeads.where((lead) {
          final name = (lead['name'] ?? '').toString().toLowerCase();
          final email = (lead['email'] ?? '').toString().toLowerCase();
          final phone = (lead['mobile'] ?? '').toString().toLowerCase();
          final searchLower = query.toLowerCase();
          return name.contains(searchLower) ||
              email.contains(searchLower) ||
              phone.contains(searchLower);
        }).toList();
      }
    });
  }

  bool _isUpcoming(String? meetingDate) {
    return DateTimeUtils.isUpcoming(meetingDate);
  }

  String _getCountdown(String? meetingDate) {
    return DateTimeUtils.countdown(meetingDate);
  }

  String _formatMeetingDate(String? dateStr) {
    return DateTimeUtils.format(dateStr);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Counselling Students'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchLeads,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Color(0xFFF5F3FF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSizes.p16),
              child: TextField(
                controller: _searchController,
                onChanged: _filterLeads,
                decoration: InputDecoration(
                  hintText: 'Search by name, email or phone...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.r12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredLeads.isEmpty
                      ? const Center(child: Text('No Data Found'))
                      : RefreshIndicator(
                          onRefresh: _fetchLeads,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
                            itemCount: _filteredLeads.length,
                            itemBuilder: (context, index) {
                              final lead = _filteredLeads[index];
                              return _buildLeadCard(lead);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeadCard(Map<String, dynamic> lead) {
    final meetingScheduled = lead['meeting_scheduled'] == true;
    final meetingDate = lead['meeting_date'];
    final collegeName = lead['college_name'] ?? lead['student_detail']?['college_name'] ?? '';
    final isUpcoming = _isUpcoming(meetingDate);
    final isCompleted = meetingScheduled ? _isMeetingCompleted(meetingDate) : false;
    final stage = lead['pipeline_stage_name'] ?? lead['pipeline_stage']?['name'] ?? 'Counselling';
    
    final Color statusColor = isCompleted ? Colors.deepPurple : Colors.green;
    final Color bgColor = isCompleted ? Colors.deepPurple.withOpacity(0.08) : Colors.green.withOpacity(0.08);

    String formattedDate = 'N/A';
    if (lead['created_at'] != null) {
      formattedDate = DateTimeUtils.formatDateOnly(lead['created_at']);
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CounsellingStudentDetailsScreen(
              leadId: lead['id'],
            ),
          ),
        ).then((_) => _fetchLeads());
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: AppSizes.p16),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r12)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.r12),
            border: Border.all(
              color: isCompleted ? Colors.deepPurple.withOpacity(0.45) : Colors.green.withOpacity(0.45),
              width: 2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.p16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        lead['name'] ?? 'Unknown',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    _buildStageBadge(meetingScheduled, isUpcoming, isCompleted, statusColor, bgColor),
                  ],
                ),
                const SizedBox(height: AppSizes.p8),
                _buildInfoRow(Icons.email_outlined, lead['email'] ?? 'N/A'),
                _buildInfoRow(Icons.phone_outlined, lead['mobile'] ?? 'N/A'),
                _buildInfoRow(Icons.school_outlined, collegeName.isNotEmpty ? collegeName : 'N/A'),
                const Divider(height: AppSizes.p24),
                _buildDetailRow('Created By', lead['created_by_name'] ?? 'N/A'),
                _buildDetailRow('Created Date', formattedDate),
                _buildMeetingRow(meetingScheduled, meetingDate, isCompleted),
                if (meetingScheduled && meetingDate != null && !isCompleted)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Starts in ${_getCountdown(meetingDate)}',
                      style: TextStyle(color: Colors.green, fontSize: 11),
                    ),
                  ),
                _buildDetailRow('Stage', stage),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeetingRow(bool meetingScheduled, String? meetingDate, bool isCompleted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.p4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Meeting',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                isCompleted ? 'Completed' : (meetingScheduled ? 'Scheduled' : 'No'),
                style: TextStyle(
                  color: isCompleted ? Colors.deepPurple : (meetingScheduled ? Colors.green : Colors.grey),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              if (meetingDate != null)
                Text(
                  _formatMeetingDate(meetingDate),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.p4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: AppSizes.p8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.p4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildStageBadge(bool meetingScheduled, bool isUpcoming, bool isCompleted, Color statusColor, Color bgColor) {
    String text;

    if (meetingScheduled && isCompleted) {
      text = 'Meeting Completed';
    } else if (meetingScheduled && isUpcoming) {
      text = 'Meeting Scheduled';
    } else if (meetingScheduled) {
      text = 'Meeting Scheduled';
    } else {
      text = 'Meeting Not Scheduled';
      statusColor = Colors.orange;
      bgColor = Colors.orange.withOpacity(0.08);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor, width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: statusColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}