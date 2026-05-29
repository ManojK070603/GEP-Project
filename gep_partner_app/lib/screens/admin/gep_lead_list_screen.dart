import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/services/leads_service.dart';
import 'package:gep_partner_app/services/auth_service.dart';
import 'package:gep_partner_app/features/admin/add_partner_screen.dart';
import 'package:gep_partner_app/utils/datetime_utils.dart';

class GepLeadListScreen extends StatefulWidget {
  const GepLeadListScreen({super.key});

  @override
  State<GepLeadListScreen> createState() => _GepLeadListScreenState();
}

class _GepLeadListScreenState extends State<GepLeadListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _filteredGepLeads = [];
  bool _loading = false;
  bool _initialLoaded = false;
  Timer? _debounce;

  String? _selectedSort;
  DateTime? _startDate;
  DateTime? _endDate;
  List<String> _selectedStages = [];
  final List<String> _availableStages = ['WATCHLIST', 'FOLLOWUP', 'COUNSELLING', 'CONVERTED', 'REJECTED'];

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _fetchGepLeads();
  }

  Future<void> _checkAccess() async {
    final isAdmin = await AuthService.isAdmin();
    if (!isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchGepLeads(search: value.trim());
    });
  }

  Future<void> _fetchGepLeads({String? search}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
    });

    try {
      debugPrint("SORT: $_selectedSort");
      debugPrint("DATE: $_startDate → $_endDate");
      debugPrint("STAGES: $_selectedStages");

      final leads = await LeadsService.getGepLeads(
        sort: _selectedSort,
        startDate: _startDate,
        endDate: _endDate,
        stages: _selectedStages.isEmpty ? null : _selectedStages,
      );

      List<Map<String, dynamic>> sortedData = List.from(leads);

      // Apply date filter (frontend)
      debugPrint("START DATE: $_startDate");
      debugPrint("END DATE: $_endDate");
      
      if (_startDate != null && _endDate != null) {
        sortedData = sortedData.where((item) {
          if (item['created_at'] == null && item['updated_at'] == null) return true;
          
          final createdAt = item['created_at'] ?? item['updated_at'];
          try {
            final itemDate = DateTimeUtils.parse(createdAt.toString());
            return itemDate.isAfter(_startDate!.subtract(const Duration(seconds: 1))) && 
                   itemDate.isBefore(_endDate!.add(const Duration(days: 1)));
          } catch (e) {
            return true;
          }
        }).toList();
      }

      // Apply stage filter (frontend)
      sortedData = sortedData.where((item) {
        if (_selectedStages.isEmpty) return true;
        String stage = '';
        final stageData = item['pipeline_stage'] ?? item['stage'];
        if (stageData is Map<String, dynamic>) {
          stage = (stageData['name'] ?? '').toString().toUpperCase();
        } else if (stageData != null) {
          stage = stageData.toString().toUpperCase();
        }
        return _selectedStages.contains(stage);
      }).toList();

      // Apply sorting (frontend)
      if (_selectedSort == "newest") {
        sortedData.sort((a, b) {
          final dateA = DateTime.tryParse((a['created_at'] ?? a['updated_at'] ?? '').toString());
          final dateB = DateTime.tryParse((b['created_at'] ?? b['updated_at'] ?? '').toString());
          if (dateB == null) return -1;
          if (dateA == null) return 1;
          return dateB.compareTo(dateA);
        });
      } else if (_selectedSort == "oldest") {
        sortedData.sort((a, b) {
          final dateA = DateTime.tryParse((a['created_at'] ?? a['updated_at'] ?? '').toString());
          final dateB = DateTime.tryParse((b['created_at'] ?? b['updated_at'] ?? '').toString());
          if (dateA == null) return -1;
          if (dateB == null) return 1;
          return dateA.compareTo(dateB);
        });
      } else if (_selectedSort == "name") {
        sortedData.sort((a, b) {
          final nameA = (a['name'] ?? '').toString().toLowerCase();
          final nameB = (b['name'] ?? '').toString().toLowerCase();
          return nameA.compareTo(nameB);
        });
      }

      if (sortedData.isNotEmpty) {
        debugPrint("FIRST ITEM DATE: ${sortedData.first['created_at']}");
      }

      setState(() {
        _filteredGepLeads = search != null && search.isNotEmpty
            ? sortedData.where((l) =>
                (l['name']?.toString().toLowerCase().contains(search.toLowerCase()) ?? false) ||
                (l['email']?.toString().toLowerCase().contains(search.toLowerCase()) ?? false)
            ).toList()
            : sortedData;
        _initialLoaded = true;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _initialLoaded = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching GEP leads: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'GEP Lead List',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildActionsRow(),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: _initialLoaded
                ? _buildList()
                : Center(
                    child: _loading
                        ? const CircularProgressIndicator(color: AppColors.purple)
                        : const SizedBox.shrink(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Search',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: const Color(0xFFF1F3F4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        ),
      ),
    );
  }

  Widget _buildActionsRow() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _actionChip(
              label: 'Sort By',
              icon: Icons.sort,
              isActive: _selectedSort != null,
              onTap: () => _openSortBottomSheet(),
            ),
            const SizedBox(width: 10),
            _actionChip(
              label: 'Date Range',
              icon: Icons.date_range,
              isActive: _startDate != null,
              onTap: () => _openDateFilter(),
            ),
            const SizedBox(width: 10),
            _actionChip(
              label: 'Filter',
              icon: Icons.filter_alt_outlined,
              isActive: _selectedStages.isNotEmpty,
              onTap: () => _openStageFilter(),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddPartnerScreen(),
                  ),
                );
                if (!mounted) return;
                _fetchGepLeads(search: _searchController.text.trim());
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Lead'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionChip({
    required String label,
    required IconData icon,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.purple.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isActive ? AppColors.purple : Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isActive ? AppColors.purple : Colors.grey.shade700),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 13, color: isActive ? AppColors.purple : Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicWidth(
          child: SizedBox(
            width: 1050,
            child: Column(
              children: [
                _buildHeaderRow(),
                Expanded(
                  child: _filteredGepLeads.isEmpty && !_loading
                      ? RefreshIndicator(
                          onRefresh: () => _fetchGepLeads(search: _searchController.text.trim()),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: const Center(child: Text('No leads found')),
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _fetchGepLeads(search: _searchController.text.trim()),
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: _filteredGepLeads.length,
                            itemBuilder: (context, index) {
                              return _buildDataRow(_filteredGepLeads[index]);
                            },
                          ),
                        ),
                ),
                _buildPaginationRow(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Row(
        children: [
          Expanded(child: Text("Name", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text("Email", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text("Phone", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text("Lead Type", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text("Stage", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text("Added By", style: TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(width: 80, child: Text("Actions", style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildDataRow(Map<String, dynamic> partner) {
    final name = (partner['name'] ?? 'Unknown').toString();
    final email = (partner['email'] ?? 'No email').toString();
    final mobile = (partner['mobile'] ?? 'No phone').toString();
    
    String stage = 'N/A';
    final stageData = partner['pipeline_stage'] ?? partner['stage'];
    if (stageData is Map<String, dynamic>) {
      stage = (stageData['name'] ?? 'N/A').toString().toUpperCase();
    } else if (stageData != null) {
      stage = stageData.toString().toUpperCase();
    } else {
      stage = 'WATCHLIST';
    }
    final initials = _initialsFromName(name);

    final addedBy = "${partner['user']?['first_name'] ?? ''} ${partner['user']?['last_name'] ?? ''}".trim();
    final addedByDisplay = addedBy.isEmpty ? "N/A" : addedBy;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.purple.withValues(alpha: 0.1),
                  radius: 16,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: AppColors.purple,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: Text(email, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Expanded(child: Text(mobile, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('GEP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _stageColor(stage).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  stage,
                  style: TextStyle(
                    color: _stageColor(stage),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: Text(addedByDisplay, maxLines: 1, overflow: TextOverflow.ellipsis)),
          SizedBox(
            width: 80,
            child: Row(
                children: [
                  Expanded(
                    child: IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddPartnerScreen(
                              isEdit: true,
                              partnerData: partner,
                            ),
                          ),
                        );
                        _fetchGepLeads(search: _searchController.text.trim());
                      },
                    ),
                  ),
                  Expanded(
                    child: IconButton( 
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        _showDeleteConfirmation(context, partner);
                      },
                    ),
                  ),
                ],
              ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.white,
      child: Row(
        children: [
          Text("Showing ${_filteredGepLeads.length} entries", style: TextStyle(color: Colors.grey.shade600)),
          const Spacer(),
        ],
      ),
    );
  }

  Color _stageColor(String stage) {
    final s = stage.toUpperCase();
    if (s == 'CONVERTED') return Colors.green.shade600;
    if (s == 'FOLLOWUP') return Colors.orange.shade600;
    if (s == 'COUNSELLING') return Colors.blue.shade600;
    if (s == 'REJECTED') return Colors.red.shade600;
    return Colors.grey.shade600;
  }

  String _initialsFromName(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.length >= 2
          ? parts.first.substring(0, 2).toUpperCase()
          : parts.first.substring(0, 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _buildBottomSheetHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  void _openSortBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildBottomSheetHeader("Sort By"),
              ListTile(
                title: const Text("Newest"),
                trailing: _selectedSort == 'newest' ? const Icon(Icons.check, color: Colors.green) : null,
                onTap: () {
                  setState(() {
                    _selectedSort = 'newest';
                  });
                  Navigator.pop(context);
                  _fetchGepLeads(search: _searchController.text.trim());
                },
              ),
              ListTile(
                title: const Text("Oldest"),
                trailing: _selectedSort == 'oldest' ? const Icon(Icons.check, color: Colors.green) : null,
                onTap: () {
                  setState(() {
                    _selectedSort = 'oldest';
                  });
                  Navigator.pop(context);
                  _fetchGepLeads(search: _searchController.text.trim());
                },
              ),
              ListTile(
                title: const Text("Name A-Z"),
                trailing: _selectedSort == 'name' ? const Icon(Icons.check, color: Colors.green) : null,
                onTap: () {
                  setState(() {
                    _selectedSort = 'name';
                  });
                  Navigator.pop(context);
                  _fetchGepLeads(search: _searchController.text.trim());
                },
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text("Reset Sort", style: TextStyle(color: Colors.red)),
                onTap: () {
                  setState(() {
                    _selectedSort = null;
                  });
                  Navigator.pop(context);
                  _fetchGepLeads(search: _searchController.text.trim());
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _openDateFilter() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildBottomSheetHeader("Date Range"),
                _dateOption("Today"),
                _dateOption("Yesterday"),
                _dateOption("Last 7 Days"),
                _dateOption("Last 30 Days"),
                _dateOption("This Month"),
                _customDateOption(),
                const Divider(height: 1),
                _resetDateOption(),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dateOption(String label) {
    return ListTile(
      title: Text(label),
      onTap: () {
        final now = DateTime.now();
        setState(() {
          switch (label) {
            case "Today":
              _startDate = DateTime(now.year, now.month, now.day);
              _endDate = now;
              break;

            case "Yesterday":
              final y = now.subtract(const Duration(days: 1));
              _startDate = DateTime(y.year, y.month, y.day);
              _endDate = DateTime(y.year, y.month, y.day, 23, 59, 59);
              break;

            case "Last 7 Days":
              _startDate = now.subtract(const Duration(days: 7));
              _endDate = now;
              break;

            case "Last 30 Days":
              _startDate = now.subtract(const Duration(days: 30));
              _endDate = now;
              break;

            case "This Month":
              _startDate = DateTime(now.year, now.month, 1);
              _endDate = now;
              break;
          }
        });
        Navigator.pop(context);
        _fetchGepLeads(search: _searchController.text.trim());
      },
    );
  }

  Widget _customDateOption() {
    return ListTile(
      title: const Text("Custom Range"),
      onTap: () async {
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );

        if (picked != null) {
          if (!mounted) return;
          setState(() {
            _startDate = picked.start;
            _endDate = picked.end;
          });
          Navigator.pop(context);
          _fetchGepLeads(search: _searchController.text.trim());
        }
      },
    );
  }

  Widget _resetDateOption() {
    return ListTile(
      title: const Text(
        "Reset Date Range",
        style: TextStyle(color: Colors.red),
      ),
      onTap: () {
        setState(() {
          _startDate = null;
          _endDate = null;
        });
        Navigator.pop(context);
        _fetchGepLeads(search: _searchController.text.trim());
      },
    );
  }

  List<String> tempStages = [];
  void _openStageFilter() {
    tempStages = List.from(_selectedStages);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildBottomSheetHeader("Filter by Stage"),
                    const SizedBox(height: 8),
                    ..._availableStages.map((stage) {
                      return CheckboxListTile(
                        activeColor: AppColors.purple,
                        checkColor: Colors.white,
                        title: Text(stage),
                        value: tempStages.contains(stage),
                        onChanged: (val) {
                          setStateModal(() {
                            val! ? tempStages.add(stage) : tempStages.remove(stage);
                          });
                        },
                      );
                    }),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.pink,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Text("Cancel"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                _selectedStages.clear();
                                _selectedSort = null;
                                _startDate = null;
                                _endDate = null;
                              });
                              Navigator.pop(context);
                              _fetchGepLeads(search: _searchController.text.trim());
                            },
                            child: const Text("Reset All"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.purple,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              setState(() {
                                _selectedStages = tempStages;
                              });
                              Navigator.pop(context);
                              _fetchGepLeads(search: _searchController.text.trim());
                            },
                            child: const Text("Apply"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDeleteConfirmation(BuildContext context, Map<String, dynamic> partner) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Lead"),
        content: const Text("Are you sure you want to delete this lead?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteLead(partner);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteLead(Map<String, dynamic> partner) async {
    final id = partner['id']?.toString() ?? partner['_id']?.toString() ?? '';
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid lead ID")),
      );
      return;
    }

    try {
      final success = await LeadsService.deleteLead(id: id);
      if (success) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Lead deleted successfully")),
        );
        _fetchGepLeads(search: _searchController.text.trim());
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to delete lead")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting lead: $e")),
      );
    }
  }
}
