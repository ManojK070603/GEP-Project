import 'package:flutter/material.dart';
import '../core/network/token_storage.dart';
import '../services/auth_service.dart';
import 'onboarding/onboarding_personal.dart';
import 'onboarding/onboarding_docs.dart';
import 'onboarding/onboarding_otp.dart';
import 'onboarding/pending_screen.dart';
import 'onboarding/rejected_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final token = await TokenStorage.getAccessToken();
    if (!mounted) return;

    if (token == null) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    try {
      final user = await AuthService.getMe();
      if (!mounted) return;

      if (user == null) {
        Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      // Check is_superuser FIRST to route admins directly to dashboard
      final isSuperuser = user['is_superuser'] == true;
      final role = user['role']?.toString() ?? '';

      if (isSuperuser || role.toUpperCase() == 'ADMIN') {
        // ADMIN USER: Direct to dashboard, bypass all onboarding
        Navigator.pushReplacementNamed(context, '/main');
        return;
      }

      // GEP PARTNER: Check onboarding status and route accordingly
      final onboardingStatus = user['onboarding_status']?.toString() ?? 'NOT_STARTED';
      final kycStatus = user['kyc_status']?.toString() ?? 'NOT_SUBMITTED';

      switch (onboardingStatus) {
        case 'APPROVED':
          Navigator.pushReplacementNamed(context, '/main');
          break;
        case 'KYC_PENDING':
          Navigator.pushReplacementNamed(context, '/main'); // Open dashboard but restricted
          break;
        case 'REJECTED':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const RejectedScreen()),
          );
          break;
        case 'DOCS_PENDING':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingDocsScreen()),
          );
          break;
        case 'OTP_PENDING':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingOtpScreen()),
          );
          break;
        case 'TERMS_PENDING':
          Navigator.pushReplacementNamed(context, '/main'); // Terms pending means KYC under review
          break;
        case 'NOT_STARTED':
        default:
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingPersonalScreen()),
          );
          break;
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F7),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  )
                ],
              ),
              padding: const EdgeInsets.all(24),
              child: Image.asset('assets/images/GEP.png', fit: BoxFit.contain),
            ),
            const SizedBox(height: 32),
            const Text(
              'Global Minds India',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Partner Portal',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 48),
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E35B1)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
