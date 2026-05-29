import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import 'indoor_activity_report_page.dart';
import 'outdoor_activity_report_page.dart';
import 'task_report_page.dart';

class ReportingPage extends StatefulWidget {
  const ReportingPage({super.key});

  @override
  State<ReportingPage> createState() => _ReportingPageState();
}

class _ReportingPageState extends State<ReportingPage> {
  DateTime _displayMonth = DateTime.now();
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  void _prevMonth() {
    setState(() => _displayMonth = DateTime(_displayMonth.year, _displayMonth.month - 1));
  }

  void _nextMonth() {
    setState(() => _displayMonth = DateTime(_displayMonth.year, _displayMonth.month + 1));
  }

  void _goToToday() {
    final today = DateTime.now();
    setState(() {
      _displayMonth = DateTime(today.year, today.month);
      _selectedDate = today;
    });
  }

  List<DateTime?> _generateCalendarDays(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Weekday: DateTime.weekday -> Mon=1 ... Sun=7
    final leading = firstOfMonth.weekday % 7; // convert Mon..Sun to 1..0..6 where Sunday is 0

    final List<DateTime?> days = [];
    for (int i = 0; i < leading; i++) {
      days.add(null);
    }
    for (int d = 1; d <= daysInMonth; d++) {
      days.add(DateTime(month.year, month.month, d));
    }
    while (days.length % 7 != 0) {
      days.add(null);
    }
    return days;
  }

  @override
  Widget build(BuildContext context) {
    final calendarDays = _generateCalendarDays(_displayMonth);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header gradient
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSizes.p16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFF8F7FF),
                      const Color(0xFFEFE8FF),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 0, 0, 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reporting',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.p12),

                    // Activity cards
                    _buildActivityCard(
                      color: const Color(0xFFF4EDFF),
                      icon: Icons.business,
                      title: 'Indoor Activity',
                      subtitle: 'Activities performed inside office or fixed location',
                      gradient: const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF5E35B1)]),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const IndoorActivityReportPage(),
                          ),
                        );
                      },
                      iconColor: const Color(0xFF6A4CFF),
                    ),
                    const SizedBox(height: AppSizes.p12),
                    _buildActivityCard(
                      color: const Color(0xFFF0FFF4),
                      icon: Icons.location_on,
                      title: 'Outdoor Activity',
                      subtitle: 'Activities performed outside office or at client locations',
                      solidColor: const Color(0xFF2E7D32),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OutdoorActivityReportPage(),
                          ),
                        );
                      },
                      iconColor: const Color(0xFF2E7D32),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSizes.p16),

              // Calendar container
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 0, 0, 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header Row
                    Row(
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.chevron_left),
                          onPressed: _prevMonth,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.chevron_right),
                          onPressed: _nextMonth,
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _goToToday,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF5F5F7),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text('Today', style: TextStyle(color: Colors.black87)),
                        ),

                        Expanded(
                          child: Center(
                            child: Text(
                              '${_monthName(_displayMonth)} ${_displayMonth.year}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Weekday labels
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: ['Sun','Mon','Tue','Wed','Thu','Fri','Sat']
                          .map((d) => Expanded(
                                child: Center(
                                  child: Text(
                                    d,
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),

                    const SizedBox(height: 12),

                    // Calendar grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        childAspectRatio: 1.0,
                        crossAxisSpacing: 6,
                        mainAxisSpacing: 6,
                      ),
                      itemCount: calendarDays.length,
                      itemBuilder: (context, index) {
                        final day = calendarDays[index];
                        final isSelected = day != null && _selectedDate != null && day.year == _selectedDate!.year && day.month == _selectedDate!.month && day.day == _selectedDate!.day;
                        final isToday = day != null && DateTime.now().year == day.year && DateTime.now().month == day.month && DateTime.now().day == day.day;

                        if (day == null) {
                          return Container();
                        }

                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            setState(() => _selectedDate = day);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TaskReportPage(selectedDate: day),
                              ),
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFE8F4FF) : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                                boxShadow: isSelected
                                  ? [BoxShadow(color: const Color.fromRGBO(0, 0, 0, 0.06), blurRadius: 6, offset: const Offset(0,2))]
                                  : null,
                              border: Border.all(color: const Color(0xFFEAEAEA)),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isSelected ? Colors.black : Colors.black87,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                // dot for today
                                if (isToday)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(color: const Color(0xFF2196F3), shape: BoxShape.circle),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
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

  String _monthName(DateTime dt) {
    const months = [
      'January','February','March','April','May','June','July','August','September','October','November','December'
    ];
    return months[dt.month - 1];
  }

  Widget _buildActivityCard({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    LinearGradient? gradient,
    Color? solidColor,
    required VoidCallback onTap,
    required Color iconColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color.fromRGBO(0, 0, 0, 0.04), blurRadius: 8, offset: const Offset(0,3))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 6),
                    Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Button - Standardized for both gradient and solid colors
          SizedBox(
            width: double.infinity,
            height: 50,
            child: gradient != null
                ? Container(
                    decoration: BoxDecoration(
                      gradient: gradient,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: ElevatedButton(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.directions_walk, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'Select Activity',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: solidColor ?? AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_walk, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          'Select Activity',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
