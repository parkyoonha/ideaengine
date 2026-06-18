import 'package:flutter/material.dart';

class ActivityItem {
  final String id;
  final IconData icon;
  final String tooltip;
  final int? badge;
  const ActivityItem({
    required this.id,
    required this.icon,
    required this.tooltip,
    this.badge,
  });
}

class ActivityBar extends StatelessWidget {
  final String? activeId;
  final List<ActivityItem> items;
  final List<ActivityItem> footerItems;
  final ValueChanged<String> onSelect;
  const ActivityBar({
    super.key,
    required this.activeId,
    required this.items,
    required this.onSelect,
    this.footerItems = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 44,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 4),
          for (final item in items)
            _ActivityIcon(
              item: item,
              active: item.id == activeId,
              onTap: () => onSelect(item.id),
            ),
          const Spacer(),
          for (final item in footerItems)
            _ActivityIcon(
              item: item,
              active: item.id == activeId,
              onTap: () => onSelect(item.id),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _ActivityIcon extends StatefulWidget {
  final ActivityItem item;
  final bool active;
  final VoidCallback onTap;
  const _ActivityIcon({
    required this.item,
    required this.active,
    required this.onTap,
  });

  @override
  State<_ActivityIcon> createState() => _ActivityIconState();
}

class _ActivityIconState extends State<_ActivityIcon> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.onSurface;
    final inactiveColor = theme.colorScheme.onSurface.withValues(alpha: 0.42);
    final accent = theme.colorScheme.secondary;

    return Tooltip(
      message: widget.item.tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: 38,
            width: 44,
            decoration: BoxDecoration(
              color: widget.active
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
                  : Colors.transparent,
              border: Border(
                right: BorderSide(
                  color: widget.active ? accent : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  widget.item.icon,
                  size: 16,
                  color: widget.active
                      ? activeColor
                      : (_hover
                          ? activeColor.withValues(alpha: 0.85)
                          : inactiveColor),
                ),
                if (widget.item.badge != null && widget.item.badge! > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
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
