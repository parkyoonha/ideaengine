import 'package:flutter/material.dart';

class StatusBar extends StatelessWidget {
  final List<Widget> leadingItems;
  final List<Widget> trailingItems;
  const StatusBar({
    super.key,
    this.leadingItems = const [],
    this.trailingItems = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: Row(
        children: [
          ...leadingItems,
          const Spacer(),
          ...trailingItems,
        ],
      ),
    );
  }
}

class StatusItem extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final bool emphasize;
  const StatusItem({
    super.key,
    this.icon,
    required this.label,
    this.onTap,
    this.color,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = color ??
        theme.colorScheme.onSurface.withValues(alpha: emphasize ? 0.9 : 0.6);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 11, color: base),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: base,
            fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500,
            letterSpacing: -0.1,
            height: 1.2,
          ),
        ),
      ],
    );
    if (onTap == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: content,
      );
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: content,
      ),
    );
  }
}

class StatusDivider extends StatelessWidget {
  const StatusDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 1,
      height: 12,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: theme.colorScheme.outline.withValues(alpha: 0.4),
    );
  }
}
