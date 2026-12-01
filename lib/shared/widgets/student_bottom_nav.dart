import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';

enum StudentTab { home, academics, communication, learning, profile }

/// The Student persona's bottom nav — same route-driven pattern as
/// [AppBottomNav] (Teacher), kept as a separate widget/enum rather than
/// extending the teacher one, since the tab sets genuinely differ
/// (Learning replaces Classes) and this avoids any risk to the existing
/// teacher nav.
class StudentBottomNav extends StatelessWidget {
  final StudentTab current;
  const StudentBottomNav({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: current.index,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        onTap: (index) {
          switch (StudentTab.values[index]) {
            case StudentTab.home:
              context.go(Routes.studentHome);
            case StudentTab.academics:
              context.go(Routes.studentAcademics);
            case StudentTab.communication:
              context.go(Routes.studentCommunication);
            case StudentTab.learning:
              context.go(Routes.studentLearning);
            case StudentTab.profile:
              context.go(Routes.studentProfile);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(LucideIcons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.graduationCap), label: 'Academics'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.messageCircle), label: 'Communication'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.bookOpen), label: 'Learning'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.user), label: 'Profile'),
        ],
      ),
    );
  }
}
