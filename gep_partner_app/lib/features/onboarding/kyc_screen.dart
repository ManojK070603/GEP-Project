import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_colors.dart';

class KYCScreen extends StatefulWidget {
  const KYCScreen({super.key});

  @override
  State<KYCScreen> createState() => _KYCScreenState();
}

class _KYCScreenState extends State<KYCScreen> {
  String _status = 'Uploaded';
  String? _rejectionReason;

  void _advanceStatus() {
    setState(() {
      if (_status == 'Uploaded') {
        _status = 'Under Review';
      } else if (_status == 'Under Review') {
        _status = 'Approved';
        _rejectionReason = null;
      } else if (_status == 'Approved') {
        _status = 'Rejected';
        _rejectionReason = 'PAN image unclear. Please re-upload.';
      } else {
        _status = 'Uploaded';
        _rejectionReason = null;
      }
    });
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Approved':
        return AppColors.success;
      case 'Under Review':
        return AppColors.info;
      case 'Rejected':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.p12),
          child: const Icon(Icons.verified_user_outlined),
        ),
        title: const Text('Onboarding • KYC Upload'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSizes.p16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Upload PAN / Aadhaar (placeholder)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSizes.p12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.badge_outlined, color: Color(0xFF4A148C)),
                    label: const Text('Upload PAN', style: TextStyle(color: Color(0xFF4A148C), fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEDE7F6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.p8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.credit_card, color: Color(0xFF4A148C)),
                    label: const Text('Upload Aadhaar', style: TextStyle(color: Color(0xFF4A148C), fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEDE7F6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.p16),
            const Text('KYC Status Flow', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSizes.p8),
            Wrap(
              spacing: AppSizes.p8,
              runSpacing: AppSizes.p4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: const [
                // sequence: dot, chevron, dot, chevron...
              ],
            ),
            Wrap(
              spacing: AppSizes.p8,
              runSpacing: AppSizes.p4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _statusDot('Uploaded'),
                const Icon(Icons.chevron_right, size: 16),
                _statusDot('Under Review'),
                const Icon(Icons.chevron_right, size: 16),
                _statusDot('Approved'),
                const Icon(Icons.chevron_right, size: 16),
                _statusDot('Rejected'),
              ],
            ),
            const SizedBox(height: AppSizes.p8),
            Row(
              children: [
                Chip(
                  label: Text(_status, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  backgroundColor: _statusColor(_status),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(width: AppSizes.p8),
                const Text('Expected review in 24–48 hrs', style: TextStyle(fontSize: 12)),
              ],
            ),
            if (_status == 'Rejected' && _rejectionReason != null) ...[
              const SizedBox(height: AppSizes.p12),
              Text('Reason: $_rejectionReason', style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: AppSizes.p8),
              ElevatedButton.icon(
                onPressed: () => setState(() {
                  _status = 'Uploaded';
                  _rejectionReason = null;
                }),
                icon: const Icon(Icons.upload_file, color: Color(0xFF4A148C)),
                label: const Text('Re-upload KYC', style: TextStyle(color: Color(0xFF4A148C), fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
            const Spacer(),
            Align(
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _status = 'Under Review');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('KYC submitted (mock)')),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline, color: Color(0xFF4A148C)),
                    label: const Text('Submit', style: TextStyle(color: Color(0xFF4A148C), fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE8F5E9),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: AppSizes.p8),
                  ElevatedButton.icon(
                onPressed: _advanceStatus,
                icon: const Icon(Icons.arrow_forward, color: Color(0xFF4A148C)),
                label: const Text('Advance Status (mock)', style: TextStyle(color: Color(0xFF4A148C), fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusDot(String label) {
    final active = _status == label ||
        (_status == 'Under Review' && (label == 'Uploaded' || label == 'Under Review')) ||
        (_status == 'Approved' && (label == 'Uploaded' || label == 'Under Review' || label == 'Approved')) ||
        (_status == 'Rejected' && (label == 'Uploaded' || label == 'Under Review' || label == 'Rejected'));
    return Row(
      children: [
        Icon(active ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16, color: active ? AppColors.success : AppColors.textSecondary),
        const SizedBox(width: AppSizes.p4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
