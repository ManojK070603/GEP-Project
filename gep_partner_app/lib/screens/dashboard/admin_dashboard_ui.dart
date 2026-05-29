import 'package:flutter/material.dart';

class AdminDashboardUI extends StatelessWidget {
  const AdminDashboardUI({
    super.key,
    this.adminName = 'Administrator',
    this.dashboardData = const {},
  });

  final String adminName;
  final Map<String, dynamic> dashboardData;

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome back', style: TextStyle(color: Colors.white, fontSize: 14)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(adminName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                      child: const Text('GEP Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('Glad to see you again', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const CircleAvatar(radius: 26, backgroundColor: Colors.white, child: Icon(Icons.person, color: Color(0xFF1976D2))),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: const Color(0xFF1976D2)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentLeadTile(String initials, String name, String email, String badge) {
    final badgeColor = badge.toLowerCase() == 'converted' ? Colors.green : Colors.orange;
    return ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFF7B1FA2).withValues(alpha: 0.1), child: Text(initials, style: const TextStyle(color: Color(0xFF7B1FA2)))),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(email),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
        child: Text(badge, style: TextStyle(color: badgeColor, fontWeight: FontWeight.w600, fontSize: 12)),
      ),
    );
  }

  Widget _simpleBar(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 12,
              color: Colors.grey.shade200,
              child: FractionallySizedBox(widthFactor: value, alignment: Alignment.centerLeft, child: Container(color: color)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _simpleMonthlyBars(List<double> values) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: values
          .map(
            (v) => Expanded(
              child: Container(
                height: 10 + v * 90,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(color: const Color(0xFF1976D2).withValues(alpha: 0.8), borderRadius: BorderRadius.circular(6)),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _donutPlaceholder(double progress, Color color) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 90,
          height: 90,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 10,
            color: color,
            backgroundColor: Colors.grey.shade200,
          ),
        ),
        Text('${(progress * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('Total Converted GEPs', (dashboardData['total_converted'] ?? 0).toString(), Icons.done_all),
      ('Active GEPs', (dashboardData['active_geps'] ?? 0).toString(), Icons.group),
      ('Total GEP Leads', (dashboardData['total_leads'] ?? 0).toString(), Icons.assessment),
      ('Total Payouts Issued', '₹${((dashboardData['total_payouts'] ?? 0) / 100000).toStringAsFixed(1)}L', Icons.payments),
    ];

    final List<dynamic> rawLeads = dashboardData['recent_leads'] ?? [];
    final List<dynamic> rawActivities = dashboardData['activities'] ?? [];

    try {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _header(context),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 900;
                return isNarrow
                    ? Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: stats
                            .map((s) => SizedBox(
                                width: (constraints.maxWidth - 12) / 2,
                                child: _statCard(s.$1, s.$2, s.$3)))
                            .toList(),
                      )
                    : Row(
                        children: stats
                            .map((s) => Expanded(child: _statCard(s.$1, s.$2, s.$3)))
                            .toList(),
                      );
              },
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 900;
                final sections = [
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Recent GEP Leads', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          if (rawLeads.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: Text("No recent leads")),
                            )
                          else
                            ...rawLeads.map((r) => _recentLeadTile(
                                  r['initials'] ?? "NA",
                                  r['name'] ?? "Unknown",
                                  r['email'] ?? "N/A",
                                  r['status'] ?? "Lead",
                                )),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Active GEPs', style: TextStyle(fontWeight: FontWeight.w700)),
                              Text((dashboardData['active_geps'] ?? 0).toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Leads', style: TextStyle(fontWeight: FontWeight.w700)),
                              Text((dashboardData['total_leads'] ?? 0).toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Announcements', style: TextStyle(fontWeight: FontWeight.w700)),
                              SizedBox(height: 8),
                              ListTile(
                                  title: Text('Webinar on Counselling Best Practices'),
                                  subtitle: Text('Today, 5:00 PM')),
                              ListTile(
                                  title: Text('Payout cycle updated'),
                                  subtitle: Text('Effective from next month')),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Recent Activities', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          if (rawActivities.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: Text("No recent activities")),
                            )
                          else
                            ...rawActivities.map((a) {
                              final action = (a['action'] ?? "").toString().toLowerCase();
                              final isLogin = action.contains("login") || action.contains("auth");
                              return ListTile(
                                leading: Icon(
                                  isLogin ? Icons.login : Icons.history,
                                  color: isLogin ? Colors.green : Colors.blue,
                                ),
                                title: Text(a['action'] ?? "System Event"),
                                subtitle: Text(a['timestamp']?.toString().split('T').first ?? "Just now"),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ];

                return isNarrow
                    ? Column(children: sections.map((s) => Padding(padding: const EdgeInsets.only(bottom: 16), child: s)).toList())
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: sections.map((s) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: s))).toList(),
                      );
              },
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 900;
                final bottomSections = [
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Lead Status Distribution', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          _simpleBar('New', 0.6, const Color(0xFF42A5F5)),
                          _simpleBar('Watchlist', 0.2, const Color(0xFF7B1FA2)),
                          _simpleBar('Followup', 0.3, const Color(0xFFFFB300)),
                          _simpleBar('Counselling', 0.4, const Color(0xFF26A69A)),
                          _simpleBar('Converted', 0.15, const Color(0xFF66BB6A)),
                          _simpleBar('Rejected', 0.1, const Color(0xFFEF5350)),
                        ],
                      ),
                    ),
                  ),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('GEP Performance', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          _simpleMonthlyBars([0.2, 0.35, 0.5, 0.45, 0.6, 0.75, 0.5, 0.65, 0.55, 0.7, 0.4, 0.8]),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [Text('Jan'), Text('Apr'), Text('Jul'), Text('Oct')],
                          )
                        ],
                      ),
                    ),
                  ),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Training Progress', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          Center(child: _donutPlaceholder(0.72, const Color(0xFF7B1FA2))),
                          const SizedBox(height: 8),
                          const Center(child: Text('Completion'))
                        ],
                      ),
                    ),
                  ),
                ];

                return isNarrow
                    ? Column(children: bottomSections.map((s) => Padding(padding: const EdgeInsets.only(bottom: 16), child: s)).toList())
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: bottomSections.map((s) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: s))).toList(),
                      );
              },
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint("AdminDashboardUI render error: $e");
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text("Error rendering Admin Dashboard: $e", textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
  }
}
