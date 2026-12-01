import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';

/// The small status line under a report card's download button — mirrors
/// the backend's 7-day download window (`ResultsService.
/// RESULT_DOWNLOAD_WINDOW_DAYS`): counts down while open, and explains why
/// the button is disabled once it's closed, instead of just failing
/// silently on tap.
class ReportCardDownloadStatus extends StatelessWidget {
  final bool downloadable;
  final DateTime? downloadExpiresAt;

  const ReportCardDownloadStatus({super.key, required this.downloadable, required this.downloadExpiresAt});

  @override
  Widget build(BuildContext context) {
    if (!downloadable) {
      return const Text(
        'Download window closed. Contact the school office for a copy.',
        style: TextStyle(color: kErrorColor, fontSize: 11),
      );
    }
    final expires = downloadExpiresAt;
    if (expires == null) return const SizedBox.shrink();

    final daysLeft = expires.difference(DateTime.now()).inDays;
    final urgent = daysLeft <= 1;
    final label = daysLeft <= 0
        ? 'Download window closes today'
        : 'Download window closes in $daysLeft day${daysLeft == 1 ? '' : 's'} (${DateFormat('d MMM').format(expires)})';
    return Text(
      label,
      style: TextStyle(color: urgent ? kWarningColor : kGreyColor, fontSize: 11),
    );
  }
}
