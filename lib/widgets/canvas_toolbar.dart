import 'package:flutter/material.dart';

class CanvasToolbar extends StatelessWidget {
  final int selectedCount;
  final bool generating;
  final bool resultsOpen;
  final bool showResultsToggle;
  final VoidCallback onAdd;
  final VoidCallback onGenerate;
  final VoidCallback onToggleResults;
  final VoidCallback? onResetBoard;
  const CanvasToolbar({
    super.key,
    required this.selectedCount,
    required this.generating,
    required this.resultsOpen,
    required this.onAdd,
    required this.onGenerate,
    required this.onToggleResults,
    this.onResetBoard,
    this.showResultsToggle = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canGenerate = selectedCount > 0 && !generating;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolButton(
            icon: Icons.add,
            label: '카드',
            onTap: onAdd,
          ),
          const _ToolDivider(),
          _ToolButton(
            icon: generating ? null : Icons.bolt,
            label: generating ? '생성 중' : '조합 생성',
            badge: selectedCount > 0 && !generating
                ? selectedCount.toString()
                : null,
            accent: true,
            onTap: canGenerate ? onGenerate : null,
            loading: generating,
          ),
          if (showResultsToggle) ...[
            const _ToolDivider(),
            _ToolButton(
              icon: Icons.view_sidebar_outlined,
              label: '결과',
              active: resultsOpen,
              onTap: onToggleResults,
            ),
          ],
          if (onResetBoard != null) ...[
            const _ToolDivider(),
            _ToolButton(
              icon: Icons.delete_sweep_outlined,
              tooltip: '보드 초기화',
              onTap: onResetBoard,
            ),
          ],
        ],
      ),
    );
  }
}

class _ToolDivider extends StatelessWidget {
  const _ToolDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
    );
  }
}

class _ToolButton extends StatefulWidget {
  final IconData? icon;
  final String? label;
  final String? tooltip;
  final String? badge;
  final bool accent;
  final bool active;
  final bool loading;
  final VoidCallback? onTap;
  const _ToolButton({
    this.icon,
    this.label,
    this.tooltip,
    this.badge,
    this.accent = false,
    this.active = false,
    this.loading = false,
    this.onTap,
  });

  @override
  State<_ToolButton> createState() => _ToolButtonState();
}

class _ToolButtonState extends State<_ToolButton> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.onTap != null;
    final baseColor = !enabled
        ? theme.colorScheme.onSurface.withValues(alpha: 0.3)
        : widget.accent
            ? theme.colorScheme.secondary
            : widget.active
                ? theme.colorScheme.secondary
                : theme.colorScheme.onSurface.withValues(alpha: 0.85);
    final bgColor = _pressed && enabled
        ? theme.colorScheme.secondary.withValues(alpha: 0.22)
        : widget.active
            ? theme.colorScheme.secondary.withValues(alpha: 0.12)
            : _hover && enabled
                ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
                : Colors.transparent;

    final children = <Widget>[
      if (widget.loading)
        SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.4,
            color: baseColor,
          ),
        )
      else if (widget.icon != null)
        Icon(widget.icon, size: 13, color: baseColor),
      if (widget.label != null) ...[
        if (widget.icon != null || widget.loading) const SizedBox(width: 5),
        Text(
          widget.label!,
          style: TextStyle(
            fontSize: 11.5,
            color: baseColor,
            fontWeight: widget.accent || widget.active
                ? FontWeight.w600
                : FontWeight.w500,
            letterSpacing: -0.1,
          ),
        ),
      ],
      if (widget.badge != null) ...[
        const SizedBox(width: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary,
            borderRadius: BorderRadius.zero,
          ),
          child: Text(
            widget.badge!,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSecondary,
              height: 1.1,
            ),
          ),
        ),
      ],
    ];

    final inner = Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.label == null ? 6 : 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.zero,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );

    final tappable = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTapDown:
            enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp:
            enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: inner,
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 400),
        child: tappable,
      );
    }
    return tappable;
  }
}
