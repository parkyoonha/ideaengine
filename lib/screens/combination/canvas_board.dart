import 'package:flutter/material.dart';
import '../../constants/system_prompt.dart';
import '../../models/board_card.dart';
import '../../widgets/board_card_widget.dart';
import '../../widgets/draft_card_editor.dart';

class CanvasBoard extends StatefulWidget {
  final List<BoardCard> cards;
  final List<BoardGroup> groups;
  final Set<String> selectedIds;
  final String? focusGroupId;
  final ValueChanged<String> onToggleSelect;
  final ValueChanged<String> onDelete;
  final void Function(String id, Offset newPosition) onMove;
  final ValueChanged<String>? onMoveEnd;
  final VoidCallback onClearSelection;
  final VoidCallback? onAddCard;
  final void Function(String id, CardKind kind, String text)? onCommitDraft;
  final ValueChanged<String>? onCancelDraft;
  final void Function(String id, CardKind kind)? onDraftKindChanged;
  final ValueChanged<String>? onToggleStar;
  final ValueChanged<BoardCard>? onExpandCard;
  final ValueChanged<String>? onEditCard;
  final ValueChanged<String>? onSelectGroup;
  final void Function(String id, Offset delta)? onMoveGroup;
  final ValueChanged<String>? onMoveGroupEnd;
  final ValueChanged<String>? onDeleteGroup;
  final void Function(String groupId, String newText)? onGroupTopicChanged;
  final void Function(String groupId, String sourceCardId)?
      onGroupRemoveChip;
  final void Function(String groupId, CardKind kind, String text)?
      onGroupAddChip;
  final ValueChanged<String>? onGroupRegenerate;
  final bool generating;
  const CanvasBoard({
    super.key,
    required this.cards,
    required this.selectedIds,
    required this.onToggleSelect,
    required this.onDelete,
    required this.onMove,
    required this.onClearSelection,
    this.onMoveEnd,
    this.onAddCard,
    this.groups = const [],
    this.focusGroupId,
    this.onCommitDraft,
    this.onCancelDraft,
    this.onDraftKindChanged,
    this.onToggleStar,
    this.onExpandCard,
    this.onEditCard,
    this.onSelectGroup,
    this.onMoveGroup,
    this.onMoveGroupEnd,
    this.onDeleteGroup,
    this.onGroupTopicChanged,
    this.onGroupRemoveChip,
    this.onGroupAddChip,
    this.onGroupRegenerate,
    this.generating = false,
  });

  @override
  State<CanvasBoard> createState() => CanvasBoardState();
}

class CanvasBoardState extends State<CanvasBoard> {
  static const double _kCanvasMaxWidth = 5000;
  static const double _kMinPageHeight = 800;
  static const double _kBottomPadding = 200;
  final _scrollController = ScrollController();
  double _viewportWidth = 1000;
  double _viewportHeight = 800;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  double get _scale => 1.0;

  Offset computeSpawnPoint() {
    final scrollOffset =
        _scrollController.hasClients ? _scrollController.offset : 0.0;
    return Offset(_viewportWidth / 2, scrollOffset + _viewportHeight / 2);
  }

  double get pageWidth => _viewportWidth.clamp(400.0, _kCanvasMaxWidth);

  double computePageHeight() {
    double maxBottom = _kMinPageHeight;
    for (final c in _visibleCards) {
      final b = c.position.dy + c.size.height;
      if (b > maxBottom) maxBottom = b;
    }
    for (final g in _visibleGroups) {
      final b = g.position.dy + g.size.height;
      if (b > maxBottom) maxBottom = b;
    }
    return maxBottom + _kBottomPadding;
  }

  Iterable<BoardCard> get _visibleCards {
    final fg = widget.focusGroupId;
    return widget.cards.where((c) {
      if (fg == null) {
        if (c.groupId != null) return false;
        return true;
      }
      if (c.groupId != fg) return false;
      if (c.kind == CardKind.candidate) {
        final gi = widget.groups.indexWhere((g) => g.id == fg);
        if (gi >= 0) {
          final currentId = widget.groups[gi].currentCandidateId;
          if (currentId != null && c.id != currentId) return false;
        }
      }
      return true;
    });
  }

  Iterable<BoardGroup> get _visibleGroups {
    final fg = widget.focusGroupId;
    if (fg == null) return const [];
    return widget.groups.where((g) => g.id == fg);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (ctx, constraints) {
        _viewportWidth = constraints.maxWidth;
        _viewportHeight = constraints.maxHeight;
        final pageH = computePageHeight();
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: widget.onClearSelection,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: SizedBox(
                    width: pageWidth,
                    height: pageH,
                    child: Stack(
                      children: [
                    for (final g in _visibleGroups)
                      Positioned(
                        left: g.position.dx,
                        top: g.position.dy,
                        width: g.size.width,
                        height: g.size.height,
                        child: _GroupBox(
                          group: g,
                          sourceCards: widget.cards
                              .where((c) =>
                                  g.sourceCardIds.contains(c.id))
                              .toList(),
                          focused: g.id == widget.focusGroupId,
                          generating: widget.generating,
                          scaleProvider: () => _scale,
                          onTap: widget.onSelectGroup == null
                              ? null
                              : () => widget.onSelectGroup!(g.id),
                          onDelete: widget.onDeleteGroup == null
                              ? null
                              : () => widget.onDeleteGroup!(g.id),
                          onDragDelta: widget.onMoveGroup == null
                              ? null
                              : (delta) =>
                                  widget.onMoveGroup!(g.id, delta),
                          onDragEnd: widget.onMoveGroupEnd == null
                              ? null
                              : () => widget.onMoveGroupEnd!(g.id),
                          onTopicChanged: widget.onGroupTopicChanged == null
                              ? null
                              : (t) => widget.onGroupTopicChanged!(g.id, t),
                          onRemoveChip: widget.onGroupRemoveChip == null
                              ? null
                              : (id) => widget.onGroupRemoveChip!(g.id, id),
                          onAddChip: widget.onGroupAddChip == null
                              ? null
                              : (k, t) =>
                                  widget.onGroupAddChip!(g.id, k, t),
                          onRegenerate: widget.onGroupRegenerate == null
                              ? null
                              : () => widget.onGroupRegenerate!(g.id),
                        ),
                      ),
                    for (final card in _visibleCards)
                      if (card.kind == CardKind.candidate || card.isDraft)
                      Positioned(
                        key: ValueKey(card.id),
                        left: card.position.dx,
                        top: card.position.dy,
                        width: card.size.width,
                        height: card.size.height,
                        child: RepaintBoundary(
                          child: card.isDraft
                              ? _DraggableDraft(
                                  card: card,
                                  scaleProvider: () => _scale,
                                  onDragDelta: (delta) {
                                    widget.onMove(
                                      card.id,
                                      card.position + delta,
                                    );
                                  },
                                  onDragEnd: widget.onMoveEnd == null
                                      ? null
                                      : () => widget.onMoveEnd!(card.id),
                                  onCommit: (k, t) =>
                                      widget.onCommitDraft?.call(card.id, k, t),
                                  onCancel: () =>
                                      widget.onCancelDraft?.call(card.id),
                                  onKindChanged: (k) =>
                                      widget.onDraftKindChanged
                                          ?.call(card.id, k),
                                )
                              : _DraggableCard(
                                  card: card,
                                  selected:
                                      widget.selectedIds.contains(card.id),
                                  dimmed: false,
                                  scaleProvider: () => _scale,
                                  onTap: () =>
                                      widget.onToggleSelect(card.id),
                                  onDelete: () => widget.onDelete(card.id),
                                  onToggleStar: widget.onToggleStar == null
                                      ? null
                                      : () => widget.onToggleStar!(card.id),
                                  onExpand: widget.onExpandCard == null
                                      ? null
                                      : () => widget.onExpandCard!(card),
                                  onEdit: widget.onEditCard == null ||
                                          card.kind == CardKind.candidate
                                      ? null
                                      : () => widget.onEditCard!(card.id),
                                  onDragDelta:
                                      card.kind == CardKind.candidate
                                          ? null
                                          : (delta) {
                                              widget.onMove(
                                                card.id,
                                                card.position + delta,
                                              );
                                            },
                                  onDragEnd: card.kind == CardKind.candidate ||
                                          widget.onMoveEnd == null
                                      ? null
                                      : () => widget.onMoveEnd!(card.id),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
            if (_visibleCards.isEmpty && _visibleGroups.isEmpty)
              IgnorePointer(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.dashboard_customize_outlined,
                          size: 36,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.25),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.focusGroupId == null
                              ? '새 페이지'
                              : '비어있는 페이지',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '하단 인풋바 또는 + 카드로 시작',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.38),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GroupBox extends StatelessWidget {
  final BoardGroup group;
  final List<BoardCard> sourceCards;
  final bool focused;
  final bool generating;
  final double Function()? scaleProvider;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final void Function(Offset delta)? onDragDelta;
  final VoidCallback? onDragEnd;
  final ValueChanged<String>? onTopicChanged;
  final ValueChanged<String>? onRemoveChip;
  final void Function(CardKind kind, String text)? onAddChip;
  final VoidCallback? onRegenerate;
  const _GroupBox({
    required this.group,
    required this.focused,
    this.sourceCards = const [],
    this.generating = false,
    this.scaleProvider,
    this.onTap,
    this.onDelete,
    this.onDragDelta,
    this.onDragEnd,
    this.onTopicChanged,
    this.onRemoveChip,
    this.onAddChip,
    this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _GroupHeader(
            group: group,
            sourceCards: sourceCards,
            focused: focused,
            generating: generating,
            scaleProvider: scaleProvider,
            onTap: onTap,
            onDelete: onDelete,
            onDragDelta: onDragDelta,
            onDragEnd: onDragEnd,
            onTopicChanged: onTopicChanged,
            onRemoveChip: onRemoveChip,
            onAddChip: onAddChip,
            onRegenerate: onRegenerate,
          ),
        ),
      ],
    );
  }
}

class _GroupHeader extends StatefulWidget {
  final BoardGroup group;
  final List<BoardCard> sourceCards;
  final bool focused;
  final bool generating;
  final double Function()? scaleProvider;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final void Function(Offset delta)? onDragDelta;
  final VoidCallback? onDragEnd;
  final ValueChanged<String>? onTopicChanged;
  final ValueChanged<String>? onRemoveChip;
  final void Function(CardKind kind, String text)? onAddChip;
  final VoidCallback? onRegenerate;
  const _GroupHeader({
    required this.group,
    required this.focused,
    this.sourceCards = const [],
    this.generating = false,
    this.scaleProvider,
    this.onTap,
    this.onDelete,
    this.onDragDelta,
    this.onDragEnd,
    this.onTopicChanged,
    this.onRemoveChip,
    this.onAddChip,
    this.onRegenerate,
  });

  @override
  State<_GroupHeader> createState() => _GroupHeaderState();
}

class _GroupHeaderState extends State<_GroupHeader> {
  bool _hover = false;
  bool _editingTopic = false;
  late final TextEditingController _topicController =
      TextEditingController(text: _currentTopic());
  final _topicFocus = FocusNode();

  @override
  void didUpdateWidget(covariant _GroupHeader old) {
    super.didUpdateWidget(old);
    if (!_editingTopic) {
      final t = _currentTopic();
      if (_topicController.text != t) {
        _topicController.text = t;
      }
    }
  }

  @override
  void dispose() {
    _topicController.dispose();
    _topicFocus.dispose();
    super.dispose();
  }

  String _currentTopic() {
    final note = widget.sourceCards.firstWhere(
      (c) => c.kind == CardKind.note,
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    return note.text;
  }

  void _commitTopic() {
    final newText = _topicController.text.trim();
    final old = _currentTopic();
    if (newText.isNotEmpty && newText != old) {
      widget.onTopicChanged?.call(newText);
    } else {
      _topicController.text = old;
    }
    setState(() => _editingTopic = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final headerBg = widget.focused
        ? accent.withValues(alpha: 0.12)
        : (_hover
            ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
            : Colors.transparent);
    final chipCards = widget.sourceCards
        .where((c) => c.kind != CardKind.note)
        .toList();
    final showRegenerate =
        widget.group.dirty && widget.onRegenerate != null;

    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: widget.onDragDelta == null
            ? null
            : (d) {
                final s = widget.scaleProvider?.call() ?? 1.0;
                widget.onDragDelta!(d.delta / s);
              },
        onPanEnd: widget.onDragEnd == null
            ? null
            : (_) => widget.onDragEnd!(),
        onPanCancel: widget.onDragEnd,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
          decoration: BoxDecoration(
            color: headerBg,
            borderRadius: BorderRadius.zero,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _editingTopic
                        ? TextField(
                            controller: _topicController,
                            focusNode: _topicFocus,
                            autofocus: true,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              color: theme.colorScheme.onSurface,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 2),
                            ),
                            onSubmitted: (_) => _commitTopic(),
                            onEditingComplete: _commitTopic,
                          )
                        : InkWell(
                            onTap: widget.onTopicChanged == null
                                ? null
                                : () {
                                    setState(() => _editingTopic = true);
                                    _topicFocus.requestFocus();
                                  },
                            borderRadius: BorderRadius.zero,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 2, horizontal: 2),
                              child: Text(
                                _currentTopic().isEmpty
                                    ? widget.group.title
                                    : _currentTopic(),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                  color: theme.colorScheme.onSurface
                                      .withValues(
                                          alpha:
                                              widget.focused ? 0.95 : 0.8),
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.group.candidateCardIds.length}개 후보',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  if (showRegenerate) ...[
                    const SizedBox(width: 8),
                    _RegenerateButton(
                      generating: widget.generating,
                      onTap: widget.onRegenerate!,
                    ),
                  ],
                  const SizedBox(width: 4),
                  if (widget.onDelete != null &&
                      (_hover || widget.focused))
                    _HeaderIconButton(
                      icon: Icons.close,
                      tooltip: '그룹 삭제',
                      onTap: widget.onDelete!,
                    ),
                ],
              ),
              if (chipCards.isNotEmpty || widget.onAddChip != null) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final c in chipCards)
                      _GroupSourceChip(
                        card: c,
                        onRemove: widget.onRemoveChip == null
                            ? null
                            : () => widget.onRemoveChip!(c.id),
                      ),
                    if (widget.onAddChip != null)
                      _AddChipButton(onPick: widget.onAddChip!),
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

class _GroupSourceChip extends StatefulWidget {
  final BoardCard card;
  final VoidCallback? onRemove;
  const _GroupSourceChip({required this.card, this.onRemove});

  @override
  State<_GroupSourceChip> createState() => _GroupSourceChipState();
}

class _GroupSourceChipState extends State<_GroupSourceChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(context, widget.card.kind);
    final theme = Theme.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: p.accent.withValues(alpha: 0.1),
          border: Border.all(color: p.accent.withValues(alpha: 0.45)),
          borderRadius: BorderRadius.zero,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(p.icon, size: 9, color: p.accent),
            const SizedBox(width: 3),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                widget.card.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.85),
                  letterSpacing: -0.1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (widget.onRemove != null && _hover) ...[
              const SizedBox(width: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onRemove,
                child: Icon(
                  Icons.close,
                  size: 11,
                  color: p.accent.withValues(alpha: 0.8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RegenerateButton extends StatefulWidget {
  final bool generating;
  final VoidCallback onTap;
  const _RegenerateButton({required this.generating, required this.onTap});

  @override
  State<_RegenerateButton> createState() => _RegenerateButtonState();
}

class _RegenerateButtonState extends State<_RegenerateButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    return Tooltip(
      message: '변경 사항으로 후보 재생성',
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.generating ? null : widget.onTap,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _hover
                  ? accent.withValues(alpha: 0.22)
                  : accent.withValues(alpha: 0.14),
              border:
                  Border.all(color: accent.withValues(alpha: 0.55)),
              borderRadius: BorderRadius.zero,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.generating)
                  SizedBox(
                    width: 9,
                    height: 9,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.4,
                      color: accent,
                    ),
                  )
                else
                  Icon(Icons.refresh, size: 10, color: accent),
                const SizedBox(width: 4),
                Text(
                  widget.generating ? '재생성 중' : '재생성',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: accent,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddChipButton extends StatefulWidget {
  final void Function(CardKind kind, String text) onPick;
  const _AddChipButton({required this.onPick});

  @override
  State<_AddChipButton> createState() => _AddChipButtonState();
}

class _AddChipButtonState extends State<_AddChipButton> {
  bool _hover = false;

  Future<void> _open() async {
    final picked = await showDialog<MapEntry<CardKind, String>>(
      context: context,
      builder: (ctx) => const _ChipPickerDialog(),
    );
    if (picked != null) widget.onPick(picked.key, picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface.withValues(alpha: 0.55);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _open,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _hover
                ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
                : Colors.transparent,
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.5),
              style: BorderStyle.solid,
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 10, color: color),
              const SizedBox(width: 3),
              Text(
                '칩',
                style: TextStyle(
                  fontSize: 10.5,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipPickerDialog extends StatefulWidget {
  const _ChipPickerDialog();

  @override
  State<_ChipPickerDialog> createState() => _ChipPickerDialogState();
}

class _ChipPickerDialogState extends State<_ChipPickerDialog> {
  String _filter = '';
  final _filterController = TextEditingController();

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Iterable<String> _f(List<String> source) =>
      _filter.isEmpty ? source : source.where((s) => s.contains(_filter));

  Widget _section(BuildContext context, String label, CardKind kind,
      List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final p = paletteFor(context, kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
          child: Row(
            children: [
              Icon(p.icon, size: 11, color: p.accent),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: theme.colorScheme.onSurface
                      .withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (final item in items)
              _PickerChip(
                label: item,
                color: p.accent,
                onTap: () => Navigator.of(context)
                    .pop(MapEntry(kind, item)),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final industry = _f(kIndustryPool).toList();
    final psychology = _f(kPsychologyPool).toList();
    final object = _f(kObjectPool).toList();
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '칩 추가',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _filterController,
                autofocus: true,
                onChanged: (v) => setState(() => _filter = v.trim()),
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  hintText: '필터',
                  prefixIcon: Icon(Icons.search, size: 14),
                  prefixIconConstraints:
                      BoxConstraints(minWidth: 30, minHeight: 0),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _section(context, '산업·문화', CardKind.industry,
                          industry),
                      _section(context, '인간 심리',
                          CardKind.psychology, psychology),
                      _section(
                          context, '사물·물성', CardKind.object, object),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('취소'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerChip extends StatefulWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _PickerChip(
      {required this.label, required this.color, required this.onTap});

  @override
  State<_PickerChip> createState() => _PickerChipState();
}

class _PickerChipState extends State<_PickerChip> {
  bool _hover = false;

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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _hover
                ? widget.color.withValues(alpha: 0.2)
                : widget.color.withValues(alpha: 0.08),
            border: Border.all(
              color: widget.color
                  .withValues(alpha: _hover ? 0.7 : 0.4),
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_HeaderIconButton> createState() => _HeaderIconButtonState();
}

class _HeaderIconButtonState extends State<_HeaderIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _hover
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.zero,
            ),
            child: Icon(
              widget.icon,
              size: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ),
      ),
    );
  }
}

class _DraggableDraft extends StatelessWidget {
  final BoardCard card;
  final double Function() scaleProvider;
  final void Function(Offset delta) onDragDelta;
  final VoidCallback? onDragEnd;
  final void Function(CardKind kind, String text) onCommit;
  final VoidCallback onCancel;
  final ValueChanged<CardKind>? onKindChanged;
  const _DraggableDraft({
    required this.card,
    required this.scaleProvider,
    required this.onDragDelta,
    required this.onCommit,
    required this.onCancel,
    this.onDragEnd,
    this.onKindChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (d) {
        final s = scaleProvider();
        onDragDelta(d.delta / s);
      },
      onPanEnd: (_) => onDragEnd?.call(),
      onPanCancel: () => onDragEnd?.call(),
      child: DraftCardEditor(
        card: card,
        onCommit: onCommit,
        onCancel: onCancel,
        onKindChanged: onKindChanged,
      ),
    );
  }
}

class _DraggableCard extends StatelessWidget {
  final BoardCard card;
  final bool selected;
  final bool dimmed;
  final double Function() scaleProvider;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onToggleStar;
  final VoidCallback? onExpand;
  final VoidCallback? onEdit;
  final VoidCallback? onDragEnd;
  final void Function(Offset delta)? onDragDelta;
  const _DraggableCard({
    required this.card,
    required this.selected,
    required this.dimmed,
    required this.scaleProvider,
    required this.onTap,
    required this.onDelete,
    this.onDragDelta,
    this.onToggleStar,
    this.onExpand,
    this.onEdit,
    this.onDragEnd,
  });

  @override
  Widget build(BuildContext context) {
    final cardWidget = BoardCardWidget(
      card: card,
      selected: selected,
      dimmed: dimmed,
      onTap: onTap,
      onDelete: onDelete,
      onToggleStar: onToggleStar,
      onExpand: onExpand,
      onEdit: onEdit,
    );
    if (onDragDelta == null) {
      return cardWidget;
    }
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: GestureDetector(
        onPanUpdate: (d) {
          final s = scaleProvider();
          onDragDelta!(d.delta / s);
        },
        onPanEnd: (_) => onDragEnd?.call(),
        onPanCancel: () => onDragEnd?.call(),
        child: cardWidget,
      ),
    );
  }
}

class _AddCardFab extends StatefulWidget {
  final VoidCallback onTap;
  const _AddCardFab({required this.onTap});

  @override
  State<_AddCardFab> createState() => _AddCardFabState();
}

class _AddCardFabState extends State<_AddCardFab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    return Tooltip(
      message: '카드 추가',
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _hover
                  ? accent.withValues(alpha: 0.18)
                  : theme.colorScheme.surface,
              border: Border.all(
                color: accent.withValues(alpha: _hover ? 0.6 : 0.4),
                width: 1,
              ),
              borderRadius: BorderRadius.zero,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.add,
              size: 18,
              color: accent.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }
}
