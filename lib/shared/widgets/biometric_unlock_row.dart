import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/auth/biometric_auth_service.dart';
import '../../core/storage/biometric_settings.dart';

/// A "Biometric Unlock" settings row — shared across every persona's
/// Profile/Settings screen. Hides itself entirely if this device has no
/// usable biometric hardware/enrollment, rather than offering a toggle that
/// can never work. Turning it on requires a successful Face ID/fingerprint
/// check first, so the setting is never left in a broken "enabled but
/// nothing is enrolled" state.
class BiometricUnlockRow extends ConsumerStatefulWidget {
  /// When true, draws its own bordered card around the row — for screens
  /// that don't already place this inside a bordered list of rows. Either
  /// way, the whole thing (border included) renders as nothing when this
  /// device has no usable biometric hardware.
  final bool bordered;
  const BiometricUnlockRow({super.key, this.bordered = false});

  @override
  ConsumerState<BiometricUnlockRow> createState() => _BiometricUnlockRowState();
}

class _BiometricUnlockRowState extends ConsumerState<BiometricUnlockRow> {
  bool? _available;

  @override
  void initState() {
    super.initState();
    ref.read(biometricAuthServiceProvider).isAvailable().then((value) {
      if (mounted) setState(() => _available = value);
    });
  }

  Future<void> _toggle(bool value) async {
    if (value) {
      final ok = await ref
          .read(biometricAuthServiceProvider)
          .authenticate('Verify to turn on biometric unlock');
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not verify. Biometric unlock was not enabled.',
              ),
            ),
          );
        }
        return;
      }
    }
    await ref.read(biometricSettingsProvider).setEnabled(value);
    ref.read(biometricEnabledProvider.notifier).state = value;
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) return const SizedBox.shrink();
    final enabled = ref.watch(biometricEnabledProvider);

    final tile = ListTile(
      title: const Text(
        'Biometric Unlock',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: const Text(
        'Use Face ID / fingerprint to open the app',
        style: TextStyle(fontSize: 12, color: kGreyColor),
      ),
      trailing: Switch(
        value: enabled,
        onChanged: _toggle,
        activeThumbColor: Theme.of(context).colorScheme.primary,
      ),
    );

    if (!widget.bordered) return tile;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: tile,
    );
  }
}
