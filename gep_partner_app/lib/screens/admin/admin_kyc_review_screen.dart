
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/onboarding_service.dart';
import '../../services/auth_service.dart';

class AdminKycReviewScreen extends StatefulWidget {
  final String userId;
  const AdminKycReviewScreen({super.key, required this.userId});

  @override
  State<AdminKycReviewScreen> createState() => _AdminKycReviewScreenState();
}

class _AdminKycReviewScreenState extends State<AdminKycReviewScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() => _loading = true);
    try {
      final detail = await OnboardingService.getAdminKycDetail(widget.userId);
      setState(() {
        _data = detail;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _approveDoc(String docId) async {
    try {
      await OnboardingService.approveDocument(docId);
      _fetchDetail();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _rejectDoc(String docId) async {
    String reason = "";
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Document'),
        content: TextField(
          decoration: const InputDecoration(hintText: 'Reason for rejection (e.g. Blur image)'),
          onChanged: (v) => reason = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (reason.isNotEmpty) {
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reason is required')));
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (reason.isNotEmpty) {
      try {
        await OnboardingService.rejectDocument(docId, reason);
        _fetchDetail();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_data == null) return const Scaffold(body: Center(child: Text('Data not found')));

    final personal = _data!['personal_details'] ?? {};
    final docs = (_data!['documents'] as List? ?? []);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review KYC Profile', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('PERSONAL DETAILS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purple)),
            const SizedBox(height: 12),
            _buildDetailRow('Full Name', '${personal['first_name']} ${personal['last_name']}'),
            _buildDetailRow('Email', personal['email']),
            _buildDetailRow('Phone', personal['phone_number']),
            _buildDetailRow('DOB', personal['date_of_birth']),
            _buildDetailRow('Gender', personal['gender']),
            _buildDetailRow('Address', personal['address']),
            _buildDetailRow('City/State', '${personal['city']}, ${personal['state']}'),
            _buildDetailRow('Country', personal['country']),
            _buildDetailRow('Postal Code', personal['postal_code']),
            
            const SizedBox(height: 24),
            const Text('KYC DOCUMENTS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purple)),
            const SizedBox(height: 12),
            ...docs.map((doc) => _buildDocCard(doc)),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    String displayValue = (value == null || value.toString() == 'null' || value.toString().isEmpty) ? 'N/A' : value.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey))),
          Expanded(child: Text(displayValue, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _buildDocCard(Map<String, dynamic> doc) {
    final String? fileUrl = doc['file_url'];
    final bool isPdf = fileUrl?.toLowerCase().endsWith('.pdf') ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(doc['document_type'].toString().toUpperCase().replaceAll('_', ' '),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                _statusBadge(doc['status']),
              ],
            ),
          ),
          GestureDetector(
            onTap: (fileUrl == null || fileUrl.isEmpty)
                ? null
                : () {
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
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: const BorderRadius.vertical(top: Radius.zero, bottom: Radius.zero),
              ),
              child: (fileUrl == null || fileUrl.isEmpty)
                  ? const Center(child: Icon(Icons.insert_drive_file, size: 80, color: Colors.grey))
                  : isPdf
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.picture_as_pdf, size: 80, color: Colors.red),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () => _launchUrl(fileUrl),
                              icon: const Icon(Icons.open_in_new),
                              label: const Text('Open PDF'),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            fileUrl,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return const Center(
                                child: Icon(Icons.broken_image, size: 50, color: Colors.red),
                              );
                            },
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const Center(child: CircularProgressIndicator());
                            },
                          ),
                        ),
            ),
          ),
          if (doc['rejection_reason'] != null && doc['rejection_reason'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('Reason: ${doc['rejection_reason']}', style: const TextStyle(color: Colors.red, fontSize: 12)),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: doc['status'] == 'APPROVED' ? null : () => _approveDoc(doc['id']),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                    child: const Text('APPROVE'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: doc['status'] == 'REJECTED' ? null : () => _rejectDoc(doc['id']),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                    child: const Text('REJECT'),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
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

  Widget _statusBadge(String? status) {
    Color color = Colors.grey;
    if (status == 'APPROVED') color = Colors.green;
    if (status == 'REJECTED') color = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(status ?? 'PENDING', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

class FullScreenImagePage extends StatelessWidget {
  final String imageUrl;
  const FullScreenImagePage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          boundaryMargin: const EdgeInsets.all(20),
          minScale: 0.5,
          maxScale: 4,
          child: Image.network(
            imageUrl,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const Center(child: CircularProgressIndicator(color: Colors.white));
            },
            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white, size: 50),
          ),
        ),
      ),
    );
  }
}
