import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../models/board_card.dart';
import '../../utils/result_parser.dart';

enum PanelTab { results, saved }

class ResultsPanel extends StatefulWidget {
  final List<CombinationResult> results;
  final List<SavedCandidate> saved;
  final Set<String> savedKeys;
  final bool generating;
  final PanelTab initialTab;
  final String? focusKey;
  final VoidCallback? onClose;
  final VoidCallback? onClearAllResults;
  final VoidCallback? onClearAllSaved;
  final ValueChanged<String> onDeleteResult;
  final ValueChanged<String> onDeleteSaved;
  final void Function(
      CombinationResult result, ParsedCandidate candidate) onToggleSaveCandidate;
  final void Function(
      CombinationResult result, ParsedCandidate candidate)? onExpandCandidate;
  final void Function(SavedCandidate saved)? onExpandSaved;
  final void Function(SavedCandidate saved)? onFocusOnBoard;

  const ResultsPanel({
    super.key,
    required this.results,
    required this.saved,
    required this.savedKeys,
    required this.generating,
    required this.onDeleteResult,
    required this.onDeleteSaved,
    required this.onToggleSaveCandidate,
    this.initialTab = PanelTab.results,
    this.focusKey,
    this.onClose,
    this.onClearAllResults,
    this.onClearAllSaved,
    this.onExpandCandidate,
    this.onExpandSaved,
    this.onFocusOnBoard,
  });

  @override
  State<ResultsPanel> createState() => _ResultsPanelState();
}

class _ResultsPanelState extends State<ResultsPanel> {
  late PanelTab _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant ResultsPanel old) {
    super.didUpdateWidget(old);
    if (widget.initialTab != old.initialTab) {
      _tab = widget.initialTab;
    }
  }

  String _candidateKey(String resultId, int index) => '$resultId#$index';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Column(
        children: [
          _Header(
            tab: _tab,
            resultCount: widget.results.length,
            savedCount: widget.saved.length,
            generating: widget.generating,
            onTabChanged: (t) => setState(() => _tab = t),
            onClose: widget.onClose,
            onClearAll: _tab == PanelTab.results
                ? (widget.results.isEmpty || widget.generating
                    ? null
                    : widget.onClearAllResults)
                : (widget.saved.isEmpty ? null : widget.onClearAllSaved),
          ),
          const Divider(height: 1),
          Expanded(
            child: _tab == PanelTab.results
                ? _ResultsList(
                    results: widget.results,
                    savedKeys: widget.savedKeys,
                    generating: widget.generating,
                    candidateKey: _candidateKey,
                    onDeleteResult: widget.onDeleteResult,
                    onToggleSave: widget.onToggleSaveCandidate,
                    onExpand: widget.onExpandCandidate,
                    focusKey: widget.focusKey,
                  )
                : _SavedList(
                    saved: widget.saved,
                    onDelete: widget.onDeleteSaved,
                    onFocus: widget.onFocusOnBoard,
                    onExpand: widget.onExpandSaved,
                    focusKey: widget.focusKey,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final PanelTab tab;
  final int resultCount;
  final int savedCount;
  final bool generating;
  final ValueChanged<PanelTab> onTabChanged;
  final VoidCallback? onClose;
  final VoidCallback? onClearAll;
  const _Header({
    required this.tab,
    required this.resultCount,
    required this.savedCount,
    required this.generating,
    required this.onTabChanged,
    required this.onClose,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
      child: Row(
        children: [
          _PanelTab(
            label: '결과',
            count: resultCount,
            active: tab == PanelTab.results,
            onTap: () => onTabChanged(PanelTab.results),
          ),
          const SizedBox(width: 14),
          _PanelTab(
            label: '보관함',
            count: savedCount,
            active: tab == PanelTab.saved,
            onTap: () => onTabChanged(PanelTab.saved),
          ),
          const Spacer(),
          if (onClearAll != null)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, size: 14),
              tooltip: '전체 삭제',
              onPressed: onClearAll,
            ),
          if (onClose != null)
            IconButton(
              icon: const Icon(Icons.close, size: 14),
              tooltip: '닫기',
              onPressed: onClose,
            ),
        ],
      ),
    );
  }
}

class _PanelTab extends StatefulWidget {
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;
  const _PanelTab({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  @override
  State<_PanelTab> createState() => _PanelTabState();
}

class _PanelTabState extends State<_PanelTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.onSurface;
    final inactiveColor =
        theme.colorScheme.onSurface.withValues(alpha: 0.45);
    final color = widget.active
        ? activeColor
        : (_hover ? activeColor.withValues(alpha: 0.8) : inactiveColor);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: widget.active
                    ? theme.colorScheme.secondary
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight:
                      widget.active ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${widget.count}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: color.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  final List<CombinationResult> results;
  final Set<String> savedKeys;
  final bool generating;
  final String? focusKey;
  final String Function(String resultId, int index) candidateKey;
  final ValueChanged<String> onDeleteResult;
  final void Function(
      CombinationResult result, ParsedCandidate candidate) onToggleSave;
  final void Function(
      CombinationResult result, ParsedCandidate candidate)? onExpand;
  const _ResultsList({
    required this.results,
    required this.savedKeys,
    required this.generating,
    required this.candidateKey,
    required this.onDeleteResult,
    required this.onToggleSave,
    required this.onExpand,
    required this.focusKey,
  });

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty && !generating) {
      return _EmptyState(
        icon: Icons.bolt_outlined,
        title: '아직 조합 결과가 없어요',
        subtitle: '카드를 선택하고 "조합 생성"을 눌러보세요',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      itemCount: results.length + (generating ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        if (generating && i == 0) {
          return const _GeneratingTile();
        }
        final r = results[generating ? i - 1 : i];
        return _ResultTile(
          result: r,
          savedKeys: savedKeys,
          focusKey: focusKey,
          candidateKey: candidateKey,
          onDelete: () => onDeleteResult(r.id),
          onToggleSave: (cand) => onToggleSave(r, cand),
          onExpand: onExpand == null ? null : (cand) => onExpand!(r, cand),
        );
      },
    );
  }
}

class _SavedList extends StatelessWidget {
  final List<SavedCandidate> saved;
  final String? focusKey;
  final ValueChanged<String> onDelete;
  final void Function(SavedCandidate)? onFocus;
  final void Function(SavedCandidate)? onExpand;
  const _SavedList({
    required this.saved,
    required this.onDelete,
    required this.onFocus,
    required this.onExpand,
    required this.focusKey,
  });

  @override
  Widget build(BuildContext context) {
    if (saved.isEmpty) {
      return _EmptyState(
        icon: Icons.bookmark_border_outlined,
        title: '보관함이 비어있어요',
        subtitle: '결과 후보 옆의 별표를 눌러 저장해 보세요',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      itemCount: saved.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final s = saved[i];
        final highlighted = focusKey == s.id;
        return _SavedTile(
          saved: s,
          highlighted: highlighted,
          onDelete: () => onDelete(s.id),
          onFocus: onFocus == null ? null : () => onFocus!(s),
          onExpand: onExpand == null ? null : () => onExpand!(s),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GeneratingTile extends StatelessWidget {
  const _GeneratingTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.4),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
        borderRadius: BorderRadius.zero,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '충돌 조합 중...',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  final CombinationResult result;
  final Set<String> savedKeys;
  final String? focusKey;
  final String Function(String resultId, int index) candidateKey;
  final VoidCallback onDelete;
  final void Function(ParsedCandidate cand) onToggleSave;
  final void Function(ParsedCandidate cand)? onExpand;
  const _ResultTile({
    required this.result,
    required this.savedKeys,
    required this.focusKey,
    required this.candidateKey,
    required this.onDelete,
    required this.onToggleSave,
    required this.onExpand,
  });

  String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = result.parsed;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.4),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
        borderRadius: BorderRadius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.science_outlined,
                  size: 12, color: theme.colorScheme.secondary),
              const SizedBox(width: 5),
              Text(
                _formatTime(result.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.copy, size: 13),
                tooltip: '전체 복사',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: result.content));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('복사됨'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 13),
                tooltip: '삭제',
                onPressed: onDelete,
              ),
            ],
          ),
          if (result.parentLabel != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.subdirectory_arrow_right,
                    size: 11,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.45),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${result.parentLabel} 에서 확장',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.55),
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (result.sourceLabels.isNotEmpty) ...[
            Wrap(
              spacing: 5,
              runSpacing: 3,
              children: result.sourceLabels
                  .map((l) => _SourceChip(label: l))
                  .toList(),
            ),
            const SizedBox(height: 8),
          ] else
            const SizedBox(height: 4),
          if (parsed.header.isNotEmpty)
            _MarkdownBlock(content: parsed.header),
          if (parsed.candidates.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...parsed.candidates.map((c) {
              final key = candidateKey(result.id, c.index);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CandidateBlock(
                  candidate: c,
                  saved: savedKeys.contains(key),
                  highlighted: focusKey == key,
                  onToggleSave: () => onToggleSave(c),
                  onExpand:
                      onExpand == null ? null : () => onExpand!(c),
                ),
              );
            }),
          ],
          if (parsed.footer.isNotEmpty) ...[
            const SizedBox(height: 2),
            _MarkdownBlock(content: parsed.footer),
          ],
        ],
      ),
    );
  }
}

class _CandidateBlock extends StatelessWidget {
  final ParsedCandidate candidate;
  final bool saved;
  final bool highlighted;
  final VoidCallback onToggleSave;
  final VoidCallback? onExpand;
  const _CandidateBlock({
    required this.candidate,
    required this.saved,
    required this.highlighted,
    required this.onToggleSave,
    this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    return Container(
      decoration: BoxDecoration(
        color: highlighted
            ? accent.withValues(alpha: 0.08)
            : theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.55),
        border: Border.all(
          color: highlighted
              ? accent.withValues(alpha: 0.55)
              : theme.colorScheme.outline.withValues(alpha: 0.45),
          width: highlighted ? 1.3 : 1,
        ),
        borderRadius: BorderRadius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color:
                      theme.colorScheme.outline.withValues(alpha: 0.28),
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
                  '후보 ${candidate.index}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.92),
                    letterSpacing: -0.1,
                  ),
                ),
                const Spacer(),
                if (onExpand != null)
                  _CandidateAction(
                    icon: Icons.north_east,
                    tooltip: '이 후보로 5가지 더 발전시키기',
                    onTap: onExpand!,
                  ),
                _CandidateAction(
                  icon: saved ? Icons.star : Icons.star_border,
                  tooltip: saved ? '보관 해제' : '보관함에 저장',
                  color: saved
                      ? const Color(0xFFE5B84B)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  onTap: onToggleSave,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: _MarkdownBlock(content: candidate.body),
          ),
        ],
      ),
    );
  }
}

class _CandidateAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color? color;
  final VoidCallback onTap;
  const _CandidateAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: InkWell(
        borderRadius: BorderRadius.zero,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(
            icon,
            size: 14,
            color: color ??
                theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}

class _SavedTile extends StatelessWidget {
  final SavedCandidate saved;
  final bool highlighted;
  final VoidCallback onDelete;
  final VoidCallback? onFocus;
  final VoidCallback? onExpand;
  const _SavedTile({
    required this.saved,
    required this.highlighted,
    required this.onDelete,
    required this.onFocus,
    required this.onExpand,
  });

  String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.month}/${t.day} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
      decoration: BoxDecoration(
        color: highlighted
            ? accent.withValues(alpha: 0.10)
            : theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.35),
        border: Border.all(
          color: highlighted
              ? accent.withValues(alpha: 0.55)
              : theme.colorScheme.outline.withValues(alpha: 0.35),
          width: highlighted ? 1.2 : 1,
        ),
        borderRadius: BorderRadius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star, size: 12, color: Color(0xFFE5B84B)),
              const SizedBox(width: 5),
              Text(
                saved.title,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accent,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _formatTime(saved.savedAt),
                style: TextStyle(
                  fontSize: 10.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
              const Spacer(),
              if (onExpand != null)
                IconButton(
                  icon: const Icon(Icons.north_east, size: 13),
                  tooltip: '이 후보로 더 발전시키기',
                  onPressed: onExpand,
                ),
              IconButton(
                icon: const Icon(Icons.copy, size: 13),
                tooltip: '본문 복사',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: saved.body));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('복사됨'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 13),
                tooltip: '보관함에서 제거',
                onPressed: onDelete,
              ),
            ],
          ),
          if (saved.sourceLabels.isNotEmpty) ...[
            Wrap(
              spacing: 5,
              runSpacing: 3,
              children: saved.sourceLabels
                  .map((l) => _SourceChip(label: l))
                  .toList(),
            ),
            const SizedBox(height: 6),
          ] else
            const SizedBox(height: 4),
          _MarkdownBlock(content: saved.body),
        ],
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  final String label;
  const _SourceChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          height: 1.3,
          letterSpacing: -0.1,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}

class _MarkdownBlock extends StatelessWidget {
  final String content;
  const _MarkdownBlock({required this.content});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyColor = theme.colorScheme.onSurface.withValues(alpha: 0.88);
    final bodyStyle = TextStyle(
      fontSize: 13,
      height: 1.65,
      letterSpacing: -0.05,
      color: bodyColor,
    );
    return MarkdownBody(
      data: content,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: bodyStyle,
        h1: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        h2: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          height: 1.35,
          letterSpacing: -0.1,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.95),
        ),
        h3: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.4,
          letterSpacing: 0.6,
          color: theme.colorScheme.secondary,
        ),
        strong: bodyStyle.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.95),
        ),
        em: bodyStyle.copyWith(fontStyle: FontStyle.italic),
        listBullet: bodyStyle,
        blockSpacing: 10,
        listIndent: 18,
        h2Padding: const EdgeInsets.only(top: 8, bottom: 2),
        h3Padding: const EdgeInsets.only(top: 6, bottom: 2),
        blockquote: bodyStyle.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          fontStyle: FontStyle.italic,
        ),
        blockquoteDecoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
          border: Border(
            left: BorderSide(
              color:
                  theme.colorScheme.secondary.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
        ),
        blockquotePadding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.25),
            ),
          ),
        ),
      ),
    );
  }
}
