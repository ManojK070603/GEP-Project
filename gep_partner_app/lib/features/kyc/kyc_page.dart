import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/constants/app_sizes.dart';

class KYCPage extends StatefulWidget {
  const KYCPage({super.key});

  @override
  State<KYCPage> createState() => _KYCPageState();
}

class _KYCPageState extends State<KYCPage> {
  String? _aadhaarFile;
  String? _panFile;

  final _accCtrl = TextEditingController();
  final _accConfirmCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _holderCtrl = TextEditingController();

  final String _kycStatus = 'Uploaded';
  String? _rejectionReason;

  @override
  void dispose() {
    _accCtrl.dispose();
    _accConfirmCtrl.dispose();
    _ifscCtrl.dispose();
    _holderCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile(bool isAadhaar) async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res != null && res.files.isNotEmpty) {
      setState(() {
        if (isAadhaar) {
          _aadhaarFile = res.files.first.name;
        } else {
          _panFile = res.files.first.name;
        }
      });
    }
  }

  Widget _buildFileRow(String title, String? fileName, VoidCallback onTap) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.upload_file, color: Colors.black54),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(width: 12),
              Text(fileName ?? 'No file', style: TextStyle(color: fileName == null ? Colors.grey : Colors.black87)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KYC')),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.p16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Upload KYC Documents', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildFileRow('Upload Aadhaar', _aadhaarFile, () => _pickFile(true)),
            const SizedBox(height: 8),
            _buildFileRow('Upload PAN Card', _panFile, () => _pickFile(false)),

            const SizedBox(height: 18),
            const Text('Bank Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildField(_accCtrl, 'Account Number'),
                    const SizedBox(height: 10),
                    _buildField(_accConfirmCtrl, 'Confirm Account Number'),
                    const SizedBox(height: 10),
                    _buildField(_ifscCtrl, 'IFSC Code'),
                    const SizedBox(height: 10),
                    _buildField(_holderCtrl, 'Account Holder Name'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),
            const Text('KYC Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _statusBadge(_kycStatus),
                        const SizedBox(width: 12),
                        Text(_kycStatus, style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (_kycStatus == 'Rejected' && _rejectionReason != null) ...[
                      const SizedBox(height: 8),
                      Text('Reason: $_rejectionReason', style: const TextStyle(color: Colors.red)),
                    ]
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFC2185B)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  child: const Text('Cancel', style: TextStyle(color: Color(0xFFC2185B))),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C4AB6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 6,
                  ),
                  child: const Text('Submit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF6C4AB6))),
      ),
    );
  }

  Widget _statusBadge(String s) {
    Color color;
    switch (s) {
      case 'Under Review':
        color = Colors.blue;
        break;
      case 'Approved':
        color = Colors.green;
        break;
      case 'Rejected':
        color = Colors.red;
        break;
      default:
        color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha((0.12 * 255).round()),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha((0.3 * 255).round())),
      ),
      child: Text(s, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
    );
  }
}
