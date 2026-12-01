import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';

enum AppTab { home, academics, communication, classes, profile }

/// A lightweight, route-driven bottom nav shared across the 5 top-level
/// tabs — each screen just says which tab it is and this widget navigates
/// via go_router rather than an IndexedStack shell.
class AppBottomNav extends StatelessWidget {
  final AppTab current;
  const AppBottomNav({super.key, required this.current});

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
          switch (AppTab.values[index]) {
            case AppTab.home:
              context.go(Routes.home);
            case AppTab.academics:
              context.go(Routes.academics);
            case AppTab.communication:
              context.go(Routes.communication);
            case AppTab.classes:
              context.go(Routes.classes);
            case AppTab.profile:
              context.go(Routes.profile);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(LucideIcons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.graduationCap), label: 'Academics'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.messageCircle), label: 'Communication'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.bookOpen), label: 'Classes'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.user), label: 'Profile'),
        ],
      ),
    );
  }
}
