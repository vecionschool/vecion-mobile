import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme.dart';
import '../../../core/api/app_config.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../data/communication_models.dart';
import '../data/communication_repository.dart';

const List<String> _kAllAudienceLabels = ['All Teachers', 'Staff'];

class AnnouncementDetailScreen extends ConsumerWidget {
  final String announcementId;
  const AnnouncementDetailScreen({super.key, required this.announcementId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(announcementDetailProvider(announcementId));

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Announcement'),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(announcementDetailProvider(announcementId)),
            fallbackMessage: 'Could not load this announcement.',
          ),
        ),
        data: (a) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialsAvatar(name: a.posterName, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.posterName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              '${a.posterLabel} · ${_formatDateTime(a.createdAt)}',
                              style: const TextStyle(color: kGreyColor, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  if (a.isUrgent) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: kErrorColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'URGENT',
                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 10),
                  Text(a.body, style: const TextStyle(fontSize: 14, height: 1.5)),
                  if (a.attachmentUrls.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ...a.attachmentUrls.map((url) => _AttachmentTile(url: url)),
                  ],
                  const SizedBox(height: 16),
                  const Text('Sent to:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  _AudienceChips(announcement: a),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) => DateFormat('MMM d, h:mm a').format(dt);
}

class _AudienceChips extends StatelessWidget {
  final AnnouncementDetail announcement;
  const _AudienceChips({required this.announcement});

  @override
  Widget build(BuildContext context) {
    // No targetRoles means everyone in scope — shown as one plain "Everyone" chip.
    if (announcement.targetRoles == null || announcement.targetRoles!.isEmpty) {
      return _chip(context, 'Everyone', selected: true);
    }
    final selectedLabels = announcement.targetRoles!.map(_roleToAudienceLabel).toSet();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _kAllAudienceLabels.map((label) => _chip(context, label, selected: selectedLabels.contains(label))).toList(),
    );
  }

  String _roleToAudienceLabel(String role) {
    switch (role) {
      case 'teacher':
        return 'All Teachers';
      case 'staff':
        return 'Staff';
      default:
        return role;
    }
  }

  Widget _chip(BuildContext context, String label, {required bool selected}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFEAF2FB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: selected ? Colors.white : Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  final String url;
  const _AttachmentTile({required this.url});

  @override
  Widget build(BuildContext context) {
    final fileName = url.split('/').last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: () => launchUrl(Uri.parse('${AppConfig.apiOrigin}$url')),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(Icons.description_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(fileName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
              const Icon(Icons.download_outlined, size: 16, color: kGreyColor),
            ],
          ),
        ),
      ),
    );
  }
}
