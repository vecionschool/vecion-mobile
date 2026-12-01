import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/plan_access/plan_features.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../data/classes_repository.dart';
import 'widgets/roster_list.dart';

/// The roster-only view reached from the Class List (JSS/SSS) picker — no
/// lesson prep here, just the student list, unlike Class Overview.
class ClassListRosterScreen extends ConsumerWidget {
  final String classId;
  final String className;
  final String levelLabel;

  const ClassListRosterScreen({
    super.key,
    required this.classId,
    required this.className,
    required this.levelLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roster = ref.watch(rosterProvider(classId));
    final hasStudentRecognition = ref
        .watch(planFeaturesProvider)
        .maybeWhen(
          data: (f) => f.contains(kFeatureStudentRecognition),
          orElse: () => true,
        );

    return Scaffold(
      appBar: AppHeaderBar(
        title: 'Class List',
        subtitle: levelLabel.isNotEmpty
            ? '$levelLabel | $className'
            : className,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
        children: [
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
        ],
      ),
    );
  }
}
