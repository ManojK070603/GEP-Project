import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/leads_service.dart';
import '../../utils/datetime_utils.dart';
import '../admin/add_partner_screen.dart';
import 'add_student_lead_screen.dart';

class LeadsPage extends StatefulWidget {
  const LeadsPage({super.key});

  @override
  State<LeadsPage> createState() => _LeadsPageState();
}

class _LeadsPageState extends State<LeadsPage> {
  final List<String> _tabs = ['Leads', 'Watchlist', 'Followup', 'Counselling', 'Converted', 'Rejected'];
  int _selectedTab = 0;
  final TextEditingController _searchController = TextEditingController();
  bool _isAdmin = false;
  bool _isLoading = true;
  List<Map<String, dynamic>> _leads = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final isAdmin = await AuthService.isAdmin();
      final leads = isAdmin ? await LeadsService.listLeads() : await LeadsService.listMyLeads();
      if (mounted) {
        setState(() {
          _isAdmin = isAdmin;
          _leads = leads;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading leads: $e')),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredLeads {
    final searchText = _searchController.text.toLowerCase();
    final tabName = _tabs[_selectedTab].toLowerCase();

    return _leads.where((lead) {
      // Filter by tab (stage)
      final stageData = lead['pipeline_stage'] ?? lead['stage'];
      String leadStage = 'leads';
      if (stageData is Map<String, dynamic>) {
        leadStage = (stageData['name'] ?? 'leads').toString().toLowerCase();
      } else if (stageData != null) {
        leadStage = stageData.toString().toLowerCase();
      }

      bool matchesTab = true;
      if (tabName != 'leads') {
        matchesTab = leadStage == tabName;
      } else {
        // 'Leads' tab shows all except rejected? Or just 'leads' stage?
        // Usually 'Leads' tab is the default first stage.
        matchesTab = leadStage == 'leads';
      }

      // Filter by search text
      bool matchesSearch = true;
      if (searchText.isNotEmpty) {
        matchesSearch = (lead['name']?.toString().toLowerCase().contains(searchText) ?? false) ||
            (lead['email']?.toString().toLowerCase().contains(searchText) ?? false) ||
            (lead['mobile']?.toString().toLowerCase().contains(searchText) ?? false);
      }

      return matchesTab && matchesSearch;
    }).toList();
  }

  Color _getStageColor(String stage) {
    switch (stage.toLowerCase()) {
      case 'converted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'watchlist':
        return Colors.orange;
      case 'followup':
        return Colors.blue;
      case 'counselling':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  void _openMeetingPopup(BuildContext context, Map<String, dynamic> lead) {
    final isMeetingScheduled = lead['meeting_scheduled'] == true;
    String formattedDate = DateTimeUtils.format(lead['meeting_date']);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Meeting Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isMeetingScheduled ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isMeetingScheduled ? "Scheduled" : "Not Scheduled",
                      style: TextStyle(
                        color: isMeetingScheduled ? Colors.green : Colors.orange,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildPopupRow(Icons.person, "Lead", lead['name'] ?? 'N/A'),
              const SizedBox(height: 12),
              _buildPopupRow(Icons.email, "Email", lead['email'] ?? 'N/A'),
              const SizedBox(height: 12),
              _buildPopupRow(Icons.phone, "Phone", lead['mobile'] ?? 'N/A'),
              const SizedBox(height: 12),
              _buildPopupRow(Icons.calendar_today, "Date & Time", formattedDate),
              const SizedBox(height: 12),
              _buildPopupRow(Icons.school, "College", lead['college_name'] ?? lead['college'] ?? 'N/A'),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Meeting scheduling coming soon")),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B1FA2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Schedule / Update Meeting", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPopupRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredLeads = _filteredLeads;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Title + badge + add button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text('Leads', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                Row(children: [
                  // Count badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                    child: Text('${filteredLeads.length}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  // Small gradient add button
                  GestureDetector(
                    onTap: () async {
                      if (_isAdmin) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddPartnerScreen(),
                          ),
                        );
                      } else {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddStudentLeadScreen(),
                          ),
                        );
                      }
                      _loadData();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFF512DA8)]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color.fromRGBO(0, 0, 0, 0.12),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add, size: 16, color: Colors.white),
                          const SizedBox(width: 8),
                          Text(
                            _isAdmin ? 'Add GEP Lead' : 'Add Lead',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ]),
              ],
            ),

            const SizedBox(height: 12),

            // Tabs
            SizedBox(
              height: 42,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_tabs.length, (i) {
                    final selected = i == _selectedTab;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? const Color(0xFF7B1FA2) : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _tabs[i],
                            style: TextStyle(color: selected ? Colors.white : Colors.grey.shade800, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Search + Sort + Date Row
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                    child: Row(children: [
                      const Icon(Icons.search, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() {}),
                          decoration: const InputDecoration(border: InputBorder.none, hintText: 'Search leads'),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Leads list (card-based)
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredLeads.isEmpty
                      ? Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: const [Icon(Icons.folder_open_outlined, size: 48, color: Colors.grey), SizedBox(height: 12), Text('No Data', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600))]),
                        )
                      : ListView.separated(
                          itemCount: filteredLeads.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final lead = filteredLeads[index];
                            final stageData = lead['pipeline_stage'] ?? lead['stage'];
                            String stageName = 'Leads';
                            if (stageData is Map<String, dynamic>) {
                              stageName = (stageData['name'] ?? 'Leads').toString();
                            } else if (stageData != null) {
                              stageName = stageData.toString();
                            }

                            final addedBy = "${lead['user']?['first_name'] ?? ''} ${lead['user']?['last_name'] ?? ''}".trim();
                            final addedByDisplay = addedBy.isEmpty ? "N/A" : addedBy;

                            final isMeetingScheduled = lead['meeting_scheduled'] == true;
                            String formattedDate = DateTimeUtils.format(lead['meeting_date']);
                            bool isUpcoming = DateTimeUtils.isUpcoming(lead['meeting_date']);

                            final collegeName = lead['college_name'] ?? lead['college'] ?? 'N/A';

                            return GestureDetector(
                              onTap: () => _openMeetingPopup(context, lead),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isUpcoming ? Colors.green.withValues(alpha: 0.03) : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: isUpcoming ? Border.all(color: Colors.green.withValues(alpha: 0.3), width: 1.5) : null,
                                  boxShadow: [BoxShadow(color: const Color.fromRGBO(0,0,0,0.04), blurRadius: 8, offset: const Offset(0,4))],
                                ),
                                child: Row(children: [
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                        Text(lead['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                                        Text(lead['created_at']?.toString().split('T').first ?? '', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                      ]),
                                      const SizedBox(height: 6),
                                      Text(lead['email'] ?? '', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                      const SizedBox(height: 6),
                                      Row(children: [
                                        Text(lead['mobile'] ?? '', style: const TextStyle(fontSize: 13)),
                                        const SizedBox(width: 8),
                                        const Text('•'),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(collegeName, style: TextStyle(color: Colors.grey.shade700, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                      ]),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: _getStageColor(stageName).withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              stageName,
                                              style: TextStyle(
                                                color: _getStageColor(stageName),
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              GestureDetector(
                                                onTap: () => _openMeetingPopup(context, lead),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: isMeetingScheduled ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    isMeetingScheduled ? "Meeting Scheduled" : "Not Scheduled",
                                                    style: TextStyle(
                                                      color: isMeetingScheduled ? Colors.green : Colors.orange,
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                formattedDate,
                                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'By: $addedByDisplay',
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                      ),
                                    ]),
                                  )
                                ]),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
