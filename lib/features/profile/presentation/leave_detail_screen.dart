import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/profile_models.dart';

class LeaveDetailScreen extends StatelessWidget {
  final LeaveRequestItem leaveRequest;

  const LeaveDetailScreen({super.key, required this.leaveRequest});

  (Color, Color, BadgeTone, String) _statusVisuals(BuildContext context) {
    switch (leaveRequest.status) {
      case 'approved':
        return (const Color(0xFFECFDF5), const Color(0xFF059669), BadgeTone.success, 'Approved');
      case 'rejected':
        return (const Color(0xFFFEF2F2), const Color(0xFFDC2626), BadgeTone.danger, 'Rejected');
      default:
        return (const Color(0xFFEFF6FF), Theme.of(context).colorScheme.primary, BadgeTone.info, 'Pending');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, tone, label) = _statusVisuals(context);
    final dateFormat = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Leave Details'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: fg.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Status', style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                StatusBadge(label: label, tone: tone),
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
                _row('Leave Type', leaveRequest.typeLabel),
                const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
                _row('Duration', '${leaveRequest.durationDays} days'),
                const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
                _row('Start Date', dateFormat.format(DateTime.parse(leaveRequest.startDate))),
                const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
                _row('End Date', dateFormat.format(DateTime.parse(leaveRequest.endDate))),
                if (leaveRequest.reason != null && leaveRequest.reason!.isNotEmpty) ...[
                  const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
                  const Text('Reason', style: TextStyle(color: kGreyColor)),
                  const SizedBox(height: 6),
                  Text(leaveRequest.reason!, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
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
                const Text('Approval Timeline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 14),
                _TimelineStep(
                  title: 'Submitted',
                  timestamp: leaveRequest.createdAt,
                  isDone: true,
                  isLast: leaveRequest.status == 'pending',
                ),
                if (leaveRequest.status != 'pending')
                  _TimelineStep(
                    title: leaveRequest.status == 'approved' ? 'Approved' : 'Rejected',
                    timestamp: leaveRequest.updatedAt,
                    isDone: true,
                    isLast: true,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: kGreyColor)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final DateTime timestamp;
  final bool isDone;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.timestamp,
    required this.isDone,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isDone ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isDone ? const Color(0xFF059669) : kGreyColor,
            size: 22,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                DateFormat('d MMM yyyy, hh:mm a').format(timestamp),
                style: const TextStyle(color: kGreyColor, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
