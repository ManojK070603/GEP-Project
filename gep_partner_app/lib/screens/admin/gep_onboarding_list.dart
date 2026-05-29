import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/onboarding_service.dart';
import '../../services/auth_service.dart';
import 'gep_kyc_review_screen.dart';

class GepOnboardingList extends StatefulWidget {
  const GepOnboardingList({super.key});

  @override
  State<GepOnboardingList> createState() => _GepOnboardingListState();
}

class _GepOnboardingListState extends State<GepOnboardingList> {
  List<dynamic> _onboardingList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _fetchOnboardingList();
  }

  Future<void> _checkAccess() async {
    final isAdmin = await AuthService.isAdmin();
    if (!isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _fetchOnboardingList() async {
    setState(() => _isLoading = true);
    try {
      final list = await OnboardingService.getAdminKycList();
      if (mounted) setState(() => _onboardingList = list);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GEP Onboarding List'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchOnboardingList,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _onboardingList.isEmpty
              ? const Center(child: Text('No partners pending onboarding'))
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSizes.p16),
                  itemCount: _onboardingList.length,
                  itemBuilder: (context, index) {
                    final partner = _onboardingList[index];
                    return _buildPartnerCard(partner);
                  },
                ),
    );
  }

  Widget _buildPartnerCard(dynamic partner) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.p16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r12)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.p16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        partner['name'] ?? 'N/A',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        partner['email'] ?? 'N/A',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge('KYC Submitted'),
              ],
            ),
            const SizedBox(height: AppSizes.p16),
            Row(
              children: [
                const Icon(Icons.phone, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(partner['phone'] ?? 'N/A'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text('Converted: ${partner['converted_date'] ?? 'N/A'}'),
              ],
            ),
            const SizedBox(height: AppSizes.p16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _openKycReview(partner),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
                ),
                child: const Text('Review KYC', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.rFull),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.5)),
      ),
      child: Text(
        status,
        style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _openKycReview(dynamic partner) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GepKycReviewScreen(partner: partner),
      ),
    ).then((_) => _fetchOnboardingList());
  }
}
