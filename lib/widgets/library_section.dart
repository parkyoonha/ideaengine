import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/board_card.dart';
import 'board_card_widget.dart';

class LibrarySection extends StatelessWidget {
  final CardKind kind;
  final String label;
  final bool open;
  final VoidCallback onToggle;
  final List<String> items;
  final Set<String> highlighted;
  final void Function(CardKind, String) onAddCard;
  final void Function(CardKind kind, String text)? onShowDecomposition;
  const LibrarySection({
    super.key,
    required this.kind,
    required this.label,
    required this.open,
    required this.onToggle,
    required this.items,
    required this.onAddCard,
    this.highlighted = const {},
    this.onShowDecomposition,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onToggle,
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.28),
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
                bottom: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  open ? Icons.expand_more : Icons.chevron_right,
                  size: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
                const SizedBox(width: 2),
                Icon(p.icon, size: 11, color: p.accent),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${items.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final v in items)
                  LibraryChip(
                    label: v,
                    kind: kind,
                    highlighted: highlighted.contains(v),
                    onTap: () => onAddCard(kind, v),
                    onShowDecomposition: onShowDecomposition == null
                        ? null
                        : () => onShowDecomposition!(kind, v),
                  ),
                if (items.isEmpty)
                  Text(
                    '일치하는 키워드 없음 — 우측에서 직접 입력',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.4),
                    ),
                  ),
                _LibraryAddCustomChip(
                  kind: kind,
                  onSubmit: (text) => onAddCard(kind, text),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class LibraryChip extends StatefulWidget {
  final String label;
  final CardKind kind;
  final bool highlighted;
  final VoidCallback onTap;
  final VoidCallback? onShowDecomposition;
  const LibraryChip({
    super.key,
    required this.label,
    required this.kind,
    required this.onTap,
    this.highlighted = false,
    this.onShowDecomposition,
  });

  @override
  State<LibraryChip> createState() => _LibraryChipState();
}

class _LibraryChipState extends State<LibraryChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, widget.kind);
    final isOn = _hover || widget.highlighted;
    final fg = isOn
        ? theme.colorScheme.onSurface.withValues(alpha: 0.95)
        : theme.colorScheme.onSurface.withValues(alpha: 0.78);
    final bg = widget.highlighted
        ? p.accent.withValues(alpha: 0.16)
        : theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.45);
    final border = isOn
        ? p.accent.withValues(alpha: 0.55)
        : theme.colorScheme.outline.withValues(alpha: 0.45);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11.5,
              color: fg,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryAddCustomChip extends StatefulWidget {
  final CardKind kind;
  final ValueChanged<String> onSubmit;
  const _LibraryAddCustomChip({
    required this.kind,
    required this.onSubmit,
  });

  @override
  State<_LibraryAddCustomChip> createState() => _LibraryAddCustomChipState();
}

class _LibraryAddCustomChipState extends State<_LibraryAddCustomChip> {
  bool _editing = false;
  bool _hover = false;
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _commit() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) {
      _cancel();
      return;
    }
    widget.onSubmit(t);
    _ctrl.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _cancel() {
    _ctrl.clear();
    setState(() => _editing = false);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, widget.kind);
    if (_editing) {
      return Container(
        constraints: const BoxConstraints(maxWidth: 160),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: p.accent.withValues(alpha: 0.10),
          border: Border.all(color: p.accent.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.zero,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IntrinsicWidth(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 60, maxWidth: 120),
                child: Focus(
                  onKeyEvent: _handleKey,
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _focus,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.95),
                    ),
                    cursorWidth: 1.2,
                    cursorHeight: 13,
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      isDense: true,
                      border: InputBorder.none,
                      hintText: '직접 입력 + Enter',
                      hintStyle: TextStyle(fontSize: 11),
                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                    ),
                    onSubmitted: (_) => _commit(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _cancel,
              child: Icon(Icons.close,
                  size: 11, color: p.accent.withValues(alpha: 0.7)),
            ),
          ],
        ),
      );
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _startEditing,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: _hover
                ? p.accent.withValues(alpha: 0.10)
                : Colors.transparent,
            border: Border.all(
              color: p.accent.withValues(alpha: _hover ? 0.6 : 0.35),
              style: BorderStyle.solid,
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add,
                  size: 11, color: p.accent.withValues(alpha: 0.9)),
              const SizedBox(width: 4),
              Text(
                '직접 입력',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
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
