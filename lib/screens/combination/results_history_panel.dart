import 'package:flutter/material.dart';
import '../../models/board_card.dart';
import '../../widgets/board_card_widget.dart';

class ResultsHistoryPanel extends StatefulWidget {
  final List<BoardGroup> groups;
  final List<BoardCard> cards;
  final List<Folder> folders;
  final String? focusGroupId;
  final ValueChanged<String> onSelectGroup;
  final ValueChanged<String> onDeleteGroup;
  final void Function(String name) onCreateFolder;
  final void Function(String folderId, String newName) onRenameFolder;
  final void Function(String folderId) onDeleteFolder;
  final void Function(String groupId, String? folderId) onAssignGroup;
  final int selectedCount;
  final bool generating;
  final VoidCallback? onGenerate;
  final VoidCallback? onClearSelection;
  final VoidCallback? onClose;

  const ResultsHistoryPanel({
    super.key,
    required this.groups,
    required this.cards,
    required this.folders,
    required this.onSelectGroup,
    required this.onDeleteGroup,
    required this.onCreateFolder,
    required this.onRenameFolder,
    required this.onDeleteFolder,
    required this.onAssignGroup,
    this.focusGroupId,
    this.selectedCount = 0,
    this.generating = false,
    this.onGenerate,
    this.onClearSelection,
    this.onClose,
  });

  @override
  State<ResultsHistoryPanel> createState() => _ResultsHistoryPanelState();
}

class _ResultsHistoryPanelState extends State<ResultsHistoryPanel> {
  final Set<String> _expandedFolders = {};
  bool _uncategorizedOpen = true;

  List<BoardGroup> _groupsInFolder(String? folderId) {
    final list = widget.groups.where((g) => g.folderId == folderId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> _promptCreateFolder() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _FolderNameDialog(),
    );
    if (name != null && name.trim().isNotEmpty) {
      widget.onCreateFolder(name.trim());
    }
  }

  Future<void> _promptRenameFolder(Folder folder) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _FolderNameDialog(initial: folder.name),
    );
    if (name != null && name.trim().isNotEmpty) {
      widget.onRenameFolder(folder.id, name.trim());
    }
  }

  Future<void> _moveGroupTo(BoardGroup group) async {
    final picked = await showDialog<String?>(
      context: context,
      builder: (_) => _MoveToFolderDialog(
        folders: widget.folders,
        currentFolderId: group.folderId,
      ),
    );
    if (picked == null) return;
    // picked == '' indicates "미분류" choice
    widget.onAssignGroup(group.id, picked.isEmpty ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uncategorized = _groupsInFolder(null);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        children: [
          // Toolbar: 새 폴더 버튼
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Text(
                  '결과 내역',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${widget.groups.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.create_new_folder_outlined, size: 14),
                  tooltip: '새 폴더',
                  onPressed: _promptCreateFolder,
                  splashRadius: 14,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 6),
              children: [
                // 폴더들
                for (final folder in widget.folders)
                  _FolderNode(
                    folder: folder,
                    groups: _groupsInFolder(folder.id),
                    cards: widget.cards,
                    focusGroupId: widget.focusGroupId,
                    open: _expandedFolders.contains(folder.id),
                    onToggle: () => setState(() {
                      if (_expandedFolders.contains(folder.id)) {
                        _expandedFolders.remove(folder.id);
                      } else {
                        _expandedFolders.add(folder.id);
                      }
                    }),
                    onSelectGroup: widget.onSelectGroup,
                    onDeleteGroup: widget.onDeleteGroup,
                    onMoveGroup: _moveGroupTo,
                    onRename: () => _promptRenameFolder(folder),
                    onDelete: () => widget.onDeleteFolder(folder.id),
                  ),
                // 미분류
                _CollapsibleSection(
                  title: '미분류',
                  icon: Icons.inbox_outlined,
                  count: uncategorized.length,
                  open: _uncategorizedOpen,
                  onToggle: () => setState(
                      () => _uncategorizedOpen = !_uncategorizedOpen),
                  child: uncategorized.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(28, 2, 14, 8),
                          child: Text(
                            '비어 있음',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(18, 2, 8, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0;
                                  i < uncategorized.length;
                                  i++) ...[
                                _GroupTile(
                                  group: uncategorized[i],
                                  cards: widget.cards,
                                  focused: uncategorized[i].id ==
                                      widget.focusGroupId,
                                  onTap: () => widget
                                      .onSelectGroup(uncategorized[i].id),
                                  onDelete: () => widget
                                      .onDeleteGroup(uncategorized[i].id),
                                  onMove: () =>
                                      _moveGroupTo(uncategorized[i]),
                                ),
                                if (i < uncategorized.length - 1)
                                  const SizedBox(height: 6),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (widget.groups.isNotEmpty)
            _GenerateBar(
              selectedCount: widget.selectedCount,
              generating: widget.generating,
              onGenerate: widget.onGenerate,
              onClearSelection: widget.onClearSelection,
            ),
        ],
      ),
    );
  }
}

class _FolderNode extends StatelessWidget {
  final Folder folder;
  final List<BoardGroup> groups;
  final List<BoardCard> cards;
  final String? focusGroupId;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<String> onSelectGroup;
  final ValueChanged<String> onDeleteGroup;
  final void Function(BoardGroup group) onMoveGroup;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  const _FolderNode({
    required this.folder,
    required this.groups,
    required this.cards,
    required this.focusGroupId,
    required this.open,
    required this.onToggle,
    required this.onSelectGroup,
    required this.onDeleteGroup,
    required this.onMoveGroup,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onToggle,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
            child: Row(
              children: [
                Icon(
                  open ? Icons.expand_more : Icons.chevron_right,
                  size: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 2),
                Icon(
                  open ? Icons.folder_open_outlined : Icons.folder_outlined,
                  size: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    folder.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.9),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${groups.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz,
                      size: 14,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.55)),
                  iconSize: 14,
                  splashRadius: 12,
                  padding: EdgeInsets.zero,
                  tooltip: '폴더 메뉴',
                  onSelected: (v) {
                    if (v == 'rename') onRename();
                    if (v == 'delete') onDelete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('이름 변경')),
                    PopupMenuItem(value: 'delete', child: Text('폴더 삭제')),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 8, 6),
            child: groups.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(10, 2, 0, 8),
                    child: Text(
                      '비어 있음 — 결과의 ⋯ 메뉴에서 이동',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.4),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < groups.length; i++) ...[
                        _GroupTile(
                          group: groups[i],
                          cards: cards,
                          focused: groups[i].id == focusGroupId,
                          onTap: () => onSelectGroup(groups[i].id),
                          onDelete: () => onDeleteGroup(groups[i].id),
                          onMove: () => onMoveGroup(groups[i]),
                        ),
                        if (i < groups.length - 1)
                          const SizedBox(height: 6),
                      ],
                    ],
                  ),
          ),
      ],
    );
  }
}

class _FolderNameDialog extends StatefulWidget {
  final String? initial;
  const _FolderNameDialog({this.initial});

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initial == null ? '새 폴더' : '폴더 이름 변경',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '폴더 이름',
                  isDense: true,
                ),
                onSubmitted: (v) => Navigator.of(context).pop(v),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('취소'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(_ctrl.text),
                    child: const Text('확인'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoveToFolderDialog extends StatelessWidget {
  final List<Folder> folders;
  final String? currentFolderId;
  const _MoveToFolderDialog({
    required this.folders,
    required this.currentFolderId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('폴더로 이동',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _MoveTile(
                      label: '미분류',
                      icon: Icons.inbox_outlined,
                      selected: currentFolderId == null,
                      onTap: () => Navigator.of(context).pop(''),
                    ),
                    for (final f in folders)
                      _MoveTile(
                        label: f.name,
                        icon: Icons.folder_outlined,
                        selected: currentFolderId == f.id,
                        onTap: () => Navigator.of(context).pop(f.id),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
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

class _MoveTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _MoveTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.zero,
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 14,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.7)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface
                          .withValues(alpha: 0.9),
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check,
                  size: 14, color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

class _CollapsibleSection extends StatelessWidget {
  final String title;
  final IconData? icon;
  final int count;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;
  const _CollapsibleSection({
    required this.title,
    this.icon,
    required this.count,
    required this.open,
    required this.onToggle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onToggle,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
            child: Row(
              children: [
                Icon(
                  open ? Icons.expand_more : Icons.chevron_right,
                  size: 14,
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 2),
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 13,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                if (count > 0)
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (open) child,
      ],
    );
  }
}

class _GroupTile extends StatefulWidget {
  final BoardGroup group;
  final List<BoardCard> cards;
  final bool focused;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onMove;
  const _GroupTile({
    required this.group,
    required this.cards,
    required this.focused,
    required this.onTap,
    required this.onDelete,
    this.onMove,
  });

  @override
  State<_GroupTile> createState() => _GroupTileState();
}

class _GroupTileState extends State<_GroupTile> {
  bool _hover = false;

  String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final sourceCards = widget.cards
        .where((c) => widget.group.sourceCardIds.contains(c.id))
        .toList();
    final candidateCount = widget.group.candidateCardIds.length;
    final bg = widget.focused
        ? accent.withValues(alpha: 0.12)
        : (_hover
            ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
            : Colors.transparent);
    final borderColor = widget.focused
        ? accent.withValues(alpha: 0.5)
        : theme.colorScheme.outline.withValues(alpha: 0.35);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 9),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.zero,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.science_outlined,
                    size: 11,
                    color: widget.focused
                        ? accent
                        : theme.colorScheme.onSurface
                            .withValues(alpha: 0.55),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _formatTime(widget.group.createdAt),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: widget.focused
                          ? accent
                          : theme.colorScheme.onSurface
                              .withValues(alpha: 0.7),
                    ),
                  ),
                  if (widget.group.parentLabel != null) ...[
                    const SizedBox(width: 5),
                    Icon(
                      Icons.subdirectory_arrow_right,
                      size: 10,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        widget.group.parentLabel!,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    '후보 $candidateCount',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                  if (_hover || widget.focused) ...[
                    if (widget.onMove != null)
                      InkWell(
                        onTap: widget.onMove,
                        borderRadius: BorderRadius.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            Icons.drive_file_move_outlined,
                            size: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    InkWell(
                      onTap: widget.onDelete,
                      borderRadius: BorderRadius.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.close,
                          size: 11,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (sourceCards.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final c in sourceCards.take(6))
                      _SourceChip(card: c),
                    if (sourceCards.length > 6)
                      Text(
                        '+${sourceCards.length - 6}',
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.45),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  final BoardCard card;
  const _SourceChip({required this.card});

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(context, card.kind);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.08),
        border: Border.all(color: p.accent.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.zero,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(p.icon, size: 9, color: p.accent),
          const SizedBox(width: 3),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Text(
              card.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.78),
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenerateBar extends StatelessWidget {
  final int selectedCount;
  final bool generating;
  final VoidCallback? onGenerate;
  final VoidCallback? onClearSelection;
  const _GenerateBar({
    required this.selectedCount,
    required this.generating,
    required this.onGenerate,
    required this.onClearSelection,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSelection = selectedCount > 0;
    final canGenerate = hasSelection && !generating && onGenerate != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Row(
        children: [
          if (hasSelection)
            InkWell(
              onTap: onClearSelection,
              borderRadius: BorderRadius.zero,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle,
                        size: 11, color: theme.colorScheme.secondary),
                    const SizedBox(width: 4),
                    Text(
                      '$selectedCount 선택',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                '카드를 선택해 조합',
                style: TextStyle(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurface
                      .withValues(alpha: 0.45),
                ),
              ),
            ),
          const Spacer(),
          FilledButton.icon(
            onPressed: canGenerate ? onGenerate : null,
            style: FilledButton.styleFrom(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
            label: Text(generating ? '생성 중' : '조합'),
          ),
        ],
      ),
    );
  }
}
