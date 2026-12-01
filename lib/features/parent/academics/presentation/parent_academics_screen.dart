import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/parent_bottom_nav.dart';
import '../../home/data/parent_home_repository.dart';
import '../../school_life/presentation/tabs/attendance_tab.dart';
import '../../shared/child_switcher.dart';
import '../../shared/parent_section_header.dart';
import '../../shared/parent_top_bar.dart';
import '../../../shared/student_recognition/presentation/student_of_the_week_screen.dart';
import 'tabs/assignments_tab.dart';
import 'tabs/results_tab.dart';
import 'tabs/timetable_tab.dart';

class ParentAcademicsScreen extends StatefulWidget {
  final int initialTabIndex;
  const ParentAcademicsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<ParentAcademicsScreen> createState() => _ParentAcademicsScreenState();
}

class _ParentAcademicsScreenState extends State<ParentAcademicsScreen>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(
    length: 5,
    vsync: this,
    initialIndex: widget.initialTabIndex,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const ParentBottomNav(current: ParentTab.academics),
      body: SafeArea(
        child: Column(
          children: [
            const ParentTopBar(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ChildSwitcher(),
            ),
            ParentSectionHeader(
              title: 'Academics',
              tabController: _tabController,
              tabs: const [
                SectionTab('Assignments'),
                SectionTab('Results'),
                SectionTab('Timetable'),
                SectionTab('Attendance'),
                SectionTab('Student Quiz'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  ParentAssignmentsTab(),
                  ParentResultsTab(),
                  ParentTimetableTab(),
                  ParentAttendanceTab(),
                  _StudentQuizTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentQuizTab extends ConsumerWidget {
  const _StudentQuizTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);
    if (child == null || child.classId == null) {
      return const Center(
        child: Text('No class assigned yet.'),
      );
    }
    return StudentOfTheMonthBody(
      classId: child.classId!,
      className: child.className ?? '',
    );
  }
}
