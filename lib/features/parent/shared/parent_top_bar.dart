import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/storage/school_storage.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/school_badge.dart';
import '../../auth/data/auth_controller.dart';

/// The top row every Parent screen shares: school logo + name, notification
/// bell, and the parent's own avatar — matches the Figma mockups exactly,
/// where this row sits above every screen's blue title block, not just Home.
class ParentTopBar extends ConsumerWidget {
  const ParentTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final school = ref.watch(selectedSchoolProvider);
    final user = ref.watch(authControllerProvider).value;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          SchoolBadge(school: school),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              school?.name ?? 'Vecion',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: () => context.push(Routes.notifications),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Padding(
                padding: EdgeInsets.all(7),
                child: Icon(Icons.notifications_outlined, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => context.go(Routes.parentProfile),
            borderRadius: BorderRadius.circular(999),
            child: InitialsAvatar(name: user?.fullName ?? '?', size: 36),
          ),
        ],
      ),
    );
  }
}
