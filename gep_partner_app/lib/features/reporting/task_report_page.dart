import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_sizes.dart';
import '../../utils/datetime_utils.dart';
import '../../services/report_service.dart';
import 'report_detail_page.dart';
import 'edit_report_page.dart';

class TaskReportPage extends StatefulWidget {
  final DateTime selectedDate;
  const TaskReportPage({super.key, required this.selectedDate});

  @override
  State<TaskReportPage> createState() => _TaskReportPageState();
}

class _TaskReportPageState extends State<TaskReportPage> {
  final _searchController = TextEditingController();
  String _selectedDateRange = 'All';
  String _selectedStatus = 'All Tasks';
  String _selectedActivityType = 'All';
  
  late DateTime selectedDate;
  List allReports = [];
  List filteredReports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    selectedDate = widget.selectedDate;
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final data = await ReportService().getReports();
      if (mounted) {
        setState(() {
          allReports = data;
          filterReportsByDate();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load reports: $e')),
        );
      }
    }
  }

  void filterReportsByDate() {
    filteredReports = allReports.where((r) {
      if (r["created_at"] == null) return false;
      try {
        final createdAt = DateTimeUtils.parse(r["created_at"]);
        return DateTimeUtils.isSameDay(createdAt, selectedDate);
      } catch (e) {
        return false;
      }
    }).toList();
    
    setState(() {});
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  List<Map<String, dynamic>> _getFilteredReports() {
    final mappedReports = filteredReports.map((r) => {
          'id': r['id'],
          'institution': r['institution'] ?? 'No Institution',
          'duration': '${r['time_spent'] ?? 0}h',
          'type': r['activity_type'] ?? 'Unknown',
          'purpose': r['purpose'] ?? '',
          'outcome': r['outcome'] ?? '',
          'image_url': r['image_url'],
          'submitted': r['created_at'] != null 
              ? r['created_at'].toString().split('T')[0] 
              : '',
          'status': 'Completed',
        }).toList();

    return mappedReports.where((report) {
      bool matchesSearch = report['institution'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
          report['type'].toLowerCase().contains(_searchController.text.toLowerCase());
      bool matchesStatus = _selectedStatus == 'All Tasks' || report['status'] == _selectedStatus;
      bool matchesType = _selectedActivityType == 'All' || report['type'] == _selectedActivityType;
      return matchesSearch && matchesStatus && matchesType;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredReports = _getFilteredReports();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Task Report'),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Header
              Padding(
                padding: const EdgeInsets.all(AppSizes.p16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2101),
                        );
                        if (picked != null && picked != selectedDate) {
                          setState(() {
                            selectedDate = picked;
                            filterReportsByDate();
                          });
                        }
                      },
                      child: Row(
                        children: [
                          Text(
                            'Reports for ${_formatDate(selectedDate)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total Reports: ${filteredReports.length}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
                child: Column(
                  children: [
                    // Search Field
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search reports...',
                        hintStyle: const TextStyle(color: Colors.grey),
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Filter Row 1
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // Date Range Filter
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFFE0E0E0)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButton<String>(
                              value: _selectedDateRange,
                              underline: const SizedBox(),
                              items: ['All', 'Last 7 Days', 'Last 30 Days', 'This Month', 'Custom Range']
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (String? value) {
                                if (value != null) setState(() => _selectedDateRange = value);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Status Filter
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFFE0E0E0)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButton<String>(
                              value: _selectedStatus,
                              underline: const SizedBox(),
                              items: ['All Tasks', 'Important', 'Completed']
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (String? value) {
                                if (value != null) setState(() => _selectedStatus = value);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Activity Type Filter
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFFE0E0E0)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButton<String>(
                              value: _selectedActivityType,
                              underline: const SizedBox(),
                              items: [
                                'All',
                                'Institution Visit',
                                'Student Meeting',
                                'Documentation',
                                'Field Research',
                                'Administrative Task',
                                'Training Session',
                                'Other',
                              ]
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 12))))
                                  .toList(),
                              onChanged: (String? value) {
                                if (value != null) setState(() => _selectedActivityType = value);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Report List
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(AppSizes.p24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filteredReports.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSizes.p24),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.inbox, color: Colors.grey, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'No reports found for selected filters',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
                  child: Column(
                    children: filteredReports
                        .map((report) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildReportCard(report),
                            ))
                        .toList(),
                  ),
                ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE8E8E8)),
        borderRadius: BorderRadius.circular(14),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (report['image_url'] != null && report['image_url'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  report['image_url'],
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 150,
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),
          // Header row with status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report['institution'],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${report['duration']} · ${report['type']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: report['status'] == 'Completed'
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  report['status'],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: report['status'] == 'Completed'
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFE65100),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Purpose
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Purpose:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                report['purpose'],
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Outcome
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Outcome:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                report['outcome'],
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Footer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Submitted: ${report['submitted']}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {},
                    child: const Text(
                      'View',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF7C4DFF),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: () {},
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF7C4DFF),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ReportDetailPage(report: report),
                    ),
                  );
                },
                icon: const Icon(Icons.visibility, size: 18, color: Color(0xFF2E7D32)),
                label: const Text('View', style: TextStyle(color: Color(0xFF2E7D32))),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditReportPage(report: report),
                    ),
                  );
                  if (result == true) {
                    _loadReports();
                  }
                },
                icon: const Icon(Icons.edit, size: 18, color: Color(0xFF1976D2)),
                label: const Text('Edit', style: TextStyle(color: Color(0xFF1976D2))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
