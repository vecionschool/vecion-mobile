import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/storage/school_storage.dart';
import '../../../shared/widgets/brand_header.dart';
import '../data/auth_repository.dart';

enum _Step { request, verify, reset, success }

const _codeLength = 6;
const _codeTtlSeconds = 5 * 60;

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  _Step _step = _Step.request;

  final _emailController = TextEditingController();
  bool _requesting = false;
  String? _requestError;

  final List<String> _code = List.filled(_codeLength, '');
  final List<FocusNode> _codeFocusNodes = List.generate(_codeLength, (_) => FocusNode());
  int _secondsLeft = _codeTtlSeconds;
  Timer? _timer;
  bool _verifying = false;
  bool _resending = false;
  String? _verifyError;

  String? _resetToken;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _resetting = false;
  String? _resetError;

  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _timer?.cancel();
    for (final node in _codeFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _codeTtlSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 0) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  Future<void> _handleRequestCode() async {
    if (_emailController.text.trim().isEmpty) {
      setState(() => _requestError = 'Enter your email address');
      return;
    }
    setState(() {
      _requestError = null;
      _requesting = true;
    });
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_emailController.text.trim());
      for (var i = 0; i < _codeLength; i++) {
        _code[i] = '';
      }
      _startCountdown();
      setState(() => _step = _Step.verify);
    } catch (e) {
      setState(() => _requestError = e is ApiException ? e.message : 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  Future<void> _handleVerifyCode() async {
    final fullCode = _code.join();
    if (fullCode.length != _codeLength) {
      setState(() => _verifyError = 'Enter the full 6-digit code');
      return;
    }
    setState(() {
      _verifyError = null;
      _verifying = true;
    });
    try {
      final token = await ref
          .read(authRepositoryProvider)
          .verifyResetCode(_emailController.text.trim(), fullCode);
      _resetToken = token;
      setState(() => _step = _Step.reset);
    } catch (e) {
      setState(() => _verifyError = e is ApiException ? e.message : 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _handleResend() async {
    setState(() {
      _resending = true;
      _verifyError = null;
    });
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_emailController.text.trim());
      for (var i = 0; i < _codeLength; i++) {
        _code[i] = '';
      }
      _startCountdown();
      _codeFocusNodes.first.requestFocus();
    } catch (e) {
      setState(() => _verifyError = e is ApiException ? e.message : 'Could not resend the code.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Map<String, bool> get _passwordChecks {
    final value = _newPasswordController.text;
    return {
      'length': value.length >= 8,
      'uppercase': RegExp(r'[A-Z]').hasMatch(value),
      'numberOrSpecial': RegExp(r'[0-9\W]').hasMatch(value),
    };
  }

  Future<void> _handleResetPassword() async {
    final checks = _passwordChecks;
    if (checks.values.any((met) => !met)) {
      setState(() => _resetError = "Your password doesn't meet all the requirements yet.");
      return;
    }
    if (_newPasswordController.text != _confirmPasswordController.text) {
      setState(() => _resetError = 'Passwords do not match');
      return;
    }
    final token = _resetToken;
    if (token == null) {
      setState(() => _step = _Step.request);
      return;
    }
    setState(() {
      _resetError = null;
      _resetting = true;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(token, _newPasswordController.text);
      setState(() => _step = _Step.success);
    } catch (e) {
      setState(() => _resetError = e is ApiException ? e.message : 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  void _onCodeChanged(int index, String value) {
    final digit = value.replaceAll(RegExp(r'\D'), '');
    setState(() => _code[index] = digit.isEmpty ? '' : digit[digit.length - 1]);
    if (digit.isNotEmpty && index < _codeLength - 1) {
      _codeFocusNodes[index + 1].requestFocus();
    }
  }

  String _formatCountdown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final school = ref.watch(selectedSchoolProvider);

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            BrandHeader(school: school),
            Padding(
              padding: const EdgeInsets.all(24),
              child: _buildStep(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case _Step.request:
        return _buildRequestStep();
      case _Step.verify:
        return _buildVerifyStep();
      case _Step.reset:
        return _buildResetStep();
      case _Step.success:
        return _buildSuccessStep();
    }
  }

  Widget _buildRequestStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Reset your password', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Enter your email address to receive a verification code', style: TextStyle(color: kGreyColor)),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF1A74D8), width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.mail_outline, color: Color(0xFF1A74D8)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Email', style: TextStyle(fontWeight: FontWeight.w600)),
                          Text('Send to email', style: TextStyle(fontSize: 11, color: kGreyColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.phone_iphone, color: kGreyColor),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SMS', style: TextStyle(color: kGreyColor, fontWeight: FontWeight.w600)),
                          Text('Coming soon', style: TextStyle(fontSize: 11, color: kGreyColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Email Address', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.mail_outline)),
        ),
        if (_requestError != null) ...[
          const SizedBox(height: 12),
          Text(_requestError!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _requesting ? null : _handleRequestCode,
            child: Text(_requesting ? 'Sending…' : 'Send verification code'),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(onPressed: () => context.pop(), child: const Text('Back to Sign In')),
        ),
      ],
    );
  }

  Widget _buildVerifyStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Enter verification code', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('We sent a 6-digit code to ${_emailController.text.trim()}', style: const TextStyle(color: kGreyColor)),
        const SizedBox(height: 24),
        Row(
          children: List.generate(_codeLength, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == _codeLength - 1 ? 0 : 8),
                child: TextField(
                  focusNode: _codeFocusNodes[index],
                  onChanged: (value) => _onCodeChanged(index, value),
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(counterText: ''),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Code expires in ${_formatCountdown(_secondsLeft)}',
              style: TextStyle(color: _secondsLeft <= 30 ? Colors.red : kGreyColor, fontWeight: FontWeight.w600),
            ),
            TextButton(
              onPressed: _resending ? null : _handleResend,
              child: Text(_resending ? 'Sending…' : "Didn't receive? Resend"),
            ),
          ],
        ),
        if (_verifyError != null) ...[
          const SizedBox(height: 8),
          Text(_verifyError!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _verifying ? null : _handleVerifyCode,
            child: Text(_verifying ? 'Verifying…' : 'Verify code'),
          ),
        ),
        const SizedBox(height: 12),
        Center(child: TextButton(onPressed: () => setState(() => _step = _Step.request), child: const Text('Back'))),
      ],
    );
  }

  Widget _buildResetStep() {
    final checks = _passwordChecks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Create new password', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Your new password must be different from previously used passwords', style: TextStyle(color: kGreyColor)),
        const SizedBox(height: 24),
        const Text('New password', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _newPasswordController,
          obscureText: _obscureNew,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscureNew = !_obscureNew),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Confirm new password', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _confirmPasswordController,
          obscureText: _obscureConfirm,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _requirementRow('At least 8 characters', checks['length']!),
              _requirementRow('One uppercase letter', checks['uppercase']!),
              _requirementRow('One number or special character', checks['numberOrSpecial']!),
            ],
          ),
        ),
        if (_resetError != null) ...[
          const SizedBox(height: 12),
          Text(_resetError!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _resetting ? null : _handleResetPassword,
            child: Text(_resetting ? 'Resetting…' : 'Reset password'),
          ),
        ),
      ],
    );
  }

  Widget _requirementRow(String label, bool met) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(Icons.check, size: 16, color: met ? Colors.green : Colors.grey.shade400),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: met ? Colors.green.shade700 : kGreyColor, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildSuccessStep() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(color: Color(0xFFECFDF5), shape: BoxShape.circle),
          child: const Icon(Icons.check_circle_outline, color: Colors.green, size: 40),
        ),
        const SizedBox(height: 20),
        const Text('Password reset successful', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'Your password has been successfully reset. You can now sign in with your new password.',
          textAlign: TextAlign.center,
          style: TextStyle(color: kGreyColor),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => context.pop(),
            child: const Text('Back to Sign In'),
          ),
        ),
      ],
    );
  }
}
