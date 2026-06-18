part of '../combination_screen.dart';

class _SavedCandidatesPanel extends StatelessWidget {
  final List<BoardCard> cards;
  final List<BoardGroup> groups;
  final void Function(String groupId) onSelect;
  final void Function(String candidateId) onUnstar;
  const _SavedCandidatesPanel({
    required this.cards,
    required this.groups,
    required this.onSelect,
    required this.onUnstar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final starred = cards
        .where((c) => c.kind == CardKind.candidate && c.starred)
        .toList();
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.35),
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.bookmarks_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.7)),
                const SizedBox(width: 6),
                Text(
                  '후보 저장 모음',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${starred.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: starred.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        '후보의 별표를 누르면\n여기에 모입니다',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                    itemCount: starred.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (ctx, i) {
                      final c = starred[i];
                      final groupId = c.groupId;
                      return InkWell(
                        onTap: groupId == null ? null : () => onSelect(groupId),
                        borderRadius: BorderRadius.zero,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5B84B)
                                .withValues(alpha: 0.06),
                            border: Border.all(
                                color: const Color(0xFFE5B84B)
                                    .withValues(alpha: 0.35)),
                            borderRadius: BorderRadius.zero,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(Icons.star,
                                    size: 12, color: Color(0xFFE5B84B)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.92),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.star, size: 12),
                                color: const Color(0xFFE5B84B),
                                splashRadius: 12,
                                tooltip: '별 해제',
                                onPressed: () => onUnstar(c.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
