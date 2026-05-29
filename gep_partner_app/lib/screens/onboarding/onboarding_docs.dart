import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/onboarding_service.dart';
import '../../core/network/api_client.dart';
import 'onboarding_otp.dart';

class OnboardingDocsScreen extends StatefulWidget {
  const OnboardingDocsScreen({super.key});

  @override
  State<OnboardingDocsScreen> createState() => _OnboardingDocsScreenState();
}

class _OnboardingDocsScreenState extends State<OnboardingDocsScreen> {
  final Map<String, File?> _kycFiles = {
    'Aadhaar Front': null,
    'Aadhaar Back': null,
    'PAN Card': null,
    'Address Proof': null,
    'Bank Passbook': null,
  };
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchExistingDocs();
  }

  Future<void> _fetchExistingDocs() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.instance.get('onboarding/status');
      if (res['success'] == true) {
        // Logic to pre-fill or show status can go here
        debugPrint("Onboarding status: ${res['data']}");
      }
    } catch (e) {
      debugPrint("Error fetching docs: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickFile(String label) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result != null) {
      setState(() => _kycFiles[label] = File(result.files.single.path!));
    }
  }

  Future<void> _uploadAndContinue() async {
    // Check required files
    bool allUploaded = true;
    _kycFiles.forEach((key, value) {
      if (value == null) allUploaded = false;
    });

    if (!allUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload all required documents')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      Map<String, File> filesToUpload = {};
      _kycFiles.forEach((key, value) {
        if (value != null) {
          filesToUpload[key.toLowerCase().replaceAll(' ', '_')] = value;
        }
      });

      if (filesToUpload.isNotEmpty) {
        await OnboardingService.uploadKycDocuments(filesToUpload);
      }
      
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingOtpScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KYC Documents')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSizes.p16),
              itemCount: _kycFiles.length,
              itemBuilder: (context, index) {
                String label = _kycFiles.keys.elementAt(index);
                File? file = _kycFiles[label];
                return _buildDocItem(label, file);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.p16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _uploadAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('Upload & Continue', style: TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocItem(String label, File? file) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (file != null)
                  Text(file.path.split('/').last, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _pickFile(label),
            child: Text(file == null ? 'Choose File' : 'Change'),
          ),
        ],
      ),
    );
  }
}
