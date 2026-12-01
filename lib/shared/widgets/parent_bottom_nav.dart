import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';

enum ParentTab { home, academics, fees, schoolLife, communication, gallery }

/// The Parent persona's bottom nav — 6 tabs, one more than Teacher/Student,
/// since Fees and School Life are Parent-only concerns. Own widget/enum,
/// same route-driven pattern as [StudentBottomNav].
class ParentBottomNav extends StatelessWidget {
  final ParentTab current;
  const ParentBottomNav({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: current.index,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        onTap: (index) {
          switch (ParentTab.values[index]) {
            case ParentTab.home:
              context.go(Routes.parentHome);
            case ParentTab.academics:
              context.go(Routes.parentAcademics);
            case ParentTab.fees:
              context.go(Routes.parentFees);
            case ParentTab.schoolLife:
              context.go(Routes.parentSchoolLife);
            case ParentTab.communication:
              context.go(Routes.parentCommunication);
            case ParentTab.gallery:
              context.go(Routes.parentGallery);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(LucideIcons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.graduationCap),
            label: 'Academics',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.creditCard),
            label: 'Fees',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.calendarDays),
            label: 'School Life',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.messageCircle),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.image),
            label: 'Gallery',
          ),
        ],
      ),
    );
  }
}
