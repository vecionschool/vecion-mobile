import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../data/classes_repository.dart';

/// A read-only student profile bottom sheet, reached by tapping a roster
/// row from Class Overview or the Class List — mirrors Figma's
/// "student-profile-bottom-sheet" frame.
void showStudentProfileSheet(BuildContext context, String studentId) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _StudentProfileSheet(studentId: studentId),
  );
}

class _StudentProfileSheet extends ConsumerWidget {
  final String studentId;
  const _StudentProfileSheet({required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(studentDetailProvider(studentId));

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFAFAFA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: detail.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(studentDetailProvider(studentId)),
                  fallbackMessage: 'Could not load this student\'s profile.',
                ),
              ),
            ),
            data: (s) {
              final age = _age(s.dateOfBirth);
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                children: [
                  Stack(
                    children: [
                      Center(
                        child: Column(
                          children: [
                            InitialsAvatar(name: s.fullName, size: 72),
                            const SizedBox(height: 12),
                            Text(s.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(
                              'Class ${s.className ?? '—'} · ID: ${s.admissionNumber}',
                              style: const TextStyle(color: kGreyColor, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                            child: const Icon(Icons.close, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _InfoSection(
                    title: 'Student Information',
                    rows: [
                      ('Date of Birth', _formatDate(s.dateOfBirth), null),
                      ('Gender', s.gender != null ? _titleCase(s.gender!) : '—', null),
                      ('Admission Date', _formatDate(s.admissionDate), null),
                      ('Status', s.isActive ? 'Active' : 'Inactive', s.isActive ? kSuccessColor : kErrorColor),
                      ('Blood Group', s.bloodGroup ?? '—', null),
                      ('Nationality', s.nationality ?? '—', null),
                      ('Religion', s.religion ?? '—', null),
                      if (age != null) ('Age', '$age', null),
                    ],
                  ),
                  if (s.parents.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    for (final parent in s.parents) ...[
                      _InfoSection(
                        title: s.parents.length > 1 ? 'Parent/Guardian (${parent.relationship})' : 'Parent / Guardian Contact',
                        rows: [
                          ('Name', parent.name, null),
                          ('Phone', parent.phone ?? '—', null),
                          ('Email', parent.email ?? '—', null),
                          ('Relationship', parent.relationship, null),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ] else
                    const SizedBox(height: 16),
                  _InfoSection(
                    title: 'Academic Information',
                    rows: [
                      ('Current Class', s.className ?? '—', null),
                      ('Class Teacher', s.classTeacherName ?? '—', null),
                      if (s.house != null) ('House', s.house!, null),
                      if (s.clubs.isNotEmpty) ('Club', s.clubs.join(', '), null),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  int? _age(String? dob) {
    if (dob == null) return null;
    final birth = DateTime.tryParse(dob);
    if (birth == null) return null;
    final now = DateTime.now();
    var age = now.year - birth.year;
    if (now.month < birth.month || (now.month == birth.month && now.day < birth.day)) age--;
    return age;
  }

  String _formatDate(String? iso) {
    if (iso == null) return '—';
    final date = DateTime.tryParse(iso);
    if (date == null) return '—';
    return DateFormat('d MMM yyyy').format(date);
  }

  String _titleCase(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

class _InfoSection extends StatelessWidget {
  final String title;
  final List<(String, String, Color?)> rows;
  const _InfoSection({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF808080))),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              for (final row in rows) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(row.$1, style: const TextStyle(color: Color(0xFF696969), fontSize: 14, fontWeight: FontWeight.w500)),
                      Flexible(
                        child: Text(
                          row.$2,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: row.$3 ?? const Color(0xFF1C2024),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (row != rows.last) const Divider(height: 1, color: Color(0xFFF1F5F9)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
