import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/onboarding_service.dart';
import 'onboarding_docs.dart';

class RejectedScreen extends StatefulWidget {
  const RejectedScreen({super.key});

  @override
  State<RejectedScreen> createState() => _RejectedScreenState();
}

class _RejectedScreenState extends State<RejectedScreen> {
  Map<String, dynamic>? _kycDetail;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRejectedDetails();
  }

  Future<void> _fetchRejectedDetails() async {
    // We'll need a way to get the current user's ID or just use a general status endpoint that returns rejection details
    // For now, let's assume getOnboardingStatus returns rejection details if status is REJECTED
    try {
      final data = await OnboardingService.getOnboardingStatus();
      setState(() {
        _kycDetail = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KYC Rejected')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(AppSizes.p24),
            child: Column(
              children: [
                const Icon(Icons.error_outline, size: 80, color: Colors.red),
                const SizedBox(height: 24),
                const Text(
                  'KYC Rejected',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Please re-upload the documents listed below as they were rejected by the admin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                // List of rejected docs would go here
                if (_kycDetail?['rejections'] != null)
                  Expanded(
                    child: ListView.builder(
                      itemCount: (_kycDetail!['rejections'] as List).length,
                      itemBuilder: (context, index) {
                        final rej = _kycDetail!['rejections'][index];
                        return ListTile(
                          leading: const Icon(Icons.cancel, color: Colors.red),
                          title: Text(rej['type']),
                          subtitle: Text(rej['reason'] ?? 'No reason provided'),
                        );
                      },
                    ),
                  ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const OnboardingDocsScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.purple,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Re-upload Documents', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}
