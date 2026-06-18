import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../models/board_card.dart';

class CardPalette {
  final Color border;
  final Color background;
  final Color accent;
  final IconData icon;
  final String label;
  const CardPalette({
    required this.border,
    required this.background,
    required this.accent,
    required this.icon,
    required this.label,
  });
}

CardPalette paletteFor(BuildContext context, CardKind kind) {
  final scheme = Theme.of(context).colorScheme;
  final base = scheme.onSurface;
  switch (kind) {
    case CardKind.note:
      return CardPalette(
        border: base.withValues(alpha: 0.28),
        background: base.withValues(alpha: 0.04),
        accent: base.withValues(alpha: 0.70),
        icon: Icons.sticky_note_2_outlined,
        label: 'NOTE',
      );
    case CardKind.industry:
      return CardPalette(
        border: base.withValues(alpha: 0.22),
        background: base.withValues(alpha: 0.03),
        accent: base.withValues(alpha: 0.58),
        icon: Icons.local_fire_department_outlined,
        label: 'INDUSTRY',
      );
    case CardKind.psychology:
      return CardPalette(
        border: base.withValues(alpha: 0.22),
        background: base.withValues(alpha: 0.03),
        accent: base.withValues(alpha: 0.58),
        icon: Icons.psychology_outlined,
        label: 'PSYCH',
      );
    case CardKind.object:
      return CardPalette(
        border: base.withValues(alpha: 0.22),
        background: base.withValues(alpha: 0.03),
        accent: base.withValues(alpha: 0.58),
        icon: Icons.category_outlined,
        label: 'OBJECT',
      );
    case CardKind.memo:
      return CardPalette(
        border: base.withValues(alpha: 0.22),
        background: base.withValues(alpha: 0.03),
        accent: base.withValues(alpha: 0.62),
        icon: Icons.edit_note_outlined,
        label: 'MEMO',
      );
    case CardKind.candidate:
      return CardPalette(
        border: scheme.outline.withValues(alpha: 0.5),
        background:
            scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        accent: scheme.onSurface.withValues(alpha: 0.7),
        icon: Icons.bookmark_outline,
        label: 'SAVED',
      );
  }
}

class BoardCardWidget extends StatelessWidget {
  final BoardCard card;
  final bool selected;
  final bool selectable;
  final bool dimmed;
  final Color? highlightColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStar;
  final VoidCallback? onExpand;
  final VoidCallback? onEdit;
  const BoardCardWidget({
    super.key,
    required this.card,
    this.selected = false,
    this.selectable = true,
    this.dimmed = false,
    this.highlightColor,
    this.onTap,
    this.onLongPress,
    this.onDelete,
    this.onToggleStar,
    this.onExpand,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, card.kind);
    final isChip = card.kind == CardKind.industry ||
        card.kind == CardKind.psychology ||
        card.kind == CardKind.object;
    final isHighlighted = highlightColor != null;
    final borderColor = selected
        ? p.accent
        : (isHighlighted ? highlightColor! : p.border);
    final borderWidth = (selected || isHighlighted) ? 1.4 : 1.0;

    final shadows = <BoxShadow>[];
    if (selected) {
      shadows.add(BoxShadow(
        color: p.accent.withValues(alpha: 0.22),
        blurRadius: 10,
      ));
    } else if (isHighlighted) {
      shadows.add(BoxShadow(
        color: highlightColor!.withValues(alpha: 0.28),
        blurRadius: 12,
      ));
    }

    final chipRadius = isChip ? BorderRadius.circular(4) : BorderRadius.zero;
    final cardWidget = Container(
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: chipRadius,
        boxShadow: shadows.isEmpty ? null : shadows,
      ),
      padding: _padding(),
      child: _buildContent(context, theme, p),
    );

    Widget content = cardWidget;
    if (dimmed) {
      content = Opacity(opacity: 0.32, child: content);
    }

    final inkWell = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: chipRadius,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        onTap: onTap,
        onLongPress: onLongPress,
        child: content,
      ),
    );

    if (onEdit == null || card.kind == CardKind.candidate) {
      return inkWell;
    }

    return _HoverArea(
      builder: (hovered) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            inkWell,
            if (hovered)
              Positioned(
                top: -8,
                right: -8,
                child: _FloatingEditButton(onTap: onEdit!),
              ),
          ],
        );
      },
    );
  }

  EdgeInsets _padding() {
    switch (card.kind) {
      case CardKind.note:
        return const EdgeInsets.fromLTRB(11, 8, 8, 10);
      case CardKind.memo:
        return const EdgeInsets.fromLTRB(11, 8, 8, 10);
      case CardKind.industry:
      case CardKind.psychology:
      case CardKind.object:
        return const EdgeInsets.fromLTRB(10, 6, 8, 6);
      case CardKind.candidate:
        return EdgeInsets.zero;
    }
  }

  Widget _buildContent(BuildContext context, ThemeData theme, CardPalette p) {
    switch (card.kind) {
      case CardKind.industry:
      case CardKind.psychology:
      case CardKind.object:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                card.text,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.92),
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            if (selectable && selected) ...[
              const SizedBox(width: 6),
              Icon(Icons.check_circle, size: 12, color: p.accent),
            ],
          ],
        );
      case CardKind.note:
      case CardKind.memo:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(p.icon, size: 10, color: p.accent.withValues(alpha: 0.8)),
                const SizedBox(width: 5),
                Text(
                  p.label,
                  style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 1.2,
                    color: p.accent.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (selectable && selected)
                  Icon(Icons.check_circle, size: 10, color: p.accent),
                if (onDelete != null)
                  _DeleteButton(onPressed: onDelete!, color: p.accent),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              card.text,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.45,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.92),
              ),
              maxLines: 6,
              overflow: TextOverflow.fade,
            ),
          ],
        );
      case CardKind.candidate:
        final accent = theme.colorScheme.onSurface.withValues(alpha: 0.6);
        return ClipRect(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outline
                        .withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 13,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  Text(
                    card.text,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.92),
                      letterSpacing: -0.1,
                    ),
                  ),
                  if (card.subtitle != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      card.subtitle!,
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.4),
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (onExpand != null)
                    _CardIconButton(
                      icon: Icons.north_east,
                      tooltip: '이 후보로 5가지 더 발전시키기',
                      onTap: onExpand!,
                    ),
                  if (onToggleStar != null)
                    _CardIconButton(
                      icon: card.starred
                          ? Icons.star
                          : Icons.star_border,
                      tooltip: card.starred ? '보관 해제' : '보관함에 저장',
                      color: card.starred
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.8)
                          : theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                      onTap: onToggleStar!,
                    ),
                  if (onDelete != null)
                    _CardIconButton(
                      icon: Icons.close,
                      tooltip: '삭제',
                      onTap: onDelete!,
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: MarkdownBody(
                  data: card.body ?? card.text,
                  selectable: true,
                  onTapLink: (_, _, _) {},
                  styleSheet:
                      MarkdownStyleSheet.fromTheme(theme).copyWith(
                    p: TextStyle(
                      fontSize: 12,
                      height: 1.55,
                      letterSpacing: -0.05,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.88),
                    ),
                    strong: TextStyle(
                      fontSize: 12,
                      height: 1.55,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.95),
                    ),
                    h3: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: accent,
                    ),
                    blockSpacing: 8,
                    listIndent: 16,
                  ),
                ),
              ),
            ),
          ],
          ),
        );
    }
  }
}

class _HoverArea extends StatefulWidget {
  final Widget Function(bool hovered) builder;
  const _HoverArea({required this.builder});

  @override
  State<_HoverArea> createState() => _HoverAreaState();
}

class _HoverAreaState extends State<_HoverArea> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: widget.builder(_hover),
    );
  }
}

class _FloatingEditButton extends StatefulWidget {
  final VoidCallback onTap;
  const _FloatingEditButton({required this.onTap});

  @override
  State<_FloatingEditButton> createState() => _FloatingEditButtonState();
}

class _FloatingEditButtonState extends State<_FloatingEditButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: '편집',
      waitDuration: const Duration(milliseconds: 300),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: _hover
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.12)
                  : theme.colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.6),
              ),
              borderRadius: BorderRadius.zero,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.edit_outlined,
              size: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;
  const _CardIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  @override
  State<_CardIconButton> createState() => _CardIconButtonState();
}

class _CardIconButtonState extends State<_CardIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.color ??
        theme.colorScheme.onSurface.withValues(alpha: 0.6);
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
            margin: const EdgeInsets.symmetric(horizontal: 1),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _hover
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.zero,
            ),
            child: Icon(widget.icon, size: 13, color: color),
          ),
        ),
      ),
    );
  }
}

class _DeleteButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Color color;
  const _DeleteButton({required this.onPressed, required this.color});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.zero,
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Icon(
          Icons.close,
          size: 12,
          color: color.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}
