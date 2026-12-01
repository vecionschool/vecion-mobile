import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../home/data/home_models.dart';
import 'online_class_repository.dart';

/// Shared by Home's "Begin Class Now" and Classes' "Join" buttons: finds
/// (or, for the host, creates) a classroom session for this period, then
/// pushes the pre-join lobby. Both call sites previously just showed a
/// "coming soon" snackbar. Host/student status is resolved inside
/// PreJoinLobbyScreen itself (compares the logged-in user to
/// session.hostUserId), not here.
Future<void> joinLiveClassForPeriod(BuildContext context, WidgetRef ref, SchedulePeriod period) async {
  final classId = period.classId;
  final subjectId = period.subjectId;
  if (classId == null || subjectId == null) return;

  final repo = ref.read(onlineClassRepositoryProvider);

  try {
    final sessions = await repo.listSessionsForClass(classId);
    final candidates = sessions.where((s) => s.subjectId == subjectId && s.status != 'ended');
    var session = candidates.isNotEmpty ? candidates.first : null;

    session ??= await repo.createSession(
      title: '${period.subjectName ?? 'Class'} Live Class',
      subjectId: subjectId,
      classId: classId,
      scheduledStart: DateTime.now(),
    );

    if (!context.mounted) return;
    context.push(Routes.preJoinLobby, extra: {
      'session': session,
      'title': session.title,
      'className': period.className ?? '',
    });
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start or join this class. Please try again.')),
      );
    }
  }
}
