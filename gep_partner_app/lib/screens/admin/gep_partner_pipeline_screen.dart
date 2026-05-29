import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/core/network/api_client.dart';
import 'package:gep_partner_app/services/auth_service.dart';

class GepPartnerPipelineScreen extends StatefulWidget {
  const GepPartnerPipelineScreen({super.key});

  @override
  State<GepPartnerPipelineScreen> createState() => _GepPartnerPipelineScreenState();
}

class _GepPartnerPipelineScreenState extends State<GepPartnerPipelineScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  bool _loading = false;
  bool _initialLoaded = false;
  List<Map<String, dynamic>> _allPartners = [];
  List<Map<String, dynamic>> _visiblePartners = [];

  late TabController _tabController;
  final List<String> _stages = const [
    'WATCHLIST',
    'FOLLOWUP',
    'COUNSELLING',
    'CONVERTED',
    'REJECTED',
  ];

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _tabController = TabController(length: _stages.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fetchPipeline();
  }

  Future<void> _checkAccess() async {
    final isAdmin = await AuthService.isAdmin();
    if (!isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    _applyStageFilter(_stages[_tabController.index]);
  }

  void _applyStageFilter(String stage) {
    setState(() {
      _visiblePartners = _allPartners
          .where((p) =>
              ((p['pipeline_stage'] ?? 'WATCHLIST').toString().toUpperCase()) ==
              stage)
          .toList();
    });
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchPipeline(search: value.trim());
    });
  }

  Future<void> _fetchPipeline({String? search}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
    });

    try {
      final query = <String, dynamic>{
        if (search != null && search.isNotEmpty) 'search': search,
      };

      final res = await ApiClient.instance.get('gep-pipeline', query: query);
      final raw = res['data'];
      final partners = raw is List
          ? List<Map<String, dynamic>>.from(raw)
          : <Map<String, dynamic>>[];

      setState(() {
        _allPartners = partners;
        _initialLoaded = true;
        _loading = false;
      });
      _applyStageFilter(_stages[_tabController.index]);
    } catch (e) {
      setState(() {
        _loading = false;
        _initialLoaded = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching pipeline: $e')),
        );
      }
    }
  }

  Future<void> _updateStage({required String userId, required String stage}) async {
    try {
      await ApiClient.instance.put(
        'gep-pipeline/$userId',
        data: {'stage': stage},
      );
      await _fetchPipeline(search: _searchController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stage updated to $stage')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating stage: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'GEP Partner Pipeline',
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
          tabs: _stages.map((s) => Tab(text: s)).toList(),
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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

  Widget _buildList() {
    if (_visiblePartners.isEmpty && !_loading) {
      return RefreshIndicator(
        onRefresh: () => _fetchPipeline(search: _searchController.text.trim()),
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
      onRefresh: () => _fetchPipeline(search: _searchController.text.trim()),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _visiblePartners.length + (_loading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _visiblePartners.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.purple),
              ),
            );
          }

          final partner = _visiblePartners[index];
          final id = (partner['id'] ?? '').toString();
          final name = (partner['name'] ?? 'Unknown').toString();
          final email = (partner['email'] ?? 'No email').toString();
          final mobile = (partner['mobile'] ?? 'No phone').toString();
          final stageRaw = (partner['pipeline_stage'] ?? 'WATCHLIST').toString();
          final stage = _stages.contains(stageRaw.toUpperCase())
              ? stageRaw.toUpperCase()
              : 'WATCHLIST';
          final initials = _initialsFromName(name);

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.purple.withValues(alpha: 0.1),
                      radius: 22,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.purple,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _badge(stage, _stageColor(stage)),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, thickness: 0.5),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.phone_outlined,
                            size: 16, color: Colors.grey.shade600),
                        const SizedBox(width: 6),
                        Text(
                          mobile,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade800,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: stage,
                        icon: Icon(Icons.arrow_drop_down,
                            color: Colors.grey.shade700),
                        style:
                            TextStyle(color: Colors.grey.shade800, fontSize: 13),
                        onChanged: (v) {
                          if (v == null) return;
                          _updateStage(userId: id, stage: v);
                        },
                        items: _stages
                            .map(
                              (s) => DropdownMenuItem<String>(
                                value: s,
                                child: Text(s),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Color _stageColor(String stage) {
    final s = stage.toLowerCase();
    if (s.contains('converted')) return Colors.green.shade600;
    if (s.contains('watchlist')) return Colors.grey.shade600;
    if (s.contains('followup')) return Colors.blue.shade600;
    if (s.contains('counselling')) return Colors.purple.shade600;
    if (s.contains('rejected')) return Colors.red.shade600;
    return Colors.orange.shade600;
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
}
