import 'dart:math' show max, min;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/system_prompt.dart' show bigCategoryOf, kTopicAxes;
import '../../models/board_card.dart';
import '../../services/openai_service.dart';
import '../../services/storage_service.dart';
import '../../utils/result_parser.dart';
import '../../widgets/activity_bar.dart';
import '../../widgets/board_card_widget.dart' show paletteFor;
import '../../widgets/canvas_input_bar.dart';
import '../../widgets/status_bar.dart';
import 'candidate_browser.dart';
import 'canvas_board.dart';
import 'mobile_board.dart';
import 'results_history_panel.dart';

part 'parts/session_panel.dart';
part 'parts/saved_candidates_panel.dart';
part 'parts/decomposition_terminal.dart';
part 'parts/decomposition_dialog.dart';
part 'parts/memo_right_panel.dart';

const double kBoardBreakpoint = 900;
const double kSidePanelWidth = 300;

class _EditSnapshot {
  final CardKind kind;
  final String text;
  final Size size;
  const _EditSnapshot({
    required this.kind,
    required this.text,
    required this.size,
  });
}

const double _kGroupPadding = 24;
const double _kGroupHeaderHeight = 32;
const double _kCardGap = 16;
const double _kCandidateWidth = 320;

class CombinationScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;
  const CombinationScreen({super.key, required this.onOpenSettings});

  @override
  State<CombinationScreen> createState() => _CombinationScreenState();
}

class _CombinationScreenState extends State<CombinationScreen>
    with AutomaticKeepAliveClientMixin {
  final _openai = OpenAIService();
  final _storage = StorageService();
  final _canvasKey = GlobalKey<CanvasBoardState>();

  final List<BoardCard> _cards = [];
  final List<BoardGroup> _groups = [];
  final Set<String> _selected = {};
  final Map<String, _EditSnapshot> _editOriginals = {};

  int _idCounter = 0;
  bool _generating = false;
  bool _isWideLayout = false;
  String? _focusGroupId;
  String? _activeSidebar = 'session';
  bool _memoRightPanelOpen = false;
  final List<Folder> _folders = [];
  Map<String, ChipDecomposition> _decompositions = {};
  final Set<String> _decomposingKeys = {};
  Map<String, TopicDecomposition> _topicDecompositions = {};
  final Set<String> _topicDecomposingKeys = {};
  final Map<String, List<WireframeScreen>> _wireframes = {};
  final Set<String> _wireframesLoading = {};

  String _wfKey(String candidateId, WireframeMode mode) =>
      '$candidateId|${mode.name}';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadDecompositions();
    _loadTopicDecompositions();
  }

  String _nextId(String prefix) => '$prefix${++_idCounter}';

  double get _pageWidth =>
      _canvasKey.currentState?.pageWidth ?? 1200;

  Offset _findEmptyCardSpot(
    Size size, {
    Offset? hint,
    String? ignoreId,
    bool ignoreGroups = false,
  }) {
    final pw = _pageWidth;
    var candidate = hint ??
        _canvasKey.currentState?.computeSpawnPoint() ??
        const Offset(200, 200);
    candidate = candidate - Offset(size.width / 2, size.height / 2);
    candidate = Offset(
      candidate.dx.clamp(0, (pw - size.width).clamp(0, pw)).toDouble(),
      candidate.dy < 0 ? 0 : candidate.dy,
    );

    const margin = 8.0;
    bool overlaps(Offset pos) {
      final r = Rect.fromLTWH(
        pos.dx - margin,
        pos.dy - margin,
        size.width + margin * 2,
        size.height + margin * 2,
      );
      for (final c in _cards) {
        if (c.id == ignoreId) continue;
        final cr = Rect.fromLTWH(
            c.position.dx, c.position.dy, c.size.width, c.size.height);
        if (r.overlaps(cr)) return true;
      }
      if (!ignoreGroups) {
        for (final g in _groups) {
          final gr = Rect.fromLTWH(
              g.position.dx, g.position.dy, g.size.width, g.size.height);
          if (r.overlaps(gr)) return true;
        }
      }
      return false;
    }

    if (!overlaps(candidate)) return candidate;

    // 스파이럴 탐색: 우/하/좌/상 순서로 늘려가며 빈 곳 찾기
    const step = 24.0;
    final start = candidate;
    for (var ring = 1; ring < 80; ring++) {
      final r = ring * step;
      final positions = <Offset>[
        Offset(start.dx + r, start.dy),
        Offset(start.dx + r, start.dy + r),
        Offset(start.dx, start.dy + r),
        Offset(start.dx - r, start.dy + r),
        Offset(start.dx - r, start.dy),
        Offset(start.dx - r, start.dy - r),
        Offset(start.dx, start.dy - r),
        Offset(start.dx + r, start.dy - r),
      ];
      for (final p in positions) {
        final clamped = Offset(
          p.dx.clamp(0, (pw - size.width).clamp(0, pw)).toDouble(),
          p.dy < 0 ? 0 : p.dy,
        );
        if (!overlaps(clamped)) return clamped;
      }
    }
    return candidate;
  }

  void _addCardFromInput(CardKind kind, String text) {
    final size = BoardCard.defaultSize(kind);
    final groupId = _focusGroupId;
    final pos = groupId != null
        ? _findEmptyCardSpotInGroup(groupId, size)
        : _findEmptyCardSpot(size);
    setState(() {
      _cards.add(BoardCard(
        id: _nextId('c'),
        kind: kind,
        text: text,
        position: pos,
        groupId: groupId,
      ));
      if (groupId != null) {
        _recomputeGroupBoundsInternal(groupId);
      }
    });
  }

  Future<void> _combineFromInput(
    String topic,
    List<MapEntry<CardKind, String>> chips,
    String? format,
  ) async {
    if (_generating) return;
    if (topic.trim().isEmpty) return;

    final addedIds = <String>[];

    setState(() {
      _focusGroupId = null;
      _selected.clear();
      final noteSize = BoardCard.defaultSize(CardKind.note);
      final notePos = _findEmptyCardSpot(noteSize);
      final noteId = _nextId('c');
      _cards.add(BoardCard(
        id: noteId,
        kind: CardKind.note,
        text: topic,
        position: notePos,
      ));
      addedIds.add(noteId);

      for (final e in chips) {
        final size = BoardCard.defaultSize(e.key);
        final pos = _findEmptyCardSpot(size);
        final id = _nextId('c');
        _cards.add(BoardCard(
          id: id,
          kind: e.key,
          text: e.value,
          position: pos,
        ));
        addedIds.add(id);
      }
    });

    final picked = _cards.where((c) => addedIds.contains(c.id)).toList();
    await _runGeneration(
      sourceCardIds: picked.map((c) => c.id).toList(),
      sourceLabels: picked.map((c) => c.text).toList(),
      initialFormat: format,
      promptBuilder: (apiKey, model) => _openai.sendCombination(
        apiKey: apiKey,
        model: model,
        cards: picked,
        format: format,
      ),
    );
  }

  Future<void> _combineSelectedFacets({
    required String topicText,
    required List<MapEntry<String, String>> topicFacets,
    required CardKind? chipKind,
    required String? chipText,
    required List<MapEntry<String, String>> chipFacets,
  }) async {
    if (_generating) return;
    if (topicFacets.isEmpty && chipFacets.isEmpty) return;
    if (topicText.trim().isEmpty) return;

    final addedIds = <String>[];

    setState(() {
      _focusGroupId = null;
      _selected.clear();
      final noteSize = BoardCard.defaultSize(CardKind.note);
      final notePos = _findEmptyCardSpot(noteSize);
      final noteId = _nextId('c');
      _cards.add(BoardCard(
        id: noteId,
        kind: CardKind.note,
        text: topicText,
        position: notePos,
      ));
      addedIds.add(noteId);

      if (chipKind != null && chipText != null && chipFacets.isNotEmpty) {
        for (final f in chipFacets) {
          final size = BoardCard.defaultSize(chipKind);
          final pos = _findEmptyCardSpot(size);
          final id = _nextId('c');
          _cards.add(BoardCard(
            id: id,
            kind: chipKind,
            text: chipText,
            position: pos,
            selectedAxis: f.key,
          ));
          addedIds.add(id);
        }
      }
    });

    final picked = _cards.where((c) => addedIds.contains(c.id)).toList();
    await _runGeneration(
      sourceCardIds: picked.map((c) => c.id).toList(),
      sourceLabels: picked.map((c) => c.text).toList(),
      promptBuilder: (apiKey, model) => _openai.combineDecomposedFacets(
        apiKey: apiKey,
        model: model,
        topicText: topicText,
        topicFacets: topicFacets,
        chipKind: chipKind,
        chipText: chipText,
        chipFacets: chipFacets,
      ),
    );
  }

  void _addDraftCard() {
    final size = BoardCard.draftSizeFor(CardKind.note);
    final groupId = _focusGroupId;
    final pos = groupId != null
        ? _findEmptyCardSpotInGroup(groupId, size)
        : _findEmptyCardSpot(size);
    setState(() {
      _cards.add(BoardCard(
        id: _nextId('d'),
        kind: CardKind.note,
        text: '',
        position: pos,
        isDraft: true,
        groupId: groupId,
      ));
      if (groupId != null) {
        _recomputeGroupBoundsInternal(groupId);
      }
    });
  }

  void _startEditCard(String id) {
    final i = _cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final card = _cards[i];
    if (card.kind == CardKind.candidate) return;
    setState(() {
      _editOriginals[id] = _EditSnapshot(
        kind: card.kind,
        text: card.text,
        size: card.size,
      );
      _cards[i].isDraft = true;
      _cards[i].size = BoardCard.draftSizeFor(card.kind);
      final gid = card.groupId;
      if (gid != null) _recomputeGroupBoundsInternal(gid);
    });
  }

  void _commitDraft(String id, CardKind kind, String text) {
    final i = _cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    setState(() {
      _cards[i].kind = kind;
      _cards[i].text = text;
      _cards[i].isDraft = false;
      _cards[i].size = BoardCard.defaultSize(kind);
      _editOriginals.remove(id);
      final gid = _cards[i].groupId;
      if (gid != null) _recomputeGroupBoundsInternal(gid);
    });
  }

  void _cancelDraft(String id) {
    final original = _editOriginals.remove(id);
    if (original == null) {
      setState(() => _cards.removeWhere((c) => c.id == id));
      return;
    }
    final i = _cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    setState(() {
      _cards[i].kind = original.kind;
      _cards[i].text = original.text;
      _cards[i].size = original.size;
      _cards[i].isDraft = false;
      final gid = _cards[i].groupId;
      if (gid != null) _recomputeGroupBoundsInternal(gid);
    });
  }

  void _changeDraftKind(String id, CardKind kind) {
    final i = _cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    setState(() {
      _cards[i].kind = kind;
      _cards[i].size = BoardCard.draftSizeFor(kind);
    });
  }

  void _toggleSelect(String id) {
    final card = _cards.firstWhere(
      (c) => c.id == id,
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    if (card.id.isEmpty) return;
    if (card.isDraft) return;
    if (card.kind == CardKind.candidate) {
      setState(() {
        _focusGroupId =
            card.groupId == _focusGroupId ? null : card.groupId;
      });
      return;
    }
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _clearSelection() {
    if (_selected.isEmpty && _focusGroupId == null) return;
    setState(() {
      _selected.clear();
      _focusGroupId = null;
    });
  }

  void _deleteCard(String id) {
    final card = _cards.firstWhere(
      (c) => c.id == id,
      orElse: () => BoardCard(id: '', kind: CardKind.note, text: ''),
    );
    final gid = card.id.isEmpty ? null : card.groupId;
    setState(() {
      _cards.removeWhere((c) => c.id == id);
      _selected.remove(id);
      if (gid != null && _groups.any((g) => g.id == gid)) {
        final stillHas = _cards.any((c) => c.groupId == gid);
        if (stillHas) {
          _recomputeGroupBoundsInternal(gid);
        }
      }
      _cleanupEmptyGroups();
    });
  }

  void _cleanupEmptyGroups() {
    final remainingIds = _cards.map((c) => c.id).toSet();
    _groups.removeWhere((g) {
      final hasAny = [...g.sourceCardIds, ...g.candidateCardIds]
          .any(remainingIds.contains);
      return !hasAny;
    });
  }

  void _moveCard(String id, Offset newPos) {
    final i = _cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final pw = _pageWidth;
    setState(() {
      _cards[i].position = Offset(
        newPos.dx.clamp(0, (pw - _cards[i].size.width).clamp(0, pw)),
        newPos.dy < 0 ? 0 : newPos.dy,
      );
    });
  }

  void _commitMove(String id) {
    final i = _cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final card = _cards[i];
    const grid = 16.0;
    final snappedTopLeft = Offset(
      (card.position.dx / grid).round() * grid,
      (card.position.dy / grid).round() * grid,
    );
    final hint =
        snappedTopLeft + Offset(card.size.width / 2, card.size.height / 2);
    final settled = _findEmptyCardSpot(
      card.size,
      hint: hint,
      ignoreId: id,
      ignoreGroups: true,
    );
    final groupId = card.groupId;
    if (settled == card.position && groupId == null) return;
    setState(() {
      _cards[i].position = settled;
      if (groupId != null) {
        _recomputeGroupBoundsInternal(groupId);
      }
    });
  }

  void _selectGroup(String groupId) {
    setState(() {
      _focusGroupId = _focusGroupId == groupId ? null : groupId;
      if (_focusGroupId != null) {
        _migrateLegacyGroupCandidates(_focusGroupId!);
      }
    });
  }

  void _moveGroup(String groupId, Offset delta) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final pw = _pageWidth;
    setState(() {
      final group = _groups[gi];
      final clampedX = (group.position.dx + delta.dx)
          .clamp(0, (pw - group.size.width).clamp(0, pw))
          .toDouble();
      final rawY = group.position.dy + delta.dy;
      final clampedY = rawY < 0 ? 0.0 : rawY;
      final newPos = Offset(clampedX, clampedY);
      final realDelta = newPos - group.position;
      group.position = newPos;
      for (var i = 0; i < _cards.length; i++) {
        if (_cards[i].groupId == groupId) {
          _cards[i].position = _cards[i].position + realDelta;
        }
      }
    });
  }

  void _commitGroupMove(String groupId) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    const grid = 16.0;
    final snapped = Offset(
      (group.position.dx / grid).round() * grid,
      (group.position.dy / grid).round() * grid,
    );
    final delta = snapped - group.position;
    if (delta == Offset.zero) return;
    setState(() {
      group.position = snapped;
      for (var i = 0; i < _cards.length; i++) {
        if (_cards[i].groupId == groupId) {
          _cards[i].position = _cards[i].position + delta;
        }
      }
    });
  }

  void _deleteGroup(String groupId) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('그룹 삭제'),
        content: const Text('그룹과 그 안의 카드들을 모두 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() {
                _groups.removeWhere((g) => g.id == groupId);
                _cards.removeWhere((c) => c.groupId == groupId);
                if (_focusGroupId == groupId) _focusGroupId = null;
                _selected.removeWhere(
                  (id) => !_cards.any((c) => c.id == id),
                );
              });
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  Offset _findEmptyCardSpotInGroup(
    String groupId,
    Size cardSize, {
    Offset? hint,
    String? ignoreId,
  }) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return _findEmptyCardSpot(cardSize);
    final group = _groups[gi];

    const padding = _kGroupPadding;
    const headerH = _kGroupHeaderHeight;
    final innerLeft = group.position.dx + padding;
    final innerTop = group.position.dy + headerH + 8;
    final innerRight = group.position.dx + group.size.width - padding;
    final innerBottom = group.position.dy + group.size.height - padding;

    const step = 12.0;
    const margin = 8.0;

    bool overlapsOthers(Offset pos) {
      final r = Rect.fromLTWH(
        pos.dx - margin,
        pos.dy - margin,
        cardSize.width + margin * 2,
        cardSize.height + margin * 2,
      );
      for (final c in _cards) {
        if (c.id == ignoreId) continue;
        if (c.groupId != groupId) continue;
        final cr = Rect.fromLTWH(
            c.position.dx, c.position.dy, c.size.width, c.size.height);
        if (r.overlaps(cr)) return true;
      }
      return false;
    }

    // hint가 있으면 hint 근처부터 우선 탐색
    if (hint != null) {
      var start = hint - Offset(cardSize.width / 2, cardSize.height / 2);
      start = Offset(
        start.dx.clamp(innerLeft, innerRight - cardSize.width).toDouble(),
        start.dy
            .clamp(innerTop, innerBottom + 4000 - cardSize.height)
            .toDouble(),
      );
      if (!overlapsOthers(start)) return start;
      for (var ring = 1; ring < 40; ring++) {
        final r = ring * step;
        final positions = <Offset>[
          Offset(start.dx, start.dy + r),
          Offset(start.dx + r, start.dy),
          Offset(start.dx, start.dy - r),
          Offset(start.dx - r, start.dy),
          Offset(start.dx + r, start.dy + r),
          Offset(start.dx - r, start.dy + r),
        ];
        for (final p in positions) {
          final clamped = Offset(
            p.dx
                .clamp(innerLeft, 6000 - cardSize.width)
                .toDouble(),
            p.dy.clamp(innerTop, 4000 - cardSize.height).toDouble(),
          );
          if (!overlapsOthers(clamped)) return clamped;
        }
      }
    }

    // 일반 스캔 (왼→오, 위→아래)
    for (var y = innerTop;
        y + cardSize.height <= innerBottom + step;
        y += step) {
      for (var x = innerLeft;
          x + cardSize.width <= innerRight + step;
          x += step) {
        final pos = Offset(x, y);
        if (!overlapsOthers(pos)) return pos;
      }
    }
    // 그룹이 너무 작으면 그룹 아래쪽에 추가
    double placeY = innerTop;
    for (final c in _cards.where((c) => c.groupId == groupId)) {
      final bottom = c.position.dy + c.size.height;
      if (bottom > placeY) placeY = bottom;
    }
    return Offset(innerLeft, placeY + _kCardGap);
  }

  void _recomputeGroupBoundsInternal(String groupId) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    var found = false;
    for (final c in _cards) {
      if (c.groupId != groupId) continue;
      found = true;
      minX = min(minX, c.position.dx);
      minY = min(minY, c.position.dy);
      maxX = max(maxX, c.position.dx + c.size.width);
      maxY = max(maxY, c.position.dy + c.size.height);
    }
    if (!found) return;

    const padding = _kGroupPadding;
    const headerH = _kGroupHeaderHeight;
    final headerGap = 8.0;

    group.position = Offset(
      minX - padding,
      minY - headerH - headerGap,
    );
    group.size = Size(
      (maxX - minX) + padding * 2,
      (maxY - minY) + headerH + headerGap + padding,
    );
  }

  void _resetBoard() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('보드 초기화'),
        content: const Text('지금까지 만든 카드와 그룹을 모두 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() {
                _cards.clear();
                _groups.clear();
                _selected.clear();
                _focusGroupId = null;
              });
            },
            child: const Text('초기화'),
          ),
        ],
      ),
    );
  }

  void _toggleStar(String cardId) {
    final i = _cards.indexWhere((c) => c.id == cardId);
    if (i < 0) return;
    setState(() => _cards[i].starred = !_cards[i].starred);
  }

  void _addCandidateChip(String candidateId, CardKind kind, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final i = _cards.indexWhere((c) => c.id == candidateId);
    if (i < 0) return;
    final card = _cards[i];
    if (card.extraChips
        .any((e) => e.key == kind && e.value.trim() == t)) {
      return;
    }
    setState(() => card.extraChips.add(MapEntry(kind, t)));
  }

  void _removeCandidateChip(String candidateId, int chipIndex) {
    final i = _cards.indexWhere((c) => c.id == candidateId);
    if (i < 0) return;
    final card = _cards[i];
    if (chipIndex < 0 || chipIndex >= card.extraChips.length) return;
    setState(() => card.extraChips.removeAt(chipIndex));
  }

  Future<void> _regenerateCandidate(BoardCard candidate) async {
    if (_generating) return;
    if (candidate.kind != CardKind.candidate) return;
    if (candidate.extraChips.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);

    final group = _findGroupForCard(candidate);
    final baseCards = group == null
        ? const <BoardCard>[]
        : _cards.where((c) => group.sourceCardIds.contains(c.id)).toList();

    final apiKey = await _storage.getApiKey();
    if (apiKey == null) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('먼저 설정에서 API 키를 입력하세요')),
      );
      widget.onOpenSettings();
      return;
    }
    final model = await _storage.getModel();

    setState(() => _generating = true);
    try {
      final reply = await _openai.regenerateCandidate(
        apiKey: apiKey,
        model: model,
        candidateTitle: candidate.text,
        candidateBody: candidate.body ?? '',
        baseCards: baseCards,
        extraChips: List<MapEntry<CardKind, String>>.from(candidate.extraChips),
      );
      if (!mounted) return;

      final parsed = parseCombinationResult(reply);
      if (parsed.candidates.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('재생성 결과를 파싱하지 못했습니다.')),
        );
        return;
      }
      final newBody = parsed.candidates.first.body;
      final ci = _cards.indexWhere((c) => c.id == candidate.id);
      if (ci < 0) return;
      final newSize = BoardCard.sizeForCandidate(
        newBody,
        width: _kCandidateWidth,
      );
      setState(() {
        _cards[ci].body = newBody;
        _cards[ci].size = newSize;
        _cards[ci].subtitle = _formatTime(DateTime.now());
        _wireframes.remove(_wfKey(candidate.id, WireframeMode.app));
        _wireframes.remove(_wfKey(candidate.id, WireframeMode.product));
        if (group != null) _recomputeGroupBoundsInternal(group.id);
      });
    } on OpenAIException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('예상치 못한 오류: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _expandFromCard(BoardCard card) async {
    if (card.kind != CardKind.candidate) return;
    if (_generating) return;
    final messenger = ScaffoldMessenger.of(context);

    final group = _findGroupForCard(card);
    final sourceLabels = group == null
        ? const <String>[]
        : _cards
            .where((c) => group.sourceCardIds.contains(c.id))
            .map((c) => c.text)
            .toList();

    final apiKey = await _storage.getApiKey();
    if (apiKey == null) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('먼저 설정에서 API 키를 입력하세요')),
      );
      widget.onOpenSettings();
      return;
    }
    final model = await _storage.getModel();

    setState(() => _generating = true);
    try {
      final reply = await _openai.expandCandidate(
        apiKey: apiKey,
        model: model,
        candidateTitle: card.text,
        candidateBody: card.body ?? '',
        sourceLabels: sourceLabels,
      );
      if (!mounted) return;
      if (group != null) {
        _placeChildCandidate(parent: card, group: group, content: reply);
      } else {
        // 그룹 없는 candidate (예외): 새 그룹 생성
        _materializeResultIntoGroup(
          content: reply,
          sourceCardIds: const [],
          parentLabel: card.text,
        );
      }
    } on OpenAIException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('예상치 못한 오류: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _placeChildCandidate({
    required BoardCard parent,
    required BoardGroup group,
    required String content,
  }) {
    final parsed = parseCombinationResult(content);
    if (parsed.candidates.isEmpty) return;
    final candidate = parsed.candidates.first;

    final size = BoardCard.sizeForCandidate(
      candidate.body,
      width: _kCandidateWidth,
    );
    // 부모 바로 아래 중심점
    final preferredCenter = Offset(
      parent.position.dx + parent.size.width / 2,
      parent.position.dy + parent.size.height + _kCardGap + size.height / 2,
    );
    final pos = _findEmptyCardSpotInGroup(
      group.id,
      size,
      hint: preferredCenter,
    );

    // chip snapshot from current source chips
    final snapshot = <MapEntry<CardKind, String>>[];
    for (final id in group.sourceCardIds) {
      final i = _cards.indexWhere((c) => c.id == id);
      if (i < 0) continue;
      final card = _cards[i];
      if (card.kind == CardKind.note) continue;
      snapshot.add(MapEntry(card.kind, card.text));
    }

    // unique signature suffix so axis cache doesn't collide with parent
    final sig =
        '${parent.axisSignature ?? _axisSignatureFor(group)}||dive:${_nextId('d')}';

    final newCard = BoardCard(
      id: _nextId('cand'),
      kind: CardKind.candidate,
      text: '${parent.text} ↳ 발전',
      subtitle: _formatTime(DateTime.now()),
      position: pos,
      size: size,
      body: candidate.body,
      sourceIds: [parent.id],
      groupId: group.id,
      axisSignature: sig,
    )..chipSnapshot = snapshot;

    setState(() {
      _cards.add(newCard);
      group.candidateCardIds.add(newCard.id);
      group.currentCandidateId = newCard.id;
      _recomputeGroupBoundsInternal(group.id);
      _focusGroupId = group.id;
      _activeSidebar = 'session';
    });
  }

  BoardGroup? _findGroupForCard(BoardCard card) {
    if (card.groupId == null) return null;
    for (final g in _groups) {
      if (g.id == card.groupId) return g;
    }
    return null;
  }

  Future<void> _generate() async {
    if (_generating) return;
    final messenger = ScaffoldMessenger.of(context);

    final picked = _cards
        .where((c) =>
            _selected.contains(c.id) &&
            c.kind != CardKind.candidate &&
            !c.isDraft)
        .toList();
    if (picked.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('조합할 카드를 선택하세요')),
      );
      return;
    }

    // 관련 그룹 식별: focused 그룹 우선, 없으면 picked 카드의 그룹
    String? relatedGroupId = _focusGroupId;
    if (relatedGroupId == null) {
      for (final c in picked) {
        if (c.groupId != null) {
          relatedGroupId = c.groupId;
          break;
        }
      }
    }
    BoardGroup? relatedGroup;
    if (relatedGroupId != null) {
      final idx = _groups.indexWhere((g) => g.id == relatedGroupId);
      if (idx >= 0) relatedGroup = _groups[idx];
    }

    var mode = 'new';
    if (relatedGroup != null) {
      final choice = await _askGroupAction(relatedGroup);
      if (choice == null) return;
      mode = choice;
    }

    if (mode == 'update' && relatedGroup != null) {
      final fmt = relatedGroup.format;
      await _runGeneration(
        sourceCardIds: picked.map((c) => c.id).toList(),
        sourceLabels: picked.map((c) => c.text).toList(),
        targetGroupId: relatedGroup.id,
        promptBuilder: (apiKey, model) => _openai.sendCombination(
          apiKey: apiKey,
          model: model,
          cards: picked,
          format: fmt,
        ),
      );
    } else {
      await _runGeneration(
        sourceCardIds: picked.map((c) => c.id).toList(),
        sourceLabels: picked.map((c) => c.text).toList(),
        promptBuilder: (apiKey, model) => _openai.sendCombination(
          apiKey: apiKey,
          model: model,
          cards: picked,
        ),
      );
    }
  }

  Future<String?> _askGroupAction(BoardGroup group) {
    final theme = Theme.of(context);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('조합 만들기', style: TextStyle(fontSize: 14)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Text(
            '선택한 카드가 "${group.title}" 그룹과 연결돼 있어요.\n어떻게 만들까요?',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('취소'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('new'),
            child: const Text('새 그룹으로'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('update'),
            child: const Text('이 그룹 업데이트'),
          ),
        ],
      ),
    );
  }

  Future<void> _runGeneration({
    required List<String> sourceCardIds,
    required List<String> sourceLabels,
    String? parentLabel,
    String? targetGroupId,
    String? initialFormat,
    required Future<String> Function(String apiKey, String model)
        promptBuilder,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    final apiKey = await _storage.getApiKey();
    if (apiKey == null) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('먼저 설정에서 API 키를 입력하세요')),
      );
      widget.onOpenSettings();
      return;
    }
    final model = await _storage.getModel();

    setState(() => _generating = true);

    try {
      final reply = await promptBuilder(apiKey, model);
      if (!mounted) return;
      if (targetGroupId != null &&
          _groups.any((g) => g.id == targetGroupId)) {
        _replaceGroupCandidates(
          groupId: targetGroupId,
          content: reply,
          sourceCardIds: sourceCardIds,
          parentLabel: parentLabel,
        );
      } else {
        _materializeResultIntoGroup(
          content: reply,
          sourceCardIds: sourceCardIds,
          parentLabel: parentLabel,
          initialFormat: initialFormat,
        );
      }
    } on OpenAIException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('예상치 못한 오류: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _replaceGroupCandidates({
    required String groupId,
    required String content,
    required List<String> sourceCardIds,
    String? parentLabel,
  }) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];

    final parsed = parseCombinationResult(content);
    if (parsed.candidates.isEmpty) return;
    final c = parsed.candidates.first;

    final sig = _axisSignatureFor(group);
    final time = _formatTime(DateTime.now());
    final size = BoardCard.sizeForCandidate(c.body, width: _kCandidateWidth);

    final existingIdx = _cards.indexWhere(
      (card) =>
          card.kind == CardKind.candidate &&
          card.groupId == groupId &&
          card.axisSignature == sig,
    );

    setState(() {
      if (existingIdx >= 0) {
        _cards[existingIdx].body = c.body;
        _cards[existingIdx].size = size;
        _cards[existingIdx].subtitle = time;
        group.currentCandidateId = _cards[existingIdx].id;
      } else {
        // Position: stack at the previous current candidate's spot, or
        // compute fresh from source bottom row.
        Offset pos;
        final prevIdx = group.currentCandidateId == null
            ? -1
            : _cards.indexWhere((card) => card.id == group.currentCandidateId);
        if (prevIdx >= 0) {
          pos = _cards[prevIdx].position;
        } else {
          final sourceCards =
              _cards.where((c) => sourceCardIds.contains(c.id)).toList();
          double y;
          if (sourceCards.isEmpty) {
            y = group.position.dy + _kGroupHeaderHeight + 8;
          } else {
            double maxBottom = 0;
            for (final s in sourceCards) {
              final b = s.position.dy + s.size.height;
              if (b > maxBottom) maxBottom = b;
            }
            y = maxBottom + _kCardGap;
          }
          pos = Offset(group.position.dx + _kGroupPadding, y);
        }
        final snapshot = <MapEntry<CardKind, String>>[];
        for (final id in sourceCardIds) {
          final i = _cards.indexWhere((c) => c.id == id);
          if (i < 0) continue;
          final card = _cards[i];
          if (card.kind == CardKind.note) continue;
          snapshot.add(MapEntry(card.kind, card.text));
        }
        final newCard = BoardCard(
          id: _nextId('cand'),
          kind: CardKind.candidate,
          text: '후보',
          subtitle: time,
          position: pos,
          size: size,
          body: c.body,
          sourceIds: List<String>.from(sourceCardIds),
          groupId: groupId,
          axisSignature: sig,
        )..chipSnapshot = snapshot;
        _cards.add(newCard);
        group.candidateCardIds.add(newCard.id);
        group.currentCandidateId = newCard.id;
      }
      if (parentLabel != null) {
        group.parentLabel = parentLabel;
        group.title = '$time · $parentLabel 발전';
      } else {
        group.title = '$time · 업데이트';
      }
      _recomputeGroupBoundsInternal(groupId);
      _selected.clear();
      _focusGroupId = groupId;
    });
  }

  void _materializeResultIntoGroup({
    required String content,
    required List<String> sourceCardIds,
    String? parentLabel,
    String? initialFormat,
  }) {
    final parsed = parseCombinationResult(content);
    final candidates = parsed.candidates;
    if (candidates.isEmpty) return;

    final groupId = _nextId('g');
    final time = _formatTime(DateTime.now());
    final c = candidates.first;

    final sourceCount = sourceCardIds.length;
    final headerH = _estimatedHeaderHeight(sourceCount);
    final candSize =
        BoardCard.sizeForCandidate(c.body, width: _kCandidateWidth);

    final groupSize = Size(
      _kCandidateWidth + _kGroupPadding * 2,
      headerH + candSize.height + _kGroupPadding,
    );

    final groupPos = _findEmptyGroupSpot(groupSize);
    final candPos = Offset(
      groupPos.dx + _kGroupPadding,
      groupPos.dy + headerH,
    );

    // Mark source cards' groupId first so axis signature computes correctly.
    for (final id in sourceCardIds) {
      final idx = _cards.indexWhere((c) => c.id == id);
      if (idx >= 0 && _cards[idx].groupId != groupId) {
        final old = _cards[idx];
        _cards[idx] = BoardCard(
          id: old.id,
          kind: old.kind,
          text: old.text,
          position: old.position,
          size: old.size,
          isDraft: old.isDraft,
          starred: old.starred,
          body: old.body,
          sourceIds: old.sourceIds,
          savedCandidateId: old.savedCandidateId,
          subtitle: old.subtitle,
          accent: old.accent,
          groupId: groupId,
          extraChips: List<MapEntry<CardKind, String>>.from(old.extraChips),
          selectedAxis: old.selectedAxis,
          axisSignature: old.axisSignature,
        );
      }
    }

    // Compute axis signature from the (now-marked) source cards.
    final sigEntries = <String>[];
    for (final id in sourceCardIds) {
      final i = _cards.indexWhere((c) => c.id == id);
      if (i < 0) continue;
      final card = _cards[i];
      if (card.kind == CardKind.note) continue;
      final axis = card.selectedAxis ?? axesFor(card.kind)?.first ?? '';
      sigEntries.add('${card.id}:$axis');
    }
    sigEntries.sort();
    final fmtPart = (initialFormat == null || initialFormat.isEmpty)
        ? ''
        : '||fmt:$initialFormat';
    final sig = sigEntries.join('|') + fmtPart;

    final snapshot = <MapEntry<CardKind, String>>[];
    for (final id in sourceCardIds) {
      final i = _cards.indexWhere((c) => c.id == id);
      if (i < 0) continue;
      final card = _cards[i];
      if (card.kind == CardKind.note) continue;
      snapshot.add(MapEntry(card.kind, card.text));
    }

    final newCandidate = BoardCard(
      id: _nextId('cand'),
      kind: CardKind.candidate,
      text: '후보',
      subtitle: time,
      position: candPos,
      size: candSize,
      body: c.body,
      sourceIds: List<String>.from(sourceCardIds),
      groupId: groupId,
      axisSignature: sig,
    )..chipSnapshot = snapshot;

    final group = BoardGroup(
      id: groupId,
      sourceCardIds: List<String>.from(sourceCardIds),
      candidateCardIds: [newCandidate.id],
      position: groupPos,
      size: groupSize,
      title: parentLabel == null ? time : '$time · $parentLabel 발전',
      parentLabel: parentLabel,
      currentCandidateId: newCandidate.id,
      format: initialFormat,
      category: bigCategoryOf(initialFormat),
    );

    setState(() {
      _cards.add(newCandidate);
      _groups.add(group);
      _selected.clear();
      _focusGroupId = groupId;
      _activeSidebar = 'session'; // 결과 생성 시 좌측 세션 패널 자동 노출
    });
  }

  Offset _findEmptyGroupSpot(Size size) {
    final pw = _pageWidth;
    Offset candidate = _canvasKey.currentState?.computeSpawnPoint() ??
        const Offset(200, 200);
    candidate = candidate - Offset(size.width / 2, size.height / 2);
    candidate = Offset(
      candidate.dx.clamp(0, (pw - size.width).clamp(0, pw)).toDouble(),
      candidate.dy < 0 ? 0 : candidate.dy,
    );

    bool overlapsAny(Offset pos) {
      final r = Rect.fromLTWH(
          pos.dx - 12, pos.dy - 12, size.width + 24, size.height + 24);
      for (final g in _groups) {
        final gr = Rect.fromLTWH(
            g.position.dx, g.position.dy, g.size.width, g.size.height);
        if (r.overlaps(gr)) return true;
      }
      return false;
    }

    final step = 40.0;
    var tries = 0;
    while (overlapsAny(candidate) && tries < 200) {
      candidate = Offset(candidate.dx + step, candidate.dy);
      if (candidate.dx + size.width > pw) {
        candidate = Offset(20, candidate.dy + step);
      }
      tries++;
    }
    return candidate;
  }

  String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  double _estimatedHeaderHeight(int sourceCount) {
    const baseRow = 28.0;
    const chipRowH = 22.0;
    const padding = 14.0;
    if (sourceCount == 0) return baseRow + padding;
    final chipRows = (sourceCount / 3).ceil();
    return baseRow + 6 + chipRows * chipRowH + padding;
  }

  void _setGroupTopic(String groupId, String newText) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    final noteIdx = _cards.indexWhere((c) =>
        group.sourceCardIds.contains(c.id) && c.kind == CardKind.note);
    if (noteIdx < 0) return;
    if (_cards[noteIdx].text == newText) return;
    setState(() {
      _cards[noteIdx].text = newText;
      group.dirty = true;
    });
  }

  void _removeGroupSource(String groupId, String sourceCardId) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    if (!group.sourceCardIds.contains(sourceCardId)) return;
    setState(() {
      group.sourceCardIds.remove(sourceCardId);
      _cards.removeWhere((c) => c.id == sourceCardId);
      group.dirty = true;
    });
  }

  void _addGroupChip(String groupId, CardKind kind, String text) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    final newId = _nextId('c');
    setState(() {
      _cards.add(BoardCard(
        id: newId,
        kind: kind,
        text: text,
        position: const Offset(-9999, -9999),
        groupId: groupId,
      ));
      group.sourceCardIds.add(newId);
      group.dirty = true;
    });
  }

  void _replaceGroupSource(
    String groupId,
    String oldCardId,
    CardKind kind,
    String text,
  ) {
    final t = text.trim();
    if (t.isEmpty) return;
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    final pos = group.sourceCardIds.indexOf(oldCardId);
    if (pos < 0) return;
    final newId = _nextId('c');
    setState(() {
      _cards.removeWhere((c) => c.id == oldCardId);
      _cards.add(BoardCard(
        id: newId,
        kind: kind,
        text: t,
        position: const Offset(-9999, -9999),
        groupId: groupId,
      ));
      group.sourceCardIds[pos] = newId;
      group.dirty = true;
    });
  }

  String _axisSignatureFor(BoardGroup group) {
    final entries = <String>[];
    for (final id in group.sourceCardIds) {
      final i = _cards.indexWhere((c) => c.id == id);
      if (i < 0) continue;
      final card = _cards[i];
      if (card.kind == CardKind.note) continue;
      final axis = card.selectedAxis ?? axesFor(card.kind)?.first ?? '';
      entries.add('${card.id}:$axis');
    }
    entries.sort();
    final fmt = group.format;
    final fmtPart = (fmt == null || fmt.isEmpty) ? '' : '||fmt:$fmt';
    return entries.join('|') + fmtPart;
  }


  void _migrateLegacyGroupCandidates(String groupId) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    if (group.candidateCardIds.length <= 1) {
      if (group.candidateCardIds.isNotEmpty) {
        group.currentCandidateId ??= group.candidateCardIds.first;
      }
      return;
    }
    final hasAnySig = group.candidateCardIds.any((id) {
      final i = _cards.indexWhere((c) => c.id == id);
      return i >= 0 && _cards[i].axisSignature != null;
    });
    if (hasAnySig) {
      group.currentCandidateId ??= group.candidateCardIds.first;
      return;
    }
    // Legacy: multiple candidates without any signature — keep first
    final keepId = group.candidateCardIds.first;
    final removeIds = group.candidateCardIds.skip(1).toList();
    _cards.removeWhere((c) => removeIds.contains(c.id));
    group.candidateCardIds
      ..clear()
      ..add(keepId);
    group.currentCandidateId = keepId;
    final keepIdx = _cards.indexWhere((c) => c.id == keepId);
    if (keepIdx >= 0 && _cards[keepIdx].axisSignature == null) {
      _cards[keepIdx].axisSignature = _axisSignatureFor(group);
    }
  }

  Future<void> _setSourceAxis(String cardId, String axis) async {
    final ci = _cards.indexWhere((c) => c.id == cardId);
    if (ci < 0) return;
    if (_cards[ci].selectedAxis == axis) return;
    setState(() => _cards[ci].selectedAxis = axis);

    final groupId = _cards[ci].groupId;
    if (groupId == null) return;
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    final newSig = _axisSignatureFor(group);

    final matchIdx = _cards.indexWhere(
      (c) =>
          c.kind == CardKind.candidate &&
          c.groupId == groupId &&
          c.axisSignature == newSig,
    );
    if (matchIdx >= 0) {
      setState(() => group.currentCandidateId = _cards[matchIdx].id);
      return;
    }
    // Cache miss → generate
    final sourceCards = _cards
        .where((c) => group.sourceCardIds.contains(c.id))
        .toList();
    final fmt = group.format;
    await _runGeneration(
      sourceCardIds: group.sourceCardIds.toList(),
      sourceLabels: sourceCards.map((c) => c.text).toList(),
      targetGroupId: groupId,
      promptBuilder: (apiKey, model) => _openai.sendCombination(
        apiKey: apiKey,
        model: model,
        cards: sourceCards,
        format: fmt,
      ),
    );
  }

  void _randomizeSourceAxis(String cardId) {
    final ci = _cards.indexWhere((c) => c.id == cardId);
    if (ci < 0) return;
    final axes = axesFor(_cards[ci].kind);
    if (axes == null || axes.isEmpty) return;
    final cur = _cards[ci].selectedAxis;
    final pool = axes.where((a) => a != cur).toList();
    if (pool.isEmpty) return;
    pool.shuffle();
    _setSourceAxis(cardId, pool.first);
  }

  void _replaceCandidateChip(
    String candidateId,
    int chipIndex,
    CardKind kind,
    String text,
  ) {
    final t = text.trim();
    if (t.isEmpty) return;
    final i = _cards.indexWhere((c) => c.id == candidateId);
    if (i < 0) return;
    final card = _cards[i];
    if (chipIndex < 0 || chipIndex >= card.extraChips.length) return;
    final dupAtOther = card.extraChips.asMap().entries.any(
        (e) => e.key != chipIndex && e.value.key == kind && e.value.value.trim() == t);
    setState(() {
      if (dupAtOther) {
        card.extraChips.removeAt(chipIndex);
      } else {
        card.extraChips[chipIndex] = MapEntry(kind, t);
      }
    });
  }

  Future<void> _generateWireframesFor(
    BoardCard candidate,
    WireframeMode mode,
  ) async {
    final key = _wfKey(candidate.id, mode);
    if (_wireframesLoading.contains(key)) return;
    final messenger = ScaffoldMessenger.of(context);
    final apiKey = await _storage.getApiKey();
    if (apiKey == null) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('먼저 설정에서 API 키를 입력하세요')),
      );
      widget.onOpenSettings();
      return;
    }
    final model = await _storage.getModel();
    setState(() => _wireframesLoading.add(key));
    try {
      final screens = await _openai.generateWireframes(
        apiKey: apiKey,
        model: model,
        candidateTitle: candidate.text,
        candidateBody: candidate.body ?? '',
        mode: mode,
      );
      if (!mounted) return;
      setState(() {
        _wireframes[key] = screens;
        _wireframesLoading.remove(key);
      });
    } on OpenAIException catch (e) {
      if (!mounted) return;
      setState(() => _wireframesLoading.remove(key));
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _wireframesLoading.remove(key));
      messenger.showSnackBar(SnackBar(content: Text('실패: $e')));
    }
  }

  Future<void> _regenerateGroup(String groupId) async {
    if (_generating) return;
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    final group = _groups[gi];
    if (group.sourceCardIds.isEmpty) return;
    final picked =
        _cards.where((c) => group.sourceCardIds.contains(c.id)).toList();
    if (picked.isEmpty) return;
    final fmt = group.format;
    await _runGeneration(
      sourceCardIds: picked.map((c) => c.id).toList(),
      sourceLabels: picked.map((c) => c.text).toList(),
      targetGroupId: groupId,
      promptBuilder: (apiKey, model) => _openai.sendCombination(
        apiKey: apiKey,
        model: model,
        cards: picked,
        format: fmt,
      ),
    );
    if (!mounted) return;
    final ix = _groups.indexWhere((g) => g.id == groupId);
    if (ix >= 0) {
      setState(() => _groups[ix].dirty = false);
    }
  }

  Widget _buildMainPane() {
    final focusId = _focusGroupId;
    if (focusId == null) {
      return CanvasBoard(
        key: _canvasKey,
        cards: _cards,
        groups: _groups,
        selectedIds: _selected,
        focusGroupId: null,
        generating: _generating,
        onToggleSelect: _toggleSelect,
        onDelete: _deleteCard,
        onMove: _moveCard,
        onMoveEnd: _commitMove,
        onClearSelection: _clearSelection,
        onAddCard: _addDraftCard,
        onCommitDraft: _commitDraft,
        onCancelDraft: _cancelDraft,
        onDraftKindChanged: _changeDraftKind,
        onToggleStar: _toggleStar,
        onExpandCard: _expandFromCard,
        onEditCard: _startEditCard,
        onSelectGroup: _selectGroup,
        onMoveGroup: _moveGroup,
        onMoveGroupEnd: _commitGroupMove,
        onDeleteGroup: _deleteGroup,
        onGroupTopicChanged: _setGroupTopic,
        onGroupRemoveChip: _removeGroupSource,
        onGroupAddChip: _addGroupChip,
        onGroupRegenerate: _regenerateGroup,
      );
    }
    final group = _groups.firstWhere(
      (g) => g.id == focusId,
      orElse: () => BoardGroup(
        id: '',
        sourceCardIds: const [],
        candidateCardIds: const [],
        position: Offset.zero,
        size: Size.zero,
        title: '',
      ),
    );
    if (group.id.isEmpty) {
      // fallback if focus id stale
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _focusGroupId = null);
      });
      return const SizedBox.shrink();
    }
    final sources = _cards
        .where((c) => group.sourceCardIds.contains(c.id))
        .toList();
    BoardCard? currentCandidate;
    final curId = group.currentCandidateId;
    if (curId != null) {
      final i = _cards.indexWhere((c) => c.id == curId);
      if (i >= 0) currentCandidate = _cards[i];
    }
    return CandidateBrowser(
      group: group,
      sourceCards: sources,
      currentCandidate: currentCandidate,
      generating: _generating,
      getWireframes: (id, mode) => _wireframes[_wfKey(id, mode)],
      isWireframeLoading: (id, mode) =>
          _wireframesLoading.contains(_wfKey(id, mode)),
      onGenerateWireframes: _generateWireframesFor,
      onExpandCandidate: _expandFromCard,
      onToggleStar: _toggleStar,
      onDeleteCandidate: _deleteCard,
      onTopicChanged: (t) => _setGroupTopic(group.id, t),
      onRemoveChip: (cid) => _removeGroupSource(group.id, cid),
      onAddChip: (k, t) => _addGroupChip(group.id, k, t),
      onRegenerate: () => _regenerateGroup(group.id),
      onDeleteGroup: () => _deleteGroup(group.id),
      onAddCandidateChip: _addCandidateChip,
      onRemoveCandidateChip: _removeCandidateChip,
      onReplaceCandidateChip: _replaceCandidateChip,
      onRegenerateCandidate: _regenerateCandidate,
      onReplaceChip: (cid, k, t) => _replaceGroupSource(group.id, cid, k, t),
      onSetSourceAxis: _setSourceAxis,
      onRandomizeSourceAxis: _randomizeSourceAxis,
      decompositions: _decompositions,
      decomposingKeys: _decomposingKeys,
      onEnsureDecomposition: _ensureDecomposition,
    );
  }

  void _selectActivity(String id) {
    if (id == 'settings') {
      widget.onOpenSettings();
      return;
    }
    setState(() {
      _activeSidebar = _activeSidebar == id ? null : id;
    });
  }

  Future<void> _loadDecompositions() async {
    final map = await _storage.getChipDecompositions();
    if (!mounted) return;
    setState(() => _decompositions = map);
  }

  Future<void> _loadTopicDecompositions() async {
    final map = await _storage.getTopicDecompositions();
    if (!mounted) return;
    setState(() => _topicDecompositions = map);
  }

  CardKind? _terminalChipKind;
  String? _terminalChipText;
  String? _terminalTopicText;
  bool _terminalVisible = false;
  bool _inputIsWritingMode = true;

  void _showDecompositionPopover(CardKind kind, String text) {
    setState(() {
      _terminalChipKind = kind;
      _terminalChipText = text;
      _terminalVisible = true;
    });
    // Trigger decomposition if not cached
    final key = ChipDecomposition.keyOf(kind, text);
    if (!_decompositions.containsKey(key) &&
        !_decomposingKeys.contains(key)) {
      _ensureDecomposition(kind, text);
    }
  }

  void _showTopicDecompositionPopover(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    setState(() {
      _terminalTopicText = t;
      _terminalVisible = true;
    });
    final key = TopicDecomposition.keyOf(t);
    if (!_topicDecompositions.containsKey(key) &&
        !_topicDecomposingKeys.contains(key)) {
      _ensureTopicDecomposition(t);
    }
  }

  void _closeDecompositionTerminal() {
    setState(() => _terminalVisible = false);
  }

  void _closeChipTerminalOnly() {
    setState(() {
      _terminalChipKind = null;
      _terminalChipText = null;
    });
  }

  void _closeTopicTerminalOnly() {
    setState(() {
      _terminalTopicText = null;
    });
  }

  Future<void> _ensureDecomposition(CardKind kind, String text) async {
    final key = ChipDecomposition.keyOf(kind, text);
    if (_decompositions.containsKey(key)) return;
    if (_decomposingKeys.contains(key)) return;
    final apiKey = await _storage.getApiKey();
    if (apiKey == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 설정에서 API 키를 입력하세요')),
      );
      widget.onOpenSettings();
      return;
    }
    final model = await _storage.getModel();
    setState(() => _decomposingKeys.add(key));
    try {
      final result = await _openai.decomposeChip(
        apiKey: apiKey,
        model: model,
        chipText: text,
        kind: kind,
      );
      if (!mounted) return;
      final decomp = ChipDecomposition(
        chipText: text,
        kind: kind,
        axisToPrinciple: result,
      );
      final next = {..._decompositions, key: decomp};
      setState(() {
        _decompositions = next;
        _decomposingKeys.remove(key);
      });
      await _storage.setChipDecompositions(next);
    } on OpenAIException catch (e) {
      if (!mounted) return;
      setState(() => _decomposingKeys.remove(key));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _decomposingKeys.remove(key));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('분해 실패: $e')));
    }
  }

  Future<void> _ensureTopicDecomposition(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    final key = TopicDecomposition.keyOf(t);
    if (_topicDecompositions.containsKey(key)) return;
    if (_topicDecomposingKeys.contains(key)) return;
    final apiKey = await _storage.getApiKey();
    if (apiKey == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 설정에서 API 키를 입력하세요')),
      );
      widget.onOpenSettings();
      return;
    }
    final model = await _storage.getModel();
    setState(() => _topicDecomposingKeys.add(key));
    try {
      final result = await _openai.decomposeTopic(
        apiKey: apiKey,
        model: model,
        topicText: t,
      );
      if (!mounted) return;
      final decomp = TopicDecomposition(
        topicText: t,
        axisToPrinciple: result,
      );
      final next = {..._topicDecompositions, key: decomp};
      setState(() {
        _topicDecompositions = next;
        _topicDecomposingKeys.remove(key);
      });
      await _storage.setTopicDecompositions(next);
    } on OpenAIException catch (e) {
      if (!mounted) return;
      setState(() => _topicDecomposingKeys.remove(key));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _topicDecomposingKeys.remove(key));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('분해 실패: $e')));
    }
  }

  void _createFolder(String name) {
    final t = name.trim();
    if (t.isEmpty) return;
    setState(() {
      _folders.add(Folder(id: _nextId('f'), name: t));
    });
  }

  void _renameFolder(String folderId, String newName) {
    final t = newName.trim();
    if (t.isEmpty) return;
    final i = _folders.indexWhere((f) => f.id == folderId);
    if (i < 0) return;
    setState(() => _folders[i].name = t);
  }

  void _deleteFolder(String folderId) {
    setState(() {
      _folders.removeWhere((f) => f.id == folderId);
      for (final g in _groups) {
        if (g.folderId == folderId) g.folderId = null;
      }
    });
  }

  void _assignGroupToFolder(String groupId, String? folderId) {
    final gi = _groups.indexWhere((g) => g.id == groupId);
    if (gi < 0) return;
    setState(() => _groups[gi].folderId = folderId);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
      builder: (ctx, constraints) {
        _isWideLayout = constraints.maxWidth >= kBoardBreakpoint;
        final isWide = _isWideLayout;
        return Row(
          children: [
            ActivityBar(
              activeId: _activeSidebar,
              items: const [
                ActivityItem(
                  id: 'history',
                  icon: Icons.folder_special_outlined,
                  tooltip: '결과 폴더 관리',
                ),
                ActivityItem(
                  id: 'session',
                  icon: Icons.dashboard_customize_outlined,
                  tooltip: '현재 세션',
                ),
                ActivityItem(
                  id: 'saved',
                  icon: Icons.bookmarks_outlined,
                  tooltip: '후보 저장 모음',
                ),
              ],
              footerItems: const [
                ActivityItem(
                  id: 'settings',
                  icon: Icons.settings_outlined,
                  tooltip: '설정',
                ),
              ],
              onSelect: _selectActivity,
            ),
            if (isWide && _activeSidebar == 'history')
              SizedBox(
                width: kSidePanelWidth,
                child: ResultsHistoryPanel(
                  groups: _groups,
                  cards: _cards,
                  folders: _folders,
                  focusGroupId: _focusGroupId,
                  onSelectGroup: (id) =>
                      setState(() => _focusGroupId = id),
                  onDeleteGroup: _deleteGroup,
                  onCreateFolder: _createFolder,
                  onRenameFolder: _renameFolder,
                  onDeleteFolder: _deleteFolder,
                  onAssignGroup: _assignGroupToFolder,
                  selectedCount: _selected.length,
                  generating: _generating,
                  onGenerate: _generate,
                  onClearSelection:
                      _selected.isEmpty ? null : _clearSelection,
                  onClose: null,
                ),
              ),
            if (isWide && _activeSidebar == 'session')
              SizedBox(
                width: kSidePanelWidth,
                child: _SessionPanel(
                  group: _focusGroupId == null
                      ? null
                      : _groups.firstWhere((g) => g.id == _focusGroupId,
                          orElse: () => BoardGroup(
                                id: '',
                                sourceCardIds: const [],
                                candidateCardIds: const [],
                                position: Offset.zero,
                                size: Size.zero,
                                title: '',
                              )),
                  groups: _groups,
                  cards: _cards,
                  onRegenerate: _focusGroupId == null
                      ? null
                      : () => _regenerateGroup(_focusGroupId!),
                  generating: _generating,
                  onAddCard: _addCardFromInput,
                  onCombineFromInput: _combineFromInput,
                  onSelectCandidate: (candidateId) {
                    final gi = _groups
                        .indexWhere((g) => g.id == _focusGroupId);
                    if (gi < 0) return;
                    setState(() =>
                        _groups[gi].currentCandidateId = candidateId);
                  },
                  onShowDecomposition: _showDecompositionPopover,
                  onShowTopicDecomposition: _showTopicDecompositionPopover,
                  isWritingMode: _inputIsWritingMode,
                  onWritingModeChanged: (v) =>
                      setState(() => _inputIsWritingMode = v),
                  onClose: () =>
                      setState(() => _activeSidebar = null),
                  onSelectGroup: (id) => setState(() {
                    _focusGroupId = id;
                    _inputIsWritingMode = false;
                  }),
                ),
              ),
            if (isWide && _activeSidebar == 'saved')
              SizedBox(
                width: kSidePanelWidth,
                child: _SavedCandidatesPanel(
                  cards: _cards,
                  groups: _groups,
                  onSelect: (groupId) =>
                      setState(() => _focusGroupId = groupId),
                  onUnstar: _toggleStar,
                ),
              ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        _SessionTabBar(
                          groups: _groups,
                          cards: _cards,
                          focusGroupId: _focusGroupId,
                          memoOpen: _memoRightPanelOpen,
                          onToggleMemo: () => setState(() =>
                              _memoRightPanelOpen = !_memoRightPanelOpen),
                          onSelect: (id) => setState(() {
                            _focusGroupId = id;
                            _migrateLegacyGroupCandidates(id);
                          }),
                          onClose: _deleteGroup,
                          onNewSession: () => setState(() {
                            _focusGroupId = null;
                            _activeSidebar = 'session';
                          }),
                        ),
                        Expanded(
                          child: RepaintBoundary(
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: isWide
                                      ? _buildMainPane()
                                      : MobileBoard(
                                          cards: _cards,
                                          selectedIds: _selected,
                                          onToggleSelect: _toggleSelect,
                                          onDelete: _deleteCard,
                                          onAddTap: _addDraftCard,
                                          onCommitDraft: _commitDraft,
                                          onCancelDraft: _cancelDraft,
                                          onDraftKindChanged: _changeDraftKind,
                                          onToggleStar: _toggleStar,
                                          onExpandCard: _expandFromCard,
                                          onEditCard: _startEditCard,
                                        ),
                                ),
                                if (_terminalVisible == false &&
                                    (_terminalChipText != null ||
                                        _terminalTopicText != null))
                                  Positioned(
                                    bottom: 8,
                                    right: 12,
                                    child: _TerminalReopenButton(
                                      onTap: () => setState(
                                          () => _terminalVisible = true),
                                    ),
                                  ),
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOutCubic,
                                  left: 0,
                                  right: 0,
                                  bottom: (_terminalChipText == null &&
                                              _terminalTopicText == null) ||
                                          !_terminalVisible
                                      ? -320
                                      : 0,
                                  height: 320,
                                  child: (_terminalChipText == null &&
                                          _terminalTopicText == null)
                                      ? const SizedBox.shrink()
                                      : _SplitDecompositionTerminal(
                                          topicText: _terminalTopicText,
                                          topicDecomposition:
                                              _terminalTopicText == null
                                                  ? null
                                                  : _topicDecompositions[
                                                      TopicDecomposition.keyOf(
                                                          _terminalTopicText!)],
                                          isTopicDecomposing:
                                              _terminalTopicText == null
                                                  ? false
                                                  : _topicDecomposingKeys
                                                      .contains(
                                                          TopicDecomposition
                                                              .keyOf(
                                                                  _terminalTopicText!)),
                                          onRedecomposeTopic:
                                              _terminalTopicText == null
                                                  ? null
                                                  : () =>
                                                      _ensureTopicDecomposition(
                                                          _terminalTopicText!),
                                          onCloseTopic: _closeTopicTerminalOnly,
                                          chipKind: _terminalChipKind,
                                          chipText: _terminalChipText,
                                          chipDecomposition:
                                              _terminalChipText == null
                                                  ? null
                                                  : _decompositions[
                                                      ChipDecomposition.keyOf(
                                                          _terminalChipKind!,
                                                          _terminalChipText!)],
                                          isChipDecomposing:
                                              _terminalChipText == null
                                                  ? false
                                                  : _decomposingKeys.contains(
                                                      ChipDecomposition.keyOf(
                                                          _terminalChipKind!,
                                                          _terminalChipText!)),
                                          onRedecomposeChip:
                                              _terminalChipText == null
                                                  ? null
                                                  : () => _ensureDecomposition(
                                                      _terminalChipKind!,
                                                      _terminalChipText!),
                                          onCloseChip: _closeChipTerminalOnly,
                                          onCloseAll:
                                              _closeDecompositionTerminal,
                                          generating: _generating,
                                          onCombineFacets:
                                              _combineSelectedFacets,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        RepaintBoundary(child: _buildStatusBar(context)),
                      ],
                    ),
                  ),
                  if (_memoRightPanelOpen)
                    Expanded(
                      flex: 1,
                      child: _MemoRightPanel(
                        onClose: () =>
                            setState(() => _memoRightPanelOpen = false),
                        onConvert: _addCardFromInput,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusBar(BuildContext context) {
    final theme = Theme.of(context);
    final hasSelection = _selected.isNotEmpty;
    final starredCount = _cards.where((c) => c.starred).length;
    return StatusBar(
      leadingItems: [
        StatusItem(
          icon: Icons.dashboard_outlined,
          label:
              '${_cards.where((c) => !c.isDraft).length} 카드 · ${_groups.length} 그룹',
        ),
        if (hasSelection)
          StatusItem(
            icon: Icons.check_circle_outline,
            label: '${_selected.length} 선택됨',
            emphasize: true,
            color: theme.colorScheme.secondary,
            onTap: _clearSelection,
          ),
        if (_focusGroupId != null)
          StatusItem(
            icon: Icons.bolt_outlined,
            label: '후보 브라우저 — ↑↓ 키로 이동 · ESC 닫기',
            emphasize: true,
            color: theme.colorScheme.secondary,
            onTap: () => setState(() => _focusGroupId = null),
          ),
      ],
      trailingItems: [
        if (starredCount > 0)
          StatusItem(
            icon: Icons.star,
            label: '$starredCount',
            color: const Color(0xFFE5B84B),
          ),
        if (_cards.isNotEmpty) ...[
          const StatusDivider(),
          StatusItem(
            icon: Icons.delete_sweep_outlined,
            label: '보드 초기화',
            onTap: _resetBoard,
          ),
        ],
      ],
    );
  }
}
