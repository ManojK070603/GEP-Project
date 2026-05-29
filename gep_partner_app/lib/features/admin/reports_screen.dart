import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/utils/datetime_utils.dart';
import 'package:gep_partner_app/services/performance_service.dart';
import 'package:gep_partner_app/features/admin/widgets/top_performer_card.dart';
import 'package:gep_partner_app/features/admin/widgets/summary_cards.dart';
import 'package:gep_partner_app/features/admin/widgets/performance_table.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final PerformanceService _performanceService = PerformanceService();
  bool _isLoading = false;
  bool _initialLoaded = false;

  List<Map<String, dynamic>> _allPerformance = [];
  List<Map<String, dynamic>> _filteredPerformance = [];
  List<Map<String, dynamic>> _reports = [];

  String _searchQuery = '';
  String _statusFilter = 'All';

  // Aggregated data
  Map<String, dynamic>? _topPerformer;
  int _activeUsers = 0;
  double _averageScore = 0.0;
  final double _trainingAverage = 0.0; // Mocked as 0 since backend doesn't support
  double _activityAverage = 0.0;

  Map<String, int> _typeDistribution = {};
  Map<String, int> _scoreDistribution = {};
  Map<String, int> _monthlyTrend = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      final responses = await Future.wait([
        _performanceService.getAllPerformance(),
        _performanceService.getReports(),
      ]);

      final perfRes = responses[0];
      final reportsRes = responses[1];

      if (perfRes['success'] == true) {
        final rawPerf = perfRes['data'] ?? [];
        _allPerformance = _processPerformanceData((rawPerf as List).cast<Map<String, dynamic>>());
      }

      if (reportsRes['success'] == true) {
        final rawReports = reportsRes['data'] ?? [];
        _reports = (rawReports as List).cast<Map<String, dynamic>>();
      }

      _calculateDashboardData();
    } catch (e) {
      debugPrint("ERROR fetching performance data: $e");
    }

    setState(() {
      _isLoading = false;
      _initialLoaded = true;
    });
  }

  List<Map<String, dynamic>> _processPerformanceData(List<Map<String, dynamic>> data) {
    // Remove duplicates based on gep_id
    final Map<String, Map<String, dynamic>> uniqueUsers = {};
    for (var user in data) {
      final gepId = user['gep_id'] ?? 'N/A';
      if (gepId != 'N/A' && !uniqueUsers.containsKey(gepId)) {
        uniqueUsers[gepId] = user;
      } else if (gepId == 'N/A') {
        // Handle users without gep_id by using user_id or random key if needed
        final userId = user['user_id'] ?? DateTime.now().millisecondsSinceEpoch.toString();
        uniqueUsers[userId] = user;
      }
    }

    final processed = uniqueUsers.values.toList();
    // Re-sort by score just in case
    processed.sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
    
    // Re-assign ranks
    for (int i = 0; i < processed.length; i++) {
      processed[i]['rank'] = i + 1;
    }

    return processed;
  }

  void _calculateDashboardData() {
    if (_allPerformance.isEmpty) return;

    // 1. Top Performer
    _topPerformer = _allPerformance.firstWhere((u) => u['rank'] == 1, orElse: () => _allPerformance.first);

    // 2. Summary Cards
    _activeUsers = _allPerformance.length;
    _averageScore = _allPerformance.map((u) => (u['score'] ?? 0).toDouble()).reduce((a, b) => a + b) / _activeUsers;
    _activityAverage = _reports.length / _activeUsers;

    // 3. Activity Type Chart
    _typeDistribution = {};
    for (var report in _reports) {
      final type = report['type'] ?? 'Other';
      _typeDistribution[type] = (_typeDistribution[type] ?? 0) + 1;
    }

    // 4. Status (Score) Distribution
    _scoreDistribution = {
      '0-25%': 0,
      '26-50%': 0,
      '51-75%': 0,
      '76-100%': 0,
    };
    for (var user in _allPerformance) {
      final score = user['score'] ?? 0;
      if (score <= 25) {
        _scoreDistribution['0-25%'] = (_scoreDistribution['0-25%'] ?? 0) + 1;
      } else if (score <= 50) {
        _scoreDistribution['26-50%'] = (_scoreDistribution['26-50%'] ?? 0) + 1;
      } else if (score <= 75) {
        _scoreDistribution['51-75%'] = (_scoreDistribution['51-75%'] ?? 0) + 1;
      } else {
        _scoreDistribution['76-100%'] = (_scoreDistribution['76-100%'] ?? 0) + 1;
      }
    }

    // 5. Monthly Trend
    _monthlyTrend = {};
    for (var report in _reports) {
      final dateStr = report['created_at'];
      if (dateStr != null) {
        try {
          final date = DateTimeUtils.parse(dateStr);
          final month = DateFormat('MMM').format(date);
          _monthlyTrend[month] = (_monthlyTrend[month] ?? 0) + 1;
        } catch (_) {}
      }
    }

    _applyFilters();
  }

  void _applyFilters() {
    _filteredPerformance = _allPerformance.where((user) {
      final name = (user['name'] ?? '').toString().toLowerCase();
      final gepId = (user['gep_id'] ?? '').toString().toLowerCase();
      final matchesSearch = name.contains(_searchQuery.toLowerCase()) || gepId.contains(_searchQuery.toLowerCase());

      bool matchesStatus = true;
      if (_statusFilter != 'All') {
        final score = user['score'] ?? 0;
        if (_statusFilter == 'Excellent') {
          matchesStatus = score >= 75;
        } else if (_statusFilter == 'Good') {
          matchesStatus = score >= 50 && score < 75;
        } else if (_statusFilter == 'Average') {
          matchesStatus = score >= 25 && score < 50;
        } else if (_statusFilter == 'Poor') {
          matchesStatus = score < 25;
        }
      }

      return matchesSearch && matchesStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Performance Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.purple,
        elevation: 0,
      ),
      body: _isLoading && !_initialLoaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.purple))
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TopPerformerCard(topPerformer: _topPerformer),
                  const SizedBox(height: 20),
                  SummaryCards(
                    activeUsers: _activeUsers,
                    averageScore: _averageScore,
                    trainingAverage: _trainingAverage,
                    activityAverage: _activityAverage,
                  ),
                  const SizedBox(height: 20),
                  _buildChartsSection(),
                  const SizedBox(height: 20),
                  _buildFiltersRow(),
                  const SizedBox(height: 20),
                  PerformanceTable(tableData: _filteredPerformance),
                ],
              ),
            ),
    );
  }

  Widget _buildChartsSection() {
    return Column(
      children: [
        _buildChartCard('Activity Type Distribution', _buildPieChart()),
        const SizedBox(height: 16),
        _buildChartCard('Monthly Performance Trend', _buildLineChart()),
      ],
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          SizedBox(height: 200, child: chart),
        ],
      ),
    );
  }

  Widget _buildPieChart() {
    if (_typeDistribution.isEmpty) return const Center(child: Text('No data'));
    
    final colors = [AppColors.purple, AppColors.blue, AppColors.success, AppColors.warning];
    int i = 0;

    return PieChart(
      PieChartData(
        sections: _typeDistribution.entries.map((e) {
          final color = colors[i % colors.length];
          i++;
          return PieChartSectionData(
            value: e.value.toDouble(),
            title: '${e.key}\n${e.value}',
            color: color,
            radius: 50,
            titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
          );
        }).toList(),
        sectionsSpace: 2,
        centerSpaceRadius: 40,
      ),
    );
  }

  Widget _buildLineChart() {
    if (_monthlyTrend.isEmpty) return const Center(child: Text('No data'));

    final sortedMonths = _monthlyTrend.keys.toList();
    // Simplified trend line
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < sortedMonths.length) {
                  return Text(sortedMonths[value.toInt()], style: const TextStyle(fontSize: 10));
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: sortedMonths.asMap().entries.map((e) {
              return FlSpot(e.key.toDouble(), _monthlyTrend[e.value]!.toDouble());
            }).toList(),
            isCurved: true,
            color: AppColors.purple,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.purple.withValues(alpha: 0.1)),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersRow() {
    return Column(
      children: [
        TextField(
          onChanged: (v) => setState(() { _searchQuery = v; _applyFilters(); }),
          decoration: InputDecoration(
            hintText: 'Search by Name or GEP ID...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _statusFilter,
          onChanged: (v) => setState(() { _statusFilter = v!; _applyFilters(); }),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          items: ['All', 'Excellent', 'Good', 'Average', 'Poor']
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
        ),
      ],
    );
  }
}
