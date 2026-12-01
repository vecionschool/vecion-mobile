import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';

class MyInfoScreen extends ConsumerWidget {
  const MyInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);
    final editRequests = ref.watch(myEditRequestsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'My Info'),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myProfileProvider),
            fallbackMessage: 'Could not load your info.',
          ),
        ),
        data: (p) {
          final hasPending = editRequests.maybeWhen(
            data: (list) => list.any((r) => r.status == 'pending'),
            orElse: () => false,
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _InfoCard(
                title: 'Personal Information',
                rows: [
                  ('Full Name', p.fullName),
                  ('Email', p.email),
                  ('Phone', p.phone ?? '—'),
                  ('Staff ID', p.staffId),
                  ('Assigned Classes', p.assignedClassNames.isEmpty ? '—' : p.assignedClassNames.join(', ')),
                  ('Date Joined', _formatDate(p.dateJoined)),
                ],
              ),
              const SizedBox(height: 16),
              _InfoCard(
                title: 'Academic Information',
                rows: [
                  ('Department', p.department ?? '—'),
                  ('Subjects Taught', p.subjectsTaught.isEmpty ? '—' : p.subjectsTaught.join(', ')),
                  ('Qualification', p.qualification ?? '—'),
                  ('Years of Experience', p.yearsOfExperience != null ? '${p.yearsOfExperience} Years' : '—'),
                  ('Employment Type', p.employmentTypeLabel),
                ],
              ),
              const SizedBox(height: 16),
              _InfoCard(
                title: 'Personal & Emergency Details',
                rows: [
                  ('Gender', p.gender ?? '—'),
                  ('Date of Birth', _formatDate(p.dateOfBirth)),
                  ('Home Address', p.homeAddress ?? '—'),
                  ('Emergency Contact', p.emergencyContactName ?? '—'),
                  ('Emergency Phone', p.emergencyContactPhone ?? '—'),
                  ('Relationship', p.emergencyContactRelationship ?? '—'),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _openPersonalDetailsSheet(context, ref, p),
                  child: const Text('Edit Personal & Emergency Details'),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: hasPending ? null : () => _openEditSheet(context, ref, p.phone),
                  child: Text(hasPending ? 'Edit Info (Requested)' : 'Edit Info'),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Phone number changes must be approved by Administration.',
                  style: TextStyle(color: kGreyColor, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return '—';
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return '—';
    return DateFormat('d MMMM yyyy').format(parsed);
  }

  Future<void> _openEditSheet(BuildContext context, WidgetRef ref, String? currentPhone) async {
    final controller = TextEditingController(text: currentPhone ?? '');
    bool submitting = false;
    String? error;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Request Phone Number Change', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: submitting
                          ? null
                          : () async {
                              final phone = controller.text.trim();
                              if (phone.isEmpty) {
                                setSheetState(() => error = 'Phone number is required.');
                                return;
                              }
                              setSheetState(() {
                                submitting = true;
                                error = null;
                              });
                              try {
                                await ref.read(profileRepositoryProvider).requestProfileEdit(phone);
                                ref.invalidate(myEditRequestsProvider);
                                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                              } catch (_) {
                                setSheetState(() {
                                  submitting = false;
                                  error = 'Could not submit this request. Please try again.';
                                });
                              }
                            },
                      child: submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Submit Request'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openPersonalDetailsSheet(BuildContext context, WidgetRef ref, MyStaffProfile p) async {
    String? gender = p.gender;
    final dobController = TextEditingController(text: p.dateOfBirth ?? '');
    final addressController = TextEditingController(text: p.homeAddress ?? '');
    final contactNameController = TextEditingController(text: p.emergencyContactName ?? '');
    final contactPhoneController = TextEditingController(text: p.emergencyContactPhone ?? '');
    final contactRelController = TextEditingController(text: p.emergencyContactRelationship ?? '');
    bool submitting = false;
    String? error;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Personal & Emergency Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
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
                      controller: dobController,
                      decoration: const InputDecoration(labelText: 'Date of Birth', hintText: 'YYYY-MM-DD'),
                      readOnly: true,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: sheetContext,
                          initialDate: DateTime.tryParse(dobController.text) ?? DateTime(1990),
                          firstDate: DateTime(1950),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          dobController.text = picked.toIso8601String().substring(0, 10);
                          setSheetState(() {});
                        }
                      },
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
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contactRelController,
                      decoration: const InputDecoration(labelText: 'Relationship', hintText: 'e.g. Spouse'),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                setSheetState(() {
                                  submitting = true;
                                  error = null;
                                });
                                try {
                                  await ref.read(profileRepositoryProvider).updateMyProfile(
                                        gender: gender,
                                        dateOfBirth: dobController.text.trim().isEmpty ? null : dobController.text.trim(),
                                        homeAddress: addressController.text.trim(),
                                        emergencyContactName: contactNameController.text.trim(),
                                        emergencyContactPhone: contactPhoneController.text.trim(),
                                        emergencyContactRelationship: contactRelController.text.trim(),
                                      );
                                  ref.invalidate(myProfileProvider);
                                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                                } catch (_) {
                                  setSheetState(() {
                                    submitting = false;
                                    error = 'Could not save these details. Please try again.';
                                  });
                                }
                              },
                        child: submitting
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;

  const _InfoCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(rows[i].$1, style: const TextStyle(color: kGreyColor)),
                Flexible(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (i != rows.length - 1) const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
          ],
        ],
      ),
    );
  }
}
