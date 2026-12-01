import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/student_academics_repository.dart';

class MySubjectsTab extends ConsumerWidget {
  const MySubjectsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teachers = ref.watch(mySubjectTeachersProvider);

    return teachers.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(mySubjectTeachersProvider),
          fallbackMessage: 'Could not load your subjects.',
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('No subjects assigned yet.', style: TextStyle(color: kGreyColor)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final t = list[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
              child: ListTile(
                title: Text(t.subjectName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(t.teacherName, style: const TextStyle(color: kGreyColor)),
                trailing: const Icon(Icons.chevron_right, color: kGreyColor),
              ),
            );
          },
        );
      },
    );
  }
}
