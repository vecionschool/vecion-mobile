import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../home/data/home_models.dart';
import '../../online_class/data/online_class_models.dart';

/// A bottom sheet listing today's class periods — shared by Home/Classes'
/// "Mark attendance" and "Prepare Lesson" quick actions, which only differ
/// in subtitle copy and where picking a class navigates to.
///
/// [sessionLookup] (from `sessionLookupProvider`, keyed by "classId|subjectId")
/// tells a period apart as Physical vs Online — pass an empty map to default
/// every period to "Physical" if the caller hasn't resolved that lookup.
void showSelectClassSheet(
  BuildContext context,
  List<SchedulePeriod> schedule, {
  String subtitle = 'Choose a class to mark attendance',
  void Function(BuildContext context, SchedulePeriod period)? onSelect,
  Map<String, ClassroomSessionInfo> sessionLookup = const {},
}) {
  final classPeriods = schedule.where((p) => p.isClass).toList();
  final now = DateTime.now();

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text('Select class', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Positioned(
                      right: 0,
                      child: InkWell(
                        onTap: () => Navigator.pop(sheetContext),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: kGreyColor, fontSize: 13)),
              const SizedBox(height: 16),
              if (classPeriods.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('You have no classes scheduled today.', style: TextStyle(color: kGreyColor)),
                )
              else
                ...classPeriods.map((p) {
                  final isCurrent = p.isNow(now);
                  final isOnline = sessionLookup.containsKey('${p.classId}|${p.subjectId}');
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border(left: BorderSide(color: isCurrent ? const Color(0xFF059669) : Theme.of(sheetContext).colorScheme.primary, width: 4)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
                    ),
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(sheetContext);
                        if (onSelect != null) {
                          onSelect(context, p);
                        } else {
                          context.push(Routes.markAttendance, extra: {
                            'classId': p.classId,
                            'className': p.className,
                            'subjectId': p.subjectId,
                            'subjectName': p.subjectName,
                          });
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('${p.startTime.substring(0, 5)}–${p.endTime.substring(0, 5)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                              const Spacer(),
                              if (isCurrent) ...[const StatusBadge(label: 'Current', tone: BadgeTone.success), const SizedBox(width: 6)],
                              StatusBadge(label: isOnline ? 'Online' : 'Physical', tone: isOnline ? BadgeTone.info : BadgeTone.success),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('${p.subjectName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${p.className ?? ''} · Room ${p.room ?? '—'}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      );
    },
  );
}
