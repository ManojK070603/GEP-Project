import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_colors.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  bool _loading = false;
  String? _error;

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = false;
      _error = 'Registration flow not implemented yet';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: null),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r16)),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.p16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: Icon(Icons.app_registration, size: 64)),
                    const SizedBox(height: AppSizes.p12),
                    const Text(
                      'Create Account',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.p16),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSizes.p12),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                      ),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Enter valid email' : null,
                    ),
                    const SizedBox(height: AppSizes.p12),
                    TextFormField(
                      controller: _mobileController,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number',
                        prefixIcon: Icon(Icons.phone_iphone),
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(AppSizes.r12))),
                      ),
                      validator: (v) => (v == null || v.length < 10) ? 'Enter valid mobile' : null,
                    ),
                    const SizedBox(height: AppSizes.p16),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEDE7F6),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _loading
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Register', style: TextStyle(color: Color(0xFF4A148C), fontWeight: FontWeight.w700)),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSizes.p8),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
