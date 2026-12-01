import 'package:flutter/material.dart';

import '../../../../shared/widgets/student_bottom_nav.dart';
import '../../../gallery/presentation/gallery_screen.dart';
import 'student_profile_tabs/attendance_tab.dart';
import 'student_profile_tabs/profile_tab.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> with SingleTickerProviderStateMixin {
  late final _tabController = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const StudentBottomNav(current: StudentTab.profile),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('My Profile'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [Tab(text: 'Profile'), Tab(text: 'Attendance'), Tab(text: 'Gallery')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        // GalleryScreen already builds its own Scaffold+AppHeaderBar (it's
        // normally a pushed screen) — that's fine nested here too, it just
        // renders as a full-bleed body under this tab.
        children: const [ProfileTab(), AttendanceTab(), GalleryScreen()],
      ),
    );
  }
}
