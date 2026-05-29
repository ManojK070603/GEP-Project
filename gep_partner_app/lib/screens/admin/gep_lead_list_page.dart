import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/network/api_client.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/features/admin/add_partner_screen.dart';
import 'package:gep_partner_app/services/leads_service.dart';

class GepLeadListPage extends StatefulWidget {
  const GepLeadListPage({super.key});

  @override
  State<GepLeadListPage> createState() => _GepLeadListPageState();
}

class _GepLeadListPageState extends State<GepLeadListPage> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _allLeads = [];
  List<Map<String, dynamic>> _visibleLeads = [];
  bool _loading = false;
  bool _initialLoaded = false;
  final int _pageSize = 20;
  int _visibleCount = 0;
  Timer? _debounce;

  String? _sortBy;
  String _sortOrder = 'desc';
  DateTimeRange? _dateRange;

  late TabController _tabController;
  final List<String> _pipelineStages = [
    'WATCHLIST',
    'FOLLOWUP',
    'COUNSELLING',
    'CONVERTED',
    'REJECTED',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _tabController = TabController(length: _pipelineStages.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fetchLeads();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      _filterLeadsByStage(_pipelineStages[_tabController.index]);
    }
  }

  void _filterLeadsByStage(String stage) {
    setState(() {
      _visibleLeads = _allLeads.where((lead) => (lead['pipeline_stage'] ?? 'WATCHLIST').toUpperCase() == stage).toList();
      _visibleCount = _visibleLeads.length; // Reset visible count for filtered list
    });
  }

  Future<void> _fetchLeads({String? search}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
    });

    try {
      final query = <String, dynamic>{
        if (search != null && search.isNotEmpty) 'search': search,
        if (_sortBy != null) 'sort_by': _sortBy,
        if (_sortBy != null) 'sort_order': _sortOrder,
        if (_dateRange != null) 'start_date': _dateRange!.start.toIso8601String(),
        if (_dateRange != null) 'end_date': _dateRange!.end.toIso8601String(),
      };

      final res = await ApiClient.instance.get(
        'gep-pipeline',
        query: query,
      );

      final data = res['data'];
      final List<Map<String, dynamic>> leads = data is List
          ? List<Map<String, dynamic>>.from(data)
          : data is Map && data['leads'] is List
              ? List<Map<String, dynamic>>.from(data['leads'])
              : <Map<String, dynamic>>[];

      setState(() {
        _allLeads = leads;
        _visibleLeads = [];
        _visibleCount = 0;
        _initialLoaded = true;
        _appendMore();
        _loading = false;
        _filterLeadsByStage(_pipelineStages[_tabController.index]); // Apply initial filter
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _initialLoaded = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching leads: $e')),
        );
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100) {
      _appendMore();
    }
  }

  void _appendMore() {
    if (_visibleCount >= _allLeads.length) return;
    final next = (_visibleCount + _pageSize).clamp(0, _allLeads.length);
    setState(() {
      _visibleLeads.addAll(_allLeads.sublist(_visibleCount, next));
      _visibleCount = next;
    });
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchLeads(search: value.trim());
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _dateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.purple,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateRange = picked;
      });
      _fetchLeads(search: _searchController.text.trim());
    }
  }

  void _toggleSortByCreatedAt() {
    setState(() {
      if (_sortBy == 'created_at') {
        _sortOrder = _sortOrder == 'desc' ? 'asc' : 'desc';
      } else {
        _sortBy = 'created_at';
        _sortOrder = 'desc';
      }
    });
    _fetchLeads(search: _searchController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'GEP Partners Pipeline',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.purple,
          unselectedLabelColor: Colors.grey.shade600,
          indicatorColor: AppColors.purple,
          tabs: _pipelineStages.map((stage) => Tab(text: stage)).toList(),
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterRow(),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: _initialLoaded
                ? _buildLeadList()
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
          hintText: 'Search partners...',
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

  Widget _buildFilterRow() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _filterButton(
              label: 'Sort By',
              icon: Icons.sort,
              onTap: _toggleSortByCreatedAt,
              isActive: _sortBy != null,
            ),
            const SizedBox(width: 10),
            _filterButton(
              label: 'Date Range',
              icon: Icons.date_range,
              onTap: _pickDateRange,
              isActive: _dateRange != null,
            ),
            const SizedBox(width: 10),
            _filterButton(
              label: 'Filter',
              icon: Icons.filter_alt_outlined,
              onTap: () {},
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
                _fetchLeads(search: _searchController.text.trim());
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Partner'),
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

  Widget _buildLeadList() {
    if (_visibleLeads.isEmpty && !_loading) {
      return RefreshIndicator(
        onRefresh: () => _fetchLeads(search: _searchController.text.trim()),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: const Center(child: Text('No partners found')),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _fetchLeads(search: _searchController.text.trim()),
      child: SizedBox(
        width: MediaQuery.of(context).size.width,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: 900,
            child: Column(
              children: [
                _buildHeaderRow(),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _visibleLeads.length + (_loading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _visibleLeads.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator(color: AppColors.purple)),
                        );
                      }
                      final lead = _visibleLeads[index];
                      final name = (lead['name'] ?? 'Unknown').toString();
                      final email = (lead['email'] ?? 'No email').toString();
                      final mobile = (lead['mobile'] ?? 'No phone').toString();
                      final pipelineStage = (lead['pipeline_stage'] ?? 'WATCHLIST').toString().toUpperCase();
                      final initials = _initialsFromName(name);

                      return _buildDataRow(lead, name, email, mobile, pipelineStage, initials);
                    },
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
        color: Colors.grey.shade200,
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 2, child: Text("Name", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 3, child: Text("Email", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 2, child: Text("Phone", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 1, child: Text("Lead Type", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 1, child: Text("Stage", style: TextStyle(fontWeight: FontWeight.bold))),
          SizedBox(width: 100, child: Text("Actions", style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildDataRow(Map<String, dynamic> lead, String name, String email, String mobile, String pipelineStage, String initials) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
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
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              email,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              mobile,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 1,
            child: Chip(
              label: const Text("GEP", style: TextStyle(fontSize: 12)),
              backgroundColor: Colors.blue.shade100,
              labelStyle: TextStyle(color: Colors.blue.shade800),
              padding: EdgeInsets.zero,
            ),
          ),
          Expanded(
            flex: 1,
            child: _buildStageChip(pipelineStage),
          ),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IconButton(
                  icon: Icon(Icons.edit_outlined, color: Colors.blue.shade600, size: 20),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddPartnerScreen(
                          isEdit: true,
                          partnerData: lead,
                        ),
                      ),
                    );
                    _fetchLeads(search: _searchController.text.trim());
                  },
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: Colors.red.shade600, size: 20),
                  onPressed: () {
                    _showDeleteConfirmation(context, lead);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStageChip(String stage) {
    final color = _pipelineStageColor(stage);
    return Chip(
      label: Text(stage, style: const TextStyle(fontSize: 12, color: Colors.white)),
      backgroundColor: color,
      padding: EdgeInsets.zero,
    );
  }

  Widget _buildPaginationRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.white,
      child: Row(
        children: [
          Text("Showing ${_visibleLeads.length} entries"),
          const Spacer(),
          // Placeholder for PaginationButtons
          Row(
            children: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.arrow_back_ios)),
              Text("1"),
              IconButton(onPressed: () {}, icon: const Icon(Icons.arrow_forward_ios)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.purple.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? AppColors.purple : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? AppColors.purple : Colors.grey.shade700,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive ? AppColors.purple : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }







  String _initialsFromName(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.length >= 2
          ? parts.first.substring(0, 2).toUpperCase()
          : parts.first.substring(0, 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Color _pipelineStageColor(String stage) {
    final s = stage.toUpperCase();
    if (s == 'CONVERTED') return Colors.green.shade600;
    if (s == 'FOLLOWUP') return Colors.orange.shade600;
    if (s == 'COUNSELLING') return Colors.blue.shade600;
    if (s == 'REJECTED') return Colors.red.shade600;
    return Colors.grey.shade600;
  }

  Future<void> _showDeleteConfirmation(BuildContext context, Map<String, dynamic> lead) async {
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
              await _deleteLead(lead);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteLead(Map<String, dynamic> lead) async {
    final id = lead['id']?.toString() ?? lead['_id']?.toString() ?? '';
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
        _fetchLeads(search: _searchController.text.trim());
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