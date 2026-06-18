import 'package:flutter/material.dart';
import '../../constants/system_prompt.dart';
import '../../models/board_card.dart';
import '../../widgets/canvas_input_bar.dart';
import '../../widgets/library_section.dart';

class KeywordLibraryPanel extends StatefulWidget {
  final void Function(CardKind kind, String text) onAddCard;
  final void Function(
    String topic,
    List<MapEntry<CardKind, String>> chips,
    String? format,
  )? onCombineFromInput;
  final VoidCallback? onClose;
  final int selectedCount;
  final bool generating;
  final VoidCallback? onGenerate;
  final VoidCallback? onClearSelection;
  const KeywordLibraryPanel({
    super.key,
    required this.onAddCard,
    this.onCombineFromInput,
    this.onClose,
    this.selectedCount = 0,
    this.generating = false,
    this.onGenerate,
    this.onClearSelection,
  });

  @override
  State<KeywordLibraryPanel> createState() => _KeywordLibraryPanelState();
}

class _KeywordLibraryPanelState extends State<KeywordLibraryPanel> {
  bool _industryOpen = true;
  bool _psychologyOpen = true;
  bool _objectOpen = true;
  String _filter = '';
  final _filterController = TextEditingController();

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  List<String> _filtered(List<String> source) {
    if (_filter.isEmpty) return source;
    return source.where((s) => s.contains(_filter)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          _Header(onClose: widget.onClose),
          _FilterField(
            controller: _filterController,
            onChanged: (v) => setState(() => _filter = v.trim()),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 12),
              children: [
                LibrarySection(
                  kind: CardKind.industry,
                  label: '산업·문화',
                  open: _industryOpen,
                  onToggle: () =>
                      setState(() => _industryOpen = !_industryOpen),
                  items: _filtered(kIndustryPool),
                  onAddCard: widget.onAddCard,
                ),
                LibrarySection(
                  kind: CardKind.psychology,
                  label: '인간 심리',
                  open: _psychologyOpen,
                  onToggle: () =>
                      setState(() => _psychologyOpen = !_psychologyOpen),
                  items: _filtered(kPsychologyPool),
                  onAddCard: widget.onAddCard,
                ),
                LibrarySection(
                  kind: CardKind.object,
                  label: '사물·물성',
                  open: _objectOpen,
                  onToggle: () =>
                      setState(() => _objectOpen = !_objectOpen),
                  items: _filtered(kObjectPool),
                  onAddCard: widget.onAddCard,
                ),
              ],
            ),
          ),
          _GenerateBar(
            selectedCount: widget.selectedCount,
            generating: widget.generating,
            onGenerate: widget.onGenerate,
            onClearSelection: widget.onClearSelection,
          ),
          CanvasInputBar(
            onSubmit: widget.onAddCard,
            onCombine: widget.onCombineFromInput,
            generating: widget.generating,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback? onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Text(
            '키워드 라이브러리',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const Spacer(),
          if (onClose != null)
            IconButton(
              icon: const Icon(Icons.close, size: 13),
              tooltip: '닫기',
              onPressed: onClose,
            ),
        ],
      ),
    );
  }
}

class _FilterField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _FilterField({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 12),
        decoration: const InputDecoration(
          hintText: '키워드 필터',
          prefixIcon: Icon(Icons.search, size: 14),
          prefixIconConstraints: BoxConstraints(minWidth: 30, minHeight: 0),
          contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        ),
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
