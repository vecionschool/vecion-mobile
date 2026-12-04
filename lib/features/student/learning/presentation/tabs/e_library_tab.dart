import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/routes.dart';
import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/learning_repository.dart';
import '../../data/past_questions_models.dart';

/// Backend exam board values; 'All' shows every paper. Labels come from examBoardDisplayName.
const _kExamBoardFilters = [
  'All',
  'waec',
  'neco',
  'jamb',
  'post_utme',
  'bece',
  'common_entrance',
  'sample',
];

class ELibraryTab extends ConsumerStatefulWidget {
  const ELibraryTab({super.key});

  @override
  ConsumerState<ELibraryTab> createState() => _ELibraryTabState();
}

class _ELibraryTabState extends ConsumerState<ELibraryTab> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final papers = ref.watch(pastQuestionPapersProvider);

    return papers.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(pastQuestionPapersProvider),
          fallbackMessage: 'Could not load the E-Library.',
        ),
      ),
      data: (list) {
        final visible = _filter == 'All'
            ? list
            : list.where((p) => p.examBoard == _filter).toList();

        return Column(
          children: [
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _kExamBoardFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final label = _kExamBoardFilters[index];
                  final selected = label == _filter;
                  return ChoiceChip(
                    label: Text(
                      label == 'All' ? label : examBoardDisplayName(label),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = label),
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: Colors.white,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selected
                            ? Theme.of(context).colorScheme.primary
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const Center(
                      child: Text(
                        'No papers in this category yet.',
                        style: TextStyle(color: kGreyColor),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: visible.length,
                      itemBuilder: (context, index) =>
                          _PaperTile(paper: visible[index]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PaperTile extends StatelessWidget {
  final PastQuestionPaper paper;
  const _PaperTile({required this.paper});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2FB),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        paper.examBoardLabel,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  paper.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${paper.questionCount} Questions',
                  style: const TextStyle(color: kGreyColor, fontSize: 12),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.push(
              Routes.studentPastQuestionPaper,
              extra: {'paperId': paper.paperId, 'title': paper.title},
            ),
            child: const Text('Read Now'),
          ),
        ],
      ),
    );
  }
}
