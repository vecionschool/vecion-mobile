import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/api/api_exception.dart';

/// A consistent replacement for the old pattern of
/// `error: (_, __) => const Text('Could not load X.')`, which discarded the
/// real error and made a genuine, diagnosable problem (a permissions gap, a
/// missing backend record, a network failure) look identical to "nothing is
/// there." Shows the backend's actual message when available, and a Retry
/// button when [onRetry] is given (omit it for errors where retrying can't
/// help, e.g. a value that will never load without the user changing
/// something first).
///
/// [fallbackMessage] is shown only when [error] isn't an [ApiException]
/// (e.g. a raw network/parse failure with no server message to surface).
class ErrorStateView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  final String fallbackMessage;
  final EdgeInsetsGeometry padding;

  const ErrorStateView({
    super.key,
    required this.error,
    this.onRetry,
    this.fallbackMessage = 'Something went wrong. Please try again.',
    this.padding = const EdgeInsets.all(32),
  });

  @override
  Widget build(BuildContext context) {
    final message = error is ApiException ? (error as ApiException).message : fallbackMessage;
    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: kGreyColor)),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
