import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/student_profile_repository.dart';

class AttendanceTab extends ConsumerWidget {
  const AttendanceTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(myAttendanceHistoryProvider);

    return history.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myAttendanceHistoryProvider),
          fallbackMessage: 'Could not load your attendance.',
        ),
      ),
      data: (list) {
        final present = list.where((a) => a.status == 'present').length;
        final percent = list.isEmpty ? 0 : ((present / list.length) * 100).round();

        final bySubject = <String, List<dynamic>>{};
        for (final record in list) {
          final key = record.subjectName ?? 'General';
          (bySubject[key] ??= []).add(record);
        }
        final subjectRows = bySubject.entries.map((e) {
          final total = e.value.length;
          final subjectPresent = e.value.where((r) => r.status == 'present').length;
          final pct = total == 0 ? 0 : ((subjectPresent / total) * 100).round();
          return (subject: e.key, percent: pct, total: total);
        }).toList()
          ..sort((a, b) => b.total.compareTo(a.total));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Overall Attendance', style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 6),
                        Text('$percent%', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('$present of ${list.length} days present', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(value: percent / 100, strokeWidth: 6, backgroundColor: Colors.white24, color: Theme.of(context).colorScheme.primary),
                        Text('$percent%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (subjectRows.length > 1) ...[
              const SizedBox(height: 20),
              const Text('By Subject', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    for (final row in subjectRows) ...[
                      _SubjectAttendanceRow(subject: row.subject, percent: row.percent),
                      if (row != subjectRows.last) const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            const Text('Recent Attendance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            if (list.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('No attendance records yet.', style: TextStyle(color: kGreyColor)))
            else
              ...list.take(30).map((record) {
                final isPresent = record.status == 'present';
                final color = isPresent ? const Color(0xFF059669) : (record.status == 'late' ? const Color(0xFFD97706) : const Color(0xFFDC2626));
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE2E8F0))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('EEE, MMM d yyyy').format(DateTime.parse(record.date))),
                            if (record.subjectName != null)
                              Text(record.subjectName!, style: const TextStyle(color: kGreyColor, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(record.status[0].toUpperCase() + record.status.substring(1), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _SubjectAttendanceRow extends StatelessWidget {
  final String subject;
  final int percent;
  const _SubjectAttendanceRow({required this.subject, required this.percent});

  @override
  Widget build(BuildContext context) {
    final color = percent >= 75
        ? const Color(0xFF059669)
        : (percent >= 50 ? const Color(0xFFD97706) : const Color(0xFFDC2626));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(subject, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text('$percent%', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 6,
            backgroundColor: const Color(0xFFE2E8F0),
            color: color,
          ),
        ),
      ],
    );
  }
}
