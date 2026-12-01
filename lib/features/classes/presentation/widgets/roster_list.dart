import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../data/classes_models.dart';
import '../../data/classes_repository.dart';
import 'student_profile_sheet.dart';

/// The class roster list — used from both Class Overview and the Class List
/// picker, so the two entry points never diverge in implementation.
class RosterList extends ConsumerWidget {
  final String classId;

  const RosterList({super.key, required this.classId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roster = ref.watch(rosterProvider(classId));

    return roster.when(
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(32),
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(rosterProvider(classId)),
          fallbackMessage: 'Could not load the roster right now.',
        ),
      ),
      data: (students) {
        if (students.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No students in this class yet.', style: TextStyle(color: kGreyColor))),
          );
        }
        return Column(
          children: students.map((s) => _RosterRow(student: s)).toList(),
        );
      },
    );
  }
}

class _RosterRow extends StatelessWidget {
  final RosterStudent student;
  const _RosterRow({required this.student});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => showStudentProfileSheet(context, student.id),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            InitialsAvatar(name: student.fullName, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(student.admissionNumber, style: const TextStyle(color: kGreyColor, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}
