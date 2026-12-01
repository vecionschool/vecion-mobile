import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/confirm_logout.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);

    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: AppTab.profile),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('My Profile'),
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myProfileProvider),
            fallbackMessage: 'Could not load your profile.',
          ),
        ),
        data: (p) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (p.assignedClassNames.isNotEmpty)
                        p.assignedClassNames.join(', '),
                      if (p.designation != null) p.designation!,
                    ].join(' · '),
                    style: const TextStyle(color: kGreyColor),
                  ),

                  const SizedBox(height: 12),
                  Row(
                    children: [
                      StatusBadge(
                        label: 'Staff ID: ${p.staffId}',
                        tone: BadgeTone.info,
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: p.statusLabel,
                        tone: p.status == 'active'
                            ? BadgeTone.success
                            : BadgeTone.neutral,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: 'Leave',
                    value: '${p.leaveBalance} Days Left',
                    actionLabel: 'View',
                    onTap: () => context.push(Routes.leave),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    label: 'Reports',
                    value: 'Class Report',
                    actionLabel: 'Download',
                    onTap: () => context.push(Routes.downloadReports),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Account Settings',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _SettingsRow(
                    label: 'My Info',
                    onTap: () => context.push(Routes.myInfo),
                  ),
                  const Divider(height: 1),
                  _SettingsRow(
                    label: 'Leave Requests',
                    onTap: () => context.push(Routes.leave),
                  ),
                  const Divider(height: 1),
                  _SettingsRow(
                    label: 'Download Reports',
                    onTap: () => context.push(Routes.downloadReports),
                  ),
                  const Divider(height: 1),
                  _SettingsRow(
                    label: 'Gallery',
                    onTap: () => context.push(Routes.gallery),
                  ),
                  const Divider(height: 1),
                  _SettingsRow(
                    label: 'Settings',
                    onTap: () => context.push(Routes.settings),
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => confirmLogout(context, ref),
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Log Out',
                  style: TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final String actionLabel;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: kGreyColor, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: onTap,
            child: Text(
              actionLabel,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isLast;

  const _SettingsRow({
    required this.label,
    required this.onTap,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right, color: kGreyColor),
      onTap: onTap,
      shape: isLast
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            )
          : null,
    );
  }
}
