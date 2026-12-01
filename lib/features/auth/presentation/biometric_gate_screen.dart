import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/biometric_auth_service.dart';
import '../../../core/storage/biometric_settings.dart';
import '../data/auth_controller.dart';

/// Shown on cold start (and whenever the app resumes from the background)
/// when a session is already saved and biometric unlock is turned on — the
/// router's redirect logic routes here instead of straight to the user's
/// persona home until [appUnlockedProvider] flips true.
class BiometricGateScreen extends ConsumerStatefulWidget {
  const BiometricGateScreen({super.key});

  @override
  ConsumerState<BiometricGateScreen> createState() =>
      _BiometricGateScreenState();
}

class _BiometricGateScreenState extends ConsumerState<BiometricGateScreen> {
  bool _authenticating = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _attempt());
  }

  Future<void> _attempt() async {
    if (_authenticating) return;
    setState(() {
      _authenticating = true;
      _failed = false;
    });
    final ok = await ref
        .read(biometricAuthServiceProvider)
        .authenticate('Unlock Vecion to continue');
    if (!mounted) return;
    if (ok) {
      ref.read(appUnlockedProvider.notifier).state = true;
    } else {
      setState(() {
        _authenticating = false;
        _failed = true;
      });
    }
  }

  Future<void> _usePasswordInstead() async {
    await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.fingerprint,
                  color: Colors.white,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Unlock Vecion',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _authenticating
                    ? 'Waiting for Face ID / fingerprint…'
                    : (_failed
                          ? "Couldn't verify — try again."
                          : 'Verify to continue'),
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 32),
              if (!_authenticating)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: _attempt,
                  child: const Text('Try Again'),
                ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _usePasswordInstead,
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
                child: const Text('Use Password Instead'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
