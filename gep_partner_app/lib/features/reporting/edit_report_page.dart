import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/report_service.dart';

class EditReportPage extends StatefulWidget {
  final Map<String, dynamic> report;

  const EditReportPage({super.key, required this.report});

  @override
  State<EditReportPage> createState() => _EditReportPageState();
}

class _EditReportPageState extends State<EditReportPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _institutionController;
  late TextEditingController _purposeController;
  late TextEditingController _outcomeController;
  late TextEditingController _timeSpentController;

  File? _selectedImage;
  bool _imageSelected = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _institutionController = TextEditingController(text: widget.report['institution']);
    _purposeController = TextEditingController(text: widget.report['purpose']);
    _outcomeController = TextEditingController(text: widget.report['outcome']);
    
    String durationStr = widget.report['duration']?.toString() ?? '0';
    durationStr = durationStr.replaceAll('h', '');
    _timeSpentController = TextEditingController(text: durationStr);
    
    if (widget.report['image_url'] != null && widget.report['image_url'].toString().isNotEmpty) {
      _imageSelected = true;
    }
  }

  @override
  void dispose() {
    _institutionController.dispose();
    _purposeController.dispose();
    _outcomeController.dispose();
    _timeSpentController.dispose();
    super.dispose();
  }

  Future<void> _captureImage() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Photo Library'),
                onTap: () async {
                  Navigator.of(context).pop();
                  final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                  if (image != null) {
                    setState(() {
                      _selectedImage = File(image.path);
                      _imageSelected = true;
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Camera'),
                onTap: () async {
                  Navigator.of(context).pop();
                  final XFile? image = await _picker.pickImage(source: ImageSource.camera);
                  if (image != null) {
                    setState(() {
                      _selectedImage = File(image.path);
                      _imageSelected = true;
                    });
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateReport() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final data = {
      "institution": _institutionController.text,
      "purpose": _purposeController.text,
      "outcome": _outcomeController.text,
      "time_spent": double.tryParse(_timeSpentController.text) ?? 0,
    };

    try {
      bool success = await ReportService().updateReport(
        widget.report['id'], 
        data, 
        imageFile: _selectedImage
      );

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Report Updated Successfully"), backgroundColor: Colors.green),
          );
          Navigator.pop(context, true); // Return true to indicate success
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to update report: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Edit Report'),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.p16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField('Institution', _institutionController),
              const SizedBox(height: 16),
              _buildTextField('Purpose', _purposeController, maxLines: 3),
              const SizedBox(height: 16),
              _buildTextField('Outcome', _outcomeController, maxLines: 3),
              const SizedBox(height: 16),
              _buildTextField('Time Spent (hours)', _timeSpentController, isNumber: true),
              const SizedBox(height: 20),
              
              const Text('Image', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _captureImage,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      if (_selectedImage != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(_selectedImage!, height: 150, width: double.infinity, fit: BoxFit.cover),
                        )
                      else if (widget.report['image_url'] != null && widget.report['image_url'].toString().isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(widget.report['image_url'], height: 150, width: double.infinity, fit: BoxFit.cover),
                        )
                      else
                        const Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(_imageSelected ? 'Tap to change image' : 'Tap to add image', style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _updateReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Update Report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
        ),
      ],
    );
  }
}
