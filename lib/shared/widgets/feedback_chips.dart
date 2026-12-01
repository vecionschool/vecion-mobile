import 'package:flutter/material.dart';

const List<String> kFeedbackQuickReplies = [
  'Great work!',
  'Good effort.',
  'Incomplete solution.',
  'Needs improvement.',
];

/// Tappable canned-feedback chips that insert their text into a feedback
/// field — shared by the Assignment and Exam grade-submission screens.
class FeedbackChips extends StatelessWidget {
  final ValueChanged<String> onSelect;

  const FeedbackChips({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: kFeedbackQuickReplies
          .map(
            (label) => OutlinedButton(
              onPressed: () => onSelect(label),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              child: Text(label, style: const TextStyle(fontSize: 12)),
            ),
          )
          .toList(),
    );
  }
}
