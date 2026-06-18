part of '../combination_screen.dart';

class _DecompositionDialog extends StatefulWidget {
  final CardKind kind;
  final String text;
  final ChipDecomposition? Function() getDecomposition;
  final bool Function() isDecomposing;
  final Future<void> Function() onEnsure;
  const _DecompositionDialog({
    required this.kind,
    required this.text,
    required this.getDecomposition,
    required this.isDecomposing,
    required this.onEnsure,
  });

  @override
  State<_DecompositionDialog> createState() => _DecompositionDialogState();
}

class _DecompositionDialogState extends State<_DecompositionDialog> {
  Future<void> _trigger() async {
    await widget.onEnsure();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, widget.kind);
    final axes = axesFor(widget.kind) ?? const [];
    final decomp = widget.getDecomposition();
    final isLoading = widget.isDecomposing();
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(p.icon, size: 16, color: p.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.text,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    splashRadius: 14,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                decomp == null
                    ? '한 번 분해해두면 영구 저장되어 다음부터 즉시 사용 가능합니다.'
                    : '분해된 자산 — 칩의 각 축이 어떻게 작동하는지 원리',
                style: TextStyle(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 14),
              if (decomp == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: FilledButton.icon(
                      icon: isLoading
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.6,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome, size: 14),
                      label: Text(isLoading ? '분해 중…' : '분해하기'),
                      onPressed: isLoading ? null : _trigger,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final axis in axes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding:
                                const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            decoration: BoxDecoration(
                              color: p.accent.withValues(alpha: 0.06),
                              border: Border.all(
                                color: p.accent.withValues(alpha: 0.3),
                              ),
                              borderRadius: BorderRadius.zero,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  axis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  decomp.axisToPrinciple[axis] ?? '—',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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
