import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../../home/data/parent_home_repository.dart';
import '../../data/parent_school_life_repository.dart';

const _kStatusColors = {
  'present': Color(0xFF34D399),
  'absent': Color(0xFFF87171),
  'late': Color(0xFFFBBF24),
  'holiday': Color(0xFFA78BFA),
};

class ParentAttendanceTab extends ConsumerWidget {
  const ParentAttendanceTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);
    if (child == null) return const SizedBox.shrink();
    final attendance = ref.watch(childAttendanceProvider(child.studentId));

    return attendance.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(childAttendanceProvider(child.studentId)),
          fallbackMessage: 'Could not load attendance.',
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(
            child: Text(
              'No attendance recorded yet.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }
        final present = list.where((a) => a.status == 'present').length;
        final absent = list.where((a) => a.status == 'absent').length;
        final late = list.where((a) => a.status == 'late').length;
        final percent = list.isEmpty
            ? 0
            : ((present / list.length) * 100).round();

        // Most recent month with any record — the calendar/weekly views focus there.
        final sorted = [...list]..sort((a, b) => b.date.compareTo(a.date));
        final latest = DateTime.parse(sorted.first.date);
        // A day can have several period records now — roll each day up to a
        // single status: absent beats late beats present, since "was this
        // student absent that day" means at least one unexcused absence.
        const rank = {'absent': 2, 'late': 1, 'present': 0};
        final monthRecords = <int, String>{};
        for (final r in list) {
          final d = DateTime.parse(r.date);
          if (d.year != latest.year || d.month != latest.month) continue;
          final current = monthRecords[d.day];
          if (current == null || (rank[r.status] ?? 0) > (rank[current] ?? 0)) {
            monthRecords[d.day] = r.status;
          }
        }
        // A past weekday inside the recorded range with no attendance row at
        // all (no backend "holiday" concept exists) is inferred as a school
        // holiday, bounded to the first/last actually-recorded day so we
        // never guess about days before term start or after the latest data.
        if (monthRecords.isNotEmpty) {
          final recordedDays = monthRecords.keys.toList()..sort();
          final today = DateTime.now();
          final lastBound = today.year == latest.year && today.month == latest.month
              ? [recordedDays.last, today.day].reduce((a, b) => a < b ? a : b)
              : recordedDays.last;
          for (var day = recordedDays.first; day <= lastBound; day++) {
            if (monthRecords.containsKey(day)) continue;
            final weekday = DateTime(latest.year, latest.month, day).weekday;
            if (weekday == DateTime.saturday || weekday == DateTime.sunday) continue;
            monthRecords[day] = 'holiday';
          }
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: kDarkCardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: percent / 100,
                          strokeWidth: 6,
                          backgroundColor: Colors.white24,
                          color: kSuccessColor,
                        ),
                        Text(
                          '$percent%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'Present',
                            value: '$present',
                            color: const Color(0xFF34D399),
                          ),
                        ),
                        Expanded(
                          child: _StatTile(
                            label: 'Absent',
                            value: '$absent',
                            color: const Color(0xFFF87171),
                          ),
                        ),
                        Expanded(
                          child: _StatTile(
                            label: 'Late',
                            value: '$late',
                            color: const Color(0xFFFBBF24),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Calendar · ${DateFormat('MMMM yyyy').format(latest)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: const [
                      _LegendDot(color: Color(0xFF34D399), label: 'Present'),
                      _LegendDot(color: Color(0xFFF87171), label: 'Absent'),
                      _LegendDot(color: Color(0xFFFBBF24), label: 'Late'),
                      _LegendDot(color: Color(0xFFA78BFA), label: 'Holiday'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _MonthCalendar(month: latest, statusByDay: monthRecords),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Weekly Breakdown',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  ..._weeklyBreakdown(latest, monthRecords),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _weeklyBreakdown(DateTime month, Map<int, String> statusByDay) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final weeks = <List<int>>[];
    var week = <int>[];
    for (var day = 1; day <= daysInMonth; day++) {
      final weekday = DateTime(month.year, month.month, day).weekday;
      week.add(day);
      if (weekday == DateTime.sunday || day == daysInMonth) {
        weeks.add(week);
        week = [];
      }
    }

    final widgets = <Widget>[];
    for (var i = 0; i < weeks.length; i++) {
      final days = weeks[i].where((d) => statusByDay.containsKey(d)).toList();
      if (days.isEmpty) continue;
      // Holidays don't count toward "was the student present" — exclude
      // them from the percentage base, same as they're excluded upstream
      // from the overall present/absent/late totals.
      final schoolDays = days.where((d) => statusByDay[d] != 'holiday').toList();
      final present = schoolDays.where((d) => statusByDay[d] == 'present').length;
      final percent = schoolDays.isEmpty
          ? 0
          : ((present / schoolDays.length) * 100).round();
      final absentCount = days.where((d) => statusByDay[d] == 'absent').length;
      final lateCount = days.where((d) => statusByDay[d] == 'late').length;

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Week ${i + 1} (${weeks[i].first}–${weeks[i].last} ${DateFormat('MMM').format(month)})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$percent%',
                    style: TextStyle(
                      color: percent >= 80 ? kSuccessColor : kWarningColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  if (lateCount > 0)
                    _MiniTag(label: '$lateCount late', color: kWarningColor),
                  if (absentCount > 0) ...[
                    const SizedBox(width: 6),
                    _MiniTag(label: '$absentCount absent', color: kErrorColor),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: weeks[i].map((d) {
                  final status = statusByDay[d];
                  final color = status != null
                      ? _kStatusColors[status]!
                      : const Color(0xFFE2E8F0);
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.only(right: 3),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      );
    }
    return widgets;
  }
}

class _MonthCalendar extends StatelessWidget {
  final DateTime month;
  final Map<int, String> statusByDay;
  const _MonthCalendar({required this.month, required this.statusByDay});

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(
      month.year,
      month.month,
      1,
    ).weekday; // 1=Mon..7=Sun
    final cells = <int?>[
      ...List.filled(firstWeekday - 1, null),
      for (var d = 1; d <= daysInMonth; d++) d,
    ];

    return Column(
      children: [
        const Row(
          children: [
            _DayHeader('Mon'),
            _DayHeader('Tue'),
            _DayHeader('Wed'),
            _DayHeader('Thu'),
            _DayHeader('Fri'),
            _DayHeader('Sat'),
            _DayHeader('Sun'),
          ],
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < (cells.length / 7).ceil(); row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: List.generate(7, (col) {
                final index = row * 7 + col;
                final day = index < cells.length ? cells[index] : null;
                final status = day != null ? statusByDay[day] : null;
                final color = status != null ? _kStatusColors[status]! : null;
                return Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color:
                            color?.withValues(alpha: 0.25) ??
                            (day != null
                                ? const Color(0xFFF8FAFC)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: day == null
                          ? null
                          : Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: color != null
                                    ? color.withValues(alpha: 1)
                                    : kGreyColor,
                              ),
                            ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  final String label;
  const _DayHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            color: kGreyColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: kGreyColor)),
      ],
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
