import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan_access/plan_features.dart';
import '../../../../shared/widgets/parent_bottom_nav.dart';
import '../../shared/child_switcher.dart';
import '../../shared/parent_section_header.dart';
import '../../shared/parent_top_bar.dart';
import 'tabs/attendance_tab.dart';
import 'tabs/library_fines_tab.dart';

class ParentSchoolLifeScreen extends ConsumerWidget {
  const ParentSchoolLifeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = ref.watch(planFeaturesProvider);
    final hasLibrary = features.maybeWhen(
      data: (f) => f.contains(kFeatureLibrary),
      orElse: () => true,
    );
    return _SchoolLifeTabbedView(key: ValueKey(hasLibrary), hasLibrary: hasLibrary);
  }
}

class _SchoolLifeTabbedView extends StatefulWidget {
  final bool hasLibrary;
  const _SchoolLifeTabbedView({super.key, required this.hasLibrary});

  @override
  State<_SchoolLifeTabbedView> createState() => _SchoolLifeTabbedViewState();
}

class _SchoolLifeTabbedViewState extends State<_SchoolLifeTabbedView>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(
    length: widget.hasLibrary ? 2 : 1,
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
      bottomNavigationBar: const ParentBottomNav(current: ParentTab.schoolLife),
      body: SafeArea(
        child: Column(
          children: [
            const ParentTopBar(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ChildSwitcher(),
            ),
            ParentSectionHeader(
              title: 'School Life',
              tabController: _tabController,
              tabs: [
                const SectionTab('Attendance'),
                if (widget.hasLibrary) const SectionTab('Library Fines'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  const ParentAttendanceTab(),
                  if (widget.hasLibrary) const ParentLibraryFinesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
