import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/plan_access/plan_features.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../assignments/presentation/assignments_list_tab.dart';
import '../../exams/presentation/exams_list_tab.dart';

class AcademicsScreen extends ConsumerWidget {
  const AcademicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = ref.watch(planFeaturesProvider);
    // Default to showing Exams while the plan is still loading, so the tab
    // doesn't visibly pop in/out a moment after the screen first renders.
    final hasCbt = features.maybeWhen(
      data: (f) => f.contains(kFeatureCbt),
      orElse: () => true,
    );
    return _AcademicsTabbedView(key: ValueKey(hasCbt), hasCbt: hasCbt);
  }
}

class _AcademicsTabbedView extends StatefulWidget {
  final bool hasCbt;
  const _AcademicsTabbedView({super.key, required this.hasCbt});

  @override
  State<_AcademicsTabbedView> createState() => _AcademicsTabbedViewState();
}

class _AcademicsTabbedViewState extends State<_AcademicsTabbedView>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(
    length: widget.hasCbt ? 2 : 1,
    vsync: this,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: AppTab.academics),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Academics'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            const Tab(text: 'Assignments'),
            if (widget.hasCbt) const Tab(text: 'Exams'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const AssignmentsListTab(),
          if (widget.hasCbt) const ExamsListTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(
          _tabController.index == 0 ? Routes.assignmentCreate : Routes.examCreate,
        ),

        backgroundColor: Color(0xff1663B8), // Sets the background to blue
        foregroundColor: Colors.white, // Sets the icon color to white
        shape: const CircleBorder(), // Forces the FAB to be a perfect circle
        child: const Icon(Icons.add),
      ),
    );
  }
}
