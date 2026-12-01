import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';

class LeaveScreen extends ConsumerWidget {
  const LeaveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);
    final leaveRequests = ref.watch(leaveRequestsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Leave'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: profile.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(myProfileProvider),
                  fallbackMessage: 'Could not load leave balance.',
                  padding: EdgeInsets.zero,
                ),
                data: (p) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Leave Balance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text('${p.leaveBalance} Days Left', style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary)),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: leaveRequests.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(leaveRequestsProvider),
                  fallbackMessage: 'Could not load leave requests.',
                ),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No leave requests yet.', style: TextStyle(color: kGreyColor)),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return _LeaveTile(
                      item: item,
                      onTap: () => context.push(Routes.leaveDetails, extra: {'leaveRequest': item}),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.push(Routes.newLeaveRequest),
                  child: const Text('Apply for Leave'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaveTile extends StatelessWidget {
  final LeaveRequestItem item;
  final VoidCallback onTap;

  const _LeaveTile({required this.item, required this.onTap});

  (Color, BadgeTone, String) _statusVisuals(BuildContext context) {
    switch (item.status) {
      case 'approved':
        return (const Color(0xFF059669), BadgeTone.success, 'Approved');
      case 'rejected':
        return (const Color(0xFFDC2626), BadgeTone.danger, 'Rejected');
      default:
        return (Theme.of(context).colorScheme.primary, BadgeTone.info, 'Pending');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (dotColor, tone, label) = _statusVisuals(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Icon(Icons.circle, size: 10, color: dotColor),
        ),
        title: Text(item.typeLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(_formatRange(item), style: const TextStyle(color: kGreyColor)),
        trailing: StatusBadge(label: label, tone: tone),
      ),
    );
  }

  String _formatRange(LeaveRequestItem item) {
    final start = DateTime.parse(item.startDate);
    final end = DateTime.parse(item.endDate);
    final format = DateFormat('d MMM');
    if (item.startDate == item.endDate) return format.format(start);
    return '${format.format(start)} - ${format.format(end)}';
  }
}
