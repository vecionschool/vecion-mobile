import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../data/auth_controller.dart';

/// Shown whenever [accountSuspendedProvider] is true — the router's redirect
/// logic forces every route here until a request succeeds again (e.g. the
/// school gets reactivated) automatically clears the flag.
class AccountSuspendedScreen extends ConsumerWidget {
  const AccountSuspendedScreen({super.key});

  Future<void> _logOut(WidgetRef ref) async {
    // Clearing the flag first is what actually lets the router leave this
    // screen — logout() alone wouldn't, since the suspended check runs
    // before the "no user" check. If the school really is still suspended,
    // the next login attempt just bounces straight back here.
    ref.read(accountSuspendedProvider.notifier).state = false;
    await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  Icons.block,
                  color: Colors.white,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Account Suspended',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "This school's account is currently suspended. If you believe "
                "this is a mistake, please reach out to your school's "
                "administrator or the Vecion support team.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 32),
              TextButton(
                onPressed: () => _logOut(ref),
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
                child: const Text('Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
