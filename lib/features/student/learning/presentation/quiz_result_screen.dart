import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../data/learning_repository.dart';
import '../data/quiz_models.dart';
import 'widgets/school_top_students.dart';

class QuizResultScreen extends ConsumerWidget {
  final QuizResult result;
  final String subjectTag;
  const QuizResultScreen({
    super.key,
    required this.result,
    required this.subjectTag,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboard = ref.watch(_leaderboardProvider(subjectTag));
    final schoolTop = ref.watch(schoolTopStudentsProvider(subjectTag));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Result'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/student/learning'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: 110,
                  height: 110,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: result.percent / 100,
                        strokeWidth: 8,
                        backgroundColor: const Color(0xFFF1F5F9),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      Text(
                        '${result.percent.round()}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _verdict(result.percent),
                  style: const TextStyle(
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                if (result.leaderboardRank != null)
                  Text(
                    "You're number ${result.leaderboardRank} on the leaderboard for $subjectTag.",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kGreyColor),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatChip(
                  color: const Color(0xFF059669),
                  value: '${result.score}',
                  label: 'Correct',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatChip(
                  color: const Color(0xFFDC2626),
                  value: '${result.wrongCount}',
                  label: 'Wrong',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatChip(
                  color: Theme.of(context).colorScheme.primary,
                  value:
                      '${result.durationSeconds ~/ 60}m ${result.durationSeconds % 60}s',
                  label: 'Duration',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Question Breakdown',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          ...result.breakdown.asMap().entries.map(
            (entry) => _BreakdownTile(index: entry.key + 1, item: entry.value),
          ),
          const SizedBox(height: 20),
          schoolTop.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ErrorStateView(
              error: error,
              onRetry: () =>
                  ref.invalidate(schoolTopStudentsProvider(subjectTag)),
              fallbackMessage:
                  'Could not load the top students in your school.',
            ),
            data: (data) =>
                SchoolTopStudentsSection(data: data, subjectTag: subjectTag),
          ),
          const SizedBox(height: 20),
          const Text(
            'School Leaderboard',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          leaderboard.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ErrorStateView(
              error: error,
              onRetry: () => ref.invalidate(_leaderboardProvider(subjectTag)),
              fallbackMessage: 'Could not load the leaderboard.',
            ),
            data: (list) => Column(
              children: list
                  .take(10)
                  .map((e) => _LeaderboardTile(entry: e))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _verdict(double percent) {
    if (percent >= 80) return 'Great Job!';
    if (percent >= 60) return 'Good Effort!';
    return 'Keep Practicing!';
  }
}

class _StatChip extends StatelessWidget {
  final Color color;
  final String value;
  final String label;
  const _StatChip({
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          Text(label, style: TextStyle(color: color, fontSize: 11)),
        ],
      ),
    );
  }
}

class _BreakdownTile extends StatelessWidget {
  final int index;
  final QuizBreakdownItem item;
  const _BreakdownTile({required this.index, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: item.isCorrect
                ? const Color(0xFFECFDF5)
                : const Color(0xFFFEF2F2),
            child: Text(
              '$index',
              style: TextStyle(
                fontSize: 11,
                color: item.isCorrect
                    ? const Color(0xFF059669)
                    : const Color(0xFFDC2626),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          Icon(
            item.isCorrect ? Icons.check_circle : Icons.cancel,
            color: item.isCorrect
                ? const Color(0xFF059669)
                : const Color(0xFFDC2626),
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  const _LeaderboardTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Text(
            '#${entry.rank}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.schoolName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            'Best ${entry.bestScore}',
            style: const TextStyle(color: kGreyColor, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

final _leaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, String>((ref, subjectTag) {
      return ref.watch(learningRepositoryProvider).getLeaderboard(subjectTag);
    });
