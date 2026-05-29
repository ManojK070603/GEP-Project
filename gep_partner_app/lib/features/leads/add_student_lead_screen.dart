import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/leads_service.dart';

class AddStudentLeadScreen extends StatefulWidget {
  const AddStudentLeadScreen({super.key});

  @override
  State<AddStudentLeadScreen> createState() => _AddStudentLeadScreenState();
}

class _AddStudentLeadScreenState extends State<AddStudentLeadScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _collegeController = TextEditingController();
  final _cgpaController = TextEditingController();
  final _graduationYearController = TextEditingController();

  String? _levelOfStudy;
  List<String> _selectedCountries = [];
  String? _intake;
  String? _budget;

  final List<String> _levelOptions = ["Undergraduate", "Postgraduate"];
  final List<String> _intakeOptions = ["Winter", "Summer"];
  final List<String> _budgetOptions = ["10-12 L", "12-20 L", "20-30 L", "30+ L"];

  final Map<String, String> _countryFlags = {
    "Germany": "🇩🇪",
    "Spain": "🇪🇸",
    "United Kingdom": "🇬🇧",
    "Italy": "🇮🇹",
    "Netherlands": "🇳🇱",
    "Austria": "🇦🇹",
    "Switzerland": "🇨🇭",
    "Norway": "🇳🇴",
    "Finland": "🇫🇮",
    "Latvia": "🇱🇻",
    "Poland": "🇵🇱",
    "France": "🇫🇷",
    "Denmark": "🇩🇰",
    "Sweden": "🇸🇪",
    "Luxembourg": "🇱🇺",
    "Russia": "🇷🇺",
    "Ukraine": "🇺🇦",
    "Georgia": "🇬🇪",
    "Ireland": "🇮🇪",
    "USA": "🇺🇸",
    "Canada": "🇨🇦",
    "Australia": "🇦🇺",
    "New Zealand": "🇳🇿",
    "Singapore": "🇸🇬",
    "South Korea": "🇰🇷",
    "Japan": "🇯🇵"
  };

  final List<String> _countries = [
    "Germany", "Spain", "United Kingdom", "Italy", "Netherlands", "Austria",
    "Switzerland", "Norway", "Finland", "Latvia", "Poland", "France",
    "Denmark", "Sweden", "Luxembourg", "Russia", "Ukraine", "Georgia",
    "Ireland", "USA", "Canada", "Australia", "New Zealand", "Singapore",
    "South Korea", "Japan"
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _collegeController.dispose();
    _cgpaController.dispose();
    _graduationYearController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedCountries.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one country'), backgroundColor: Colors.red),
        );
        return;
      }

      setState(() => _isSubmitting = true);

      final success = await LeadsService.createLead(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        mobile: _mobileController.text.trim(),
        collegeName: _collegeController.text.trim(),
        levelOfStudy: _levelOfStudy,
        cgpa: _cgpaController.text.trim(),
        graduationYear: _graduationYearController.text.trim(),
        country: _selectedCountries,
        intake: _intake,
        budget: _budget,
        leadType: "STUDENT",
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Student lead created successfully!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to create lead. Please try again.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _showCountryMultiSelect() async {
    final List<String> tempSelected = List.from(_selectedCountries);
    final TextEditingController searchController = TextEditingController();
    List<String> filteredCountries = List.from(_countries);

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Select Countries', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: "Search countries...",
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          filteredCountries = _countries
                              .where((c) => c.toLowerCase().contains(value.toLowerCase()))
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredCountries.length,
                        itemBuilder: (context, index) {
                          final country = filteredCountries[index];
                          final isSelected = tempSelected.contains(country);
                          return ListTile(
                            leading: Text(_countryFlags[country] ?? "", style: const TextStyle(fontSize: 24)),
                            title: Text(country),
                            trailing: Checkbox(
                              value: isSelected,
                              activeColor: AppColors.purple,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              onChanged: (checked) {
                                setDialogState(() {
                                  if (checked == true) {
                                    tempSelected.add(country);
                                  } else {
                                    tempSelected.remove(country);
                                  }
                                });
                              },
                            ),
                            onTap: () {
                              setDialogState(() {
                                if (isSelected) {
                                  tempSelected.remove(country);
                                } else {
                                  tempSelected.add(country);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() => _selectedCountries = tempSelected);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.purple),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.purple, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
            children: isRequired ? [const TextSpan(text: ' *', style: TextStyle(color: Colors.red))] : null,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: _inputDecoration(hint: hint),
          validator: (v) {
            if (isRequired && (v?.isEmpty ?? true)) return 'Required';
            if (keyboardType == TextInputType.number && v != null && v.isNotEmpty) {
              if (label.contains('CGPA')) {
                final cgpa = double.tryParse(v);
                if (cgpa == null) return 'Enter valid number';
                if (cgpa < 0 || cgpa > 10) return 'CGPA should be 0-10';
              }
              if (label.contains('Year')) {
                if (v.length != 4) return 'Enter 4-digit year';
                final year = int.tryParse(v);
                if (year == null) return 'Enter valid year';
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildMobileField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: 'Mobile',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
            children: [TextSpan(text: ' *', style: TextStyle(color: Colors.red))],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _mobileController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            prefixIcon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: const Text('+91', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54, fontSize: 16)),
            ),
            hintText: 'XXXXXXXXXX',
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.purple, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          validator: (v) => (v?.isEmpty ?? true) ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildCountryMultiSelect() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: 'Country Interested In',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
            children: [TextSpan(text: ' *', style: TextStyle(color: Colors.red))],
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _showCountryMultiSelect,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedCountries.isEmpty
                        ? 'Select countries'
                        : _selectedCountries.length == 1
                            ? '${_countryFlags[_selectedCountries.first] ?? ""} ${_selectedCountries.first}'
                            : '${_selectedCountries.length} countries selected',
                    style: TextStyle(color: _selectedCountries.isEmpty ? Colors.grey : Colors.black87, fontSize: 16),
                  ),
                ),
                const Icon(Icons.arrow_drop_down, color: Colors.grey),
              ],
            ),
          ),
        ),
        if (_selectedCountries.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: _selectedCountries.map((country) {
              return Chip(
                label: Text('${_countryFlags[country] ?? ""} $country', style: const TextStyle(fontSize: 12)),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  setState(() => _selectedCountries.remove(country));
                },
                backgroundColor: Colors.purple.shade50,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    bool isRequired = false,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
            children: isRequired ? [const TextSpan(text: ' *', style: TextStyle(color: Colors.red))] : null,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.purple, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          validator: (v) => isRequired && (v == null || v.isEmpty) ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildFormRow(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 600) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children.map((child) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: child,
                ),
              );
            }).toList(),
          );
        } else {
          return Column(
            children: children.map((child) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: child,
              );
            }).toList(),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.purple, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add New Student Lead',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'STUDENT INFORMATION',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.purple, letterSpacing: 0.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    _buildFormRow([
                      _buildField(controller: _nameController, label: 'Name', hint: 'Full Name', isRequired: true),
                      _buildField(controller: _emailController, label: 'Email', hint: 'Email ID', keyboardType: TextInputType.emailAddress, isRequired: true),
                    ]),
                    const SizedBox(height: 12),
                    _buildFormRow([
                      _buildMobileField(),
                      _buildField(controller: _collegeController, label: 'College Name', hint: 'Enter college name', isRequired: true),
                    ]),
                    const SizedBox(height: 12),
                    _buildFormRow([
                      _buildDropdownField(label: 'Level of Study', value: _levelOfStudy, items: _levelOptions, isRequired: true, onChanged: (v) => setState(() => _levelOfStudy = v)),
                      _buildField(controller: _cgpaController, label: 'Current CGPA', hint: 'e.g. 8.5', keyboardType: TextInputType.number, isRequired: true),
                    ]),
                    const SizedBox(height: 12),
                    _buildFormRow([
                      _buildField(controller: _graduationYearController, label: 'Graduation Year', hint: 'e.g. 2024', keyboardType: TextInputType.number, isRequired: true),
                      _buildCountryMultiSelect(),
                    ]),
                    const SizedBox(height: 12),
                    _buildFormRow([
                      _buildDropdownField(label: 'Intake', value: _intake, items: _intakeOptions, isRequired: true, onChanged: (v) => setState(() => _intake = v)),
                      _buildDropdownField(label: 'Budget', value: _budget, items: _budgetOptions, isRequired: true, onChanged: (v) => setState(() => _budget = v)),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.purple, Colors.deepPurple],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Create Lead', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}