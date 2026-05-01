import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/app_auth_service.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _sent = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final email = _emailController.text.trim();
      final success = await AppAuthService.instance.resetPassword(email);

      if (!mounted) return;

      if (success) {
        setState(() {
          _sent = true;
          _isLoading = false;
        });
        _showSnackBar(
          '✓ Reset link sent! Check your email (including spam folder).',
          isSuccess: true,
        );
      } else {
        setState(() {
          _errorMessage = AppAuthService.instance.lastAuthErrorMessage;
          _isLoading = false;
        });
        _showSnackBar(
          _errorMessage ?? 'Failed to send reset link. Please try again.',
          isSuccess: false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An unexpected error occurred.';
        _isLoading = false;
      });
      _showSnackBar('Error: ${e.toString()}', isSuccess: false);
    }
  }

  void _showSnackBar(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isSuccess ? const Color(0xFF1F6A4F) : Colors.red,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reset Password'),
        backgroundColor: const Color(0xFF0D4A5C),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D4A5C), Color(0xFF1B6B82)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Reset your sanctuary.',
                  style: TextStyle(
                    fontSize: 42,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F221C),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Enter the email linked to your account and we will send a reset link to regain access.',
                  style: TextStyle(
                    fontSize: 18,
                    color: Color(0xFF3A4A43),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 30),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'Academic email',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.mail_outline),
                    errorText: _errorMessage,
                    errorMaxLines: 2,
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) {
                      return 'Enter your email.';
                    }
                    if (!email.contains('@') || !email.contains('.')) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF01513F),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _isLoading ? null : _submit,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text('Send Reset Link'),
                  ),
                ),
                if (_sent) ...<Widget>[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F8F5),
                      border: Border.all(
                        color: const Color(0xFF1F6A4F),
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Color(0xFF1F6A4F),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Reset link sent to ${_emailController.text}',
                                style: const TextStyle(
                                  color: Color(0xFF1F6A4F),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Check your email (including spam folder) for a link to reset your password. The link expires in 1 hour.',
                          style: TextStyle(
                            color: Color(0xFF3A4A43),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Center(
                  child: TextButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            if (_sent) {
                              // Reset state if returning after successful send
                              setState(() {
                                _sent = false;
                                _errorMessage = null;
                                _emailController.clear();
                              });
                            }
                            context.pop();
                          },
                    child: Text(
                      _sent ? 'Send another email' : 'Return to sign in',
                      style: const TextStyle(color: Color(0xFF0D4A5C)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
