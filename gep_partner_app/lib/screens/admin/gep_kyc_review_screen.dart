import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/onboarding_service.dart';
import '../../services/auth_service.dart';
import 'admin_kyc_review_screen.dart';

class GepKycReviewScreen extends StatefulWidget {
  final dynamic partner;
  const GepKycReviewScreen({super.key, required this.partner});

  @override
  State<GepKycReviewScreen> createState() => _GepKycReviewScreenState();
}

class _GepKycReviewScreenState extends State<GepKycReviewScreen> {
  Map<String, dynamic>? _kycData;
  bool _isLoading = true;
  final Map<String, String> _documentStatuses = {};
  final Map<String, TextEditingController> _rejectionControllers = {};

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _fetchKycDocuments();
  }

  Future<void> _checkAccess() async {
    final isAdmin = await AuthService.isAdmin();
    if (!isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _fetchKycDocuments() async {
    setState(() => _isLoading = true);
    try {
      final data = await OnboardingService.getAdminKycDetail(widget.partner['id']);
      if (!mounted) return;
      setState(() {
        _kycData = data;
        if (data['documents'] != null) {
          for (var doc in data['documents']) {
            String type = doc['type'];
            _documentStatuses[type] = 'Approve';
            _rejectionControllers[type] = TextEditingController();
          }
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    for (var c in _rejectionControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Review: ${widget.partner['name']}'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.p16),
                    children: [
                      _buildPartnerInfo(),
                      const SizedBox(height: AppSizes.p24),
                      const Text(
                        'KYC Documents',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: AppSizes.p16),
                      if (_kycData?['documents'] != null)
                        ...(_kycData!['documents'] as List).map((doc) => _buildDocumentItem(doc)),
                    ],
                  ),
                ),
                _buildActionButtons(),
              ],
            ),
    );
  }

  Widget _buildPartnerInfo() {
    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r12)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.p16),
        child: Column(
          children: [
            _buildInfoRow('Email', widget.partner['email']),
            _buildInfoRow('Phone', widget.partner['phone']),
            _buildInfoRow('Status', widget.partner['kyc_status'] ?? 'PENDING'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildDocumentItem(dynamic doc) {
    String type = doc['document_type'] ?? doc['type'];
    String label = _formatDocumentType(type);
    String? fileUrl = doc['file_url'];
    bool isPdf = fileUrl?.toLowerCase().endsWith('.pdf') ?? false;
    
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.p16),
      padding: const EdgeInsets.all(AppSizes.p16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(AppSizes.r12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              if (fileUrl != null && fileUrl.isNotEmpty)
                _buildViewButton(fileUrl),
            ],
          ),
          const SizedBox(height: AppSizes.p16),
          if (fileUrl != null && fileUrl.isNotEmpty)
            GestureDetector(
              onTap: () {
                if (isPdf) {
                  _launchUrl(fileUrl);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FullScreenImagePage(imageUrl: fileUrl),
                    ),
                  );
                }
              },
              child: Container(
                height: 180,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: isPdf
                    ? const Center(child: Icon(Icons.picture_as_pdf, size: 60, color: Colors.red))
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          fileUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image, size: 40)),
                        ),
                      ),
              ),
            ),
          Row(
            children: [
              const Text('Action: '),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _documentStatuses[type],
                  items: ['Approve', 'Reject']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) {
                    setState(() => _documentStatuses[type] = val!);
                  },
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (_documentStatuses[type] == 'Reject') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _rejectionControllers[type],
              decoration: const InputDecoration(
                hintText: 'Reason for rejection',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.all(12),
              ),
              maxLines: 2,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildViewButton(String? filePath) {
    return TextButton.icon(
      onPressed: () => _viewDocument(filePath),
      icon: const Icon(Icons.visibility),
      label: const Text('View File'),
      style: TextButton.styleFrom(foregroundColor: AppColors.purple),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(AppSizes.p16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _isLoading ? null : _submitReject,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
              ),
              child: const Text('Reject KYC'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submitApprove,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
              ),
              child: const Text('Approve All', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDocumentType(String type) {
    return type.replaceAll('_', ' ').split(' ').map((s) => s[0].toUpperCase() + s.substring(1)).join(' ');
  }

  void _viewDocument(String? fileUrl) {
    if (fileUrl != null) {
      _launchUrl(fileUrl);
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open document')));
      }
    }
  }

  Future<void> _submitApprove() async {
    setState(() => _isLoading = true);
    try {
      await OnboardingService.approveKyc(widget.partner['id']);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('KYC Approved')));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitReject() async {
    Map<String, String> reasons = {};
    _documentStatuses.forEach((type, status) {
      if (status == 'Reject') {
        reasons[type] = _rejectionControllers[type]?.text ?? 'Rejected by admin';
      }
    });

    if (reasons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one document to reject and provide a reason')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await OnboardingService.rejectKyc(widget.partner['id'], reasons);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('KYC Rejected')));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
