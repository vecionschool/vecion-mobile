import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/student_avatar.dart';
import '../data/student_recognition_repository.dart';

/// Shared between Parent and Student: a class's weekly composite leaderboard
/// (attendance % + academic average + teacher behavior rating, equal-weighted).
class StudentOfTheWeekScreen extends StatelessWidget {
  final String classId;
  final String className;
  const StudentOfTheWeekScreen({
    super.key,
    required this.classId,
    required this.className,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeaderBar(title: 'Student of the Week', subtitle: className),
      body: StudentOfTheWeekBody(classId: classId, className: className),
    );
  }
}

/// The leaderboard content, factored out so it can also be embedded directly
/// as a tab (Student's Academics screen) without a nested Scaffold/AppBar.
class StudentOfTheWeekBody extends ConsumerWidget {
  final String classId;
  final String className;
  const StudentOfTheWeekBody({
    super.key,
    required this.classId,
    required this.className,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboard = ref.watch(classLeaderboardProvider(classId));

    return leaderboard.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(classLeaderboardProvider(classId)),
          fallbackMessage: 'Could not load the leaderboard.',
        ),
      ),
      data: (board) {
        if (board.leaderboard.isEmpty) {
          return const Center(
            child: Text(
              'No leaderboard data for this class yet.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }
        final winner = board.leaderboard.first;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), kSuccessColor],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Text(
                    'Student of the Week!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${board.weekStartDate} – ${board.weekEndDate}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  StudentAvatar(photoUrl: winner.photoUrl, name: winner.studentName, size: 72),
                  const SizedBox(height: 12),
                  Text(
                    winner.studentName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    className,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Why ${winner.studentName.split(' ').first} Won',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MetricChip(
                        label: 'Academic Avg',
                        value: '${winner.academicAverage}%',
                      ),
                      const SizedBox(width: 10),
                      _MetricChip(
                        label: 'Attendance',
                        value: '${winner.attendancePercent}%',
                      ),
                      const SizedBox(width: 10),
                      _MetricChip(
                        label: 'Behavior',
                        value: _capitalize(winner.behaviorRating) ?? 'Unrated',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Class Leaderboard — $className',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 10),
            ...board.leaderboard.map(
              (e) => _LeaderboardTile(
                rank: e.rank,
                studentName: e.studentName,
                compositeScore: e.compositeScore,
              ),
            ),
          ],
        );
      },
    );
  }

  String? _capitalize(String? s) => (s == null || s.isEmpty)
      ? null
      : '${s[0].toUpperCase()}${s.substring(1)}';
}

/// "Student of the Month" — same composite ranking as the week, just
/// computed over a calendar month. Shown as the "Student Quiz" tab on
/// Parent/Student Academics, and feeds the Home banner below.
class StudentOfTheMonthScreen extends StatelessWidget {
  final String classId;
  final String className;
  const StudentOfTheMonthScreen({
    super.key,
    required this.classId,
    required this.className,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeaderBar(title: 'Student of the Month', subtitle: className),
      body: StudentOfTheMonthBody(classId: classId, className: className),
    );
  }
}

class StudentOfTheMonthBody extends ConsumerWidget {
  final String classId;
  final String className;
  const StudentOfTheMonthBody({
    super.key,
    required this.classId,
    required this.className,
  });

  static const _gradient = LinearGradient(
    colors: [Color(0xFF6D28D9), Color(0xFF4338CA)],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboard = ref.watch(classMonthlyLeaderboardProvider(classId));

    return leaderboard.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(classMonthlyLeaderboardProvider(classId)),
          fallbackMessage: 'Could not load the leaderboard.',
        ),
      ),
      data: (board) {
        if (board.leaderboard.isEmpty) {
          return const Center(
            child: Text(
              'No leaderboard data for this class yet.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }
        final winner = board.leaderboard.first;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: _gradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Text(
                    'Student of the Month!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    board.monthLabel,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  StudentAvatar(photoUrl: winner.photoUrl, name: winner.studentName, size: 72),
                  const SizedBox(height: 12),
                  Text(
                    winner.studentName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    className,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Why ${winner.studentName.split(' ').first} Won',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MetricChip(
                        label: 'Academic Avg',
                        value: '${winner.academicAverage}%',
                      ),
                      const SizedBox(width: 10),
                      _MetricChip(
                        label: 'Attendance',
                        value: '${winner.attendancePercent}%',
                      ),
                      const SizedBox(width: 10),
                      _MetricChip(
                        label: 'Behavior',
                        value: winner.behaviorLabel,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Class Leaderboard — $className',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 10),
            ...board.leaderboard.map(
              (e) => _LeaderboardTile(
                rank: e.rank,
                studentName: e.studentName,
                compositeScore: e.compositeScore,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Compact Home-screen banner: a generic trophy card for most parents, or a
/// personalized purple "Congratulations" card (with Share) when the viewing
/// parent's own child is this month's class winner.
class StudentOfTheMonthBanner extends ConsumerWidget {
  final String classId;
  final String className;
  /// The studentId to check against the winner — pass the signed-in
  /// Student's id, or the Parent's currently-selected child's id.
  final String viewerStudentId;
  final VoidCallback? onTap;

  const StudentOfTheMonthBanner({
    super.key,
    required this.classId,
    required this.className,
    required this.viewerStudentId,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboard = ref.watch(classMonthlyLeaderboardProvider(classId));

    return leaderboard.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (board) {
        if (board.leaderboard.isEmpty) return const SizedBox.shrink();
        final winner = board.leaderboard.first;
        final isMyChild = winner.studentId == viewerStudentId;

        if (isMyChild) {
          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6D28D9), Color(0xFF4338CA)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StudentAvatar(
                        photoUrl: winner.photoUrl,
                        name: winner.studentName,
                        size: 52,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Congratulations! \u{1F389}',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Your child ${winner.studentName} is $className Student of the Month',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(
                            text:
                                '${winner.studentName} is $className Student of the Month for ${board.monthLabel}! \u{1F389}',
                          ),
                        ),
                        icon: const Icon(Icons.share_outlined, color: Colors.white),
                        tooltip: 'Share',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: const [
                      Text(
                        'View Recognition',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, color: Colors.white, size: 14),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StudentAvatar(photoUrl: winner.photoUrl, name: winner.studentName, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${winner.studentName} is Student of the Month! \u{1F389}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$className · ${board.monthLabel} Academic Cycle',
                            style: const TextStyle(color: kGreyColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'View Recognition',
                      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward, color: Theme.of(context).colorScheme.primary, size: 14),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  const _MetricChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: kSuccessColor,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: kGreyColor, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final int rank;
  final String studentName;
  final int compositeScore;
  const _LeaderboardTile({
    required this.rank,
    required this.studentName,
    required this.compositeScore,
  });

  @override
  Widget build(BuildContext context) {
    final isTop3 = rank <= 3;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: rank == 1 ? const Color(0xFFEAF2FB) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: rank == 1
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '#$rank',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isTop3 ? kWarningColor : kGreyColor,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              studentName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            'Score $compositeScore',
            style: const TextStyle(color: kGreyColor, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
