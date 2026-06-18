import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/board_card.dart';
import '../../widgets/board_card_widget.dart';

class MemoLibraryPanel extends StatefulWidget {
  final List<String> memos;
  final void Function(String text) onAdd;
  final void Function(int index) onRemove;
  final void Function(String text) onPick;
  final VoidCallback? onClose;

  const MemoLibraryPanel({
    super.key,
    required this.memos,
    required this.onAdd,
    required this.onRemove,
    required this.onPick,
    this.onClose,
  });

  @override
  State<MemoLibraryPanel> createState() => _MemoLibraryPanelState();
}

class _MemoLibraryPanelState extends State<MemoLibraryPanel> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _hasText = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    _hasText.value = _controller.text.trim().isNotEmpty;
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _focus.dispose();
    _hasText.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _controller.text.trim();
    if (t.isEmpty) return;
    widget.onAdd(t);
    _controller.clear();
    _focus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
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
          _Header(count: widget.memos.length, onClose: widget.onClose),
          Expanded(
            child: widget.memos.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        '하단에 메모를 추가하면\n조합 칩으로 쓸 수 있어요',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                    itemCount: widget.memos.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (ctx, i) {
                      return _MemoTile(
                        text: widget.memos[i],
                        onTap: () => widget.onPick(widget.memos[i]),
                        onDelete: () => widget.onRemove(i),
                      );
                    },
                  ),
          ),
          _InputBar(
            controller: _controller,
            focus: _focus,
            hasText: _hasText,
            onSubmit: _submit,
            onKey: _onKey,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int count;
  final VoidCallback? onClose;
  const _Header({required this.count, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.edit_note_outlined,
              size: 14,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
          const SizedBox(width: 6),
          Text(
            '메모 라이브러리',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color:
                  theme.colorScheme.onSurface.withValues(alpha: 0.06),
              borderRadius: BorderRadius.zero,
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const Spacer(),
          if (onClose != null)
            IconButton(
              icon: const Icon(Icons.close, size: 14),
              tooltip: '닫기',
              onPressed: onClose,
              splashRadius: 14,
            ),
        ],
      ),
    );
  }
}

class _MemoTile extends StatefulWidget {
  final String text;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _MemoTile({
    required this.text,
    required this.onTap,
    required this.onDelete,
  });

  @override
  State<_MemoTile> createState() => _MemoTileState();
}

class _MemoTileState extends State<_MemoTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, CardKind.memo);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          decoration: BoxDecoration(
            color: _hover
                ? p.accent.withValues(alpha: 0.12)
                : p.accent.withValues(alpha: 0.06),
            border: Border.all(
              color: p.accent.withValues(alpha: _hover ? 0.55 : 0.35),
            ),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(p.icon, size: 12, color: p.accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.92),
                  ),
                ),
              ),
              if (_hover) ...[
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(Icons.close,
                      size: 12,
                      color: p.accent.withValues(alpha: 0.85)),
                  splashRadius: 12,
                  tooltip: '삭제',
                  onPressed: widget.onDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final ValueNotifier<bool> hasText;
  final VoidCallback onSubmit;
  final KeyEventResult Function(FocusNode node, KeyEvent event) onKey;
  const _InputBar({
    required this.controller,
    required this.focus,
    required this.hasText,
    required this.onSubmit,
    required this.onKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest
              .withValues(alpha: 0.4),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.55),
          ),
          borderRadius: BorderRadius.zero,
        ),
        padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Focus(
                onKeyEvent: onKey,
                child: TextField(
                  controller: controller,
                  focusNode: focus,
                  minLines: 1,
                  maxLines: 4,
                  cursorOpacityAnimates: false,
                  cursorWidth: 1.5,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.95),
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    isCollapsed: true,
                    hintText: '메모 입력 → Enter',
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.35),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 8),
                  ),
                  keyboardType: TextInputType.multiline,
                ),
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: hasText,
              builder: (ctx, has, _) {
                final accent = theme.colorScheme.secondary;
                final color = !has
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.25)
                    : accent;
                return MouseRegion(
                  cursor: has
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
                  child: GestureDetector(
                    onTap: has ? onSubmit : null,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 2),
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: has
                            ? accent.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.zero,
                      ),
                      child: Icon(Icons.add, size: 14, color: color),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
