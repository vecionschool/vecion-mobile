import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/models/school.dart';
import '../../../core/storage/school_storage.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/school_badge.dart';
import '../data/dummy_schools.dart';
import '../data/school_repository.dart';
import 'request_school_screen.dart';

class SchoolSelectScreen extends ConsumerStatefulWidget {
  const SchoolSelectScreen({super.key});

  @override
  ConsumerState<SchoolSelectScreen> createState() => _SchoolSelectScreenState();
}

class _SchoolSelectScreenState extends ConsumerState<SchoolSelectScreen> {
  final _controller = TextEditingController();
  String _query = '';
  School? _selected;
  bool _continuing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value.trim();
      _selected = null;
    });
  }

  List<School> _filter(List<School> schools) {
    if (_query.isEmpty) return schools;
    final q = _query.toLowerCase();
    return schools.where((s) => s.name.toLowerCase().contains(q)).toList();
  }

  void _onTapSchool(School school) {
    if (school.isDemo) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Demo entry'),
          content: const Text(
            "This is a demo entry and isn't connected to a real school yet.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => _selected = school);
  }

  Future<void> _handleContinue() async {
    final selected = _selected;
    if (selected == null) return;
    setState(() => _continuing = true);
    try {
      final fresh = await ref
          .read(schoolRepositoryProvider)
          .findBySlug(selected.slug);
      await ref.read(schoolStorageProvider).save(fresh);
      ref.read(selectedSchoolProvider.notifier).state = fresh;
      if (mounted) context.go(Routes.login);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not load that school right now. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _continuing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final realSchools = ref.watch(allRealSchoolsProvider);

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 24,
              left: 24,
              right: 24,
              bottom: 32,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  const Color(0xFF0E3F78),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                const Text(
                  'Welcome to Vecion! Select your school',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Find your school to get started',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 20),
                Material(
                  borderRadius: BorderRadius.circular(16),
                  child: TextField(
                    controller: _controller,
                    onChanged: _onQueryChanged,
                    decoration: const InputDecoration(
                      hintText: 'Search your school…',
                      prefixIcon: Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: realSchools.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => _ErrorState(
                onRetry: () => ref.invalidate(allRealSchoolsProvider),
              ),
              data: (real) {
                final merged = [...real, ...kDummySchools];
                final filtered = _filter(merged);
                return _SchoolGrid(
                  schools: filtered,
                  selected: _selected,
                  onTap: _onTapSchool,
                  emptyQuery: _query,
                );
              },
            ),
          ),
          if (_selected != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _continuing ? null : _handleContinue,
                  child: Text(_continuing ? 'Loading…' : 'Continue'),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                TextButton(
                  onPressed: () => _openRequestForm(context, _query),
                  child: const Text('Request your school to join Vecion?'),
                ),
                const Text(
                  'Contact your school administrator',
                  style: TextStyle(color: kGreyColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _openRequestForm(BuildContext context, String prefillName) {
  // Pushed imperatively: before a school is chosen the router only allows the
  // picker route, and this form is part of that same pre-login flow.
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => RequestSchoolScreen(initialSchoolName: prefillName)),
  );
}

class _SchoolGrid extends StatelessWidget {
  final List<School> schools;
  final School? selected;
  final ValueChanged<School> onTap;
  final String emptyQuery;

  const _SchoolGrid({
    required this.schools,
    required this.selected,
    required this.onTap,
    required this.emptyQuery,
  });

  @override
  Widget build(BuildContext context) {
    if (schools.isEmpty) {
      return _EmptyState(query: emptyQuery);
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 12.0;
            final cardWidth = (constraints.maxWidth - spacing) / 2;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: schools
                  .map(
                    (s) => _SchoolCard(
                      school: s,
                      selected: selected?.id == s.id,
                      onTap: () => onTap(s),
                      width: cardWidth,
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _SchoolCard extends StatelessWidget {
  final School school;
  final bool selected;
  final VoidCallback onTap;
  final double width;

  const _SchoolCard({
    required this.school,
    required this.selected,
    required this.onTap,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : const Color(0xFFE2E8F0),
            width: selected ? 2 : 1,
          ),
          color: selected ? const Color(0xFFEAF2FB) : Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SchoolBadge(
              school: school,
              size: 40,
              fallback: InitialsAvatar(name: school.name, size: 40),
            ),
            const SizedBox(height: 10),
            Text(
              school.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off,
                color: Color(0xFFDC2626),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Couldn't load schools",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Check your internet connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kGreyColor),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String query;
  const _EmptyState({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off, color: kGreyColor, size: 32),
            ),
            const SizedBox(height: 16),
            const Text(
              "We couldn't find your school",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Your school may not be on Vecion yet.',
              style: TextStyle(color: kGreyColor),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _openRequestForm(context, query),
              child: const Text('Request your school'),
            ),
          ],
        ),
      ),
    );
  }
}
