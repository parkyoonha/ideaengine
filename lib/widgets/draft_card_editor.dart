import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/system_prompt.dart';
import '../models/board_card.dart';
import 'board_card_widget.dart';
import 'category_picker.dart';
import 'suggestion_chip.dart';

const double _bodyWidth = 220;
const double _sideWidth = 110;
const double _gap = 6;

class DraftCardEditor extends StatefulWidget {
  final BoardCard card;
  final void Function(CardKind kind, String text) onCommit;
  final VoidCallback onCancel;
  final ValueChanged<CardKind>? onKindChanged;
  const DraftCardEditor({
    super.key,
    required this.card,
    required this.onCommit,
    required this.onCancel,
    this.onKindChanged,
  });

  @override
  State<DraftCardEditor> createState() => _DraftCardEditorState();
}

class _DraftCardEditorState extends State<DraftCardEditor> {
  late final TextEditingController _controller;
  late final FocusNode _focus;
  late CardKind _kind;

  @override
  void initState() {
    super.initState();
    _kind = widget.card.kind;
    _controller = TextEditingController(text: widget.card.text);
    _focus = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      widget.onCancel();
      return;
    }
    widget.onCommit(_kind, text);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onCancel();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      final shift = HardwareKeyboard.instance.isShiftPressed;
      if (!shift) {
        _commit();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  String _hint() {
    switch (_kind) {
      case CardKind.note:
        return '주제·맥락·아이디어';
      case CardKind.industry:
        return '예) 카지노, 아이돌 팬덤';
      case CardKind.psychology:
        return '예) 수집욕, 죄책감';
      case CardKind.object:
        return '예) 레몬, 자석, 모래시계';
      case CardKind.memo:
        return '자유 메모';
      case CardKind.candidate:
        return '';
    }
  }

  List<String> _suggestions() {
    switch (_kind) {
      case CardKind.industry:
        return kIndustryPool;
      case CardKind.psychology:
        return kPsychologyPool;
      case CardKind.object:
        return kObjectPool;
      default:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = paletteFor(context, _kind);
    final suggestions = _suggestions();

    final body = Container(
      width: _bodyWidth,
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(
          color: p.accent.withValues(alpha: 0.6),
          width: 1.2,
        ),
        borderRadius: BorderRadius.zero,
        boxShadow: [
          BoxShadow(
            color: p.accent.withValues(alpha: 0.18),
            blurRadius: 14,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: CategoryPicker(
                  selected: _kind,
                  compact: true,
                  onSelect: (k) {
                    setState(() => _kind = k);
                    widget.onKindChanged?.call(k);
                    _focus.requestFocus();
                  },
                ),
              ),
              _MiniButton(
                icon: Icons.close,
                tooltip: '취소 (Esc)',
                onTap: widget.onCancel,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Focus(
              onKeyEvent: _handleKey,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                cursorOpacityAnimates: false,
                cursorWidth: 1.5,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.95),
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  isCollapsed: true,
                  hintText: _hint(),
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.35),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4, vertical: 4),
                ),
                keyboardType: TextInputType.multiline,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Enter 확정 · Esc 취소',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.35),
                    letterSpacing: 0.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _MiniButton(
                icon: Icons.check,
                tooltip: '확정 (Enter)',
                accent: true,
                onTap: _commit,
              ),
            ],
          ),
        ],
      ),
    );

    if (suggestions.isEmpty) {
      return body;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        const SizedBox(width: _gap),
        Container(
          width: _sideWidth,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.55),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.55),
            ),
            borderRadius: BorderRadius.zero,
          ),
          padding: const EdgeInsets.fromLTRB(5, 6, 5, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 4),
                child: Text(
                  _kind == CardKind.industry
                      ? 'INDUSTRY'
                      : _kind == CardKind.object
                          ? 'OBJECT'
                          : 'PSYCH',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: p.accent.withValues(alpha: 0.75),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: suggestions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 3),
                  itemBuilder: (ctx, i) => Align(
                    alignment: Alignment.centerLeft,
                    child: SuggestionChip(
                      label: suggestions[i],
                      onTap: () =>
                          widget.onCommit(_kind, suggestions[i]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool accent;
  final VoidCallback onTap;
  const _MiniButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.accent = false,
  });

  @override
  State<_MiniButton> createState() => _MiniButtonState();
}

class _MiniButtonState extends State<_MiniButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.accent
        ? theme.colorScheme.secondary
        : theme.colorScheme.onSurface.withValues(alpha: 0.55);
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
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: _hover
                  ? color.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.zero,
            ),
            child: Icon(widget.icon, size: 12, color: color),
          ),
        ),
      ),
    );
  }
}
