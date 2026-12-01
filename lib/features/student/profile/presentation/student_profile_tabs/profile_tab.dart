import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/biometric_unlock_row.dart';
import '../../../../../shared/widgets/confirm_logout.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/student_profile_models.dart';
import '../../data/student_profile_repository.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myStudentProfileProvider);

    return profile.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myStudentProfileProvider),
          fallbackMessage: 'Could not load your profile.',
        ),
      ),
      data: (p) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.fullName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  p.admissionNumber,
                  style: const TextStyle(color: kGreyColor),
                ),
                const SizedBox(height: 10),
                if (p.className != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2FB),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      p.className!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _IdCard(profile: p),
          const SizedBox(height: 16),
          _InfoCard(
            title: 'Personal Information',
            rows: [
              ('Date of Birth', p.dateOfBirth ?? '—'),
              ('Gender', p.gender ?? '—'),
              ('Nationality', p.nationality ?? '—'),
              ('Blood Group', p.bloodGroup ?? '—'),
            ],
          ),
          const SizedBox(height: 16),
          _InfoCard(
            title: 'Academic Information',
            rows: [
              ('Class', p.className ?? '—'),
              if (p.house != null) ('House', p.house!),
              ('Term', p.academicSession),
            ],
          ),
          if (p.clubs.isNotEmpty) ...[
            const SizedBox(height: 16),
            _InfoCard(
              title: 'My Clubs',
              rows: p.clubs.asMap().entries.map((e) => ('Club ${e.key + 1}', e.value)).toList(),
            ),
          ],
          if (p.parents.isNotEmpty) ...[
            const SizedBox(height: 16),
            _InfoCard(
              title: 'Parent/Guardian',
              rows: p.parents
                  .map((parent) => (parent.relationship, parent.name))
                  .toList(),
            ),
          ],
          const SizedBox(height: 16),
          _InfoCard(
            title: 'Contact & Emergency Details',
            rows: [
              ('Phone', p.phone ?? '—'),
              ('Home Address', p.homeAddress ?? '—'),
              ('State of Origin', p.stateOfOrigin ?? '—'),
              ('LGA', p.lga ?? '—'),
              ('Genotype', p.genotype ?? '—'),
              ('Allergies', p.allergies ?? '—'),
              ('Emergency Contact', p.emergencyContactName ?? '—'),
              ('Emergency Phone', p.emergencyContactPhone ?? '—'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _showEditContactDetailsSheet(context, ref, p),
              child: const Text('Edit Contact & Emergency Details'),
            ),
          ),
          const SizedBox(height: 16),
          const BiometricUnlockRow(bordered: true),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => confirmLogout(context, ref),
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text('Log Out', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditContactDetailsSheet(BuildContext context, WidgetRef ref, MyStudentProfile p) async {
    final phoneController = TextEditingController(text: p.phone ?? '');
    final addressController = TextEditingController(text: p.homeAddress ?? '');
    final stateController = TextEditingController(text: p.stateOfOrigin ?? '');
    final lgaController = TextEditingController(text: p.lga ?? '');
    final genotypeController = TextEditingController(text: p.genotype ?? '');
    final medicalController = TextEditingController(text: p.medicalConditions ?? '');
    final allergiesController = TextEditingController(text: p.allergies ?? '');
    final specialNeedsController = TextEditingController(text: p.specialNeeds ?? '');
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
                  'Contact & Emergency Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Home Address'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stateController,
                        decoration: const InputDecoration(labelText: 'State of Origin'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: lgaController,
                        decoration: const InputDecoration(labelText: 'LGA'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Medical Information', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: genotypeController,
                  decoration: const InputDecoration(labelText: 'Genotype', hintText: 'e.g. AA'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: allergiesController,
                  decoration: const InputDecoration(labelText: 'Allergies'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: medicalController,
                  decoration: const InputDecoration(labelText: 'Medical Conditions'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: specialNeedsController,
                  decoration: const InputDecoration(labelText: 'Special Medical/Health Needs'),
                  maxLines: 2,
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
                  decoration: const InputDecoration(labelText: 'Relationship', hintText: 'e.g. Mother'),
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
                              await ref.read(studentProfileRepositoryProvider).updateMyProfile(
                                    phone: phoneController.text.trim(),
                                    homeAddress: addressController.text.trim(),
                                    stateOfOrigin: stateController.text.trim(),
                                    lga: lgaController.text.trim(),
                                    genotype: genotypeController.text.trim(),
                                    medicalConditions: medicalController.text.trim(),
                                    allergies: allergiesController.text.trim(),
                                    specialNeeds: specialNeedsController.text.trim(),
                                    emergencyContactName: contactNameController.text.trim(),
                                    emergencyContactPhone: contactPhoneController.text.trim(),
                                    emergencyContactRelationship: contactRelController.text.trim(),
                                  );
                              ref.invalidate(myStudentProfileProvider);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            } catch (_) {
                              setSheetState(() => saving = false);
                              if (sheetContext.mounted) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text('Could not save your changes. Please try again.'),
                                  ),
                                );
                              }
                            }
                          },
                    child: saving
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
        ),
      ),
    );
  }
}

class _IdCard extends ConsumerStatefulWidget {
  final MyStudentProfile profile;
  const _IdCard({required this.profile});

  @override
  ConsumerState<_IdCard> createState() => _IdCardState();
}

class _IdCardState extends ConsumerState<_IdCard> {
  bool _working = false;

  Future<File> _fetchPdf() async {
    final bytes = await ref.read(studentProfileRepositoryProvider).downloadIdCardPdf();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/student-e-id-card.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _download() async {
    setState(() => _working = true);
    try {
      final file = await _fetchPdf();
      await OpenFilex.open(file.path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not download your E-ID card.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _share() async {
    setState(() => _working = true);
    try {
      final file = await _fetchPdf();
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share your E-ID card.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Text('Student E-ID Card', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _IdRow('Name', p.fullName),
          _IdRow('Class', p.className ?? '—'),
          _IdRow('Student ID', p.admissionNumber),
          _IdRow('Date of Birth', p.dateOfBirth ?? '—'),
          const SizedBox(height: 16),
          QrImageView(data: p.admissionNumber, size: 140),
          const SizedBox(height: 10),
          const Text(
            'Present this card at school gate and library',
            style: TextStyle(color: kGreyColor, fontSize: 11),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _working ? null : _download,
                  child: _working
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Download PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _working ? null : _share,
                  child: const Text('Share'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IdRow extends StatelessWidget {
  final String label;
  final String value;
  const _IdRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: kGreyColor, fontSize: 13)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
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
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(row.$1, style: const TextStyle(color: kGreyColor)),
                  Flexible(
                    child: Text(
                      row.$2,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
