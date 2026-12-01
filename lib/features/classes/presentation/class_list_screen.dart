import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../data/classes_models.dart';
import '../data/classes_repository.dart';

/// The JSS/SSS class picker reached from the Classes tab's "Class list"
/// quick action — only shows classes this teacher actually teaches or is
/// the homeroom teacher for (via their assignments), not every class in
/// the school.
class ClassListScreen extends ConsumerWidget {
  const ClassListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(myAssignmentsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Class List', subtitle: 'View your class list'),
      body: assignments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(32),
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myAssignmentsProvider),
            fallbackMessage: 'Could not load your classes right now.',
          ),
        ),
        data: (list) {
          final uniqueByClassId = <String, TeacherAssignment>{};
          for (final a in list) {
            uniqueByClassId[a.classId] = a;
          }
          final classes = uniqueByClassId.values.toList();
          final grouped = <String, List<TeacherAssignment>>{};
          for (final c in classes) {
            grouped.putIfAbsent(c.level, () => []).add(c);
          }
          for (final entry in grouped.values) {
            entry.sort((a, b) => a.className.compareTo(b.className));
          }

          if (classes.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text("You don't have any classes assigned yet.", style: TextStyle(color: kGreyColor))),
            );
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select a class', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 14),
                    if (grouped['JSS'] != null) ...[
                      const Text('Junior secondary', style: TextStyle(color: kGreyColor, fontSize: 12)),
                      const SizedBox(height: 8),
                      _ClassGrid(classes: grouped['JSS']!),
                      const SizedBox(height: 16),
                    ],
                    if (grouped['SSS'] != null) ...[
                      const Text('Senior secondary', style: TextStyle(color: kGreyColor, fontSize: 12)),
                      const SizedBox(height: 8),
                      _ClassGrid(classes: grouped['SSS']!),
                    ],
                    if (grouped['Other'] != null) ...[
                      const SizedBox(height: 16),
                      const Text('Other', style: TextStyle(color: kGreyColor, fontSize: 12)),
                      const SizedBox(height: 8),
                      _ClassGrid(classes: grouped['Other']!),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ClassGrid extends StatelessWidget {
  final List<TeacherAssignment> classes;
  const _ClassGrid({required this.classes});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.8,
      children: classes
          .map((c) => OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => context.push(
                  Routes.classListRoster,
                  extra: {
                    'classId': c.classId,
                    'className': c.className,
                    'levelLabel': c.level == 'JSS' ? 'Junior Secondary' : (c.level == 'SSS' ? 'Senior Secondary' : ''),
                  },
                ),
                child: Text(c.className, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
              ))
          .toList(),
    );
  }
}
