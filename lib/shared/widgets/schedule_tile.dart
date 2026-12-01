import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/home/data/home_models.dart';
import 'status_badge.dart';

/// A single class-period row — shared by Home's "Today's Classes" and the
/// Classes tab's own schedule list, which only differ in the live-period
/// button's label ("Begin Class Now" vs "Join").
class ScheduleTile extends StatelessWidget {
  final SchedulePeriod period;
  final String liveButtonLabel;
  final VoidCallback onLiveButtonTap;

  /// Whether an Online Class session exists for this period's class+subject
  /// (TimetableEntry itself has no physical/online field — this is resolved
  /// by the caller via `sessionLookupProvider`). Defaults to false
  /// ("Physical") for any caller that hasn't wired that lookup up yet.
  final bool isOnline;

  /// Whether that session is actually live right now, not just scheduled.
  final bool isLive;

  const ScheduleTile({
    super.key,
    required this.period,
    required this.liveButtonLabel,
    required this.onLiveButtonTap,
    this.isOnline = false,
    this.isLive = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!period.isClass) return const SizedBox.shrink();

    final now = DateTime.now();
    final isPast = period.isPast(now);
    final showLiveBadge = isOnline && isLive;
    final accent = showLiveBadge ? kErrorColor : (isPast ? const Color(0xFFAAAAAA) : Theme.of(context).colorScheme.primary);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${period.startTime.substring(0, 5)}–${period.endTime.substring(0, 5)}',
                style: const TextStyle(color: Color(0xFF333333), fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              StatusBadge(label: isOnline ? 'Online' : 'Physical', tone: isOnline ? BadgeTone.info : BadgeTone.success),
              if (showLiveBadge) ...[const SizedBox(width: 6), const StatusBadge(label: 'Live', tone: BadgeTone.danger)],
              if (isPast) ...[const SizedBox(width: 6), const StatusBadge(label: 'Done')],
            ],
          ),
          const SizedBox(height: 8),
          if (showLiveBadge)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(period.subjectName ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(
                        '${period.className ?? ''}${period.room != null ? ' · Room ${period.room}' : ''}',
                        style: const TextStyle(color: kGreyColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: onLiveButtonTap,
                  style: ElevatedButton.styleFrom(backgroundColor: kCtaBlue),
                  icon: const Icon(Icons.videocam_outlined, size: 18),
                  label: Text(liveButtonLabel),
                ),
              ],
            )
          else ...[
            Text(period.subjectName ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(
              '${period.className ?? ''}${period.room != null ? ' · Room ${period.room}' : ''}',
              style: const TextStyle(color: kGreyColor, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
