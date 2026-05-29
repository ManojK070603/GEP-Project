import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';

class ProfileSettingsPage extends StatefulWidget {
  const ProfileSettingsPage({super.key});

  @override
  State<ProfileSettingsPage> createState() => _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends State<ProfileSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _cityCode = TextEditingController();
  final _qualification = TextEditingController();
  final _dob = TextEditingController();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;

  
  final _address = TextEditingController();
  final _postal = TextEditingController();
  String? _userId;
  bool _saving = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _cityCode.dispose();
    _qualification.dispose();
    _dob.dispose();
    _address.dispose();
    _postal.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final response = await ProfileService.getProfileDetails();
    if (response['success'] == true && response['data'] != null) {
      final details = response['data'] as Map<String, dynamic>;
      setState(() {
        _userId = details['id']?.toString();
        _firstName.text = (details['first_name'] ?? '').toString();
        _lastName.text = (details['last_name'] ?? '').toString();
        _email.text = (details['email'] ?? '').toString();
        _phone.text = (details['phone_number'] ?? '').toString();
        _address.text = (details['address'] ?? '').toString();
        _cityCode.text = (details['city_code'] ?? '').toString();
        _postal.text = (details['pincode'] ?? '').toString();
        _dob.text = (details['date_of_birth'] ?? '').toString();
        _qualification.text = (details['highest_qualification'] ?? '').toString();
      });
    } else {
      final me = await AuthService.currentUser();
      if (me != null) {
        setState(() {
          _userId = me['id']?.toString();
          _firstName.text = (me['first_name'] ?? '').toString();
          _lastName.text = (me['last_name'] ?? '').toString();
          _email.text = (me['email'] ?? '').toString();
        });
      }
    }
  }

  Future<void> _save() async {
    if (_userId == null) return;
    setState(() => _saving = true);
    try {
      final okUser = await ProfileService.updateUser(
        userId: _userId!,
        firstName: _firstName.text.trim().isEmpty ? null : _firstName.text.trim(),
        lastName: _lastName.text.trim().isEmpty ? null : _lastName.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
      );
      final okDetails = await ProfileService.savePersonalInfo(
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        cityCode: _cityCode.text.trim(),
        pincode: _postal.text.trim(),
        dob: _dob.text.trim(),
        qualification: _qualification.text.trim(),
      );
      if (!mounted) return;
      if (okUser || okDetails) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No changes saved')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    if (_currentPassword.text.isEmpty || _newPassword.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter current and new password')));
      return;
    }
    final newPassword = _newPassword.text;
    if (newPassword.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 8 characters')));
      return;
    }
    final hasUppercase = newPassword.contains(RegExp(r'[A-Z]'));
    if (!hasUppercase) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must contain at least one uppercase letter')));
      return;
    }
    if (_newPassword.text != _confirmPassword.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return;
    }
    final ok = await ProfileService.changePassword(
      currentPassword: _currentPassword.text,
      newPassword: _newPassword.text,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed')));
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to change password')));
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Color(0xFF7B1FA2)),
        title: const Text('Profile Settings', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile information card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.05), blurRadius: 6, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [const Icon(Icons.camera_alt_outlined), const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFF512DA8)]),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Color.fromRGBO(0,0,0,0.12), blurRadius: 12, offset: const Offset(0,4))],
                            ),
                            child: const Text('Upload Photo', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      const Text('JPG, GIF or PNG. Max size 800K', style: TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 16),
                      TextFormField(controller: _firstName, decoration: InputDecoration(labelText: 'First Name', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _lastName, decoration: InputDecoration(labelText: 'Last Name', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _email, decoration: InputDecoration(labelText: 'Email', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'Phone Number', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _qualification, decoration: InputDecoration(labelText: 'Highest Qualification', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _dob, keyboardType: TextInputType.datetime, decoration: InputDecoration(labelText: 'Date of Birth (YYYY-MM-DD)', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Address Information
                const Text('Address Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.05), blurRadius: 6, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    children: [
                      TextFormField(controller: _address, decoration: InputDecoration(labelText: 'Address', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 14),
                      TextFormField(controller: _cityCode, decoration: InputDecoration(labelText: 'City Code', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                      const SizedBox(height: 14),
                      // City/state/country dropdowns removed for backend alignment; use City Code instead
                      const SizedBox(height: 14),
                      TextFormField(controller: _postal, decoration: InputDecoration(labelText: 'Postal Code', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7B1FA2), width: 2)))),
                    ],
                  ),
                ),

                const SizedBox(height: 22),
                const Text('Change Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.05), blurRadius: 6, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _currentPassword,
                        decoration: InputDecoration(
                          labelText: 'Current Password',
                          border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)),
                          focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF7B1FA2), width: 2)),
                          suffixIcon: IconButton(
                            icon: Icon(_showCurrentPassword ? Icons.visibility_off : Icons.visibility),
                            onPressed: () {
                              setState(() {
                                _showCurrentPassword = !_showCurrentPassword;
                              });
                            },
                          ),
                        ),
                        obscureText: !_showCurrentPassword,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _newPassword,
                        decoration: InputDecoration(
                          labelText: 'New Password',
                          helperText: 'Min 8 chars, at least 1 uppercase letter',
                          border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)),
                          focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF7B1FA2), width: 2)),
                          suffixIcon: IconButton(
                            icon: Icon(_showNewPassword ? Icons.visibility_off : Icons.visibility),
                            onPressed: () {
                              setState(() {
                                _showNewPassword = !_showNewPassword;
                              });
                            },
                          ),
                        ),
                        obscureText: !_showNewPassword,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmPassword,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400)),
                          focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF7B1FA2), width: 2)),
                          suffixIcon: IconButton(
                            icon: Icon(_showConfirmPassword ? Icons.visibility_off : Icons.visibility),
                            onPressed: () {
                              setState(() {
                                _showConfirmPassword = !_showConfirmPassword;
                              });
                            },
                          ),
                        ),
                        obscureText: !_showConfirmPassword,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _changePassword,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7B1FA2),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          child: const Text('Change Password'),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF7B1FA2)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          foregroundColor: const Color(0xFF7B1FA2),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : () { if (_formKey.currentState?.validate() ?? true) _save(); },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7B1FA2),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: _saving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
