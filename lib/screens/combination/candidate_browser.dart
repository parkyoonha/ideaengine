import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../constants/system_prompt.dart';
import '../../models/board_card.dart';
import '../../services/openai_service.dart';
import '../../utils/result_parser.dart' show extractCollisionElements;
import '../../widgets/board_card_widget.dart' show paletteFor;

class CandidateBrowser extends StatefulWidget {
  final BoardGroup group;
  final List<BoardCard> sourceCards;
  final BoardCard? currentCandidate;
  final bool generating;
  final List<WireframeScreen>? Function(String candidateId, WireframeMode mode)
      getWireframes;
  final bool Function(String candidateId, WireframeMode mode)
      isWireframeLoading;
  final Future<void> Function(BoardCard candidate, WireframeMode mode)
      onGenerateWireframes;
  final ValueChanged<BoardCard>? onExpandCandidate;
  final ValueChanged<String>? onToggleStar;
  final ValueChanged<String>? onDeleteCandidate;
  final ValueChanged<String>? onTopicChanged;
  final ValueChanged<String>? onRemoveChip;
  final void Function(String sourceCardId, CardKind kind, String text)?
      onReplaceChip;
  final void Function(CardKind kind, String text)? onAddChip;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDeleteGroup;
  final void Function(String candidateId, CardKind kind, String text)?
      onAddCandidateChip;
  final void Function(String candidateId, int chipIndex)? onRemoveCandidateChip;
  final void Function(String candidateId, int chipIndex, CardKind kind,
      String text)? onReplaceCandidateChip;
  final Future<void> Function(BoardCard candidate)? onRegenerateCandidate;
  final void Function(String cardId, String axis)? onSetSourceAxis;
  final void Function(String cardId)? onRandomizeSourceAxis;
  final Map<String, ChipDecomposition> decompositions;
  final Set<String> decomposingKeys;
  final Future<void> Function(CardKind kind, String text)?
      onEnsureDecomposition;

  const CandidateBrowser({
    super.key,
    required this.group,
    required this.sourceCards,
    required this.currentCandidate,
    required this.generating,
    required this.getWireframes,
    required this.isWireframeLoading,
    required this.onGenerateWireframes,
    this.onExpandCandidate,
    this.onToggleStar,
    this.onDeleteCandidate,
    this.onTopicChanged,
    this.onRemoveChip,
    this.onReplaceChip,
    this.onAddChip,
    this.onRegenerate,
    this.onDeleteGroup,
    this.onAddCandidateChip,
    this.onRemoveCandidateChip,
    this.onReplaceCandidateChip,
    this.onRegenerateCandidate,
    this.onSetSourceAxis,
    this.onRandomizeSourceAxis,
    this.decompositions = const {},
    this.decomposingKeys = const {},
    this.onEnsureDecomposition,
  });

  @override
  State<CandidateBrowser> createState() => _CandidateBrowserState();
}

class _CandidateBrowserState extends State<CandidateBrowser> {
  String _tab = 'body'; // body | wireframe
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      setState(() => _tab = _tab == 'body' ? 'wireframe' : 'body');
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final cand = widget.currentCandidate;
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _onKey,
      child: Column(
        children: [
          _BrowserHeader(
            group: widget.group,
            sourceCards: widget.sourceCards,
            generating: widget.generating,
            onTopicChanged: widget.onTopicChanged,
            onRemoveChip: widget.onRemoveChip,
            onReplaceChip: widget.onReplaceChip,
            onAddChip: widget.onAddChip,
            onRegenerate: widget.onRegenerate,
            onDelete: widget.onDeleteGroup,
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: cand == null
                      ? const _EmptyState()
                      : _FocusPane(
                          candidate: cand,
                          tab: _tab,
                          generating: widget.generating,
                          onTabChanged: (t) => setState(() => _tab = t),
                          getWireframes: (mode) =>
                              widget.getWireframes(cand.id, mode),
                          isWireframeLoading: (mode) =>
                              widget.isWireframeLoading(cand.id, mode),
                          onGenerateWireframes: (mode) =>
                              widget.onGenerateWireframes(cand, mode),
                          onExpand: widget.onExpandCandidate == null
                              ? null
                              : () => widget.onExpandCandidate!(cand),
                          onToggleStar: widget.onToggleStar == null
                              ? null
                              : () => widget.onToggleStar!(cand.id),
                          onDelete: widget.onDeleteCandidate == null
                              ? null
                              : () => widget.onDeleteCandidate!(cand.id),
                          onAddChip: widget.onAddCandidateChip == null
                              ? null
                              : (k, t) => widget.onAddCandidateChip!(
                                  cand.id, k, t),
                          onRemoveChip: widget.onRemoveCandidateChip == null
                              ? null
                              : (i) =>
                                  widget.onRemoveCandidateChip!(cand.id, i),
                          onReplaceChip: widget.onReplaceCandidateChip == null
                              ? null
                              : (i, k, t) => widget.onReplaceCandidateChip!(
                                  cand.id, i, k, t),
                          onRegenerate: widget.onRegenerateCandidate == null
                              ? null
                              : () => widget.onRegenerateCandidate!(cand),
                          sourceChips: widget.sourceCards
                              .where((c) => c.kind != CardKind.note)
                              .toList(),
                        ),
                ),
                const VerticalDivider(width: 1, thickness: 1),
                SizedBox(
                  width: 260,
                  child: _AxesPanel(
                    sourceCards: widget.sourceCards
                        .where((c) => c.kind != CardKind.note)
                        .toList(),
                    generating: widget.generating,
                    onSetAxis: widget.onSetSourceAxis,
                    onRandomize: widget.onRandomizeSourceAxis,
                    decompositions: widget.decompositions,
                    decomposingKeys: widget.decomposingKeys,
                    onEnsureDecomposition: widget.onEnsureDecomposition,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrowserHeader extends StatefulWidget {
  final BoardGroup group;
  final List<BoardCard> sourceCards;
  final bool generating;
  final ValueChanged<String>? onTopicChanged;
  final ValueChanged<String>? onRemoveChip;
  final void Function(String sourceCardId, CardKind kind, String text)?
      onReplaceChip;
  final void Function(CardKind kind, String text)? onAddChip;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDelete;
  const _BrowserHeader({
    required this.group,
    required this.sourceCards,
    required this.generating,
    this.onTopicChanged,
    this.onRemoveChip,
    this.onReplaceChip,
    this.onAddChip,
    this.onRegenerate,
    this.onDelete,
  });

  @override
  State<_BrowserHeader> createState() => _BrowserHeaderState();
}

class _BrowserHeaderState extends State<_BrowserHeader> {
  bool _editing = false;
  late final TextEditingController _topicCtrl =
      TextEditingController(text: _topic());
  final _topicFocus = FocusNode();

  String _topic() {
    final note = widget.sourceCards.firstWhere(
      (c) => c.kind == CardKind.note,
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    return note.text;
  }

  @override
  void didUpdateWidget(covariant _BrowserHeader old) {
    super.didUpdateWidget(old);
    if (!_editing) {
      final t = _topic();
      if (_topicCtrl.text != t) _topicCtrl.text = t;
    }
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    _topicFocus.dispose();
    super.dispose();
  }

  void _commit() {
    final t = _topicCtrl.text.trim();
    final old = _topic();
    if (t.isNotEmpty && t != old) {
      widget.onTopicChanged?.call(t);
    } else {
      _topicCtrl.text = old;
    }
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dirty = widget.group.dirty && widget.onRegenerate != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt,
                  size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
              const SizedBox(width: 6),
              Expanded(
                child: _editing
                    ? TextField(
                        controller: _topicCtrl,
                        focusNode: _topicFocus,
                        autofocus: true,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                          color: theme.colorScheme.onSurface,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onSubmitted: (_) => _commit(),
                        onEditingComplete: _commit,
                      )
                    : InkWell(
                        onTap: widget.onTopicChanged == null
                            ? null
                            : () {
                                setState(() => _editing = true);
                                _topicFocus.requestFocus();
                              },
                        borderRadius: BorderRadius.zero,
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            _topic().isEmpty
                                ? widget.group.title
                                : _topic(),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              if (dirty)
                _PillButton(
                  icon: widget.generating ? null : Icons.refresh,
                  label: widget.generating ? '재생성 중' : '재생성',
                  emphasized: true,
                  loading: widget.generating,
                  onTap: widget.generating ? null : widget.onRegenerate,
                ),
              const SizedBox(width: 6),
              if (widget.onDelete != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 14),
                  tooltip: '페이지 삭제',
                  onPressed: widget.onDelete,
                  splashRadius: 16,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color color;
  const _InfoPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.38)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

class _AddChipPill extends StatefulWidget {
  final void Function(CardKind kind, String text) onPick;
  const _AddChipPill({required this.onPick});

  @override
  State<_AddChipPill> createState() => _AddChipPillState();
}

class _AddChipPillState extends State<_AddChipPill> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          // ignore: use_build_context_synchronously
          final picked = await showDialog<MapEntry<CardKind, String>>(
            context: context,
            builder: (_) => const _ChipPickerDialog(),
          );
          if (picked != null) widget.onPick(picked.key, picked.value);
        },
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: _hover
                ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
                : Colors.transparent,
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.55),
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 11, color: c),
              const SizedBox(width: 4),
              Text('칩',
                  style: TextStyle(
                      fontSize: 11.5,
                      color: c,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillButton extends StatefulWidget {
  final IconData? icon;
  final String label;
  final bool emphasized;
  final bool loading;
  final VoidCallback? onTap;
  const _PillButton({
    required this.label,
    this.icon,
    this.emphasized = false,
    this.loading = false,
    this.onTap,
  });

  @override
  State<_PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<_PillButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.colorScheme.onSurface;
    final enabled = widget.onTap != null;
    return MouseRegion(
      cursor: enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.emphasized
                ? (_hover
                    ? base.withValues(alpha: 0.14)
                    : base.withValues(alpha: 0.08))
                : (_hover
                    ? base.withValues(alpha: 0.08)
                    : Colors.transparent),
            border: Border.all(
              color: widget.emphasized
                  ? base.withValues(alpha: 0.45)
                  : theme.colorScheme.outline.withValues(alpha: 0.5),
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.loading)
                SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.4,
                    color: base,
                  ),
                )
              else if (widget.icon != null)
                Icon(widget.icon, size: 12, color: base),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: base,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AxesPanel extends StatelessWidget {
  final List<BoardCard> sourceCards;
  final bool generating;
  final void Function(String cardId, String axis)? onSetAxis;
  final void Function(String cardId)? onRandomize;
  final Map<String, ChipDecomposition> decompositions;
  final Set<String> decomposingKeys;
  final Future<void> Function(CardKind kind, String text)?
      onEnsureDecomposition;
  const _AxesPanel({
    required this.sourceCards,
    required this.generating,
    required this.onSetAxis,
    required this.onRandomize,
    this.decompositions = const {},
    this.decomposingKeys = const {},
    this.onEnsureDecomposition,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (sourceCards.isEmpty) {
      return Container(
        color: theme.colorScheme.surface.withValues(alpha: 0.4),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: Text(
          '분해 가능한 칩이 없습니다',
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      );
    }
    return Container(
      color: theme.colorScheme.surface.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.tune,
                    size: 12,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                const SizedBox(width: 5),
                Text(
                  '분해 축',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                if (generating) ...[
                  const Spacer(),
                  const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(strokeWidth: 1.4),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: sourceCards.length,
              itemBuilder: (ctx, i) {
                final c = sourceCards[i];
                final key = ChipDecomposition.keyOf(c.kind, c.text);
                return _ChipAxesSection(
                  card: c,
                  generating: generating,
                  onSetAxis: onSetAxis,
                  onRandomize: onRandomize,
                  decomposition: decompositions[key],
                  decomposing: decomposingKeys.contains(key),
                  onEnsureDecomposition: onEnsureDecomposition == null
                      ? null
                      : () => onEnsureDecomposition!(c.kind, c.text),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipAxesSection extends StatelessWidget {
  final BoardCard card;
  final bool generating;
  final void Function(String cardId, String axis)? onSetAxis;
  final void Function(String cardId)? onRandomize;
  final ChipDecomposition? decomposition;
  final bool decomposing;
  final VoidCallback? onEnsureDecomposition;
  const _ChipAxesSection({
    required this.card,
    required this.generating,
    required this.onSetAxis,
    required this.onRandomize,
    this.decomposition,
    this.decomposing = false,
    this.onEnsureDecomposition,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, card.kind);
    final axes = axesFor(card.kind) ?? const [];
    final selected = card.selectedAxis ?? (axes.isNotEmpty ? axes.first : '');
    final principles = decomposition?.axisToPrinciple ?? const {};
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
            child: Row(
              children: [
                Icon(p.icon, size: 11, color: p.accent),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    card.text,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.92),
                    ),
                  ),
                ),
                if (onRandomize != null)
                  Tooltip(
                    message: '랜덤 축',
                    waitDuration: const Duration(milliseconds: 300),
                    child: InkWell(
                      onTap: generating ? null : () => onRandomize!(card.id),
                      borderRadius: BorderRadius.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.casino_outlined,
                          size: 13,
                          color: generating
                              ? theme.colorScheme.onSurface
                                  .withValues(alpha: 0.25)
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (decomposition == null && onEnsureDecomposition != null)
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 6),
              child: InkWell(
                onTap: decomposing ? null : onEnsureDecomposition,
                borderRadius: BorderRadius.zero,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: p.accent.withValues(alpha: 0.4),
                    ),
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (decomposing)
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.3,
                            color: p.accent,
                          ),
                        )
                      else
                        Icon(Icons.auto_awesome,
                            size: 11, color: p.accent),
                      const SizedBox(width: 5),
                      Text(
                        decomposing ? '분해 중…' : '분해 원리 보기',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: p.accent.withValues(alpha: 0.95),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          for (final axis in axes)
            _AxisRadio(
              axis: axis,
              principle: principles[axis],
              selected: axis == selected,
              accent: p.accent,
              onTap: generating || onSetAxis == null
                  ? null
                  : () => onSetAxis!(card.id, axis),
            ),
        ],
      ),
    );
  }
}

class _AxisRadio extends StatefulWidget {
  final String axis;
  final String? principle;
  final bool selected;
  final Color accent;
  final VoidCallback? onTap;
  const _AxisRadio({
    required this.axis,
    required this.principle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_AxisRadio> createState() => _AxisRadioState();
}

class _AxisRadioState extends State<_AxisRadio> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: widget.selected
                ? widget.accent.withValues(alpha: 0.14)
                : (_hover && enabled
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
                    : Colors.transparent),
            border: Border.all(
              color: widget.selected
                  ? widget.accent.withValues(alpha: 0.55)
                  : theme.colorScheme.outline.withValues(alpha: 0.25),
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.selected
                          ? widget.accent
                          : theme.colorScheme.onSurface
                              .withValues(alpha: 0.4),
                      width: 1.4,
                    ),
                    color:
                        widget.selected ? widget.accent : Colors.transparent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.axis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: enabled
                            ? theme.colorScheme.onSurface
                                .withValues(alpha: 0.9)
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.4),
                      ),
                    ),
                    if (widget.principle != null &&
                        widget.principle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.principle!,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.4,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusPane extends StatelessWidget {
  final BoardCard candidate;
  final String tab;
  final bool generating;
  final ValueChanged<String> onTabChanged;
  final List<WireframeScreen>? Function(WireframeMode mode) getWireframes;
  final bool Function(WireframeMode mode) isWireframeLoading;
  final Future<void> Function(WireframeMode mode) onGenerateWireframes;
  final VoidCallback? onExpand;
  final VoidCallback? onToggleStar;
  final VoidCallback? onDelete;
  final void Function(CardKind kind, String text)? onAddChip;
  final void Function(int chipIndex)? onRemoveChip;
  final void Function(int chipIndex, CardKind kind, String text)?
      onReplaceChip;
  final VoidCallback? onRegenerate;
  final List<BoardCard> sourceChips;
  const _FocusPane({
    required this.candidate,
    required this.tab,
    required this.generating,
    required this.onTabChanged,
    required this.getWireframes,
    required this.isWireframeLoading,
    required this.onGenerateWireframes,
    required this.sourceChips,
    this.onExpand,
    this.onToggleStar,
    this.onDelete,
    this.onAddChip,
    this.onRemoveChip,
    this.onReplaceChip,
    this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 14, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  candidate.text,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (onToggleStar != null)
                IconButton(
                  icon: Icon(
                    candidate.starred ? Icons.star : Icons.star_border,
                    size: 16,
                    color: candidate.starred
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.8)
                        : theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                  splashRadius: 16,
                  onPressed: onToggleStar,
                  tooltip: '즐겨찾기',
                ),
              if (onExpand != null)
                IconButton(
                  icon: const Icon(Icons.unfold_more, size: 16),
                  splashRadius: 16,
                  onPressed: onExpand,
                  tooltip: '딥다이브 발전',
                ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 16),
                  splashRadius: 16,
                  onPressed: onDelete,
                  tooltip: '후보 삭제',
                ),
            ],
          ),
        ),
        if (sourceChips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 2, 14, 4),
            child: Wrap(
              spacing: 5,
              runSpacing: 4,
              children: [
                for (final c in sourceChips)
                  Builder(builder: (ctx) {
                    final p = paletteFor(ctx, c.kind);
                    return _InfoPill(label: c.text, color: p.accent);
                  }),
              ],
            ),
          ),
        if (onAddChip != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 14, 6),
            child: _CandidateChipRow(
              extraChips: candidate.extraChips,
              generating: generating,
              onAdd: onAddChip!,
              onRemove: onRemoveChip,
              onReplace: onReplaceChip,
              onRegenerate: candidate.extraChips.isEmpty ? null : onRegenerate,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 14, 6),
          child: Row(
            children: [
              _TabButton(
                label: '본문',
                icon: Icons.subject,
                selected: tab == 'body',
                onTap: () => onTabChanged('body'),
              ),
              const SizedBox(width: 4),
              _TabButton(
                label: '와이어프레임',
                icon: Icons.dashboard_outlined,
                selected: tab == 'wireframe',
                onTap: () => onTabChanged('wireframe'),
              ),
              const Spacer(),
            ],
          ),
        ),
        Expanded(
          child: tab == 'body'
              ? _BodyView(body: candidate.body ?? '')
              : _WireframePane(
                  getWireframes: getWireframes,
                  isLoading: isWireframeLoading,
                  onGenerate: onGenerateWireframes,
                ),
        ),
      ],
    );
  }
}

class _TabButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _TabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_TabButton> createState() => _TabButtonState();
}

class _TabButtonState extends State<_TabButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface
            .withValues(alpha: _hover ? 0.8 : 0.55);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: widget.selected ? theme.colorScheme.onSurface : Colors.transparent,
                width: 1.6,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 13, color: color),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyView extends StatelessWidget {
  final String body;
  const _BodyView({required this.body});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final elements = extractCollisionElements(body);
    return Scrollbar(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (elements.isNotEmpty)
              _CollisionBadge(elements: elements, theme: theme),
            Markdown(
              data: body,
              padding: EdgeInsets.fromLTRB(
                  22, elements.isNotEmpty ? 4 : 8, 22, 28),
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              selectable: true,
              styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                p: TextStyle(
                  fontSize: 13.5,
                  height: 1.7,
                  letterSpacing: -0.1,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
                h1: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
                h2: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
                h3: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
                listBullet: TextStyle(
                  fontSize: 13.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollisionBadge extends StatelessWidget {
  final List<String> elements;
  final ThemeData theme;
  const _CollisionBadge({required this.elements, required this.theme});

  @override
  Widget build(BuildContext context) {
    final accent = theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.fromLTRB(22, 10, 22, 2),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.merge_type_rounded,
                  size: 11, color: accent.withValues(alpha: 0.75)),
              const SizedBox(width: 5),
              Text(
                '충돌 조합',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: accent.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: elements.map((e) => _CollisionChip(text: e, theme: theme)).toList(),
          ),
        ],
      ),
    );
  }
}

class _CollisionChip extends StatelessWidget {
  final String text;
  final ThemeData theme;
  const _CollisionChip({required this.text, required this.theme});

  // Detect chip type from prefix: 심리/산업/사물
  Color _chipColor() {
    if (text.startsWith('심리')) {
      return const Color(0xFF7C5CBF); // purple
    } else if (text.startsWith('산업')) {
      return const Color(0xFF2E7D8E); // teal
    } else if (text.startsWith('사물')) {
      return const Color(0xFF8E6C2E); // amber
    }
    return theme.colorScheme.secondary;
  }

  @override
  Widget build(BuildContext context) {
    final color = _chipColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: color.withValues(alpha: 0.9),
          height: 1.3,
        ),
      ),
    );
  }
}

class _WireframePane extends StatefulWidget {
  final List<WireframeScreen>? Function(WireframeMode mode) getWireframes;
  final bool Function(WireframeMode mode) isLoading;
  final Future<void> Function(WireframeMode mode) onGenerate;
  const _WireframePane({
    required this.getWireframes,
    required this.isLoading,
    required this.onGenerate,
  });

  @override
  State<_WireframePane> createState() => _WireframePaneState();
}

class _WireframePaneState extends State<_WireframePane> {
  bool _threeD = false;
  double _rotY = -0.35;
  double _rotX = 0.0;
  WireframeMode _mode = WireframeMode.app;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = widget.getWireframes(_mode);
    final loading = widget.isLoading(_mode);
    if (loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            ),
            const SizedBox(height: 12),
            Text(
              '와이어프레임 그리는 중…',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      );
    }
    if (w == null || w.isEmpty) {
      final isApp = _mode == WireframeMode.app;
      return Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isApp ? Icons.dashboard_outlined : Icons.precision_manufacturing_outlined,
                  size: 30,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 8),
                Text(
                  isApp
                      ? '이 후보의 핵심 화면을 와이어프레임으로 그려봐요'
                      : '이 후보를 다빈치 노트북 스타일의 제품 스케치로 그려봐요',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.auto_fix_high, size: 13),
                  label: Text(isApp ? '앱 와이어프레임 생성' : '제품 스케치 생성'),
                  onPressed: () => widget.onGenerate(_mode),
                ),
              ],
            ),
          ),
          Positioned(
            top: 6,
            right: 14,
            child: _ModeToggle(
              mode: _mode,
              onChanged: (m) => setState(() => _mode = m),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: _threeD
              ? _ThreeDStage(
                  screens: w,
                  mode: _mode,
                  rotY: _rotY,
                  rotX: _rotX,
                  onRotate: (dx, dy) {
                    setState(() {
                      _rotY = (_rotY + dx).clamp(-1.4, 1.4);
                      _rotX = (_rotX + dy).clamp(-0.6, 0.6);
                    });
                  },
                )
              : _FlatRow(screens: w, mode: _mode),
        ),
        Positioned(
          top: 6,
          right: 14,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ModeToggle(
                mode: _mode,
                onChanged: (m) => setState(() => _mode = m),
              ),
              const SizedBox(width: 6),
              if (_threeD) ...[
                _IconChip(
                  icon: Icons.center_focus_strong,
                  tooltip: '회전 리셋',
                  onTap: () => setState(() {
                    _rotY = -0.35;
                    _rotX = 0;
                  }),
                ),
                const SizedBox(width: 6),
              ],
              _IconChip(
                icon: _threeD ? Icons.view_in_ar : Icons.view_in_ar_outlined,
                tooltip: _threeD ? '평면으로' : '3D 회전',
                selected: _threeD,
                onTap: () => setState(() => _threeD = !_threeD),
                label: '3D',
              ),
              const SizedBox(width: 6),
              _IconChip(
                icon: Icons.refresh,
                tooltip: '다시 생성',
                onTap: () => widget.onGenerate(_mode),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeToggle extends StatelessWidget {
  final WireframeMode mode;
  final ValueChanged<WireframeMode> onChanged;
  const _ModeToggle({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.7),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.4),
        ),
        borderRadius: BorderRadius.zero,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeTab(
            icon: Icons.phone_iphone,
            label: '앱',
            selected: mode == WireframeMode.app,
            onTap: () => onChanged(WireframeMode.app),
          ),
          _ModeTab(
            icon: Icons.architecture,
            label: '제품',
            selected: mode == WireframeMode.product,
            onTap: () => onChanged(WireframeMode.product),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? theme.colorScheme.onSurface.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.zero,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconChip extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final String? label;
  final bool selected;
  const _IconChip({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.label,
    this.selected = false,
  });

  @override
  State<_IconChip> createState() => _IconChipState();
}

class _IconChipState extends State<_IconChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface
            .withValues(alpha: _hover ? 0.85 : 0.65);
    return Tooltip(
      message: widget.tooltip,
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
            padding: EdgeInsets.symmetric(
              horizontal: widget.label != null ? 8 : 6,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.12)
                  : (_hover
                      ? theme.colorScheme.onSurface
                          .withValues(alpha: 0.06)
                      : theme.colorScheme.surface.withValues(alpha: 0.7)),
              border: Border.all(
                color: selected
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                    : theme.colorScheme.outline.withValues(alpha: 0.4),
              ),
              borderRadius: BorderRadius.zero,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 12, color: color),
                if (widget.label != null) ...[
                  const SizedBox(width: 4),
                  Text(
                    widget.label!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlatRow extends StatelessWidget {
  final List<WireframeScreen> screens;
  final WireframeMode mode;
  const _FlatRow({required this.screens, required this.mode});

  @override
  Widget build(BuildContext context) {
    final isApp = mode == WireframeMode.app;
    final w = isApp ? 240.0 : 360.0;
    final h = isApp ? 420.0 : 270.0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < screens.length; i++) ...[
            _ScreenFrame(screen: screens[i], width: w, height: h, mode: mode),
            if (i < screens.length - 1) const SizedBox(width: 18),
          ],
        ],
      ),
    );
  }
}

class _ThreeDStage extends StatelessWidget {
  final List<WireframeScreen> screens;
  final WireframeMode mode;
  final double rotY;
  final double rotX;
  final void Function(double dx, double dy) onRotate;
  const _ThreeDStage({
    required this.screens,
    required this.mode,
    required this.rotY,
    required this.rotX,
    required this.onRotate,
  });

  @override
  Widget build(BuildContext context) {
    final isApp = mode == WireframeMode.app;
    final screenW = isApp ? 240.0 : 360.0;
    final screenH = isApp ? 420.0 : 270.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (d) => onRotate(d.delta.dx * 0.012, -d.delta.dy * 0.01),
      child: LayoutBuilder(
        builder: (ctx, c) {
          final stageW = c.maxWidth;
          const gap = 24.0;
          final totalW =
              screens.length * screenW + (screens.length - 1) * gap;
          return Center(
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateX(rotX)
                ..rotateY(rotY),
              child: SizedBox(
                width: totalW.clamp(0.0, stageW * 1.6),
                height: screenH,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < screens.length; i++) ...[
                      _ScreenFrame(
                        screen: screens[i],
                        width: screenW,
                        height: screenH,
                        mode: mode,
                        elevated: true,
                      ),
                      if (i < screens.length - 1)
                        const SizedBox(width: gap),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScreenFrame extends StatelessWidget {
  final WireframeScreen screen;
  final double width;
  final double height;
  final WireframeMode mode;
  final bool elevated;
  const _ScreenFrame({
    required this.screen,
    required this.width,
    required this.height,
    required this.mode,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isApp = mode == WireframeMode.app;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: isApp ? const Color(0xFF12141A) : const Color(0xFFF1E6C8),
            border: Border.all(
              color: isApp
                  ? theme.colorScheme.outline.withValues(alpha: 0.55)
                  : const Color(0xFF8a6f3d),
            ),
            borderRadius: BorderRadius.zero,
            boxShadow: elevated
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 12),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: SvgPicture.string(
            screen.svg,
            fit: BoxFit.contain,
            placeholderBuilder: (_) => const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: width,
          child: Text(
            screen.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bubble_chart_outlined,
            size: 32,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 8),
          Text(
            '후보가 없습니다',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ],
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
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Iterable<String> _f(List<String> src) =>
      _filter.isEmpty ? src : src.where((s) => s.contains(_filter));

  bool _isCustomCandidate(String s) {
    if (s.isEmpty) return false;
    return !kIndustryPool.contains(s) &&
        !kPsychologyPool.contains(s) &&
        !kObjectPool.contains(s);
  }

  @override
  Widget build(BuildContext context) {
    final industry = _f(kIndustryPool).toList();
    final psychology = _f(kPsychologyPool).toList();
    final object = _f(kObjectPool).toList();
    final showCustom = _isCustomCandidate(_filter);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('칩 추가',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: (v) => setState(() => _filter = v.trim()),
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  hintText: '검색 또는 직접 입력',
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
                      if (showCustom)
                        _CustomAddSection(text: _filter),
                      _PickerSection(
                          label: '산업·문화',
                          kind: CardKind.industry,
                          items: industry),
                      _PickerSection(
                          label: '인간 심리',
                          kind: CardKind.psychology,
                          items: psychology),
                      _PickerSection(
                          label: '사물·물성',
                          kind: CardKind.object,
                          items: object),
                    ],
                  ),
                ),
              ),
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

class _CustomAddSection extends StatelessWidget {
  final String text;
  const _CustomAddSection({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
          child: Row(
            children: [
              Icon(Icons.add_circle_outline,
                  size: 11,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
              const SizedBox(width: 4),
              Text(
                '직접 추가',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '"$text" 을(를) 다음 타입으로 추가:',
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          children: [
            _CustomKindButton(kind: CardKind.industry, label: '산업·문화', text: text),
            _CustomKindButton(kind: CardKind.psychology, label: '인간 심리', text: text),
            _CustomKindButton(kind: CardKind.object, label: '사물·물성', text: text),
          ],
        ),
        const SizedBox(height: 6),
        Divider(color: theme.colorScheme.outline.withValues(alpha: 0.25), height: 12),
      ],
    );
  }
}

class _CustomKindButton extends StatefulWidget {
  final CardKind kind;
  final String label;
  final String text;
  const _CustomKindButton({
    required this.kind,
    required this.label,
    required this.text,
  });

  @override
  State<_CustomKindButton> createState() => _CustomKindButtonState();
}

class _CustomKindButtonState extends State<_CustomKindButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(context, widget.kind);
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context)
            .pop(MapEntry(widget.kind, widget.text)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: p.accent.withValues(alpha: _hover ? 0.22 : 0.14),
            border: Border.all(color: p.accent.withValues(alpha: 0.6)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerSection extends StatelessWidget {
  final String label;
  final CardKind kind;
  final List<String> items;
  const _PickerSection({
    required this.label,
    required this.kind,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final p = paletteFor(context, kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: theme.colorScheme.onSurface
                  .withValues(alpha: 0.55),
            ),
          ),
        ),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (final item in items)
              GestureDetector(
                onTap: () => Navigator.of(context).pop(MapEntry(kind, item)),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.08),
                    border:
                        Border.all(color: p.accent.withValues(alpha: 0.4)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.85),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _CandidateChipRow extends StatelessWidget {
  final List<MapEntry<CardKind, String>> extraChips;
  final bool generating;
  final void Function(CardKind kind, String text) onAdd;
  final void Function(int chipIndex)? onRemove;
  final void Function(int chipIndex, CardKind kind, String text)? onReplace;
  final VoidCallback? onRegenerate;
  const _CandidateChipRow({
    required this.extraChips,
    required this.generating,
    required this.onAdd,
    required this.onRemove,
    required this.onReplace,
    required this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Text(
            '추가 칩',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
        for (var i = 0; i < extraChips.length; i++)
          _CandidateExtraChip(
            kind: extraChips[i].key,
            text: extraChips[i].value,
            onRemove: onRemove == null ? null : () => onRemove!(i),
            onReplace: onReplace == null
                ? null
                : (k, t) => onReplace!(i, k, t),
          ),
        _AddChipPill(onPick: onAdd),
        if (extraChips.isNotEmpty)
          _PillButton(
            icon: generating ? null : Icons.refresh,
            label: generating ? '재생성 중' : '이 후보 재생성',
            emphasized: true,
            loading: generating,
            onTap: generating ? null : onRegenerate,
          ),
      ],
    );
  }
}

class _CandidateExtraChip extends StatefulWidget {
  final CardKind kind;
  final String text;
  final VoidCallback? onRemove;
  final void Function(CardKind kind, String text)? onReplace;
  const _CandidateExtraChip({
    required this.kind,
    required this.text,
    this.onRemove,
    this.onReplace,
  });

  @override
  State<_CandidateExtraChip> createState() => _CandidateExtraChipState();
}

class _CandidateExtraChipState extends State<_CandidateExtraChip> {
  bool _hover = false;

  Future<void> _openReplace() async {
    final picked = await showDialog<MapEntry<CardKind, String>>(
      context: context,
      builder: (_) => const _ChipPickerDialog(),
    );
    if (picked == null) return;
    if (picked.key == widget.kind &&
        picked.value.trim() == widget.text.trim()) {
      return;
    }
    widget.onReplace?.call(picked.key, picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(context, widget.kind);
    final theme = Theme.of(context);
    final clickable = widget.onReplace != null;
    return MouseRegion(
      cursor: clickable ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: clickable ? '클릭: 칩 변경 · X: 삭제' : '',
        waitDuration: const Duration(milliseconds: 400),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: clickable ? _openReplace : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: 0.12),
              border: Border.all(color: p.accent.withValues(alpha: _hover ? 0.7 : 0.4)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                  ),
                ),
                if (widget.onRemove != null && _hover) ...[
                  const SizedBox(width: 5),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onRemove,
                    child: Icon(Icons.close,
                        size: 12, color: p.accent.withValues(alpha: 0.85)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
