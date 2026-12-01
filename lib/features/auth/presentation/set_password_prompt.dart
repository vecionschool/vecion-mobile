import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';

/// First-login "Welcome! Set Your Password" bottom sheet — shown once per
/// app session when the logged-in user's mustChangePassword flag is true
/// (a Proprietor-assigned temporary password). "Reset Password" goes to the
/// existing Change Password screen; "I'll do this later" just dismisses,
/// since this is a nudge, not a hard gate.
void showSetPasswordPrompt(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isDismissible: false,
    enableDrag: false,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: const Color(0xFFEAF2FB), shape: BoxShape.circle),
                child: Icon(Icons.lock, color: Theme.of(sheetContext).colorScheme.primary, size: 26),
              ),
              const SizedBox(height: 20),
              const Text(
                'Welcome! Set Your Password',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Since this is your first time logging in, you'll need to create a new password for your account. This helps keep your account secure.",
                textAlign: TextAlign.center,
                style: TextStyle(color: kGreyColor, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push(Routes.changePassword);
                  },
                  child: const Text('Reset Password'),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text("I'll do this later", style: TextStyle(color: kGreyColor, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
    },
  );
}
