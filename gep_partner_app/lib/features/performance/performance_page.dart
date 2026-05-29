import 'package:flutter/material.dart';
import '../../services/performance_service.dart';

/// Performance Dashboard Page - UI skeleton with gradient cards and stats
class PerformancePage extends StatefulWidget {
  const PerformancePage({super.key});

  @override
  State<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends State<PerformancePage> {
  final PerformanceService _service = PerformanceService();
  List<dynamic> users = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchPerformanceData();
  }

  Future<void> fetchPerformanceData() async {
    try {
      final response = await _service.getAllPerformance();
      setState(() {
        users = response['data'] ?? [];
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Performance error: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF7B1FA2)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Performance Dashboard",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : users.isEmpty
              ? const Center(child: Text("No data"))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final u = users[index];

                          return ListTile(
                            title: Text(u['name'] ?? ''),
                            subtitle: Text(u['gep_id'] ?? ''),
                            trailing: Text("${u['score'] ?? 0}%"),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
