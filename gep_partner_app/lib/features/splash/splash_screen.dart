import 'package:flutter/material.dart';
import '../../core/network/token_storage.dart';
import '../../services/auth_service.dart';
import '../../screens/onboarding/onboarding_flow.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToOnboarding();
  }

  Future<void> _navigateToOnboarding() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final token = await TokenStorage.getAccessToken();
    if (token != null) {
      final user = await AuthService.getMe();
      if (!mounted) return;
      if (user != null) {
        if (user['kyc_status'] != 'APPROVED') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingFlow()),
          );
        } else {
          Navigator.pushReplacementNamed(context, '/main');
        }
        return;
      }
    }
    
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/onboarding');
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
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(0, 6),
                  )
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Image.asset('assets/images/GEP.png', fit: BoxFit.contain),
            ),
            const SizedBox(height: 24),
            const Text(
              'GEP Partner App',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            const Text(
              'Loading...',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF5E35B1).withAlpha((0.8 * 255).round())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
