import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/system_prompt.dart';
import '../models/board_card.dart';
import 'board_card_widget.dart';
import 'library_section.dart';

typedef ChipEntry = MapEntry<CardKind, String>;

class CanvasInputBar extends StatefulWidget {
  final void Function(CardKind kind, String text) onSubmit;
  final void Function(
    String topic,
    List<ChipEntry> chips,
    String? format,
  )? onCombine;
  final void Function(CardKind kind, String text)? onShowDecomposition;
  final void Function(String topicText)? onShowTopicDecomposition;
  final void Function(bool isWriting)? onWritingModeChanged;
  final bool generating;
  final bool fillAvailable;
  const CanvasInputBar({
    super.key,
    required this.onSubmit,
    this.onCombine,
    this.onShowDecomposition,
    this.onShowTopicDecomposition,
    this.onWritingModeChanged,
    this.generating = false,
    this.fillAvailable = false,
  });

  @override
  State<CanvasInputBar> createState() => _CanvasInputBarState();
}

enum _InputMode { writing, picking }

class _CanvasInputBarState extends State<CanvasInputBar> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _hasText = ValueNotifier<bool>(false);
  _InputMode _mode = _InputMode.writing;
  String _topic = '';
  final Set<String> _stagedIndustry = {};
  final Set<String> _stagedPsychology = {};
  final Set<String> _stagedObject = {};
  String? _stagedCategory;
  String? _stagedFormat;
  final Set<CardKind> _openSections = {
    CardKind.industry,
    CardKind.psychology,
    CardKind.object,
  };
  CardKind? _focusedChipKind;
  String? _focusedChipText;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _focus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _focus.removeListener(_onFocusChange);
    _controller.dispose();
    _focus.dispose();
    _hasText.dispose();
    super.dispose();
  }

  void _onChanged() {
    _hasText.value = _controller.text.trim().isNotEmpty;
  }

  void _onFocusChange() {
    setState(() {});
  }

  int get _stagedCount =>
      _stagedIndustry.length +
      _stagedPsychology.length +
      _stagedObject.length;

  Set<String> _stagedFor(CardKind kind) {
    switch (kind) {
      case CardKind.industry:
        return _stagedIndustry;
      case CardKind.psychology:
        return _stagedPsychology;
      case CardKind.object:
        return _stagedObject;
      default:
        return const {};
    }
  }

  void _toggleStaged(CardKind kind, String value) {
    setState(() {
      final set = _stagedFor(kind);
      if (set.contains(value)) {
        set.remove(value);
      } else {
        set.add(value);
      }
      _focusedChipKind = kind;
      _focusedChipText = value;
    });
  }

  void _enterPicking() {
    final v = _controller.text.trim();
    if (v.isEmpty) return;
    if (_stagedFormat == null) return; // 카테고리 미선택 시 진입 차단
    setState(() {
      _topic = v;
      _mode = _InputMode.picking;
      _controller.clear();
    });
    widget.onWritingModeChanged?.call(false);
  }

  void _cancelPicking() {
    setState(() {
      _mode = _InputMode.writing;
      _topic = '';
      _stagedIndustry.clear();
      _stagedPsychology.clear();
      _stagedObject.clear();
      _stagedCategory = null;
      _stagedFormat = null;
    });
    _focus.requestFocus();
    widget.onWritingModeChanged?.call(true);
  }

  void _combine() {
    // 칩 없어도 주제 + 방향/형식만으로 생성 가능
    if (_topic.trim().isEmpty) return;
    final chips = <ChipEntry>[
      for (final s in _stagedIndustry) ChipEntry(CardKind.industry, s),
      for (final s in _stagedPsychology) ChipEntry(CardKind.psychology, s),
      for (final s in _stagedObject) ChipEntry(CardKind.object, s),
    ];
    final topic = _topic;
    final format = _stagedFormat;
    widget.onCombine?.call(topic, chips, format);
    setState(() {
      _mode = _InputMode.writing;
      _topic = '';
      _stagedIndustry.clear();
      _stagedPsychology.clear();
      _stagedObject.clear();
      _stagedCategory = null;
      _stagedFormat = null;
    });
    widget.onWritingModeChanged?.call(true);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      final shift = HardwareKeyboard.instance.isShiftPressed;
      if (!shift) {
        _enterPicking();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPicking = _mode == _InputMode.picking;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: isPicking
          ? (widget.fillAvailable
              ? Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    // No SingleChildScrollView wrap — _buildPickingArea uses
                    // Expanded(library) which needs bounded height.
                    Expanded(child: _buildPickingArea(theme)),
                    _buildPickingFooter(theme),
                  ],
                )
              : ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.zero,
                    child: _buildPickingArea(theme),
                  ),
                ))
          : _buildWritingArea(theme),
    );
  }

  Widget _buildWritingArea(ThemeData theme) {
    final categoryReady = _stagedFormat != null;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.5),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.28),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Focus(
              onKeyEvent: _handleKey,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                minLines: 1,
                maxLines: 6,
                cursorOpacityAnimates: false,
                cursorWidth: 1.5,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.95),
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  isCollapsed: true,
                  hintText: !categoryReady
                      ? '다음으로 만들 것의 형식을 먼저 선택하세요'
                      : _stagedCategory == '서비스'
                          ? '누가 / 어떤 상황에서 / 뭘 못하고 있나'
                          : _stagedCategory == '제품'
                              ? '어떤 불편함 / 기존 해결책의 한계 / 누가 가장 괴로운가'
                              : _stagedCategory == '콘텐츠'
                                  ? '누구를 위한 / 어떤 욕구·감정 / 어떤 상황에서 소비되는'
                                  : '주제 입력 후 Enter',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                ),
                keyboardType: TextInputType.multiline,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: ValueListenableBuilder<bool>(
              valueListenable: _hasText,
              builder: (ctx, hasText, _) {
                final canDecompose =
                    hasText && widget.onShowTopicDecomposition != null;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _FormatDropdownButton(
                      category: _stagedCategory,
                      format: _stagedFormat,
                      onPicked: (cat, sub) => setState(() {
                        _stagedCategory = cat;
                        _stagedFormat = sub;
                      }),
                      onClear: () => setState(() {
                        _stagedCategory = null;
                        _stagedFormat = null;
                      }),
                    ),
                    const SizedBox(width: 2),
                    _TopicDecomposeIconButton(
                      enabled: canDecompose,
                      onTap: () => widget.onShowTopicDecomposition
                          ?.call(_controller.text.trim()),
                    ),
                    const Spacer(),
                    _SubmitButton(
                      enabled: hasText && categoryReady,
                      icon: Icons.arrow_upward,
                      onTap: _enterPicking,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickingArea(ThemeData theme) =>
      _buildPickingAreaInner(theme, widget.fillAvailable);

  Widget _buildPickingAreaInner(ThemeData theme, bool fillAvailable) {
    final notePalette = paletteFor(context, CardKind.note);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 주제 칩 + 안내
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          decoration: BoxDecoration(
            color: notePalette.background,
            border: Border.all(color: notePalette.border, width: 1.0),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(notePalette.icon, size: 13, color: notePalette.accent),
              const SizedBox(width: 6),
              Text(
                '주제',
                style: TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                  color: notePalette.accent.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _topic,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.92),
                  ),
                ),
              ),
              if (widget.onShowTopicDecomposition != null) ...[
                const SizedBox(width: 4),
                _TopicDecomposeIconButton(
                  enabled: _topic.isNotEmpty,
                  onTap: () =>
                      widget.onShowTopicDecomposition?.call(_topic),
                ),
              ],
              InkWell(
                onTap: _cancelPicking,
                borderRadius: BorderRadius.circular(5),
                child: Tooltip(
                  message: '다시 작성',
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Icon(
                      Icons.close,
                      size: 12,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // 선택된 형식 표시 (수정 불가, 취소하면 첫 화면으로 돌아감)
        if (_stagedFormat != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 10),
            child: Text(
              '형식 · ${_stagedCategory ?? ""} › ${_stagedFormat!}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ),
        // 칩 라이브러리 + 우측 분해 버튼
        Row(
          children: [
            const Spacer(),
            _DecomposeButton(
              focusedText: _focusedChipText,
              enabled: _focusedChipText != null &&
                  widget.onShowDecomposition != null,
              onTap: () {
                final k = _focusedChipKind;
                final t = _focusedChipText;
                if (k == null || t == null) return;
                widget.onShowDecomposition?.call(k, t);
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (fillAvailable)
          Expanded(child: _buildLibraryBox(theme))
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: _buildLibraryBox(theme),
          ),
        if (!widget.fillAvailable) _buildPickingFooter(theme),
      ],
    );
  }

  List<(CardKind, String, List<String>)> _chipSectionsFor(String? category) {
    return const [
      (CardKind.industry, '산업·문화', kIndustryPool),
      (CardKind.psychology, '인간 심리', kPsychologyPool),
      (CardKind.object, '사물·물성', kObjectPool),
    ];
  }

  Widget _buildLibraryBox(ThemeData theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in _chipSectionsFor(_stagedCategory))
            LibrarySection(
              kind: s.$1,
              label: s.$2,
              open: _openSections.contains(s.$1),
              onToggle: () {
                setState(() {
                  if (_openSections.contains(s.$1)) {
                    _openSections.remove(s.$1);
                  } else {
                    _openSections.add(s.$1);
                  }
                });
              },
              items: s.$3,
              highlighted: _stagedFor(s.$1),
              onAddCard: (k, v) => _toggleStaged(k, v),
              onShowDecomposition: widget.onShowDecomposition,
            ),
        ],
      ),
    );
  }

  Widget _buildPickingFooter(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _stagedCount == 0 ? '키워드는 선택사항' : '$_stagedCount개 키워드',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _stagedCount > 0
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: _cancelPicking,
            child: const Text('취소'),
          ),
          const SizedBox(width: 6),
          FilledButton.icon(
            onPressed: widget.generating ? null : _combine,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              minimumSize: const Size(0, 32),
            ),
            icon: widget.generating
                ? const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.bolt, size: 14),
            label: Text(widget.generating ? '생성 중' : '조합 생성'),
          ),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatefulWidget {
  final bool enabled;
  final IconData icon;
  final VoidCallback onTap;
  const _SubmitButton({
    required this.enabled,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends State<_SubmitButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final color = !widget.enabled
        ? theme.colorScheme.onSurface.withValues(alpha: 0.25)
        : (_hover ? accent : accent.withValues(alpha: 0.85));
    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.only(bottom: 2),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: widget.enabled && _hover
                ? accent.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(widget.icon, size: 14, color: color),
        ),
      ),
    );
  }
}

class _TopicDecomposeIconButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback onTap;
  const _TopicDecomposeIconButton({
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_TopicDecomposeIconButton> createState() =>
      _TopicDecomposeIconButtonState();
}

class _TopicDecomposeIconButtonState extends State<_TopicDecomposeIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final color = !widget.enabled
        ? theme.colorScheme.onSurface.withValues(alpha: 0.25)
        : (_hover ? accent : accent.withValues(alpha: 0.85));
    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: '주제 분해 (변수)',
        waitDuration: const Duration(milliseconds: 350),
        child: GestureDetector(
          onTap: widget.enabled ? widget.onTap : null,
          behavior: HitTestBehavior.opaque,
          child: Container(
            margin: const EdgeInsets.only(bottom: 2),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: widget.enabled && _hover
                  ? accent.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.auto_awesome, size: 14, color: color),
          ),
        ),
      ),
    );
  }
}


class _DecomposeButton extends StatefulWidget {
  final String? focusedText;
  final bool enabled;
  final VoidCallback onTap;
  const _DecomposeButton({
    required this.focusedText,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_DecomposeButton> createState() => _DecomposeButtonState();
}

class _DecomposeButtonState extends State<_DecomposeButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final enabled = widget.enabled;
    final color = enabled
        ? accent
        : theme.colorScheme.onSurface.withValues(alpha: 0.3);
    final label =
        widget.focusedText == null ? '분해' : '분해 · ${widget.focusedText}';
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: enabled ? '선택한 칩 분해 보기' : '칩을 먼저 선택하세요',
        waitDuration: const Duration(milliseconds: 350),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? widget.onTap : null,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            constraints: const BoxConstraints(maxWidth: 200),
            decoration: BoxDecoration(
              color: enabled && _hover
                  ? accent.withValues(alpha: 0.14)
                  : (enabled
                      ? accent.withValues(alpha: 0.06)
                      : Colors.transparent),
              border: Border.all(
                color: enabled
                    ? accent.withValues(alpha: 0.5)
                    : theme.colorScheme.outline.withValues(alpha: 0.4),
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, size: 12, color: color),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: color,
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

class _FormatDropdownButton extends StatelessWidget {
  final String? category;
  final String? format;
  final void Function(String category, String sub) onPicked;
  final VoidCallback onClear;
  const _FormatDropdownButton({
    required this.category,
    required this.format,
    required this.onPicked,
    required this.onClear,
  });

  Future<void> _open(BuildContext context) async {
    final theme = Theme.of(context);
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero),
            ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    final items = <PopupMenuEntry<String>>[];
    for (final entry in kCategoryTree.entries) {
      items.add(PopupMenuItem<String>(
        enabled: false,
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(
          entry.key,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ));
      for (final sub in entry.value) {
        final selected = format == sub;
        items.add(PopupMenuItem<String>(
          value: '${entry.key}|$sub',
          height: 34,
          padding: const EdgeInsets.fromLTRB(22, 0, 14, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  sub,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.88),
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check, size: 14, color: theme.colorScheme.primary),
            ],
          ),
        ));
      }
    }
    if (format != null) {
      items.add(const PopupMenuDivider(height: 4));
      items.add(PopupMenuItem<String>(
        value: '__clear__',
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Icon(Icons.close,
                size: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
            const SizedBox(width: 6),
            Text(
              '선택 해제',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ));
    }

    final picked = await showMenu<String>(
      context: context,
      position: position,
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
      items: items,
    );
    if (picked == null) return;
    if (picked == '__clear__') {
      onClear();
    } else {
      final parts = picked.split('|');
      onPicked(parts[0], parts[1]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final on = format != null;
    final label = on ? format! : '형식';
    return Builder(
      builder: (ctx) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(ctx),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 160),
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
            decoration: BoxDecoration(
              color: on
                  ? accent.withValues(alpha: 0.10)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.04),
              border: Border.all(
                color: on
                    ? accent.withValues(alpha: 0.45)
                    : theme.colorScheme.outline.withValues(alpha: 0.55),
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                      color: on
                          ? accent
                          : theme.colorScheme.onSurface
                              .withValues(alpha: 0.7),
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 14,
                  color: on
                      ? accent.withValues(alpha: 0.8)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormatPill extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FormatPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_FormatPill> createState() => _FormatPillState();
}

class _FormatPillState extends State<_FormatPill> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final on = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: on
                ? accent.withValues(alpha: 0.16)
                : (_hover
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
                    : Colors.transparent),
            border: Border.all(
              color: on
                  ? accent.withValues(alpha: 0.6)
                  : theme.colorScheme.outline.withValues(alpha: 0.5),
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: on ? FontWeight.w600 : FontWeight.w500,
              color: on
                  ? accent
                  : theme.colorScheme.onSurface.withValues(alpha: 0.82),
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}



