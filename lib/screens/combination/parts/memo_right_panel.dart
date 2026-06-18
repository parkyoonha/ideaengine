part of '../combination_screen.dart';

// ─── Models ──────────────────────────────────────────────────

class _MemoFolder {
  final String id;
  final String name;
  const _MemoFolder({required this.id, required this.name});
}

class _MemoItem {
  final String id;
  final String text;
  final String? folderId;
  Offset cardPos;

  _MemoItem({
    required this.id,
    required this.text,
    this.folderId,
    this.cardPos = const Offset(12, 12),
  });
}

// ─── Panel ───────────────────────────────────────────────────

enum _MemoViewMode { list, card }

class _MemoRightPanel extends StatefulWidget {
  final VoidCallback onClose;
  final void Function(CardKind kind, String text) onConvert;

  const _MemoRightPanel({required this.onClose, required this.onConvert});

  @override
  State<_MemoRightPanel> createState() => _MemoRightPanelState();
}

class _MemoRightPanelState extends State<_MemoRightPanel> {
  _MemoViewMode _viewMode = _MemoViewMode.list;
  final _items = <_MemoItem>[];
  final _folders = <_MemoFolder>[];
  final _connections = <String>{}; // 'id1:id2' lexicographically sorted
  int _seq = 0;

  String _uid() => 'm${++_seq}';

  static String _connKey(String a, String b) =>
      a.compareTo(b) < 0 ? '$a:$b' : '$b:$a';

  Offset _nextCardPos() {
    final i = _items.length;
    return Offset(12.0 + (i % 3) * 160.0, 12.0 + (i ~/ 3) * 100.0);
  }

  void _addItem(String text, {String? folderId}) {
    final t = text.trim();
    if (t.isEmpty) return;
    setState(() => _items.add(_MemoItem(
          id: _uid(),
          text: t,
          folderId: folderId,
          cardPos: _nextCardPos(),
        )));
  }

  void _removeItem(String id) {
    setState(() {
      _items.removeWhere((e) => e.id == id);
      _connections.removeWhere((c) {
        final sep = c.indexOf(':');
        if (sep < 0) return false;
        return c.substring(0, sep) == id || c.substring(sep + 1) == id;
      });
    });
  }

  void _addFolder(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    setState(() => _folders.add(_MemoFolder(id: _uid(), name: n)));
  }

  void _toggleConnection(String a, String b) {
    if (a == b) return;
    final key = _connKey(a, b);
    setState(() {
      if (!_connections.remove(key)) _connections.add(key);
    });
  }

  void _moveCard(String id, Offset delta) {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    setState(() => _items[idx].cardPos += delta);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          left: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.5)),
        ),
      ),
      child: Column(
        children: [
          _buildHeader(theme),
          Expanded(
            child: _viewMode == _MemoViewMode.list
                ? _MemoListView(
                    items: _items,
                    folders: _folders,
                    onAddItem: _addItem,
                    onRemoveItem: _removeItem,
                    onAddFolder: _addFolder,
                    onConvert: widget.onConvert,
                  )
                : _MemoCardView(
                    items: _items,
                    connections: _connections,
                    onAddItem: (t) => _addItem(t),
                    onRemoveItem: _removeItem,
                    onToggleConnection: _toggleConnection,
                    onMoveCard: _moveCard,
                    onConvert: widget.onConvert,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 4),
          Text(
            'MEMO',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(width: 8),
          _ViewToggle(
            mode: _viewMode,
            onChanged: (m) => setState(() => _viewMode = m),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close, size: 14),
            onPressed: widget.onClose,
            splashRadius: 14,
            tooltip: '닫기',
          ),
        ],
      ),
    );
  }
}

// ─── View Toggle ─────────────────────────────────────────────

class _ViewToggle extends StatelessWidget {
  final _MemoViewMode mode;
  final void Function(_MemoViewMode) onChanged;

  const _ViewToggle({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _VBtn(
            icon: Icons.format_list_bulleted,
            selected: mode == _MemoViewMode.list,
            onTap: () => onChanged(_MemoViewMode.list),
            tooltip: '나열형',
            radius:
                const BorderRadius.horizontal(left: Radius.circular(5)),
          ),
          Container(
              width: 1,
              height: 20,
              color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          _VBtn(
            icon: Icons.grid_view_rounded,
            selected: mode == _MemoViewMode.card,
            onTap: () => onChanged(_MemoViewMode.card),
            tooltip: '카드형',
            radius:
                const BorderRadius.horizontal(right: Radius.circular(5)),
          ),
        ],
      ),
    );
  }
}

class _VBtn extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String tooltip;
  final BorderRadius radius;

  const _VBtn({
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.tooltip,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 28,
          height: 24,
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary.withValues(alpha: 0.12)
                : null,
            borderRadius: radius,
          ),
          child: Icon(icon,
              size: 13,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.5)),
        ),
      ),
    );
  }
}

// ─── List View ────────────────────────────────────────────────

class _MemoListView extends StatefulWidget {
  final List<_MemoItem> items;
  final List<_MemoFolder> folders;
  final void Function(String text, {String? folderId}) onAddItem;
  final void Function(String id) onRemoveItem;
  final void Function(String name) onAddFolder;
  final void Function(CardKind kind, String text) onConvert;

  const _MemoListView({
    required this.items,
    required this.folders,
    required this.onAddItem,
    required this.onRemoveItem,
    required this.onAddFolder,
    required this.onConvert,
  });

  @override
  State<_MemoListView> createState() => _MemoListViewState();
}

class _MemoListViewState extends State<_MemoListView> {
  String? _activeFolderId;
  final _scrollCtrl = ScrollController();

  @override
  void didUpdateWidget(_MemoListView old) {
    super.didUpdateWidget(old);
    if (_activeFolderId != null &&
        !widget.folders.any((f) => f.id == _activeFolderId)) {
      _activeFolderId = null;
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<_MemoItem> get _activeItems =>
      widget.items.where((e) => e.folderId == _activeFolderId).toList();

  void _submit(String text) {
    widget.onAddItem(text, folderId: _activeFolderId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // Folder tabs
        SizedBox(
          height: 40,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                _FolderTab(
                  label: '기본',
                  selected: _activeFolderId == null,
                  onTap: () => setState(() => _activeFolderId = null),
                ),
                for (final f in widget.folders) ...[
                  const SizedBox(width: 4),
                  _FolderTab(
                    label: f.name,
                    selected: _activeFolderId == f.id,
                    onTap: () => setState(() => _activeFolderId = f.id),
                  ),
                ],
                const SizedBox(width: 4),
                _AddFolderButton(onAdd: widget.onAddFolder),
              ],
            ),
          ),
        ),
        // Message list
        Expanded(
          child: _activeItems.isEmpty
              ? Center(
                  child: Text(
                    '메모를 입력하고 Enter',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.3),
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
                  itemCount: _activeItems.length,
                  itemBuilder: (_, i) {
                    final item = _activeItems[i];
                    return _MemoListItem(
                      key: ValueKey(item.id),
                      item: item,
                      onRemove: () => widget.onRemoveItem(item.id),
                      onConvert: (kind) =>
                          widget.onConvert(kind, item.text),
                    );
                  },
                ),
        ),
        _MemoInputBar(onSubmit: _submit),
      ],
    );
  }
}

// ─── Folder Tab / Add ─────────────────────────────────────────

class _FolderTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FolderTab(
      {required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.12) : Colors.transparent,
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.5)
                : theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? accent
                : theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

class _AddFolderButton extends StatefulWidget {
  final void Function(String name) onAdd;
  const _AddFolderButton({required this.onAdd});

  @override
  State<_AddFolderButton> createState() => _AddFolderButtonState();
}

class _AddFolderButtonState extends State<_AddFolderButton> {
  bool _editing = false;
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _confirm() {
    final n = _ctrl.text.trim();
    if (n.isNotEmpty) widget.onAdd(n);
    _ctrl.clear();
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_editing) {
      return SizedBox(
        width: 90,
        child: TextField(
          controller: _ctrl,
          autofocus: true,
          style: const TextStyle(fontSize: 11.5),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            hintText: '폴더명',
            hintStyle: TextStyle(
                fontSize: 11.5,
                color:
                    theme.colorScheme.onSurface.withValues(alpha: 0.4)),
          ),
          onSubmitted: (_) => _confirm(),
          onTapOutside: (_) => _confirm(),
        ),
      );
    }
    return GestureDetector(
      onTap: () => setState(() => _editing = true),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add,
                size: 12,
                color:
                    theme.colorScheme.onSurface.withValues(alpha: 0.5)),
            const SizedBox(width: 3),
            Text('새 폴더',
                style: TextStyle(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.55))),
          ],
        ),
      ),
    );
  }
}

// ─── List Item ────────────────────────────────────────────────

class _MemoListItem extends StatefulWidget {
  final _MemoItem item;
  final VoidCallback onRemove;
  final void Function(CardKind kind) onConvert;

  const _MemoListItem({
    super.key,
    required this.item,
    required this.onRemove,
    required this.onConvert,
  });

  @override
  State<_MemoListItem> createState() => _MemoListItemState();
}

class _MemoListItemState extends State<_MemoListItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    widget.item.text,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.85),
                    ),
                  ),
                ),
                if (_hover)
                  GestureDetector(
                    onTap: widget.onRemove,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(Icons.close,
                          size: 11,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4)),
                    ),
                  ),
              ],
            ),
            if (_hover) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  _ChipKindButton(
                      label: '주제',
                      kind: CardKind.note,
                      onTap: widget.onConvert),
                  const SizedBox(width: 3),
                  _ChipKindButton(
                      label: '산업',
                      kind: CardKind.industry,
                      onTap: widget.onConvert),
                  const SizedBox(width: 3),
                  _ChipKindButton(
                      label: '심리',
                      kind: CardKind.psychology,
                      onTap: widget.onConvert),
                  const SizedBox(width: 3),
                  _ChipKindButton(
                      label: '사물',
                      kind: CardKind.object,
                      onTap: widget.onConvert),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Card View ────────────────────────────────────────────────

class _MemoCardView extends StatefulWidget {
  final List<_MemoItem> items;
  final Set<String> connections;
  final void Function(String text) onAddItem;
  final void Function(String id) onRemoveItem;
  final void Function(String a, String b) onToggleConnection;
  final void Function(String id, Offset delta) onMoveCard;
  final void Function(CardKind kind, String text) onConvert;

  const _MemoCardView({
    required this.items,
    required this.connections,
    required this.onAddItem,
    required this.onRemoveItem,
    required this.onToggleConnection,
    required this.onMoveCard,
    required this.onConvert,
  });

  @override
  State<_MemoCardView> createState() => _MemoCardViewState();
}

class _MemoCardViewState extends State<_MemoCardView> {
  bool _connectMode = false;
  String? _connectingFrom;

  void _onCardTap(String id) {
    if (!_connectMode) return;
    if (_connectingFrom == null) {
      setState(() => _connectingFrom = id);
    } else {
      widget.onToggleConnection(_connectingFrom!, id);
      setState(() => _connectingFrom = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // Toolbar
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3)),
            ),
          ),
          child: Row(
            children: [
              Text(
                '${widget.items.length}개',
                style: TextStyle(
                  fontSize: 11,
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
              const Spacer(),
              if (_connectMode && _connectingFrom != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    '연결할 카드 선택',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.primary
                          .withValues(alpha: 0.8),
                    ),
                  ),
                ),
              _ConnectModeToggle(
                active: _connectMode,
                onChanged: (v) => setState(() {
                  _connectMode = v;
                  if (!v) _connectingFrom = null;
                }),
              ),
            ],
          ),
        ),
        // Canvas
        Expanded(
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ConnectionPainter(
                      items: widget.items,
                      connections: widget.connections,
                      theme: theme,
                    ),
                  ),
                ),
                for (final item in widget.items)
                  Positioned(
                    left: item.cardPos.dx,
                    top: item.cardPos.dy,
                    child: _MemoCard(
                      key: ValueKey(item.id),
                      item: item,
                      connectMode: _connectMode,
                      isConnecting: _connectingFrom == item.id,
                      onDragDelta: (d) => widget.onMoveCard(item.id, d),
                      onTap: () => _onCardTap(item.id),
                      onRemove: () => widget.onRemoveItem(item.id),
                      onConvert: (kind) => widget.onConvert(kind, item.text),
                    ),
                  ),
              ],
            ),
          ),
        ),
        _MemoInputBar(onSubmit: widget.onAddItem),
      ],
    );
  }
}

// ─── Connection Painter ───────────────────────────────────────

class _ConnectionPainter extends CustomPainter {
  final List<_MemoItem> items;
  final Set<String> connections;
  final ThemeData theme;

  static const _cardW = 140.0;
  static const _cardH = 64.0;

  _ConnectionPainter(
      {required this.items,
      required this.connections,
      required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final color = theme.colorScheme.primary.withValues(alpha: 0.45);
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final centers = <String, Offset>{
      for (final item in items)
        item.id: item.cardPos + const Offset(_cardW / 2, _cardH / 2),
    };

    for (final conn in connections) {
      final sep = conn.indexOf(':');
      if (sep < 0) continue;
      final from = centers[conn.substring(0, sep)];
      final to = centers[conn.substring(sep + 1)];
      if (from == null || to == null) continue;
      canvas.drawLine(from, to, linePaint);
      canvas.drawCircle(from, 3, dotPaint);
      canvas.drawCircle(to, 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_ConnectionPainter _) => true;
}

// ─── Memo Card ────────────────────────────────────────────────

class _MemoCard extends StatefulWidget {
  final _MemoItem item;
  final bool connectMode;
  final bool isConnecting;
  final void Function(Offset delta) onDragDelta;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final void Function(CardKind kind) onConvert;

  const _MemoCard({
    super.key,
    required this.item,
    required this.connectMode,
    required this.isConnecting,
    required this.onDragDelta,
    required this.onTap,
    required this.onRemove,
    required this.onConvert,
  });

  @override
  State<_MemoCard> createState() => _MemoCardState();
}

class _MemoCardState extends State<_MemoCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final connecting = widget.isConnecting;
    final connectMode = widget.connectMode;

    return MouseRegion(
      cursor: connectMode
          ? SystemMouseCursors.click
          : SystemMouseCursors.grab,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onPanUpdate: connectMode ? null : (d) => widget.onDragDelta(d.delta),
        onTap: widget.onTap,
        child: Container(
          width: 140,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: connecting
                ? accent.withValues(alpha: 0.1)
                : theme.colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: connecting
                  ? accent
                  : (connectMode
                      ? accent.withValues(alpha: 0.35)
                      : (_hover
                          ? theme.colorScheme.outline.withValues(alpha: 0.65)
                          : theme.colorScheme.outline
                              .withValues(alpha: 0.3))),
              width: connecting ? 1.5 : 1.0,
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.item.text,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.88),
                      ),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_hover && !connectMode)
                    GestureDetector(
                      onTap: widget.onRemove,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(Icons.close,
                            size: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.4)),
                      ),
                    ),
                ],
              ),
              if (_hover && !connectMode) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  children: [
                    _ChipKindButton(
                        label: '주제',
                        kind: CardKind.note,
                        onTap: widget.onConvert),
                    _ChipKindButton(
                        label: '산업',
                        kind: CardKind.industry,
                        onTap: widget.onConvert),
                    _ChipKindButton(
                        label: '심리',
                        kind: CardKind.psychology,
                        onTap: widget.onConvert),
                    _ChipKindButton(
                        label: '사물',
                        kind: CardKind.object,
                        onTap: widget.onConvert),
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

// ─── Connect Mode Toggle ──────────────────────────────────────

class _ConnectModeToggle extends StatelessWidget {
  final bool active;
  final void Function(bool) onChanged;

  const _ConnectModeToggle(
      {required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return GestureDetector(
      onTap: () => onChanged(!active),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
          border: Border.all(
            color: active
                ? accent.withValues(alpha: 0.5)
                : theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_tree_outlined,
                size: 11,
                color: active
                    ? accent
                    : theme.colorScheme.onSurface.withValues(alpha: 0.5)),
            const SizedBox(width: 4),
            Text(
              '연결',
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    active ? FontWeight.w600 : FontWeight.w500,
                color: active
                    ? accent
                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Input Bar ────────────────────────────────────────────────

class _MemoInputBar extends StatefulWidget {
  final void Function(String text) onSubmit;
  const _MemoInputBar({required this.onSubmit});

  @override
  State<_MemoInputBar> createState() => _MemoInputBarState();
}

class _MemoInputBarState extends State<_MemoInputBar> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    widget.onSubmit(t);
    _ctrl.clear();
    _focus.requestFocus();
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed) {
      _submit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Focus(
              onKeyEvent: _handleKey,
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                minLines: 1,
                maxLines: 4,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  isCollapsed: true,
                  hintText: '메모 입력',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.35),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 4),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _MemoSubmitButton(onTap: _submit),
        ],
      ),
    );
  }
}

class _MemoSubmitButton extends StatefulWidget {
  final VoidCallback onTap;
  const _MemoSubmitButton({required this.onTap});

  @override
  State<_MemoSubmitButton> createState() => _MemoSubmitButtonState();
}

class _MemoSubmitButtonState extends State<_MemoSubmitButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: _hover
                ? accent.withValues(alpha: 0.18)
                : accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(Icons.arrow_upward, size: 14, color: accent),
        ),
      ),
    );
  }
}

// ─── Chip Kind Button ─────────────────────────────────────────

class _ChipKindButton extends StatelessWidget {
  final String label;
  final CardKind kind;
  final void Function(CardKind) onTap;

  const _ChipKindButton(
      {required this.label, required this.kind, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(context, kind);
    return GestureDetector(
      onTap: () => onTap(kind),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: p.background,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: p.accent,
          ),
        ),
      ),
    );
  }
}
