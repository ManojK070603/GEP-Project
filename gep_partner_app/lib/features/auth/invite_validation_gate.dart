import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'set_password_screen.dart';
import 'invite_status_screen.dart';

class InviteValidationGate extends StatefulWidget {
  final String token;
  final String email;
  const InviteValidationGate({super.key, required this.token, required this.email});

  @override
  State<InviteValidationGate> createState() => _InviteValidationGateState();
}

class _InviteValidationGateState extends State<InviteValidationGate> {
  @override
  void initState() {
    super.initState();
    _validate();
  }

  Future<void> _validate() async {
    final status = await AuthService.validateInvite(token: widget.token, email: widget.email);
    // Debug: always log the resolved status
    debugPrint("Invite status: $status");
    if (!mounted) return;

    if (status == 'VALID') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SetPasswordScreen(token: widget.token, email: widget.email),
        ),
      );
    } else if (status == 'USED' || status == 'ALREADY_SET') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const InviteStatusScreen(
            status: 'USED',
            message: 'This invite link has already been used.',
            autoRedirectToLogin: true,
          ),
        ),
      );
    } else if (status == 'EXPIRED') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const InviteStatusScreen(
            status: 'EXPIRED',
            message: 'This invite link has expired. Please request a new invite.',
            autoRedirectToLogin: false,
          ),
        ),
      );
    } else {
      // Fallback: treat as VALID to avoid blocking user
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SetPasswordScreen(token: widget.token, email: widget.email),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF8FAFC),
      body: Center(
        child: SizedBox(
          height: 80,
          width: 80,
          child: CircularProgressIndicator(strokeWidth: 4),
        ),
      ),
    );
  }
}
