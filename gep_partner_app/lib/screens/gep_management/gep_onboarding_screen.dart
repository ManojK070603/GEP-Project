import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/core/network/api_client.dart';
import 'package:gep_partner_app/services/auth_service.dart';
import 'package:gep_partner_app/utils/datetime_utils.dart';

class GepOnboardingScreen extends StatefulWidget {
  const GepOnboardingScreen({super.key});

  @override
  State<GepOnboardingScreen> createState() => _GepOnboardingScreenState();
}

class _GepOnboardingScreenState extends State<GepOnboardingScreen> {
  List<dynamic> _convertedUsers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _fetchConvertedUsers();
  }

  Future<void> _checkAccess() async {
    final isAdmin = await AuthService.isAdmin();
    if (!isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _fetchConvertedUsers() async {
    try {
      final response = await ApiClient.instance.get('gep-users', query: {
        'filter_converted': 'true',
      });
      setState(() {
        _convertedUsers = response['data'] ?? [];
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching users: $e')),
        );
      }
    }
  }

  Future<void> _reviewKyc(dynamic user) async {
    try {
      final response = await ApiClient.instance.get('gep/kyc/${user['id']}');
      debugPrint('KYC Documents: $response');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('KYC documents loaded for ${user['name']}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading KYC: $e')),
        );
      }
    }
  }

  String _getKycStatusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return 'Approved';
      case 'REJECTED':
        return 'Rejected';
      case 'PENDING':
      default:
        return 'KYC Submitted';
    }
  }

  Color _kycStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return Colors.green.shade600;
      case 'REJECTED':
        return Colors.red.shade600;
      case 'PENDING':
      default:
        return Colors.orange.shade600;
    }
  }

  String _formatDate(String? dateString) {
    return DateTimeUtils.formatDateOnly(dateString);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("GEP Onboarding"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      backgroundColor: const Color(0xFFF8F9FA),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.purple))
          : _convertedUsers.isEmpty
              ? const Center(child: Text('No converted users found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _convertedUsers.length,
                  itemBuilder: (context, index) {
                    final user = _convertedUsers[index];
                    final kycStatus = user['kyc_status'] ?? 'PENDING';
                    final kycLabel = _getKycStatusLabel(kycStatus);
                    final kycColor = _kycStatusColor(kycStatus);
                    final convertedDate = _formatDate(user['converted_date']);
                    final phone = user['phone'] ?? user['mobile'];

                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user['name'] ?? 'Unknown',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        user['email'] ?? '',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      if (phone != null && phone != 'N/A')
                                        Text(
                                          phone,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      if (convertedDate.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Row(
                                            children: [
                                              Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade500),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Converted: $convertedDate',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kycColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    kycLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => _reviewKyc(user),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.purple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: const Text('Review KYC', style: TextStyle(fontSize: 14)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
