import 'package:flutter/material.dart';

import '../../core/api/app_config.dart';
import 'initials_avatar.dart';

/// A student's profile photo when one's been uploaded, falling back to
/// [InitialsAvatar] otherwise (or on any load error) — mirrors SchoolBadge's
/// logo-with-fallback pattern, for the same reason: most students won't have
/// a photo uploaded yet, so the fallback has to look intentional, not broken.
class StudentAvatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double size;

  const StudentAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    if (url == null || url.isEmpty) {
      return InitialsAvatar(name: name, size: size);
    }
    final resolvedUrl = url.startsWith('http') ? url : '${AppConfig.apiOrigin}$url';
    return ClipOval(
      child: Image.network(
        resolvedUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return InitialsAvatar(name: name, size: size);
        },
        errorBuilder: (context, error, stackTrace) => InitialsAvatar(name: name, size: size),
      ),
    );
  }
}
