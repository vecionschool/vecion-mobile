import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// One tab in a [ParentSectionHeader] — [badgeCount] renders a small red
/// pill next to the label (0 or null hides it), matching the Figma mockups'
/// unread-count badges on Messages/Announcements.
class SectionTab {
  final String label;
  final int? badgeCount;
  const SectionTab(this.label, {this.badgeCount});
}

/// The solid-blue block under [ParentTopBar] on every Parent screen: a large
/// title, and — where the mockup shows them — underlined tabs with optional
/// unread badges. Distinct from [AppHeaderBar] (which has a back chevron and
/// is used for pushed detail screens): this is for the persona's own
/// tab-root screens, which never show a back button.
class ParentSectionHeader extends StatelessWidget {
  final String title;
  final List<SectionTab>? tabs;
  final TabController? tabController;

  const ParentSectionHeader({
    super.key,
    required this.title,
    this.tabs,
    this.tabController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.primary,
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: tabs == null ? 20 : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (tabs != null) ...[
            const SizedBox(height: 12),
            TabBar(
              controller: tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelPadding: const EdgeInsets.only(right: 24),
              tabs: tabs!
                  .map(
                    (t) => Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(t.label),
                          if (t.badgeCount != null && t.badgeCount! > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              constraints: const BoxConstraints(minWidth: 20),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: kErrorColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${t.badgeCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
