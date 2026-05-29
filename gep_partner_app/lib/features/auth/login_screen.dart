import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../screens/onboarding/onboarding_terms.dart';
import '../../screens/onboarding/onboarding_otp.dart';
import '../../screens/onboarding/onboarding_docs.dart';
import '../../screens/onboarding/onboarding_personal.dart';
import '../../screens/onboarding/rejected_documents_screen.dart';
import '../../screens/onboarding/pending_approval_screen.dart';
import '../../screens/onboarding/onboarding_flow.dart';
import '../../core/network/token_storage.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _loading = false;
  String? _error;
  bool _obscure = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final (success, msg, firstTime, kycStatus, user) = await AuthService.login(
      email: _userController.text.trim(),
      password: _passController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      if (firstTime) {
        Navigator.pushReplacementNamed(context, '/onboarding');
        return;
      }

      final role = user?["role"]?.toString();
      if (role == "admin") {
        Navigator.pushReplacementNamed(context, '/main');
        return;
      }

      final kycStatusStr = user?["kyc_status"]?.toString() ?? 'NOT_SUBMITTED';
      final hasRejected = user?["has_rejected_documents"] == true;
      final rejectedDocs = user?["rejected_documents"] as List<dynamic>? ?? [];
      final hasEnteredDashboard = user?["has_entered_dashboard"] == true;
      final onboardingStatus = user?["onboarding_status"]?.toString() ?? 'NOT_STARTED';

      if (kycStatusStr == "APPROVED") {
        Navigator.pushReplacementNamed(context, '/main');
      } else if (hasRejected) {
        Navigator.pushReplacementNamed(context, '/main');
      } else if (kycStatusStr == "UNDER_REVIEW") {
        Navigator.pushReplacementNamed(context, '/main');
      } else if (onboardingStatus == "NOT_STARTED" || onboardingStatus == "DETAILS_COMPLETED" || 
                 onboardingStatus == "DOCS_UPLOADED" || onboardingStatus == "OTP_VERIFIED") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingFlow()),
        );
      } else {
        Navigator.pushReplacementNamed(context, '/main');
      }
    } else {
      setState(() {
        _error = msg;
      });
    }
    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: 140,
                          height: 60,
                          child: Image.asset('assets/images/GEP.png', fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox()),
                        ),
                      ),
                      const SizedBox(height: AppSizes.p12),
                      const Text(
                        'Welcome Back',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: AppSizes.p16),
                      TextFormField(
                        controller: _userController,
                        cursorColor: Colors.purple,
                        decoration: InputDecoration(
                          labelText: 'Email Address',
                          labelStyle: const TextStyle(color: Colors.purple),
                          prefixIcon: const Icon(Icons.mail_outline),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.black26),
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                          ),
                          enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.black26),
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Colors.purple, width: 2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: AppSizes.p12),
                      TextFormField(
                        controller: _passController,
                        obscureText: _obscure,
                        cursorColor: Colors.purple,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          labelStyle: const TextStyle(color: Colors.purple),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.black26),
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                          ),
                          enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.black26),
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Colors.purple, width: 2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSizes.p16),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _loading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: _loading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
