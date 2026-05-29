
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';

class OnboardingTermsScreen extends StatefulWidget {
  const OnboardingTermsScreen({super.key});

  @override
  State<OnboardingTermsScreen> createState() => _OnboardingTermsScreenState();
}

class _OnboardingTermsScreenState extends State<OnboardingTermsScreen> {
  bool _agreed = false;
  bool _loading = false;

  Future<void> _acceptTerms() async {
    if (!_agreed) return;
    
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.post('onboarding/accept-terms');
      if (res['success'] == true) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/main');
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Failed to accept terms')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An error occurred')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms & Conditions', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'GEP Partner Agreement',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 16),
                      Text(
                        '1. Acceptance of Terms\n'
                        'By joining the GEP Partner program, you agree to abide by all terms and conditions outlined in this agreement.\n\n'
                        '2. Code of Conduct\n'
                        'Partners must maintain high ethical standards when representing GEP and interacting with potential students.\n\n'
                        '3. Data Privacy\n'
                        'You agree to handle all student data with strict confidentiality and in compliance with relevant data protection laws.\n\n'
                        '4. Commissions and Payouts\n'
                        'Commissions are paid based on verified conversions. GEP reserves the right to withhold payments for fraudulent activity.\n\n'
                        '5. Termination\n'
                        'GEP reserves the right to terminate your partnership at any time for violation of these terms.',
                        style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Checkbox(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                  activeColor: AppColors.purple,
                ),
                const Expanded(
                  child: Text(
                    'I have read and agree to the Terms & Conditions',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_agreed && !_loading) ? _acceptTerms : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purple,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Accept and Continue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
