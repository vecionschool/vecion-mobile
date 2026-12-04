import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/routes.dart';
import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../../profile/data/student_profile_repository.dart';
import '../../data/learning_repository.dart';

class LiveTab extends ConsumerWidget {
  const LiveTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myStudentProfileProvider);

    return profile.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myStudentProfileProvider),
          fallbackMessage: 'Could not load your class.',
        ),
      ),
      data: (p) {
        if (p.classId == null) {
          return const Center(
            child: Text(
              'No class assignment found.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }
        return _LiveSessionsList(classId: p.classId!);
      },
    );
  }
}

class _LiveSessionsList extends ConsumerWidget {
  final String classId;
  const _LiveSessionsList({required this.classId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(classroomSessionsForClassProvider(classId));

    return sessions.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () =>
              ref.invalidate(classroomSessionsForClassProvider(classId)),
          fallbackMessage: 'Could not load live sessions.',
        ),
      ),
      data: (list) {
        final live = list.where((s) => s.isLive).toList();
        if (live.isEmpty) {
          return const Center(
            child: Text(
              'No live class right now.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: live.length,
          itemBuilder: (context, index) {
            final s = live[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () => context.push(
                      Routes.preJoinLobby,
                      extra: {'session': s, 'title': s.title, 'className': ''},
                    ),
                    child: const Text('Join'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
