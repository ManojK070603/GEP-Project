import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';

class InviteStatusScreen extends StatefulWidget {
  final String status;
  final String message;
  final bool autoRedirectToLogin;

  const InviteStatusScreen({
    super.key,
    required this.status,
    required this.message,
    this.autoRedirectToLogin = false,
  });

  @override
  State<InviteStatusScreen> createState() => _InviteStatusScreenState();
}

class _InviteStatusScreenState extends State<InviteStatusScreen> {
  Timer? _timer;
  int _countdown = 5;

  @override
  void initState() {
    super.initState();
    if (widget.autoRedirectToLogin) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_countdown == 0) {
          timer.cancel();
          if (mounted) {
            Navigator.pushReplacementNamed(context, '/login');
          }
        } else {
          setState(() {
            _countdown--;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (widget.status) {
      case 'VALID':
        color = Colors.green;
        icon = Icons.check_circle_outline;
        break;
      case 'ALREADY_SET':
      case 'ALREADY_USED':
        color = Colors.orange;
        icon = Icons.info_outline;
        break;
      case 'EXPIRED':
      default:
        color = Colors.red;
        icon = Icons.error_outline;
        break;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.p24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Card(
              color: Colors.white,
              elevation: 4,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(icon, color: color, size: 56),
                    const SizedBox(height: AppSizes.p12),
                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSizes.p12),
                    if (widget.autoRedirectToLogin)
                      Text(
                        'Redirecting to login in $_countdown s',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    if (!widget.autoRedirectToLogin)
                      FilledButton(
                        onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                        child: const Text('Back to Login'),
                      ),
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

