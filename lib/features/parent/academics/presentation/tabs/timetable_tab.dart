import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../shared/widgets/error_state_view.dart';
import '../../../../../shared/widgets/weekly_timetable_view.dart';
import '../../../home/data/parent_home_repository.dart';
import '../../data/parent_academics_repository.dart';

class ParentTimetableTab extends ConsumerWidget {
  const ParentTimetableTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);
    if (child == null) return const SizedBox.shrink();
    final timetable = ref.watch(childTimetableProvider(child.studentId));

    return timetable.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(childTimetableProvider(child.studentId)),
          fallbackMessage: 'Could not load the timetable.',
        ),
      ),
      data: (list) => WeeklyTimetableView(entries: list, classBadgeLabel: child.className),
    );
  }
}
