import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/student/home/data/student_home_models.dart';

const _kWeekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday'];
const _kDayShortLabels = {
  'monday': 'Mon',
  'tuesday': 'Tue',
  'wednesday': 'Wed',
  'thursday': 'Thu',
  'friday': 'Fri',
};

String _abbreviate(String subjectName) {
  final firstWord = subjectName.trim().split(RegExp(r'\s+')).first;
  return firstWord.length <= 4 ? firstWord : firstWord.substring(0, 4);
}

/// The full-week timetable grid (day columns × period rows) plus a "Period
/// Times" legend — shared by Parent's and Student's Timetable tabs so a
/// student or their parent can see every scheduled period, not just today's.
class WeeklyTimetableView extends StatelessWidget {
  final List<StudentTimetableEntry> entries;
  final String? classBadgeLabel;

  const WeeklyTimetableView({super.key, required this.entries, this.classBadgeLabel});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(
        child: Text('No timetable published yet.', style: TextStyle(color: kGreyColor)),
      );
    }

    final today = todayDayOfWeek();
    // One row per distinct (startTime, endTime) period slot across the week.
    final periods = {
      for (final e in entries) (e.startTime, e.endTime),
    }.toList()..sort((a, b) => a.$1.compareTo(b.$1));

    StudentTimetableEntry? entryFor(String day, (String, String) period) {
      for (final e in entries) {
        if (e.dayOfWeek == day && e.startTime == period.$1 && e.endTime == period.$2) {
          return e;
        }
      }
      return null;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Weekly Timetable', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (classBadgeLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        classBadgeLabel!,
                        style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const SizedBox(width: 44),
                  ..._kWeekdays.map(
                    (day) => Expanded(
                      child: Center(
                        child: day == today
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _kDayShortLabels[day]!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : Text(
                                _kDayShortLabels[day]!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Colors.black87,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...periods.map((period) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(period.$1.substring(0, 5), style: const TextStyle(color: kGreyColor, fontSize: 11)),
                      ),
                      ..._kWeekdays.map((day) {
                        final entry = entryFor(day, period);
                        final isToday = day == today;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: entry == null
                                    ? Colors.transparent
                                    : (isToday ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12) : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: entry == null
                                  ? const Text('—', style: TextStyle(color: kGreyColor, fontSize: 11))
                                  : Text(
                                      _abbreviate(entry.subjectName),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isToday ? Theme.of(context).colorScheme.primary : Colors.black87,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              }),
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
              const Text('Period Times', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 10,
                children: periods.asMap().entries.map((e) {
                  final index = e.key + 1;
                  final period = e.value;
                  return SizedBox(
                    width: 140,
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            '$index',
                            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${period.$1.substring(0, 5)} – ${period.$2.substring(0, 5)}',
                            style: const TextStyle(fontSize: 12, color: kGreyColor),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
