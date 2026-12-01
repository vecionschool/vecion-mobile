import 'package:flutter/material.dart';

enum BadgeTone { neutral, success, info, danger, warning }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;

  const StatusBadge({super.key, required this.label, this.tone = BadgeTone.neutral});

  (Color, Color) _colors() {
    switch (tone) {
      case BadgeTone.success:
        return (const Color(0xFFECFDF5), const Color(0xFF059669));
      case BadgeTone.info:
        return (const Color(0xFFEFF6FF), const Color(0xFF2563EB));
      case BadgeTone.danger:
        return (const Color(0xFFFEF2F2), const Color(0xFFDC2626));
      case BadgeTone.warning:
        return (const Color(0xFFFFFBEB), const Color(0xFFD97706));
      case BadgeTone.neutral:
        return (const Color(0xFFF1F5F9), const Color(0xFF64748B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
