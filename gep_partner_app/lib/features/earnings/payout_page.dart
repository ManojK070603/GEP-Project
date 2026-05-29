import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/payout_service.dart';

class PayoutPage extends StatefulWidget {
  const PayoutPage({super.key});

  @override
  State<PayoutPage> createState() => _PayoutPageState();
}

class _PayoutPageState extends State<PayoutPage> {
  String _selectedFilterPeriod = 'Monthly';
  late PageController _pageController;
  double _currentPage = 1000.0;
  
  bool _isLoading = true;
  Map<String, dynamic>? _payoutData;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: 0.75,
      initialPage: 1000,
    )..addListener(() {
        if (mounted) {
          setState(() {
            _currentPage = _pageController.page!;
          });
        }
      });
    _loadPayoutData();
  }

  Future<void> _loadPayoutData() async {
    try {
      setState(() => _isLoading = true);
      final data = await PayoutService.getPayout();
      debugPrint('PAYOUT API RESPONSE: $data');
      setState(() {
        _payoutData = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('PAYOUT API ERROR: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('₹ Payouts')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '₹ Payouts',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadPayoutData,
        child: Container(
          color: Colors.white,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.p16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section 1: Top Summary Cards
                _buildSummaryCards(),
                const SizedBox(height: AppSizes.p24),

                // Section 2: Charts
                _buildChartsSection(),
                const SizedBox(height: AppSizes.p24),

                // Section 3: Payout History
                _buildPayoutHistorySection(),
                const SizedBox(height: AppSizes.p24),

                // Section 4: Payout Summary Sections
                _buildPayoutSummarySections(),
                const SizedBox(height: AppSizes.p24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ========== SECTION 1: Summary Cards - Center Focus Carousel Animation ==========
  Widget _buildSummaryCards() {
    final summary = _payoutData?['summary'] as Map?;
    final earnedAmount = summary?['approved_total'] ?? _payoutData?['earned_amount'] ?? 0;
    final pendingAmount = summary?['pending_total'] ?? _payoutData?['pending_amount'] ?? 0;
    final paidAmount = summary?['paid_total'] ?? 0;

    final cards = [
      {
        'title': 'Total Earnings',
        'amount': '₹$earnedAmount',
        'subtitle': 'Approved & Paid',
        'color': const Color(0xFF4CAF50),
      },
      {
        'title': 'Pending Amount',
        'amount': '₹$pendingAmount',
        'subtitle': 'Under Review',
        'color': const Color(0xFFFF9800),
      },
      {
        'title': 'Paid Total',
        'amount': '₹$paidAmount',
        'subtitle': 'Already paid',
        'color': const Color(0xFF2196F3),
      },
    ];

    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          // Subtle Parallax Background Shift
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pageController,
              builder: (context, child) {
                double parallaxX = (_currentPage * 8) % 100 - 50;
                return Transform.translate(
                  offset: Offset(-parallaxX, 0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFF3E5F5).withAlpha(100),
                          Colors.white.withAlpha(0),
                        ],
                        radius: 1.5,
                        center: const Alignment(0, -0.5),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            itemBuilder: (context, index) {
              final cardIndex = index % cards.length;
              final cardData = cards[cardIndex];
              final color = cardData['color'] as Color;

              // Position relative to current focus
              double relativePos = index - _currentPage;
              double absPos = relativePos.abs();
              
              // Effects logic
              double scale = (1.0 - (absPos * 0.12)).clamp(0.85, 1.0);
              double opacity = (1.0 - (absPos * 0.15)).clamp(0.75, 1.0);
              double rotationY = (relativePos * 0.1).clamp(-0.12, 0.12);
              double translationX = (relativePos * -25.0); // Overlap effect
              
              return Center(
                child: Transform(
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001) // perspective
                    ..multiply(Matrix4.translationValues(translationX, 0.0, 0.0))
                    ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0))
                    ..multiply(Matrix4.rotationY(rotationY)),
                  alignment: Alignment.center,
                  child: Opacity(
                    opacity: opacity,
                    child: Container(
                      width: 280,
                      height: 170,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border(
                          left: BorderSide(
                            color: color,
                            width: 6,
                          ),
                        ),
                        boxShadow: [
                          // Standard Shadow
                          BoxShadow(
                            color: Colors.black.withAlpha((20 * (1 - absPos)).toInt().clamp(0, 255)),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                          // Dynamic Glow for Center Card
                          if (absPos < 0.5)
                            BoxShadow(
                              color: color.withAlpha((60 * (1 - absPos * 2)).toInt().clamp(0, 255)),
                              blurRadius: 30,
                              spreadRadius: 2,
                            ),
                        ],
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                cardData['title'] as String,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: color,
                                ),
                              ),
                              Icon(
                                _getCardIcon(cardData['title'] as String),
                                color: color.withAlpha(150),
                                size: 20,
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cardData['amount'] as String,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                cardData['subtitle'] as String,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _getCardIcon(String title) {
    if (title.contains('Total')) return Icons.account_balance_wallet;
    if (title.contains('Pending')) return Icons.hourglass_empty;
    return Icons.trending_up;
  }

  // ========== SECTION 2: Charts ==========
  Widget _buildChartsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Charts & Analytics',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSizes.p16),
        _buildChartCard('Earnings by Source'),
        const SizedBox(height: AppSizes.p16),
        _buildChartCard('Payout Trends'),
        const SizedBox(height: AppSizes.p16),
        _buildChartCard('Monthly Earnings'),
        const SizedBox(height: AppSizes.p16),
        _buildChartCard('Earnings Breakdown'),
      ],
    );
  }

  Widget _buildChartCard(String title) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.r16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.p16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.expand, color: AppColors.textSecondary),
                  onPressed: () => _showChartModal(title),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.p16),
            // Placeholder Chart
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F7),
                borderRadius: BorderRadius.circular(AppSizes.r12),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _getChartIcon(title),
                      size: 48,
                      color: const Color(0xFFB0B0B0),
                    ),
                    const SizedBox(height: AppSizes.p8),
                    Text(
                      '_Demo Chart_\n$title',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFB0B0B0),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getChartIcon(String title) {
    if (title.contains('Breakdown')) {
      return Icons.pie_chart;
    } else if (title.contains('Trend')) {
      return Icons.trending_up;
    } else if (title.contains('Monthly')) {
      return Icons.show_chart;
    }
    return Icons.bar_chart;
  }

  void _showChartModal(String title) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(AppSizes.p16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.r16),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.r16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with Close Button
              Padding(
                padding: const EdgeInsets.all(AppSizes.p16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Chart Area - Large Demo Chart
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.p16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F7),
                      borderRadius: BorderRadius.circular(AppSizes.r12),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _getChartIcon(title),
                            size: 72,
                            color: const Color(0xFFB0B0B0),
                          ),
                          const SizedBox(height: AppSizes.p16),
                          Text(
                            'Full $title Chart',
                            style: const TextStyle(
                              color: Color(0xFFB0B0B0),
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSizes.p8),
                          const Text(
                            'Monthly Demo Data',
                            style: TextStyle(
                              color: Color(0xFFCCCCCC),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: AppSizes.p4),
                          const Text(
                            '(Integration with fl_chart recommended)',
                            style: TextStyle(
                              color: Color(0xFFBBBBBB),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.p16),
            ],
          ),
        ),
      ),
    );
  }

  // ========== SECTION 3: Payout History - Timeline Chart Style ==========
  Widget _buildPayoutHistorySection() {
    final payoutHistory = (_payoutData?['requests'] as List?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payout History',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSizes.p16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.r16),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: payoutHistory.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, indent: 50, endIndent: 16),
            itemBuilder: (context, index) {
              final payout = payoutHistory[index];
              final status = payout['status'] ?? 'pending';
              final amount = payout['amount'] ?? 0;
              final title = payout['title'] ?? 'Payout';
              final month = payout['month'] ?? '';
              final year = payout['year'] ?? '';
              final dateStr = month.isNotEmpty && year.isNotEmpty ? '$month/$year' : '';
              
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.p16,
                  vertical: AppSizes.p12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Timeline Indicator
                    Column(
                      children: [
                        Container(
                          width: 3,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _getStatusBadgeColor(status as String),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Container(
                          width: 3,
                          height: 24,
                          color: const Color(0xFFE0E0E0),
                        ),
                      ],
                    ),
                    const SizedBox(width: AppSizes.p12),
                    // Left Content - ID, Date, Description
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${payout['id']?.toString().substring(0, 8) ?? ''} • $dateStr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Amount
                    Flexible(
                      flex: 1,
                      child: Text(
                        '₹${(amount as num).toStringAsFixed(0)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.p8),
                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusBadgeColor(status as String)
                            .withAlpha(25),
                        borderRadius: BorderRadius.circular(AppSizes.r8),
                      ),
                      child: Text(
                        (status as String).isNotEmpty 
                            ? '${status.substring(0, 1).toUpperCase()}${status.substring(1).toLowerCase()}'
                            : 'Pending',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _getStatusBadgeColor(
                              status as String),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.p8),
                    // View Details Button
                    GestureDetector(
                      onTap: () => _showPayoutDetails(payout),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withAlpha(25),
                          borderRadius: BorderRadius.circular(AppSizes.r8),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: const Icon(
                          Icons.visibility,
                          color: Color(0xFF6366F1),
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showPayoutDetails(Map<String, dynamic> payout) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(AppSizes.p16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Payout Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            // Filter and Date Picker
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      value: _selectedFilterPeriod,
                      isExpanded: true,
                      items: ['Monthly', 'Yearly'].map((value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedFilterPeriod = value ?? 'Monthly';
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: AppSizes.p12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: const Text('Date'),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.p16),
            // Payout Details Breakdown
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
              child: Column(
                children: [
                  _buildDetailRow('Payout ID', payout['id'] as String),
                  _buildDetailRow('Date', payout['date'] as String),
                  _buildDetailRow('Description', payout['description'] as String),
                  _buildDetailRow(
                    'Amount',
                    '₹${(payout['amount'] as double).toStringAsFixed(0)}',
                    isAmount: true,
                  ),
                  _buildDetailRow(
                    'Status',
                    payout['status'] as String,
                    isBadge: true,
                    badgeColor:
                        _getStatusBadgeColor(payout['status'] as String),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.p16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isAmount = false,
    bool isBadge = false,
    Color? badgeColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.p12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          isBadge
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: badgeColor?.withAlpha(25),
                    borderRadius: BorderRadius.circular(AppSizes.r8),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: badgeColor,
                    ),
                  ),
                )
              : Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isAmount ? FontWeight.bold : FontWeight.w600,
                    color: isAmount ? const Color(0xFF4CAF50) : AppColors.textPrimary,
                  ),
                ),
        ],
      ),
    );
  }

  Color _getStatusBadgeColor(String status) {
    switch (status) {
      case 'Paid':
      case 'Verified':
        return const Color(0xFF4CAF50);
      case 'Payable':
        return const Color(0xFF2196F3);
      case 'Processing':
        return const Color(0xFFFFC107);
      default:
        return AppColors.textSecondary;
    }
  }

  // ========== SECTION 4: Earning Breakdown (Main Expandable Only) ==========
  Widget _buildPayoutSummarySections() {
    final breakdown = _payoutData?['breakdown'] ?? {};
    final earnedAmount = _payoutData?['earned_amount'] ?? 0;
    final pendingAmount = _payoutData?['pending_amount'] ?? 0;

    final sections = [
      {
        'title': 'Payout Summary',
        'items': [
          {'label': 'Total Earnings', 'value': '₹$earnedAmount'},
          {'label': 'Total Paid', 'value': '₹0'}, // Backend doesn't provide this yet
          {'label': 'Pending Payout', 'value': '₹$pendingAmount'},
        ],
      },
      {
        'title': 'Student Payment Earnings',
        'items': [
          {'label': 'Total', 'value': '₹${breakdown['payment_earnings'] ?? 0}'},
          {'label': 'Status', 'value': 'Live', 'badge': true},
        ],
      },
      {
        'title': 'Admission & Conversion Bonus',
        'items': [
          {'label': 'Total', 'value': '₹${breakdown['conversion_bonus'] ?? 0}'},
          {'label': 'Status', 'value': 'Calculated', 'badge': true},
        ],
      },
      {
        'title': 'Performance Bonus',
        'items': [
          {'label': 'Total', 'value': '₹${breakdown['performance_bonus'] ?? 0}'},
          {'label': 'Status', 'value': 'Calculated', 'badge': true},
        ],
      },
      {
        'title': 'Monthly Activity Bonus',
        'items': [
          {'label': 'Current', 'value': '₹${breakdown['activity_bonus'] ?? 0}'},
        ],
      },
      {
        'title': 'Counselling Bonus',
        'items': [
          {'label': 'Total', 'value': '₹${breakdown['counselling_bonus'] ?? 0}'},
          {'label': 'Status', 'value': 'Calculated', 'badge': true},
        ],
      },
      {
        'title': 'Lead Bonus',
        'items': [
          {'label': 'Total', 'value': '₹${breakdown['lead_bonus'] ?? 0}'},
          {'label': 'Status', 'value': 'Calculated', 'badge': true},
        ],
      },
      {
        'title': 'Referral Earnings',
        'items': [
          {'label': 'Total', 'value': '₹${breakdown['referral_bonus'] ?? 0}'},
          {'label': 'Source', 'value': 'Partnerships'},
        ],
      },
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF3E5F5), Color(0xFFEDE7F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSizes.p16),
      child: ExpansionTile(
        title: const Text(
          'Earning Breakdown',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        trailing: const Icon(Icons.expand_more, color: AppColors.textPrimary),
        children: [
          const SizedBox(height: AppSizes.p12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: sections.map((section) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.p12),
                child: _buildStaticEarningCard(
                  title: section['title'] as String,
                  items: section['items'] as List<Map<String, dynamic>>,
                  isRecovery:
                      section['title'].toString().contains('Recoveries'),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStaticEarningCard({
    required String title,
    required List<Map<String, dynamic>> items,
    bool isRecovery = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.r12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSizes.p12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSizes.p12),
          Column(
            children: items.asMap().entries.map((entry) {
              final item = entry.value;
              final isLastItem = entry.key == items.length - 1;
              final hasBadge = item['badge'] as bool? ?? false;
              bool isAmountNegative = (item['value'] as String).contains('-');

              return Padding(
                padding: EdgeInsets.only(
                  bottom: isLastItem ? 0 : AppSizes.p8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item['label'] as String,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    hasBadge
                        ? Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.0,
                              vertical: 2.0,
                            ),
                            decoration: BoxDecoration(
                              color: _getBadgeColor(item['value'] as String)
                                  .withAlpha(25),
                              borderRadius: BorderRadius.circular(6.0),
                            ),
                            child: Text(
                              item['value'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color:
                                    _getBadgeColor(item['value'] as String),
                              ),
                            ),
                          )
                        : Text(
                            item['value'] as String,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isAmountNegative
                                  ? const Color(0xFFD32F2F)
                                  : (isRecovery
                                      ? const Color(0xFFD32F2F)
                                      : const Color(0xFF4CAF50)),
                            ),
                          ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _getBadgeColor(String status) {
    if (status.contains('Active')) {
      return const Color(0xFF4CAF50);
    } else if (status.contains('Verified')) {
      return const Color(0xFF4CAF50);
    } else if (status.contains('Payable')) {
      return const Color(0xFF2196F3);
    }
    return AppColors.textSecondary;
  }
}
