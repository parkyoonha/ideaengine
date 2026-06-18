part of '../combination_screen.dart';

class _TerminalReopenButton extends StatefulWidget {
  final VoidCallback onTap;
  const _TerminalReopenButton({required this.onTap});

  @override
  State<_TerminalReopenButton> createState() => _TerminalReopenButtonState();
}

class _TerminalReopenButtonState extends State<_TerminalReopenButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _hover
                ? theme.colorScheme.secondaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: _hover ? 0.6 : 0.4),
            ),
            borderRadius: BorderRadius.zero,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.terminal, size: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
              const SizedBox(width: 5),
              Text(
                '분해 축',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplitDecompositionTerminal extends StatefulWidget {
  final String? topicText;
  final TopicDecomposition? topicDecomposition;
  final bool isTopicDecomposing;
  final Future<void> Function()? onRedecomposeTopic;
  final VoidCallback onCloseTopic;

  final CardKind? chipKind;
  final String? chipText;
  final ChipDecomposition? chipDecomposition;
  final bool isChipDecomposing;
  final Future<void> Function()? onRedecomposeChip;
  final VoidCallback onCloseChip;

  final VoidCallback onCloseAll;
  final bool generating;
  final Future<void> Function({
    required String topicText,
    required List<MapEntry<String, String>> topicFacets,
    required CardKind? chipKind,
    required String? chipText,
    required List<MapEntry<String, String>> chipFacets,
  }) onCombineFacets;

  const _SplitDecompositionTerminal({
    required this.topicText,
    required this.topicDecomposition,
    required this.isTopicDecomposing,
    required this.onRedecomposeTopic,
    required this.onCloseTopic,
    required this.chipKind,
    required this.chipText,
    required this.chipDecomposition,
    required this.isChipDecomposing,
    required this.onRedecomposeChip,
    required this.onCloseChip,
    required this.onCloseAll,
    required this.generating,
    required this.onCombineFacets,
  });

  @override
  State<_SplitDecompositionTerminal> createState() =>
      _SplitDecompositionTerminalState();
}

class _SplitDecompositionTerminalState
    extends State<_SplitDecompositionTerminal> {
  final Set<String> _selectedTopicAxes = {};
  final Set<String> _selectedChipAxes = {};
  String? _lastTopicKey;
  String? _lastChipKey;

  @override
  void didUpdateWidget(covariant _SplitDecompositionTerminal old) {
    super.didUpdateWidget(old);
    final topicKey = widget.topicText;
    final chipKey = widget.chipText == null
        ? null
        : '${widget.chipKind?.name}|${widget.chipText}';
    if (topicKey != _lastTopicKey) {
      _selectedTopicAxes.clear();
      _lastTopicKey = topicKey;
    }
    if (chipKey != _lastChipKey) {
      _selectedChipAxes.clear();
      _lastChipKey = chipKey;
    }
  }

  void _toggleTopicAxis(String axis) {
    setState(() {
      if (_selectedTopicAxes.contains(axis)) {
        _selectedTopicAxes.remove(axis);
      } else {
        _selectedTopicAxes.add(axis);
      }
    });
  }

  void _toggleChipAxis(String axis) {
    setState(() {
      if (_selectedChipAxes.contains(axis)) {
        _selectedChipAxes.remove(axis);
      } else {
        _selectedChipAxes.add(axis);
      }
    });
  }

  int get _totalSelected =>
      _selectedTopicAxes.length + _selectedChipAxes.length;

  Future<void> _combine() async {
    if (_totalSelected < 1) return;
    final topic = widget.topicText ?? widget.chipText ?? '';
    final topicFacets = <MapEntry<String, String>>[];
    final tDecomp = widget.topicDecomposition;
    if (tDecomp != null) {
      for (final axis in _selectedTopicAxes) {
        final p = tDecomp.axisToPrinciple[axis];
        if (p != null) topicFacets.add(MapEntry(axis, p));
      }
    }
    final chipFacets = <MapEntry<String, String>>[];
    final cDecomp = widget.chipDecomposition;
    if (cDecomp != null) {
      for (final axis in _selectedChipAxes) {
        final p = cDecomp.axisToPrinciple[axis];
        if (p != null) chipFacets.add(MapEntry(axis, p));
      }
    }
    await widget.onCombineFacets(
      topicText: topic,
      topicFacets: topicFacets,
      chipKind: widget.chipKind,
      chipText: widget.chipText,
      chipFacets: chipFacets,
    );
    if (!mounted) return;
    setState(() {
      _selectedTopicAxes.clear();
      _selectedChipAxes.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasTopic = widget.topicText != null;
    final hasChip = widget.chipText != null;
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasTopic)
                    Expanded(
                      child: _TopicDecompositionPane(
                        topicText: widget.topicText!,
                        decomposition: widget.topicDecomposition,
                        isDecomposing: widget.isTopicDecomposing,
                        onRedecompose: widget.onRedecomposeTopic,
                        onClose:
                            hasChip ? widget.onCloseTopic : widget.onCloseAll,
                        selectedAxes: _selectedTopicAxes,
                        onToggleAxis: _toggleTopicAxis,
                      ),
                    ),
                  if (hasTopic && hasChip)
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: theme.colorScheme.outline.withValues(alpha: 0.45),
                    ),
                  if (hasChip)
                    Expanded(
                      child: _ChipDecompositionPane(
                        kind: widget.chipKind!,
                        text: widget.chipText!,
                        decomposition: widget.chipDecomposition,
                        isDecomposing: widget.isChipDecomposing,
                        onRedecompose: widget.onRedecomposeChip,
                        onClose:
                            hasTopic ? widget.onCloseChip : widget.onCloseAll,
                        selectedAxes: _selectedChipAxes,
                        onToggleAxis: _toggleChipAxis,
                      ),
                    ),
                ],
              ),
            ),
            _CombineFooter(
              selectedCount: _totalSelected,
              generating: widget.generating,
              onCombine: _combine,
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableAxisCard extends StatefulWidget {
  final String axis;
  final String principle;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;
  const _SelectableAxisCard({
    required this.axis,
    required this.principle,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_SelectableAxisCard> createState() => _SelectableAxisCardState();
}

class _SelectableAxisCardState extends State<_SelectableAxisCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = widget.accent;
    final bgAlpha = widget.selected
        ? 0.22
        : (_hover ? 0.12 : 0.06);
    final borderAlpha = widget.selected ? 0.85 : (_hover ? 0.5 : 0.3);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: bgAlpha),
            border: Border.all(
              color: accent.withValues(alpha: borderAlpha),
              width: widget.selected ? 1.4 : 1,
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.axis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                  Icon(
                    widget.selected
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 13,
                    color: widget.selected
                        ? accent
                        : accent.withValues(alpha: 0.4),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.principle,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CombineFooter extends StatelessWidget {
  final int selectedCount;
  final bool generating;
  final VoidCallback onCombine;
  const _CombineFooter({
    required this.selectedCount,
    required this.generating,
    required this.onCombine,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = selectedCount >= 1 && !generating;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.5),
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            selectedCount == 0
                ? '축을 클릭해 선택하세요'
                : '$selectedCount개 축 선택됨',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: selectedCount > 0
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.8)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: enabled ? onCombine : null,
            style: FilledButton.styleFrom(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: const Size(0, 30),
            ),
            icon: generating
                ? const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.bolt, size: 14),
            label: Text(generating ? '생성 중' : '조합 생성'),
          ),
        ],
      ),
    );
  }
}

class _TopicDecompositionPane extends StatelessWidget {
  final String topicText;
  final TopicDecomposition? decomposition;
  final bool isDecomposing;
  final Future<void> Function()? onRedecompose;
  final VoidCallback onClose;
  final Set<String> selectedAxes;
  final void Function(String axis) onToggleAxis;

  const _TopicDecompositionPane({
    required this.topicText,
    required this.decomposition,
    required this.isDecomposing,
    required this.onRedecompose,
    required this.onClose,
    required this.selectedAxes,
    required this.onToggleAxis,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notePalette = paletteFor(context, CardKind.note);
    final axes = kTopicAxes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.terminal,
                  size: 13,
                  color: theme.colorScheme.onSurface
                      .withValues(alpha: 0.6)),
              const SizedBox(width: 6),
              Text(
                '주제 분해 (변수)',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: theme.colorScheme.onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(width: 10),
              Icon(notePalette.icon, size: 12, color: notePalette.accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  topicText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.9),
                  ),
                ),
              ),
              if (decomposition != null && onRedecompose != null)
                Tooltip(
                  message: '다시 분해',
                  waitDuration: const Duration(milliseconds: 350),
                  child: IconButton(
                    icon: const Icon(Icons.refresh, size: 14),
                    onPressed: isDecomposing ? null : onRedecompose,
                    splashRadius: 14,
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.close, size: 14),
                onPressed: onClose,
                tooltip: '닫기',
                splashRadius: 14,
              ),
            ],
          ),
        ),
        Expanded(
          child: isDecomposing && decomposition == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 1.6),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '분해 중…',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                )
              : decomposition == null
                  ? Center(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.auto_awesome, size: 14),
                        label: const Text('분해하기'),
                        onPressed: onRedecompose,
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final axis in axes)
                            ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 360),
                              child: _SelectableAxisCard(
                                axis: axis,
                                principle: decomposition!
                                        .axisToPrinciple[axis] ??
                                    '—',
                                accent: notePalette.accent,
                                selected: selectedAxes.contains(axis),
                                onTap: () => onToggleAxis(axis),
                              ),
                            ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }
}

class _ChipDecompositionPane extends StatelessWidget {
  final CardKind kind;
  final String text;
  final ChipDecomposition? decomposition;
  final bool isDecomposing;
  final Future<void> Function()? onRedecompose;
  final VoidCallback onClose;
  final Set<String> selectedAxes;
  final void Function(String axis) onToggleAxis;

  const _ChipDecompositionPane({
    required this.kind,
    required this.text,
    required this.decomposition,
    required this.isDecomposing,
    required this.onRedecompose,
    required this.onClose,
    required this.selectedAxes,
    required this.onToggleAxis,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, kind);
    final axes = axesFor(kind) ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.terminal,
                  size: 13,
                  color: theme.colorScheme.onSurface
                      .withValues(alpha: 0.6)),
              const SizedBox(width: 6),
              Text(
                '칩 분해',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: theme.colorScheme.onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(width: 10),
              Icon(p.icon, size: 12, color: p.accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.9),
                  ),
                ),
              ),
              if (decomposition != null && onRedecompose != null)
                Tooltip(
                  message: '다시 분해',
                  waitDuration: const Duration(milliseconds: 350),
                  child: IconButton(
                    icon: const Icon(Icons.refresh, size: 14),
                    onPressed: isDecomposing ? null : onRedecompose,
                    splashRadius: 14,
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.close, size: 14),
                onPressed: onClose,
                tooltip: '닫기',
                splashRadius: 14,
              ),
            ],
          ),
        ),
        Expanded(
          child: isDecomposing && decomposition == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 1.6),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '분해 중…',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                )
              : decomposition == null
                  ? Center(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.auto_awesome, size: 14),
                        label: const Text('분해하기'),
                        onPressed: onRedecompose,
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final axis in axes)
                            ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 360),
                              child: _SelectableAxisCard(
                                axis: axis,
                                principle: decomposition!
                                        .axisToPrinciple[axis] ??
                                    '—',
                                accent: p.accent,
                                selected: selectedAxes.contains(axis),
                                onTap: () => onToggleAxis(axis),
                              ),
                            ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }
}
