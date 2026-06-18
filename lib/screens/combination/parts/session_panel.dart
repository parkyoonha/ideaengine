part of '../combination_screen.dart';

class _SessionTabBar extends StatelessWidget {
  final List<BoardGroup> groups;
  final List<BoardCard> cards;
  final String? focusGroupId;
  final bool memoOpen;
  final VoidCallback onToggleMemo;
  final void Function(String groupId) onSelect;
  final void Function(String groupId) onClose;
  final VoidCallback onNewSession;

  const _SessionTabBar({
    required this.groups,
    required this.cards,
    required this.focusGroupId,
    required this.memoOpen,
    required this.onToggleMemo,
    required this.onSelect,
    required this.onClose,
    required this.onNewSession,
  });

  String _tabLabel(BoardGroup g) {
    final note = cards.firstWhere(
      (c) =>
          c.kind == CardKind.note && g.sourceCardIds.contains(c.id),
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    final topic = note.text.trim();
    if (topic.isNotEmpty) {
      return topic.length > 22 ? '${topic.substring(0, 22)}…' : topic;
    }
    return g.title;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              itemCount: groups.length,
              itemBuilder: (ctx, i) {
                final g = groups[i];
                return _SessionTab(
                  label: _tabLabel(g),
                  category: g.category,
                  format: g.format,
                  active: g.id == focusGroupId,
                  onTap: () => onSelect(g.id),
                  onClose: () => onClose(g.id),
                );
              },
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.sticky_note_2_outlined,
              size: 16,
              color: memoOpen
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            tooltip: memoOpen ? '메모 닫기' : '메모 열기',
            onPressed: onToggleMemo,
            splashRadius: 16,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              icon: const Icon(Icons.add, size: 16),
              tooltip: '새 세션',
              onPressed: onNewSession,
              splashRadius: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTab extends StatefulWidget {
  final String label;
  final String? category;
  final String? format;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClose;
  const _SessionTab({
    required this.label,
    required this.category,
    required this.format,
    required this.active,
    required this.onTap,
    required this.onClose,
  });

  @override
  State<_SessionTab> createState() => _SessionTabState();
}

class _SessionTabState extends State<_SessionTab> {
  bool _hover = false;

  IconData _iconFor(String? category) {
    switch (category) {
      case '서비스':
        return Icons.hub_outlined;
      case '제품':
        return Icons.inventory_2_outlined;
      case '콘텐츠':
        return Icons.movie_outlined;
      default:
        return Icons.bolt;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = widget.active;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          constraints: const BoxConstraints(maxWidth: 220),
          padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
          decoration: BoxDecoration(
            color: active
                ? theme.colorScheme.surfaceContainerHighest
                : (_hover
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
                    : Colors.transparent),
            border: Border.all(
              color: active
                  ? theme.colorScheme.outline.withValues(alpha: 0.65)
                  : Colors.transparent,
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconFor(widget.category),
                size: 12,
                color: active
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        active ? FontWeight.w600 : FontWeight.w500,
                    color: active
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.95)
                        : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              if (_hover || active)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Icon(
                      Icons.close,
                      size: 12,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.55),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionPanel extends StatefulWidget {
  final BoardGroup? group;
  final List<BoardGroup> groups;
  final List<BoardCard> cards;
  final bool generating;
  final VoidCallback? onRegenerate;
  final void Function(CardKind kind, String text) onAddCard;
  final void Function(
    String topic,
    List<MapEntry<CardKind, String>> chips,
    String? format,
  )? onCombineFromInput;
  final void Function(String candidateId) onSelectCandidate;
  final void Function(CardKind kind, String text)? onShowDecomposition;
  final void Function(String text)? onShowTopicDecomposition;
  final bool isWritingMode;
  final void Function(bool isWriting)? onWritingModeChanged;
  final VoidCallback? onClose;
  final void Function(String groupId)? onSelectGroup;
  const _SessionPanel({
    required this.group,
    required this.groups,
    required this.cards,
    required this.generating,
    required this.onRegenerate,
    required this.onAddCard,
    required this.onCombineFromInput,
    required this.onSelectCandidate,
    required this.onShowDecomposition,
    required this.onShowTopicDecomposition,
    required this.isWritingMode,
    this.onWritingModeChanged,
    this.onClose,
    this.onSelectGroup,
  });

  @override
  State<_SessionPanel> createState() => _SessionPanelState();
}

class _SessionPanelState extends State<_SessionPanel> {
  // GlobalKey preserves CanvasInputBar state (incl. _mode=picking)
  // even when it moves between layout positions.
  final _inputBarKey = GlobalKey();

  CanvasInputBar _buildInputBar({required bool fillAvailable}) =>
      CanvasInputBar(
        key: _inputBarKey,
        onSubmit: widget.onAddCard,
        onCombine: widget.onCombineFromInput,
        onShowDecomposition: widget.onShowDecomposition,
        onShowTopicDecomposition: widget.onShowTopicDecomposition,
        onWritingModeChanged: widget.onWritingModeChanged,
        generating: widget.generating,
        fillAvailable: fillAvailable,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final group = widget.group;
    final isWritingMode = widget.isWritingMode;

    if (group == null || group.id.isEmpty || isWritingMode) {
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
            if (isWritingMode) ...[
              // Header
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
                    Text(
                      'SESSIONS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const Spacer(),
                    if (widget.onClose != null)
                      _PanelIconButton(
                        icon: Icons.close,
                        tooltip: '패널 닫기',
                        onTap: widget.onClose!,
                      ),
                  ],
                ),
              ),
              // Session list
              Expanded(
                child: widget.groups.isEmpty
                    ? Center(
                        child: Text(
                          '세션이 없습니다',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.3),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.only(top: 4),
                        children: [
                          for (final g in widget.groups.reversed.take(8))
                            _SessionListTile(
                              group: g,
                              cards: widget.cards,
                              onTap: () => widget.onSelectGroup?.call(g.id),
                            ),
                          if (widget.groups.length > 8)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 4, 12, 8),
                              child: GestureDetector(
                                onTap: () {},
                                child: Text(
                                  '더 보기',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              // Input bar at bottom (writing mode)
              _buildInputBar(fillAvailable: false),
            ] else ...[
              // Picking mode (no session): fill the full panel
              Expanded(child: _buildInputBar(fillAvailable: true)),
            ],
          ],
        ),
      );
    }
    final g = group;
    final note = widget.cards.firstWhere(
      (c) => c.kind == CardKind.note && g.sourceCardIds.contains(c.id),
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    final chips = widget.cards
        .where((c) =>
            g.sourceCardIds.contains(c.id) && c.kind != CardKind.note)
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                Icon(Icons.dashboard_customize_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.7)),
                const SizedBox(width: 6),
                Text(
                  '현재 세션',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const Spacer(),
                if (widget.onRegenerate != null)
                  TextButton.icon(
                    icon: const Icon(Icons.refresh, size: 13),
                    label: const Text('재생성'),
                    onPressed: widget.generating ? null : widget.onRegenerate,
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
              children: [
                _SessionBlock(
                  label: '결과물 형식',
                  child: Text(
                    g.format == null
                        ? '미정'
                        : '${g.category ?? ""} › ${g.format!}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _SessionBlock(
                  label: '주제',
                  child: Text(
                    note.text.isEmpty ? '(없음)' : note.text,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.95),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _SessionBlock(
                  label: '칩',
                  child: chips.isEmpty
                      ? Text(
                          '(없음)',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.4),
                          ),
                        )
                      : Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: [
                            for (final c in chips)
                              Builder(builder: (context) {
                                final p = paletteFor(context, c.kind);
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: p.accent.withValues(alpha: 0.12),
                                    border: Border.all(
                                        color:
                                            p.accent.withValues(alpha: 0.5)),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        c.text,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.9),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                _SessionHistorySection(
                  group: g,
                  cards: widget.cards,
                  onSelect: widget.onSelectCandidate,
                ),
              ],
            ),
          ),
          _buildInputBar(fillAvailable: false),
        ],
      ),
    );
  }
}

class _SessionHistorySection extends StatelessWidget {
  final BoardGroup group;
  final List<BoardCard> cards;
  final void Function(String candidateId) onSelect;
  const _SessionHistorySection({
    required this.group,
    required this.cards,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final candidates = group.candidateCardIds
        .map((id) {
          final i = cards.indexWhere((c) => c.id == id);
          return i >= 0 ? cards[i] : null;
        })
        .whereType<BoardCard>()
        .toList();
    if (candidates.length <= 1) return const SizedBox.shrink();

    return _SessionBlock(
      label: '이전 조합 (${candidates.length})',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in candidates.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: _HistoryTile(
                candidate: c,
                isCurrent: c.id == group.currentCandidateId,
                onTap: () => onSelect(c.id),
              ),
            ),
          if (candidates.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '클릭하면 그 조합의 결과로 전환',
                style: TextStyle(
                  fontSize: 10,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatefulWidget {
  final BoardCard candidate;
  final bool isCurrent;
  final VoidCallback onTap;
  const _HistoryTile({
    required this.candidate,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  State<_HistoryTile> createState() => _HistoryTileState();
}

class _HistoryTileState extends State<_HistoryTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final snapshot = widget.candidate.chipSnapshot ?? const [];
    final accent = theme.colorScheme.onSurface.withValues(alpha: 0.75);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
          decoration: BoxDecoration(
            color: widget.isCurrent
                ? accent.withValues(alpha: 0.10)
                : (_hover
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
                    : Colors.transparent),
            border: Border.all(
              color: widget.isCurrent
                  ? accent.withValues(alpha: 0.5)
                  : theme.colorScheme.outline.withValues(alpha: 0.3),
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.isCurrent
                        ? Icons.radio_button_checked
                        : Icons.history,
                    size: 11,
                    color: widget.isCurrent
                        ? accent
                        : theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    widget.candidate.subtitle ?? '',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: widget.isCurrent
                          ? accent
                          : theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                    ),
                  ),
                  if (widget.isCurrent) ...[
                    const SizedBox(width: 6),
                    Text(
                      '현재',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ],
                ],
              ),
              if (snapshot.isNotEmpty) ...[
                const SizedBox(height: 5),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final e in snapshot)
                      Builder(builder: (context) {
                        final p = paletteFor(context, e.key);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(alpha: 0.10),
                            border: Border.all(
                                color: p.accent.withValues(alpha: 0.4)),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                e.value,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionBlock extends StatelessWidget {
  final String label;
  final Widget child;
  const _SessionBlock({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _PanelIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _PanelIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_PanelIconButton> createState() => _PanelIconButtonState();
}

class _PanelIconButtonState extends State<_PanelIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: _hover
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.07)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              widget.icon,
              size: 14,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionListTile extends StatefulWidget {
  final BoardGroup group;
  final List<BoardCard> cards;
  final VoidCallback onTap;
  const _SessionListTile({
    required this.group,
    required this.cards,
    required this.onTap,
  });

  @override
  State<_SessionListTile> createState() => _SessionListTileState();
}

class _SessionListTileState extends State<_SessionListTile> {
  bool _hover = false;

  String _title() {
    final note = widget.cards.firstWhere(
      (c) =>
          c.kind == CardKind.note &&
          widget.group.sourceCardIds.contains(c.id),
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    final topic = note.text.trim();
    if (topic.isNotEmpty) {
      return topic.length > 40 ? '${topic.substring(0, 40)}…' : topic;
    }
    return widget.group.title;
  }

  String _timeAgo() {
    final diff = DateTime.now().difference(widget.group.createdAt);
    if (diff.inDays >= 1) return '${diff.inDays}일 전';
    if (diff.inHours >= 1) return '${diff.inHours}시간 전';
    if (diff.inMinutes >= 1) return '${diff.inMinutes}분 전';
    return '방금';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          color: _hover
              ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
              : Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _title(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(
                    _timeAgo(),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                  if (widget.group.format != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '✦',
                      style: TextStyle(
                        fontSize: 9,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.3),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        widget.group.format!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
