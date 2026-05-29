import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../services/leads_service.dart';
import '../../services/auth_service.dart';
import '../../utils/datetime_utils.dart';
import '../meetings/schedule_meeting_page.dart';
import '../admin/add_partner_screen.dart';
import '../admin/counselling_student_details_screen.dart';

/// Student Lead Pipeline Screen - Web-style mobile design
class StudentLeadPipelineScreen extends StatefulWidget {
  final String? initialTab;

  const StudentLeadPipelineScreen({super.key, this.initialTab});

  @override
  State<StudentLeadPipelineScreen> createState() => _StudentLeadPipelineScreenState();
}

class _StudentLeadPipelineScreenState extends State<StudentLeadPipelineScreen> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late TabController _tabController;
  final List<Map<String, dynamic>> _leads = [];
  final List<Map<String, dynamic>> _stages = [];
  final TextEditingController _searchController = TextEditingController();
  bool isAdmin = false;
  String _selectedTab = "Leads";
  bool _isLoading = false;
  bool _isInitialized = false;
  DateTime? _lastRefreshTime;

  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    
    if (widget.initialTab != null) {
      final tabIndex = _getTabIndex(widget.initialTab!);
      _tabController.index = tabIndex;
    }
    final tabs = ["Leads", "Watchlist", "Followup", "Counselling", "Converted", "Rejected"];
    _selectedTab = tabs[_tabController.index];
    _tabController.addListener(() {
      setState(() {
        _selectedTab = tabs[_tabController.index];
      });
    });
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadStudentsOnce();
    });
    checkAdmin();
    fetchStages();
  }

  Future<void> loadStudentsOnce() async {
    if (_isInitialized || _isLoading) return;

    final now = DateTime.now();
    if (_lastRefreshTime != null && now.difference(_lastRefreshTime!).inSeconds < 5) {
      return;
    }

    print("STUDENT API CALLED");
    _isLoading = true;
    _lastRefreshTime = now;
    try {
      final data = await LeadsService.listMyStudentLeads();
      
      if (!mounted) return;
      
      setState(() {
        _leads.clear();
        _leads.addAll(data);
        _isInitialized = true;
      });
    } catch (e) {
      print("Student fetch error: $e");
    } finally {
      _isLoading = false;
    }
  }

  Future<void> refreshStudents({bool force = false}) async {
    if (_isLoading) return;
    
    final now = DateTime.now();
    if (!force && _lastRefreshTime != null && now.difference(_lastRefreshTime!).inSeconds < 5) {
      return;
    }

    print("STUDENT API CALLED (REFRESH)");
    _isLoading = true;
    _lastRefreshTime = now;
    try {
      final data = await LeadsService.listMyStudentLeads();
      
      if (!mounted) return;
      
      setState(() {
        _leads.clear();
        _leads.addAll(data);
      });
    } catch (e) {
      print("Student fetch error: $e");
    } finally {
      _isLoading = false;
    }
  }

  Future<List> getLeadMeetings(String leadId) async {
    try {
      final res = await ApiClient.instance.dio.get("leads/$leadId/meetings");
      return res.data["data"] ?? [];
    } catch (e) {
      return [];
    }
  }

  Future<void> fetchStages() async {
    try {
      final data = await LeadsService.getPipelineStages();
      if (!mounted) return;
      setState(() {
        _stages.clear();
        _stages.addAll(data);
      });
    } catch (_) {}
  }

  Future<void> checkAdmin() async {
    final admin = await AuthService.isAdmin();
    if (!mounted) return;
    setState(() {
      isAdmin = admin;
    });
  }

  /// Get tab index from tab name
  int _getTabIndex(String tabName) {
    switch (tabName.toLowerCase()) {
      case 'leads':
        return 0;
      case 'watchlist':
        return 1;
      case 'followup':
        return 2;
      case 'counselling':
        return 3;
      case 'converted':
        return 4;
      case 'rejected':
        return 5;
      default:
        return 0;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Normalize stage values for consistent filtering
  String normalizeStage(String stage) {
    switch (stage.toLowerCase()) {
      case "new":
        return "Leads";
      case "leads":
        return "Leads";
      case "watchlist":
        return "Watchlist";
      case "followup":
        return "Followup";
      case "counselling":
        return "Counselling";
      case "converted":
        return "Converted";
      case "rejected":
        return "Rejected";
      default:
        return "Leads";
    }
  }

  List<Map<String, dynamic>> getFilteredLeads() {
    // 1. Filter by student type first
    final studentLeads = _leads.where((l) => (l['lead_type'] ?? '').toString().toUpperCase() == "STUDENT").toList();

    // 2. Filter by normalized stage
    final filtered = studentLeads.where((lead) {
      final rawStage = (lead["pipeline_stage"]?["name"] ?? "").toString();
      final normalizedStage = normalizeStage(rawStage);

      return normalizedStage.toLowerCase() == _selectedTab.toLowerCase();
    }).toList();
    
    return filtered;
  }

  /// Build search field
  Widget _buildSearchField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey, size: 18),
          const SizedBox(width: 8),
          SizedBox(
            width: 220,
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Search...',
                contentPadding: EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Build Sort PopupMenuButton
  Widget _buildSortButton() {
    return PopupMenuButton<String>(
      onSelected: (String value) {
        setState(() {
          // _selectedSort = value;
        });
      },
      itemBuilder: (BuildContext context) => [
        const PopupMenuItem<String>(
          value: "Default",
          child: Text("Default"),
        ),
        const PopupMenuItem<String>(
          value: "Newest",
          child: Text("Newest"),
        ),
        const PopupMenuItem<String>(
          value: "Oldest",
          child: Text("Oldest"),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.sort, size: 18, color: Colors.grey),
      ),
    );
  }

  /// Build Date Filter PopupMenuButton with Custom Range support
  Widget _buildDateFilterButton() {
    return PopupMenuButton<String>(
      onSelected: (String value) async {
        if (value == "Custom Range") {
          final DateTime? fromDate = await showDatePicker(
            context: context,
            initialDate: _fromDate ?? DateTime.now(),
            firstDate: DateTime(2000),
            lastDate: DateTime.now(),
          );

          if (!mounted) return;

          if (fromDate != null) {
            final DateTime? toDate = await showDatePicker(
              context: context,
              initialDate: _toDate ?? DateTime.now(),
              firstDate: fromDate,
              lastDate: DateTime.now(),
            );

            if (!mounted) return;

            if (toDate != null) {
              setState(() {
                _fromDate = fromDate;
                _toDate = toDate;
              });
            }
          }
        } else {
          setState(() {
            _fromDate = null;
            _toDate = null;
          });
        }
      },
      itemBuilder: (BuildContext context) => [
        const PopupMenuItem<String>(
          value: "Last 30 days",
          child: Text("Last 30 days"),
        ),
        const PopupMenuItem<String>(
          value: "Last 7 days",
          child: Text("Last 7 days"),
        ),
        const PopupMenuItem<String>(
          value: "Last Month",
          child: Text("Last Month"),
        ),
        const PopupMenuItem<String>(
          value: "This Month",
          child: Text("This Month"),
        ),
        const PopupMenuItem<String>(
          value: "Today",
          child: Text("Today"),
        ),
        const PopupMenuItem<String>(
          value: "Yesterday",
          child: Text("Yesterday"),
        ),
        const PopupMenuItem<String>(
          value: "Custom Range",
          child: Text("Custom Range"),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
      ),
    );
  }

  /// Build Add Lead button (purple gradient)
  Widget _buildAddLeadButton() {
    return GestureDetector(
      onTap: () {
        if (isAdmin) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddPartnerScreen(),
            ),
          );
        } else {
          Navigator.pushNamed(context, '/add-lead');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              isAdmin ? 'Add GEP Lead' : 'Add Lead',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTable({bool showMeeting = false}) {
    final filteredLeads = getFilteredLeads();

    final columns = <DataColumn>[
      const DataColumn(label: Text("Student Name")),
      const DataColumn(label: Text("Email")),
      const DataColumn(label: Text("Mobile")),
      const DataColumn(label: Text("College Name")),
      const DataColumn(label: Text("Study Level")),
      const DataColumn(label: Text("CGPA")),
      const DataColumn(label: Text("Country")),
      const DataColumn(label: Text("Stage")),
      const DataColumn(label: Text("Created")),
      const DataColumn(label: Text("Added By")),
      if (showMeeting) const DataColumn(label: Text("Meeting")),
    ];

    List<DataRow> rows;
    
    if (filteredLeads.isEmpty) {
      rows = [
        DataRow(
          cells: [
            DataCell(
              SizedBox(
                width: 300,
                child: Text(
                  _leads.isEmpty ? "No data" : "No data for $_selectedTab (Stage mismatch?)",
                  style: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            ...List.generate(
              showMeeting ? 10 : 9,
              (index) => const DataCell(Text("")),
            ),
          ],
        ),
      ];
    } else {
      rows = filteredLeads.map((lead) {
        final stageLabel = (lead["pipeline_stage"]?["name"] ?? "Leads").toString();
        final stageName = stageLabel.toLowerCase();
        final leadId = (lead['id'] ?? '').toString();
        final cells = <DataCell>[
          DataCell(
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CounsellingStudentDetailsScreen(
                      leadId: leadId,
                    ),
                  ),
                ).then((_) => refreshStudents(force: true));
              },
              child: Text(
                (lead['name'] ?? '').toString(),
                style: const TextStyle(
                  color: Colors.purple,
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          DataCell(Text((lead['email'] ?? '').toString())),
          DataCell(Text((lead['mobile'] ?? '').toString())),
          DataCell(Text((lead['college_name'] ?? '').toString())),
          DataCell(Text((lead['level_of_study'] ?? '').toString())),
          DataCell(Text((lead['current_cgpa'] ?? '').toString())),
          DataCell(Text((lead['country_interested'] ?? '').toString())),
          DataCell(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: (stageLabel == "New") ? "Leads" : stageLabel,
                  icon: const Icon(Icons.keyboard_arrow_down, color: Colors.purple),
                  style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.w500),
                  items: _stages.map((s) {
                    final name = (s['name'] ?? '').toString();
                    return DropdownMenuItem(
                      value: name,
                      child: Text(name),
                    );
                  }).toList(),
                  onChanged: (newStage) async {
                    if (newStage == null || leadId.isEmpty) return;
                    final currentStage = stageLabel == "New" ? "Leads" : stageLabel;
                    if (newStage == currentStage) return;
                    
                    if (!mounted) return;
                    final confirmed = await showDialog<bool>(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) {
                        return Dialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          insetPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 24,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Move Student to $newStage',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                  'Student Name',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  lead['name'] ?? 'Unknown',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Current Stage',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  currentStage,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'New Stage',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  newStage,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(context, false);
                                      },
                                      child: const Text('Cancel'),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF8E24AA),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () {
                                        Navigator.pop(context, true);
                                      },
                                      child: const Text('Continue'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );

                    if (confirmed == null || !confirmed) {
                      return;
                    }

                    final note = await showModalBottomSheet<String>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) {
                        final notesController = TextEditingController();
                        return AnimatedPadding(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(24),
                                topRight: Radius.circular(24),
                              ),
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: MediaQuery.of(context).size.height * 0.7,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 12),
                                    width: 40,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(
                                      top: 20,
                                      left: 20,
                                      right: 20,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'Notes (Mandatory)',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Flexible(
                                    fit: FlexFit.loose,
                                    child: SingleChildScrollView(
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      child: TextField(
                                        controller: notesController,
                                        minLines: 4,
                                        maxLines: 6,
                                        textInputAction: TextInputAction.newline,
                                        decoration: InputDecoration(
                                          hintText: 'Add notes for this stage transition...',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          filled: true,
                                          fillColor: Colors.grey.shade50,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 20,
                                      right: 20,
                                      bottom: 20,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                          },
                                          child: const Text('Cancel'),
                                        ),
                                        const SizedBox(width: 12),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF8E24AA),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          onPressed: () {
                                            if (notesController.text.trim().isEmpty) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text("Please enter notes before moving stage")),
                                              );
                                              return;
                                            }
                                            Navigator.pop(context, notesController.text.trim());
                                          },
                                          child: const Text('Move Student'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );

                    if (note != null) {
                      await LeadsService.updateLeadStage(
                        leadId: leadId,
                        stageName: newStage,
                        note: note,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Student moved successfully")),
                        );
                      }
                      await refreshStudents(force: true);
                    }
                  },
                ),
              ),
            ),
          ),
          DataCell(Text(DateTimeUtils.format((lead['created_at'] ?? lead['created'])?.toString()))),
          DataCell(
            SizedBox(
              width: 160,
              child: Text(
                "${lead['user']?['first_name'] ?? ''} ${lead['user']?['last_name'] ?? ''}".trim().isEmpty
                    ? "N/A"
                    : "${lead['user']?['first_name'] ?? ''} ${lead['user']?['last_name'] ?? ''}".trim(),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (showMeeting && stageName == 'counselling')
            DataCell(
              FutureBuilder<List>(
                future: getLeadMeetings(leadId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return SizedBox();
                  }

                  final meetings = snapshot.data as List;

                  if (meetings.isEmpty) {
                    return ElevatedButton.icon(
                      icon: Icon(Icons.calendar_today),
                      label: Text("Schedule Meeting"),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ScheduleMeetingPage(
                              leadId: lead["id"],
                              studentName: lead["name"],
                              studentEmail: lead["email"],
                              studentPhone: lead["mobile"],
                            ),
                          ),
                        );
                      },
                    );
                  }

                  final meeting = meetings.first;
                  String formattedDate = DateTimeUtils.format(meeting["meeting_date"]);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "Meeting Scheduled",
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        if (meeting["meeting_type"] != null)
                          Text(
                            meeting["meeting_type"],
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ) else if (showMeeting)
            DataCell(SizedBox.shrink()),
        ];
        return DataRow(cells: cells);
      }).toList();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: MediaQuery.of(context).size.width - 32,
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  blurRadius: 8,
                  color: Colors.black.withAlpha(10),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.grey.shade200),
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black,
                fontSize: 14,
              ),
              dataTextStyle: const TextStyle(
                color: Colors.black87,
              ),
              dataRowMinHeight: 60,
              dataRowMaxHeight: 100,
              columnSpacing: 24,
              horizontalMargin: 16,
              border: TableBorder(
                horizontalInside: BorderSide(color: Colors.grey.shade300, width: 1),
                bottom: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              columns: columns,
              rows: rows,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF7B1FA2)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Leads',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF7B1FA2)),
            onPressed: () => refreshStudents(force: true),
          ),
        ],
      ),
      body: DefaultTabController(
        length: 6,
        child: Column(
          children: [
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: const Color(0xFF7B1FA2),
                indicatorWeight: 3,
                labelColor: const Color(0xFF7B1FA2),
                unselectedLabelColor: Colors.grey.shade600,
                tabs: const [
                  Tab(text: 'Leads'),
                  Tab(text: 'Watchlist'),
                  Tab(text: 'Followup'),
                  Tab(text: 'Counselling'),
                  Tab(text: 'Converted'),
                  Tab(text: 'Rejected'),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SizedBox(width: 280, child: _buildSearchField()),
                    const SizedBox(width: 10),
                    _buildSortButton(),
                    const SizedBox(width: 10),
                    _buildDateFilterButton(),
                    const SizedBox(width: 20),
                    isAdmin ? const SizedBox.shrink() : _buildAddLeadButton(),
                  ],
                ),
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTable(),
                  _buildTable(),
                  _buildTable(),
                  _buildTable(showMeeting: true),
                  _buildTable(),
                  _buildTable(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
