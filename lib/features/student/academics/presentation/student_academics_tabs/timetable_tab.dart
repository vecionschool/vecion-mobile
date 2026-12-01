import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../shared/widgets/error_state_view.dart';
import '../../../../../shared/widgets/weekly_timetable_view.dart';
import '../../../home/data/student_home_repository.dart';

/// The full weekly timetable — previously a student could only ever see
/// today's periods (embedded on Home), with no way to see other days.
class StudentTimetableTab extends ConsumerWidget {
  const StudentTimetableTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timetable = ref.watch(myTimetableProvider);

    return timetable.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myTimetableProvider),
          fallbackMessage: 'Could not load the timetable.',
        ),
      ),
      data: (list) => WeeklyTimetableView(
        entries: list,
        classBadgeLabel: list.isNotEmpty ? list.first.className : null,
      ),
    );
  }
}
