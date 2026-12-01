import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/parent_bottom_nav.dart';
import '../../../../shared/widgets/biometric_unlock_row.dart';
import '../../../../shared/widgets/confirm_logout.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../home/data/parent_home_models.dart';
import '../../home/data/parent_home_repository.dart';
import '../../shared/parent_section_header.dart';
import '../../shared/parent_top_bar.dart';
import '../data/parent_profile_models.dart';
import '../data/parent_profile_repository.dart';

class ParentProfileScreen extends ConsumerWidget {
  const ParentProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myParentProfileProvider);
    final children = ref.watch(myChildrenProvider);

    return Scaffold(
      // Profile is reached via the top-bar avatar now, not its own bottom-nav
      // tab — Home is the nearest "back to the primary tabs" anchor to highlight.
      bottomNavigationBar: const ParentBottomNav(current: ParentTab.home),
      body: SafeArea(
        child: Column(
          children: [
            const ParentTopBar(),
            const ParentSectionHeader(title: 'My Profile'),
            Expanded(
              child: profile.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                  child: ErrorStateView(
                    error: error,
                    onRetry: () => ref.invalidate(myParentProfileProvider),
                    fallbackMessage: 'Could not load your profile.',
                  ),
                ),
                data: (p) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: kDarkCardColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.white24,
                            child: Text(
                              p.firstName.isNotEmpty
                                  ? p.firstName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.fullName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  p.email,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                if (p.phone != null)
                                  Text(
                                    p.phone!,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    children.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (list) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Children (${list.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...list.map((c) => _ChildTile(child: c)),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary.withValues(
                                  alpha: 0.4,
                                ),
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '+ Add another child (coming soon)',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Account & Contact',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          _ContactRow(
                            icon: Icons.person_outline,
                            label: 'Full Name',
                            value: p.fullName,
                          ),
                          const Divider(height: 20),
                          _ContactRow(
                            icon: Icons.email_outlined,
                            label: 'Email',
                            value: p.email,
                          ),
                          const Divider(height: 20),
                          _ContactRow(
                            icon: Icons.phone_outlined,
                            label: 'Primary Phone',
                            value: p.phone ?? 'Not set',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _showEditContactSheet(context, ref, p),
                        child: const Text('Edit Contact Info'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Personal & Emergency Details',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          _ContactRow(
                            icon: Icons.wc_outlined,
                            label: 'Gender',
                            value: p.gender ?? 'Not set',
                          ),
                          const Divider(height: 20),
                          _ContactRow(
                            icon: Icons.work_outline,
                            label: 'Occupation',
                            value: p.occupation ?? 'Not set',
                          ),
                          const Divider(height: 20),
                          _ContactRow(
                            icon: Icons.home_outlined,
                            label: 'Home Address',
                            value: p.homeAddress ?? 'Not set',
                          ),
                          const Divider(height: 20),
                          _ContactRow(
                            icon: Icons.contact_emergency_outlined,
                            label: 'Emergency Contact',
                            value: p.emergencyContactName ?? 'Not set',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _showEditPersonalDetailsSheet(context, ref, p),
                        child: const Text('Edit Personal & Emergency Details'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Account',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(
                              Icons.lock_outline,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            title: const Text('Change Password'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(Routes.changePassword),
                          ),
                          const Divider(height: 1),
                          const BiometricUnlockRow(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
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
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditContactSheet(
    BuildContext context,
    WidgetRef ref,
    ParentProfile p,
  ) async {
    final firstNameController = TextEditingController(text: p.firstName);
    final lastNameController = TextEditingController(text: p.lastName);
    final phoneController = TextEditingController(text: p.phone ?? '');
    var saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Contact Info',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: firstNameController,
                decoration: const InputDecoration(labelText: 'First Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: lastNameController,
                decoration: const InputDecoration(labelText: 'Last Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Primary Phone'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ref
                                .read(parentProfileRepositoryProvider)
                                .updateMyContactInfo(
                                  firstName: firstNameController.text.trim(),
                                  lastName: lastNameController.text.trim(),
                                  phone: phoneController.text.trim().isEmpty
                                      ? null
                                      : phoneController.text.trim(),
                                );
                            ref.invalidate(myParentProfileProvider);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          } catch (_) {
                            setSheetState(() => saving = false);
                            if (sheetContext.mounted) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not save your changes. Please try again.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditPersonalDetailsSheet(
    BuildContext context,
    WidgetRef ref,
    ParentProfile p,
  ) async {
    String? gender = p.gender;
    String notificationPreference = p.notificationPreference ?? 'all';
    final occupationController = TextEditingController(text: p.occupation ?? '');
    final addressController = TextEditingController(text: p.homeAddress ?? '');
    final contactNameController = TextEditingController(text: p.emergencyContactName ?? '');
    final contactPhoneController = TextEditingController(text: p.emergencyContactPhone ?? '');
    final contactRelController = TextEditingController(text: p.emergencyContactRelationship ?? '');
    var saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personal & Emergency Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: gender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: const [
                    DropdownMenuItem(value: 'male', child: Text('Male')),
                    DropdownMenuItem(value: 'female', child: Text('Female')),
                  ],
                  onChanged: (value) => setSheetState(() => gender = value),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: occupationController,
                  decoration: const InputDecoration(labelText: 'Occupation'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Home Address'),
                ),
                const SizedBox(height: 16),
                const Text('Emergency Contact', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: contactNameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contactPhoneController,
                  decoration: const InputDecoration(labelText: 'Phone'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contactRelController,
                  decoration: const InputDecoration(labelText: 'Relationship', hintText: 'e.g. Sibling'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: notificationPreference,
                  decoration: const InputDecoration(labelText: 'Notification Preference'),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Notifications')),
                    DropdownMenuItem(value: 'important_only', child: Text('Important Only')),
                    DropdownMenuItem(value: 'none', child: Text('None')),
                  ],
                  onChanged: (value) => setSheetState(() => notificationPreference = value ?? 'all'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setSheetState(() => saving = true);
                            try {
                              await ref
                                  .read(parentProfileRepositoryProvider)
                                  .updateMyProfile(
                                    gender: gender,
                                    occupation: occupationController.text.trim(),
                                    homeAddress: addressController.text.trim(),
                                    emergencyContactName: contactNameController.text.trim(),
                                    emergencyContactPhone: contactPhoneController.text.trim(),
                                    emergencyContactRelationship: contactRelController.text.trim(),
                                    notificationPreference: notificationPreference,
                                  );
                              ref.invalidate(myParentProfileProvider);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            } catch (_) {
                              setSheetState(() => saving = false);
                              if (sheetContext.mounted) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not save your changes. Please try again.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Changes'),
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

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: kGreyColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: kGreyColor, fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChildTile extends StatelessWidget {
  final ParentChild child;
  const _ChildTile({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFEAF2FB),
            child: Text(
              child.firstName.isNotEmpty
                  ? child.firstName[0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${child.className ?? 'No class assigned'} · ${child.admissionNumber}',
                  style: const TextStyle(color: kGreyColor, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: (child.status == 'active' ? kSuccessColor : kGreyColor).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              child.statusLabel,
              style: TextStyle(
                color: child.status == 'active' ? kSuccessColor : kGreyColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
