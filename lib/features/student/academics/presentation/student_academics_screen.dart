import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/student_bottom_nav.dart';
import '../../../shared/student_recognition/presentation/student_of_the_week_screen.dart';
import '../../profile/data/student_profile_repository.dart';
import 'student_academics_tabs/assignments_tab.dart';
import 'student_academics_tabs/exams_tab.dart';
import 'student_academics_tabs/my_subjects_tab.dart';
import 'student_academics_tabs/results_tab.dart';
import 'student_academics_tabs/timetable_tab.dart';

class StudentAcademicsScreen extends StatefulWidget {
  const StudentAcademicsScreen({super.key});

  @override
  State<StudentAcademicsScreen> createState() => _StudentAcademicsScreenState();
}

class _StudentAcademicsScreenState extends State<StudentAcademicsScreen>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(length: 6, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const StudentBottomNav(
        current: StudentTab.academics,
      ),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Academics'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'My Subjects'),
            Tab(text: 'Timetable'),
            Tab(text: 'Assignments'),
            Tab(text: 'Exams'),
            Tab(text: 'Results'),
            Tab(text: 'Student of the Week'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          MySubjectsTab(),
          StudentTimetableTab(),
          AssignmentsTab(),
          ExamsTab(),
          ResultsTab(),
          _StudentOfTheWeekTab(),
        ],
      ),
    );
  }
}

class _StudentOfTheWeekTab extends ConsumerWidget {
  const _StudentOfTheWeekTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myStudentProfileProvider);
    return profile.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myStudentProfileProvider),
          fallbackMessage: 'Could not load your class.',
        ),
      ),
      data: (p) {
        if (p.classId == null) {
          return const Center(
            child: Text(
              'No class assigned yet.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }
        return StudentOfTheWeekBody(
          classId: p.classId!,
          className: p.className ?? '',
        );
      },
    );
  }
}
