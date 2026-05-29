import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/onboarding_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

class RejectedDocumentsScreen extends StatefulWidget {
  final List<dynamic> rejectedDocuments;
  const RejectedDocumentsScreen({super.key, required this.rejectedDocuments});

  @override
  State<RejectedDocumentsScreen> createState() => _RejectedDocumentsScreenState();
}

class _RejectedDocumentsScreenState extends State<RejectedDocumentsScreen> {
  final Map<String, File?> _reuploadFiles = {};
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    for (var doc in widget.rejectedDocuments) {
      _reuploadFiles[doc['document_type']] = null;
    }
  }

  Future<void> _pickFile(String documentType) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result != null) {
      setState(() => _reuploadFiles[documentType] = File(result.files.single.path!));
    }
  }

  Future<void> _submitReupload() async {
    // Check if all rejected docs have a file selected
    bool allSelected = true;
    _reuploadFiles.forEach((key, value) {
      if (value == null) allSelected = false;
    });

    if (!allSelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select files for all rejected documents')),
      );
      return;
    }

    setState(() => _isUploading = true);
    try {
      Map<String, File> filesToUpload = {};
      _reuploadFiles.forEach((key, value) {
        if (value != null) filesToUpload[key] = value;
      });

      await OnboardingService.uploadKycDocuments(filesToUpload);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Documents re-uploaded successfully')),
        );
        // After re-upload, go to dashboard instead of blocking pending screen
        Navigator.pushReplacementNamed(context, '/main');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Correct KYC Documents'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
          ),
        ],
      ),
      body: _isUploading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(AppSizes.p16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Some of your documents were rejected. Please re-upload them to continue.',
                    style: TextStyle(fontSize: 16, color: Colors.redAccent, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView.builder(
                      itemCount: widget.rejectedDocuments.length,
                      itemBuilder: (context, index) {
                        final doc = widget.rejectedDocuments[index];
                        final type = doc['document_type'];
                        final reason = doc['rejection_reason'] ?? 'No reason provided';
                        final file = _reuploadFiles[type];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  type.toString().toUpperCase().replaceAll('_', ' '),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Reason: $reason',
                                    style: const TextStyle(color: Colors.red, fontSize: 13),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _pickFile(type),
                                        icon: const Icon(Icons.upload_file),
                                        label: Text(file == null ? 'Choose File' : 'Change File'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.grey.shade100,
                                          foregroundColor: AppColors.purple,
                                          elevation: 0,
                                        ),
                                      ),
                                    ),
                                    if (file != null) ...[
                                      const SizedBox(width: 12),
                                      const Icon(Icons.check_circle, color: Colors.green),
                                    ],
                                  ],
                                ),
                                if (file != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      file.path.split('/').last,
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitReupload,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Submit for Review', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
