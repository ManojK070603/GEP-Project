import 'package:flutter/material.dart';
import '../../services/partner_service.dart';
import '../../services/leads_service.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

class AddPartnerScreen extends StatefulWidget {
  final bool isEdit;
  final Map<String, dynamic>? partnerData;

  const AddPartnerScreen({
    super.key,
    this.isEdit = false,
    this.partnerData,
  });

  @override
  State<AddPartnerScreen> createState() => _AddPartnerScreenState();
}

class _AddPartnerScreenState extends State<AddPartnerScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _occupationController = TextEditingController();
  final TextEditingController _qualificationController = TextEditingController();

  String? _selectedCity;
  String? _selectedTimeDedication;
  bool _submitting = false;

  final List<String> _cities = [
    "BLR - Bengaluru", "MUM - Mumbai", "DEL - Delhi", "HYD - Hyderabad",
    "CHE - Chennai", "KOL - Kolkata", "PUN - Pune", "AHM - Ahmedabad",
    "JAI - Jaipur", "LKO - Lucknow", "KAN - Kanpur", "PAT - Patna",
    "RAN - Ranchi", "BHU - Bhubaneswar", "VIS - Visakhapatnam", "VJA - Vijayawada",
    "NAG - Nagpur", "BPL - Bhopal", "IND - Indore", "SUR - Surat",
    "VAD - Vadodara", "RAJ - Rajkot", "GOA - Goa", "TRI - Trivandrum",
    "KOZ - Kozhikode", "MYS - Mysuru", "HUB - Hubballi", "GUW - Guwahati",
    "JAM - Jammu", "ASR - Amritsar", "CHA - Chandigarh", "DEH - Dehradun",
    "GWA - Gwalior", "AGR - Agra", "VAR - Varanasi", "ALL - Prayagraj",
    "COI - Coimbatore", "MAD - Madurai", "TIR - Tirupati", "UDA - Udaipur"
  ];

  final List<String> _timeDedicationOptions = [
    "2–3 hours",
    "3–4 hours",
    "4+ hours",
    "More than 4 hours",
  ];

  @override
  void initState() {
    super.initState();
    if (widget.isEdit && widget.partnerData != null) {
      final data = widget.partnerData!;
      _nameController.text = data['name'] ?? '';
      _emailController.text = data['email'] ?? '';
      _phoneController.text = data['mobile'] ?? '';
      _occupationController.text = data['current_occupation'] ?? data['occupation'] ?? '';
      _qualificationController.text = data['highest_qualification'] ?? data['qualification'] ?? '';
      _selectedCity = data['city'];
      _selectedTimeDedication = data['time_dedication'];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _occupationController.dispose();
    _qualificationController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields correctly")),
      );
      return;
    }

    if (_selectedCity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a city")),
      );
      return;
    }

    if (_selectedTimeDedication == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select time dedication")),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      bool success;
      if (widget.isEdit && widget.partnerData != null) {
        final id = widget.partnerData!['id']?.toString() ?? widget.partnerData!['_id']?.toString() ?? '';
        success = await LeadsService.updateLead(
          id: id,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          mobile: _phoneController.text.trim(),
          city: _selectedCity,
          highestQualification: _qualificationController.text.trim(),
          currentOccupation: _occupationController.text.trim(),
          timeDedication: _selectedTimeDedication,
        );
      } else {
        success = await PartnerService.createPartner(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          mobile: _phoneController.text.trim(),
          city: _selectedCity,
          qualification: _qualificationController.text.trim(),
          occupation: _occupationController.text.trim(),
          timeDedication: _selectedTimeDedication,
        );
      }

      if (success) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.isEdit ? 'Partner updated successfully' : 'Partner created & invite sent')),
        );
        Navigator.pop(context, true);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.isEdit ? 'Failed to update partner' : 'Failed to create partner')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          widget.isEdit ? 'Edit Partner' : 'Add New Partner',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.p20, vertical: AppSizes.p16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Partner Details",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: AppSizes.p20),
                _buildTextField(
                  label: "Name *",
                  controller: _nameController,
                  hint: "Enter full name",
                  validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: AppSizes.p16),
                _buildTextField(
                  label: "Email ID *",
                  controller: _emailController,
                  hint: "Enter email address",
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Email is required';
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim())) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.p16),
                _buildTextField(
                  label: "Mobile Number *",
                  controller: _phoneController,
                  hint: "Enter mobile number",
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Mobile number is required';
                    if (!RegExp(r'^[0-9]+$').hasMatch(v.trim())) {
                      return 'Enter a valid numeric mobile number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.p16),
                _buildTextField(
                  label: "Current Occupation *",
                  controller: _occupationController,
                  hint: "Enter current occupation",
                  validator: (v) => v == null || v.trim().isEmpty ? 'Occupation is required' : null,
                ),
                const SizedBox(height: AppSizes.p16),
                _buildDropdownField(
                  label: "City *",
                  value: _selectedCity,
                  hint: "Select City",
                  items: _cities,
                  onChanged: (v) => setState(() => _selectedCity = v),
                  validator: (v) => v == null ? 'City is required' : null,
                ),
                const SizedBox(height: AppSizes.p16),
                _buildTextField(
                  label: "Highest Qualification *",
                  controller: _qualificationController,
                  hint: "Enter highest qualification",
                  validator: (v) => v == null || v.trim().isEmpty ? 'Qualification is required' : null,
                ),
                const SizedBox(height: AppSizes.p16),
                _buildDropdownField(
                  label: "Time Dedication *",
                  value: _selectedTimeDedication,
                  hint: "Select time dedication",
                  items: _timeDedicationOptions,
                  onChanged: (v) => setState(() => _selectedTimeDedication = v),
                  validator: (v) => v == null ? 'Time dedication is required' : null,
                ),
                const SizedBox(height: AppSizes.p32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.purple),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppSizes.r8),
                          ),
                        ),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(color: AppColors.purple, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.p16),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.purple, Color(0xFF9575CD)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(AppSizes.r8),
                        ),
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.r8),
                            ),
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  widget.isEdit ? "Update Partner" : "Create Partner",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.p48), // Bottom scroll padding
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black26, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: const BorderSide(color: AppColors.purple, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required String hint,
    required List<String> items,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          onChanged: onChanged,
          validator: validator,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black45),
          style: const TextStyle(fontSize: 15, color: Colors.black87),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black26, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.r8),
              borderSide: const BorderSide(color: AppColors.purple, width: 1.5),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          items: items.map((item) => DropdownMenuItem(
            value: item,
            child: Text(item),
          )).toList(),
        ),
      ],
    );
  }
}
