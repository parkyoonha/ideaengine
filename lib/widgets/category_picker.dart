import 'package:flutter/material.dart';
import '../models/board_card.dart';
import 'board_card_widget.dart';

class CategoryPicker extends StatelessWidget {
  final CardKind selected;
  final ValueChanged<CardKind> onSelect;
  final List<CardKind> options;
  final bool compact;
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onSelect,
    this.options = const [
      CardKind.note,
      CardKind.industry,
      CardKind.psychology,
      CardKind.object,
    ],
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          _Pill(
            kind: options[i],
            active: options[i] == selected,
            compact: compact,
            onTap: () => onSelect(options[i]),
          ),
        ],
      ],
    );
  }
}

class _Pill extends StatefulWidget {
  final CardKind kind;
  final bool active;
  final bool compact;
  final VoidCallback onTap;
  const _Pill({
    required this.kind,
    required this.active,
    required this.compact,
    required this.onTap,
  });

  @override
  State<_Pill> createState() => _PillState();
}

class _PillState extends State<_Pill> {
  bool _hover = false;

  String _label() {
    switch (widget.kind) {
      case CardKind.note:
        return '주제';
      case CardKind.industry:
        return '산업';
      case CardKind.psychology:
        return '심리';
      case CardKind.object:
        return '사물';
      case CardKind.memo:
        return '메모';
      case CardKind.candidate:
        return '후보';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, widget.kind);
    final fg = widget.active
        ? p.accent
        : (_hover
            ? theme.colorScheme.onSurface.withValues(alpha: 0.85)
            : theme.colorScheme.onSurface.withValues(alpha: 0.5));
    final bg = widget.active
        ? p.accent.withValues(alpha: 0.14)
        : (_hover
            ? theme.colorScheme.onSurface.withValues(alpha: 0.05)
            : Colors.transparent);
    final borderColor = widget.active
        ? p.accent.withValues(alpha: 0.45)
        : Colors.transparent;

    final padH = widget.compact ? 7.0 : 9.0;
    final padV = widget.compact ? 3.0 : 4.0;
    final iconSize = widget.compact ? 10.0 : 11.0;
    final fontSize = widget.compact ? 10.5 : 11.5;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: borderColor, width: 1),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(p.icon, size: iconSize, color: fg),
              const SizedBox(width: 4),
              Text(
                _label(),
                style: TextStyle(
                  fontSize: fontSize,
                  color: fg,
                  fontWeight:
                      widget.active ? FontWeight.w600 : FontWeight.w500,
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
