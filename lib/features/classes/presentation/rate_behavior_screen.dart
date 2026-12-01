import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../shared/student_recognition/data/student_recognition_repository.dart';
import '../data/classes_models.dart';
import '../data/classes_repository.dart';

const _kRatings = [
  ('excellent', 'Excellent', Color(0xFF059669)),
  ('good', 'Good', Color(0xFF2563EB)),
  ('fair', 'Fair', Color(0xFFD97706)),
  ('poor', 'Poor', Color(0xFFDC2626)),
];

/// Reached from the Class Overview / Class List rosters: a teacher sets each
/// student's weekly behavior rating for the Student of the Week leaderboard.
/// Write-only — there's no "my current rating" lookup, so each pick saves
/// immediately and shows a per-row confirmation rather than pre-filling.
class RateBehaviorScreen extends ConsumerWidget {
  final String classId;
  final String className;
  const RateBehaviorScreen({
    super.key,
    required this.classId,
    required this.className,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roster = ref.watch(rosterProvider(classId));

    return Scaffold(
      appBar: AppHeaderBar(title: 'Rate Behavior', subtitle: className),
      body: roster.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(rosterProvider(classId)),
            fallbackMessage: 'Could not load the roster right now.',
          ),
        ),
        data: (students) {
          if (students.isEmpty) {
            return const Center(
              child: Text(
                'No students in this class yet.',
                style: TextStyle(color: kGreyColor),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Rates this week\'s behavior for each student. Combined with attendance and academic average, this feeds the class\'s Student of the Week leaderboard.',
                style: TextStyle(color: kGreyColor, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ...students.map(
                (s) => _StudentRatingCard(classId: classId, student: s),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StudentRatingCard extends ConsumerStatefulWidget {
  final String classId;
  final RosterStudent student;
  const _StudentRatingCard({required this.classId, required this.student});

  @override
  ConsumerState<_StudentRatingCard> createState() => _StudentRatingCardState();
}

class _StudentRatingCardState extends ConsumerState<_StudentRatingCard> {
  String? _selected;
  bool _saving = false;

  Future<void> _rate(String rating) async {
    setState(() {
      _selected = rating;
      _saving = true;
    });
    try {
      await ref
          .read(studentRecognitionRepositoryProvider)
          .rateBehavior(
            studentId: widget.student.id,
            classId: widget.classId,
            behaviorRating: rating,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.student.fullName} rated ${rating[0].toUpperCase()}${rating.substring(1)} for this week.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _selected = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this rating. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: widget.student.fullName, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.student.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      widget.student.admissionNumber,
                      style: const TextStyle(color: kGreyColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (_saving)
                const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: _kRatings.map((r) {
              final (value, label, color) = r;
              final selected = _selected == value;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: _saving ? null : (_) => _rate(value),
                selectedColor: color.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  color: selected ? color : Colors.black87,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: selected ? color : const Color(0xFFE2E8F0),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
