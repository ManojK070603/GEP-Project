import 'package:flutter/material.dart';
import '../../services/performance_service.dart';

class AdminPerformanceScreen extends StatefulWidget {
  const AdminPerformanceScreen({super.key});

  @override
  State<AdminPerformanceScreen> createState() => _AdminPerformanceScreenState();
}

class _AdminPerformanceScreenState extends State<AdminPerformanceScreen> {
  final PerformanceService _performanceService = PerformanceService();
  List<dynamic> users = [];
  Map<String, dynamic> summary = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    try {
      final res = await _performanceService.getAllPerformance();
      
      debugPrint("PERFORMANCE API RESPONSE:");
      debugPrint(res.toString());

      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>;
        setState(() {
          // Handle response structure flexibly
          users = (data['users'] ?? 
                   data['results'] ?? 
                   data['data'] ?? 
                   []) as List;

          summary = (data['summary'] ?? 
                     data['stats'] ?? 
                     {}) as Map<String, dynamic>;

          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("ERROR: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  // Safe field mapping helpers
  String getName(dynamic u) {
    return u['name'] ?? 
      u['user_name'] ?? 
      u['full_name'] ?? 
      "Unknown";
  }

  double getScore(dynamic u) {
    return (u['overall_score'] ?? 
       u['score'] ?? 
       0).toDouble();
  }

  Widget buildSummaryCards() {
    final totalUsers = summary['total_users'] ?? users.length;
    final avgScore = summary['average_score'] ?? 0;
    final avgTraining = summary['avg_training'] ?? 0;
    final avgActivity = summary['avg_activity'] ?? 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        buildCard("Active Users", totalUsers),
        buildCard("Average Score", "$avgScore%"),
        buildCard("Training Avg", "$avgTraining%"),
        buildCard("Activity Avg", "$avgActivity%"),
      ],
    );
  }

  Widget buildCard(String title, dynamic value) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                value.toString(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTopPerformer() {
    final topUser = users.isNotEmpty ? users.first : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.purple, Colors.deepPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: topUser == null
        ? const Text("No data available", style: TextStyle(color: Colors.white))
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "TOP PERFORMER",
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Text(
                getName(topUser),
                style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "${getScore(topUser)}% Score",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  Widget buildPerformanceCards() {
    return Row(
      children: [
        buildCard("Lead Performance", "${summary['lead_score'] ?? 0}%"),
        buildCard("Activity Performance", "${summary['activity_score'] ?? 0}%"),
        buildCard("Training Performance", "${summary['training_score'] ?? 0}%"),
      ],
    );
  }

  Widget buildUserList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12.0),
          child: Text(
            "User Ranking",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final u = users[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: index == 0 ? Colors.amber.shade100 : Colors.purple.shade50,
                  child: Text(
                    "#${index + 1}",
                    style: TextStyle(
                      color: index == 0 ? Colors.amber.shade900 : Colors.purple,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  getName(u),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(u['gep_id'] ?? 'N/A', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                trailing: Text(
                  "${getScore(u)}%",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.deepPurple),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget buildDistribution() {
    int low = 0, mid = 0, high = 0;

    for (var u in users) {
      final s = getScore(u);
      if (s <= 25) {
        low++;
      } else if (s <= 50) {
        mid++;
      } else {
        high++;
      }
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Score Distribution",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          _buildDistRow("0-25% (Low)", low, Colors.red),
          const SizedBox(height: 16),
          _buildDistRow("26-50% (Medium)", mid, Colors.orange),
          const SizedBox(height: 16),
          _buildDistRow("51%+ (High)", high, Colors.green),
        ],
      ),
    ),
  );
}

Widget _buildDistRow(String label, int count, Color color) {
  final percentage = users.isEmpty ? 0.0 : count / users.length;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          Text("$count users", style: const TextStyle(fontSize: 14, color: Colors.grey)),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: percentage,
          backgroundColor: color.withValues(alpha: 0.1),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 10,
        ),
      ),
    ],
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text("Performance Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: fetchData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    buildSummaryCards(),
                    const SizedBox(height: 16),
                    buildTopPerformer(),
                    const SizedBox(height: 16),
                    buildPerformanceCards(),
                    const SizedBox(height: 16),
                    buildUserList(),
                    const SizedBox(height: 16),
                    buildDistribution(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }
}
