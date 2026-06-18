import 'package:flutter/material.dart';
import '../../models/board_card.dart';
import '../../widgets/board_card_widget.dart';
import '../../widgets/draft_card_editor.dart';

class MobileBoard extends StatelessWidget {
  final List<BoardCard> cards;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggleSelect;
  final ValueChanged<String> onDelete;
  final VoidCallback onAddTap;
  final void Function(String id, CardKind kind, String text)? onCommitDraft;
  final ValueChanged<String>? onCancelDraft;
  final void Function(String id, CardKind kind)? onDraftKindChanged;
  final ValueChanged<String>? onToggleStar;
  final ValueChanged<BoardCard>? onExpandCard;
  final ValueChanged<String>? onEditCard;
  const MobileBoard({
    super.key,
    required this.cards,
    required this.selectedIds,
    required this.onToggleSelect,
    required this.onDelete,
    required this.onAddTap,
    this.onCommitDraft,
    this.onCancelDraft,
    this.onDraftKindChanged,
    this.onToggleStar,
    this.onExpandCard,
    this.onEditCard,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (cards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.dashboard_customize_outlined,
                  size: 56, color: theme.colorScheme.secondary),
              const SizedBox(height: 16),
              Text(
                '카드를 추가해\n산업·심리를 충돌시켜 보세요',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAddTap,
                icon: const Icon(Icons.add),
                label: const Text('카드 추가'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 16),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final c = cards[i];
        if (c.isDraft) {
          return SizedBox(
            height: 150,
            child: DraftCardEditor(
              card: c,
              onCommit: (k, t) => onCommitDraft?.call(c.id, k, t),
              onCancel: () => onCancelDraft?.call(c.id),
              onKindChanged: (k) => onDraftKindChanged?.call(c.id, k),
            ),
          );
        }
        final isSel = selectedIds.contains(c.id);
        return _MobileCardTile(
          card: c,
          selected: isSel,
          onTap: () => onToggleSelect(c.id),
          onDelete: () => onDelete(c.id),
          onToggleStar: onToggleStar == null
              ? null
              : () => onToggleStar!(c.id),
          onExpand:
              onExpandCard == null ? null : () => onExpandCard!(c),
          onEdit: onEditCard == null || c.kind == CardKind.candidate
              ? null
              : () => onEditCard!(c.id),
        );
      },
    );
  }
}

class _MobileCardTile extends StatelessWidget {
  final BoardCard card;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onToggleStar;
  final VoidCallback? onExpand;
  final VoidCallback? onEdit;
  const _MobileCardTile({
    required this.card,
    required this.selected,
    required this.onTap,
    required this.onDelete,
    this.onToggleStar,
    this.onExpand,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isTag = card.kind == CardKind.industry ||
        card.kind == CardKind.psychology;
    final isCandidate = card.kind == CardKind.candidate;
    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: isTag ? 52 : (isCandidate ? 240 : 100),
        ),
        child: BoardCardWidget(
          card: card,
          selected: selected,
          onTap: onTap,
          onDelete: onDelete,
          onToggleStar: onToggleStar,
          onExpand: onExpand,
          onEdit: onEdit,
        ),
      ),
    );
  }
}
