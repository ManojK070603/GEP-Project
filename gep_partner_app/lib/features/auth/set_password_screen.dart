import 'package:flutter/material.dart';
import 'dart:async';
import '../../core/constants/app_sizes.dart';
import '../../services/auth_service.dart';

class SetPasswordScreen extends StatefulWidget {
  final String token;
  final String email;
  const SetPasswordScreen({super.key, required this.token, required this.email});

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passController = TextEditingController();
  final _confirmPassController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;
  String? _statusMessage;
  Color _statusColor = Colors.red;
  IconData _statusIcon = Icons.error_outline;
  bool _showRedirectUI = false;
  int _countdown = 5;
  Timer? _timer;

  @override
  void dispose() {
    _passController.dispose();
    _confirmPassController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startRedirectTimer() {
    setState(() {
      _showRedirectUI = true;
    });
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _statusMessage = null;
    });

    final response = await AuthService.setPassword(
      widget.token,
      _passController.text,
    );

    if (mounted) {
      setState(() {
        _loading = false;
        final msg = response["message"]?.toString().toUpperCase() ?? "";
        
        if (response["success"] == true) {
          _statusMessage = response["message"] ?? 'Password set successfully!';
          _statusColor = Colors.green;
          _statusIcon = Icons.check_circle_outline;
          _startRedirectTimer();
        } else if (msg.contains("ALREADY SET") || msg.contains("ALREADY USED")) {
          _statusMessage = response["message"] ?? "Password has already been set for this account.";
          _statusColor = Colors.orange;
          _statusIcon = Icons.info_outline;
          _startRedirectTimer();
        } else if (msg.contains("EXPIRED")) {
          _statusMessage = response["message"] ?? "This link has expired. Please request a new invite.";
          _statusColor = Colors.red;
          _statusIcon = Icons.timer_off_outlined;
        } else {
          _statusMessage = response["message"] ?? "Failed to set password. Link may be invalid or expired.";
          _statusColor = Colors.red;
          _statusIcon = Icons.error_outline;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Light background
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Header Section
                      const Text(
                        'Set Your Password',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.email,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.blueGrey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 40),

                      if (!_showRedirectUI) ...[
                        // Password Fields
                        TextFormField(
                          controller: _passController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: 'New Password',
                            hintText: 'Enter at least 6 characters',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 22),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                size: 22,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF1F5F9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: Colors.blue, width: 1.5),
                            ),
                            contentPadding: const EdgeInsets.all(18),
                          ),
                          validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters' : null,
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _confirmPassController,
                          obscureText: _obscureConfirmPassword,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: 'Confirm Password',
                            hintText: 'Repeat your password',
                            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 22),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                size: 22,
                              ),
                              onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF1F5F9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: Colors.blue, width: 1.5),
                            ),
                            contentPadding: const EdgeInsets.all(18),
                          ),
                          validator: (v) => v != _passController.text ? 'Passwords do not match' : null,
                        ),
                        const SizedBox(height: 32),

                        // Action Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade700,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            child: _loading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                  )
                                : const Text('Set Password'),
                          ),
                        ),
                      ],

                      // Status UI
                      if (_statusMessage != null) ...[
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _statusColor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              Icon(_statusIcon, color: _statusColor, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _statusMessage!,
                                  style: TextStyle(
                                    color: _statusColor.withValues(alpha: 0.9),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Redirect UI
                      if (_showRedirectUI) ...[
                        const SizedBox(height: 32),
                        Column(
                          children: [
                            Text(
                              'Redirecting to login in $_countdown seconds...',
                              style: TextStyle(
                                color: Colors.blueGrey.shade700,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 20),
                            const SizedBox(
                              height: 30,
                              width: 30,
                              child: CircularProgressIndicator(strokeWidth: 3),
                            ),
                          ],
                        ),
                      ],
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
