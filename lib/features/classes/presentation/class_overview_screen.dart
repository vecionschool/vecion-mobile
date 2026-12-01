import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../core/plan_access/plan_features.dart';
import '../data/class_prep_repository.dart';
import '../data/classes_repository.dart';
import 'widgets/roster_list.dart';

class ClassOverviewScreen extends ConsumerWidget {
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;
  final String? room;

  const ClassOverviewScreen({
    super.key,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
    this.room,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prep = ref.watch(
      classPrepProvider((classId: classId, subjectId: subjectId)),
    );
    final roster = ref.watch(rosterProvider(classId));
    final hasStudentRecognition = ref
        .watch(planFeaturesProvider)
        .maybeWhen(
          data: (f) => f.contains(kFeatureStudentRecognition),
          orElse: () => true,
        );

    return Scaffold(
      appBar: AppHeaderBar(
        title: 'Class Overview',
        subtitle: 'Class: $className${room != null ? ' · Room $room' : ''}',
        trailing: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Theme.of(context).colorScheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          onPressed: () => context.push(
            Routes.markAttendance,
            extra: {
              'classId': classId,
              'className': className,
              'subjectId': subjectId,
              'subjectName': subjectName,
            },
          ),
          child: const Text(
            'Mark Attendance',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
        children: [
          prep.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => ErrorStateView(
              error: error,
              onRetry: () => ref.invalidate(classPrepProvider((classId: classId, subjectId: subjectId))),
              fallbackMessage: 'Could not load lesson prep.',
            ),
            data: (info) => _OverviewCard(subjectName: subjectName, info: info),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              roster.maybeWhen(
                data: (list) => Text(
                  'Students list (${list.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                orElse: () => const Text(
                  'Students list',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              if (hasStudentRecognition)
                TextButton.icon(
                  onPressed: () => context.push(
                    Routes.rateBehavior,
                    extra: {'classId': classId, 'className': className},
                  ),
                  icon: const Icon(Icons.star_outline, size: 16),
                  label: const Text(
                    'Rate Behavior',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          RosterList(classId: classId),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final String subjectName;
  final ClassPrepInfo info;
  const _OverviewCard({required this.subjectName, required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LabeledValue(label: 'Subject:', value: subjectName),
          const SizedBox(height: 12),
          _LabeledValue(
            label: 'Topic:',
            value: info.lessonPlan?.isNotEmpty == true ? info.lessonPlan! : '—',
          ),
          const SizedBox(height: 12),
          _LabeledValue(
            label: 'Learning objectives:',
            value: info.objectives.isEmpty
                ? 'No objectives added yet.'
                : info.objectives.join('; '),
          ),
        ],
      ),
    );
  }
}

class _LabeledValue extends StatelessWidget {
  final String label;
  final String value;
  const _LabeledValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: kGreyColor, fontSize: 13)),
      ],
    );
  }
}
