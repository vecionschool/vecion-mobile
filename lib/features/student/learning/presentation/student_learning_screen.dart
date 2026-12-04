import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan_access/plan_features.dart';
import '../../../../shared/widgets/student_bottom_nav.dart';
import 'tabs/e_library_tab.dart';
import 'tabs/live_tab.dart';
import 'tabs/quiz_tab.dart';

class StudentLearningScreen extends ConsumerWidget {
  /// Which tab to open on: 'live', 'quiz' or 'library' (e.g. the dashboard's
  /// "See all" top students link opens 'quiz'). Defaults to the first tab.
  final String? initialTab;
  const StudentLearningScreen({super.key, this.initialTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = ref.watch(planFeaturesProvider);
    final hasOnlineLearning = features.maybeWhen(
      data: (f) => f.contains(kFeatureOnlineLearning),
      orElse: () => true,
    );
    final hasQuizzes = features.maybeWhen(
      data: (f) => f.contains(kFeatureQuizzes),
      orElse: () => true,
    );
    return _LearningTabbedView(
      key: ValueKey('$hasOnlineLearning-$hasQuizzes'),
      hasOnlineLearning: hasOnlineLearning,
      hasQuizzes: hasQuizzes,
      initialTab: initialTab,
    );
  }
}

class _LearningTabbedView extends StatefulWidget {
  final bool hasOnlineLearning;
  final bool hasQuizzes;
  final String? initialTab;
  const _LearningTabbedView({
    super.key,
    required this.hasOnlineLearning,
    required this.hasQuizzes,
    this.initialTab,
  });

  @override
  State<_LearningTabbedView> createState() => _LearningTabbedViewState();
}

class _LearningTabbedViewState extends State<_LearningTabbedView>
    with SingleTickerProviderStateMixin {
  late final int _tabCount =
      (widget.hasOnlineLearning ? 1 : 0) + (widget.hasQuizzes ? 2 : 0);
  late final _tabController = TabController(
    length: _tabCount,
    vsync: this,
    initialIndex: _initialIndex(),
  );

  int _initialIndex() {
    final tabs = [
      if (widget.hasOnlineLearning) 'live',
      if (widget.hasQuizzes) 'quiz',
      if (widget.hasQuizzes) 'library',
    ];
    final i = tabs.indexOf(widget.initialTab ?? '');
    return i < 0 ? 0 : i;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_tabCount == 0) {
      return Scaffold(
        bottomNavigationBar: const StudentBottomNav(
          current: StudentTab.learning,
        ),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Learning'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              "Live classes and quizzes aren't included in your school's current plan.",
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      bottomNavigationBar: const StudentBottomNav(current: StudentTab.learning),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Learning'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            if (widget.hasOnlineLearning) const Tab(text: 'Live'),
            if (widget.hasQuizzes) const Tab(text: 'Quiz'),
            if (widget.hasQuizzes) const Tab(text: 'E-Library'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          if (widget.hasOnlineLearning) const LiveTab(),
          if (widget.hasQuizzes) const QuizTab(),
          if (widget.hasQuizzes) const ELibraryTab(),
        ],
      ),
    );
  }
}
