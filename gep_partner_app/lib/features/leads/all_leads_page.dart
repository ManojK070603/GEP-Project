import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../dashboard/dashboard_page.dart';
import '../../services/leads_service.dart';
import '../../services/auth_service.dart';
import 'add_student_lead_screen.dart';
import '../admin/add_partner_screen.dart';

class AllLeadsPage extends StatefulWidget {
  const AllLeadsPage({super.key});

  @override
  State<AllLeadsPage> createState() => _AllLeadsPageState();
}

class _AllLeadsPageState extends State<AllLeadsPage> with TickerProviderStateMixin {
  late TextEditingController _searchController;
  late PageController _pageController;
  late AnimationController _glowAnimationController;
  int _currentPage = 1;
  int _itemsPerPage = 10;
  int _statsCurrentPage = 0;
  List<Map<String, dynamic>> _leads = [];
  bool _loading = true;
  String? _error;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _pageController = PageController(viewportFraction: 0.85);
    _glowAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _glowAnimationController.repeat(reverse: true);
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    _isAdmin = await AuthService.isAdmin();
    await _loadLeads();
  }

  Future<void> _loadLeads() async {
    try {
      final data = _isAdmin ? await LeadsService.listLeads() : await LeadsService.listMyLeads();
      if (mounted) {
        setState(() {
          _leads = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load leads';
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    _glowAnimationController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredLeads {
    if (_searchController.text.isEmpty) {
      return _leads;
    }
    return _leads
        .where((lead) =>
            (lead['name']?.toString().toLowerCase().contains(_searchController.text.toLowerCase()) ?? false) ||
            (lead['email']?.toString().toLowerCase().contains(_searchController.text.toLowerCase()) ?? false) ||
            (lead['mobile']?.toString().contains(_searchController.text) ?? false))
        .toList();
  }

  int get _totalPages => (_filteredLeads.length / _itemsPerPage).ceil();

  List<Map<String, dynamic>> get _paginatedLeads {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    return _filteredLeads.sublist(
      startIndex,
      endIndex > _filteredLeads.length ? _filteredLeads.length : endIndex,
    );
  }

  int get _totalLeads => _leads.length;
  int get _untouchedLeads => _leads.where((l) => (l['pipeline_stage']?['name'] ?? '') == 'Leads').length;
  int get _convertedLeads => _leads.where((l) => (l['pipeline_stage']?['name'] ?? '') == 'Converted').length;
  int get _rejectedLeads => _leads.where((l) => (l['pipeline_stage']?['name'] ?? '') == 'Rejected').length;

  Color _getStageColor(String stage) {
    switch (stage) {
      case 'Converted':
        return AppColors.success;
      case 'Rejected':
        return AppColors.error;
      case 'Contacted':
      case 'Counselling Booked':
        return AppColors.info;
      case 'Docs Pending':
        return AppColors.warning;
      case 'Offer':
        return AppColors.secondary;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DashboardPage()),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(8),
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: AppColors.purple,
              size: 20,
            ),
          ),
        ),
        title: const Text(
          'All Leads',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        centerTitle: false,
        automaticallyImplyLeading: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.p20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stats Cards Section
                _buildStatsCards(),
                const SizedBox(height: AppSizes.p24),

                // Search Section
                _buildSearchSection(),
                const SizedBox(height: AppSizes.p24),

                // Table Section
                if (_loading)
                  const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
                else if (_error != null)
                  Padding(padding: const EdgeInsets.all(16), child: Text(_error!, style: const TextStyle(color: Colors.red)))
                else
                  _buildTableSection(),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _buildGlowFAB(),
    );
  }

  Widget _buildStatsCards() {
    final stats = [
      {
        'title': 'Total Leads',
        'count': _totalLeads,
        'icon': Icons.people,
        'gradientStart': const Color(0xFF7B3FF2),
        'gradientEnd': const Color(0xFFB388FF),
      },
      {
        'title': 'Untouched Leads',
        'count': _untouchedLeads,
        'icon': Icons.mail,
        'gradientStart': const Color(0xFFFFB300),
        'gradientEnd': const Color(0xFFFFD54F),
      },
      {
        'title': 'Converted',
        'count': _convertedLeads,
        'icon': Icons.check_circle,
        'gradientStart': const Color(0xFF2E7D32),
        'gradientEnd': const Color(0xFF81C784),
      },
      {
        'title': 'Rejected',
        'count': _rejectedLeads,
        'icon': Icons.cancel,
        'gradientStart': const Color(0xFFC62828),
        'gradientEnd': const Color(0xFFEF9A9A),
      },
    ];

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: ListView.builder(
            controller: _pageController,
            scrollDirection: Axis.horizontal,
            itemCount: stats.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0 : 8,
                  right: 12,
                ),
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.82,
                  child: _buildPremiumStatCard(
                    title: stats[index]['title'] as String,
                    count: stats[index]['count'] as int,
                    icon: stats[index]['icon'] as IconData,
                    gradientStart: stats[index]['gradientStart'] as Color,
                    gradientEnd: stats[index]['gradientEnd'] as Color,
                    index: index,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSizes.p20),
        // Dots indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            stats.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: index == _statsCurrentPage ? 32 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: index == _statsCurrentPage
                    ? AppColors.purple
                    : Colors.grey.shade300,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumStatCard({
    required String title,
    required int count,
    required IconData icon,
    required Color gradientStart,
    required Color gradientEnd,
    required int index,
  }) {
    return GestureDetector(
      onTap: () {
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        setState(() {
          _statsCurrentPage = index;
        });
      },
      child: Container(
        // Outer gradient border container
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [gradientStart, gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(2.5),
        child: Container(
          // Inner white container
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          padding: const EdgeInsets.all(16),
          child: Stack(
            children: [
              // Left gradient curved edge
              Positioned(
                left: -8,
                top: -8,
                bottom: -8,
                width: 32,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [gradientStart, gradientEnd],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(22),
                      bottomLeft: Radius.circular(22),
                    ),
                  ),
                ),
              ),
              // Main content
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title and Count
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          count.toString(),
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                    // Icon circle on bottom right
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: gradientStart.withAlpha((255 * 0.12).round()),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: gradientStart,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlowFAB() {
    return AnimatedBuilder(
      animation: _glowAnimationController,
      builder: (context, child) {
        return Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.purple.withAlpha((255 * 0.4 * (0.5 + _glowAnimationController.value * 0.5)).round()),
                blurRadius: 25 + (_glowAnimationController.value * 10),
                spreadRadius: 2 + (_glowAnimationController.value * 3),
              ),
            ],
          ),
          child: Transform.scale(
            scale: 0.92 + (_glowAnimationController.value * 0.16),
            child: GestureDetector(
              onTap: () {
                if (_isAdmin) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddPartnerScreen(),
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddStudentLeadScreen(),
                    ),
                  );
                }
              },
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(
                    color: AppColors.purple,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha((255 * 0.08).round()),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add,
                  color: AppColors.purple,
                  size: 32,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((255 * 0.06).round()),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _currentPage = 1;
          });
        },
        decoration: InputDecoration(
          hintText: 'Search by name, email, or mobile...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.purple, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildTableSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((255 * 0.06).round()),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
      ),
      child: Column(
        children: [
                if (_paginatedLeads.isEmpty)
            Padding(
              padding: const EdgeInsets.all(60),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 60,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: AppSizes.p16),
                        const Center(child: Text('No student leads found')),
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width - 40,
                ),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    Colors.grey.shade100,
                  ),
                  headingRowHeight: 56,
                  dataRowMinHeight: 56,
                  dataRowMaxHeight: 56,
                  columnSpacing: 20,
                  columns: [
                    _buildDataColumn('Student Name'),
                    _buildDataColumn('Email'),
                    _buildDataColumn('Mobile'),
                    _buildDataColumn('College Name'),
                    _buildDataColumn('Level Of Study'),
                    _buildDataColumn('CGPA'),
                    _buildDataColumn('Country Interested'),
                    _buildDataColumn('Stage'),
                    _buildDataColumn('Created Date'),
                    _buildDataColumn('Added By'),
                  ],
                  rows: _paginatedLeads.map((lead) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            (lead['name'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            (lead['email'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            (lead['mobile'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            (lead['college_name'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            (lead['level_of_study'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            (lead['current_cgpa'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            (lead['country_interested'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          _buildStageChip((lead['pipeline_stage']?['name'] ?? 'Leads').toString()),
                        ),
                        DataCell(
                          Text(
                            (lead['created_at'] ?? '').toString(),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 160,
                            child: Text(
                              "${lead['user']?['first_name'] ?? ''} ${lead['user']?['last_name'] ?? ''}".trim().isEmpty
                                  ? "N/A"
                                  : "${lead['user']?['first_name'] ?? ''} ${lead['user']?['last_name'] ?? ''}".trim(),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          // Pagination Footer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                DropdownButton<int>(
                  value: _itemsPerPage,
                  items: [10, 25, 50].map((int value) {
                    return DropdownMenuItem<int>(
                      value: value,
                      child: Text('Show $value entries'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _itemsPerPage = value;
                        _currentPage = 1;
                      });
                    }
                  },
                ),
                Row(
                  children: [
                    _buildPaginationButton(
                      '<',
                      _currentPage > 1,
                      () {
                        setState(() => _currentPage--);
                      },
                    ),
                    const SizedBox(width: AppSizes.p8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSizes.p8),
                      child: Text(
                        '$_currentPage of ${_totalPages == 0 ? 1 : _totalPages}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: AppSizes.p8),
                    _buildPaginationButton(
                      '>',
                      _currentPage < _totalPages,
                      () {
                        setState(() => _currentPage++);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DataColumn _buildDataColumn(String label) {
    return DataColumn(
      label: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.black,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildStageChip(String stage) {
    final color = _getStageColor(stage);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha((255 * 0.15).round()),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        stage,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildPaginationButton(
    String label,
    bool enabled,
    VoidCallback onPressed,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? Colors.grey.shade200 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: enabled ? Colors.black87 : Colors.grey.shade400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
