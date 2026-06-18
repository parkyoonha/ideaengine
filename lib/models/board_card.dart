import 'package:flutter/material.dart';
import '../constants/system_prompt.dart';
import '../utils/result_parser.dart';

enum CardKind { note, industry, psychology, object, memo, candidate }

List<String>? axesFor(CardKind kind) {
  switch (kind) {
    case CardKind.industry:
      return kIndustryAxes;
    case CardKind.psychology:
      return kPsychologyAxes;
    case CardKind.object:
      return kObjectAxes;
    default:
      return null;
  }
}

class BoardCard {
  final String id;
  CardKind kind;
  String text;
  Offset position;
  Size size;
  bool isDraft;
  bool starred;
  String? body;
  final List<String>? sourceIds;
  final String? savedCandidateId;
  String? subtitle;
  final Color? accent;
  final String? groupId;
  final List<MapEntry<CardKind, String>> extraChips;
  String? selectedAxis;
  String? axisSignature;
  // For candidate cards: snapshot of source chips at generation time.
  // Allows displaying past chip combinations in history even after chips change.
  List<MapEntry<CardKind, String>>? chipSnapshot;

  BoardCard({
    required this.id,
    required this.kind,
    required this.text,
    this.position = Offset.zero,
    Size? size,
    this.isDraft = false,
    this.starred = false,
    this.body,
    this.sourceIds,
    this.savedCandidateId,
    this.subtitle,
    this.accent,
    this.groupId,
    List<MapEntry<CardKind, String>>? extraChips,
    String? selectedAxis,
    this.axisSignature,
  })  : size = size ?? (isDraft ? draftSizeFor(kind) : defaultSize(kind)),
        extraChips = extraChips ?? <MapEntry<CardKind, String>>[],
        selectedAxis = selectedAxis ?? axesFor(kind)?.first;

  static Size draftSizeFor(CardKind kind) {
    if (kind == CardKind.industry ||
        kind == CardKind.psychology ||
        kind == CardKind.object) {
      return const Size(336, 136);
    }
    return const Size(220, 136);
  }

  static Size defaultSize(CardKind kind) {
    switch (kind) {
      case CardKind.note:
        return const Size(220, 120);
      case CardKind.industry:
      case CardKind.psychology:
      case CardKind.object:
        return const Size(140, 40);
      case CardKind.memo:
        return const Size(200, 80);
      case CardKind.candidate:
        return const Size(320, 280);
    }
  }

  static Size sizeForCandidate(String body, {double width = 320}) {
    final tp = TextPainter(
      text: TextSpan(
        text: body,
        style: const TextStyle(
          fontSize: 12,
          height: 1.55,
          letterSpacing: -0.05,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1000,
    );
    tp.layout(maxWidth: width - 28);
    final measured = tp.size.height;
    // 마크다운 헤더/볼드/리스트는 plain text보다 살짝 더 크므로 12% buffer + 줄별 여유
    final emptyLines = '\n'.allMatches(body).length;
    final safe = measured * 1.12 + emptyLines * 4 + 24;

    const headerH = 38.0;
    const verticalPadding = 22.0;
    final total = headerH + safe + verticalPadding;
    return Size(width, total.clamp(220.0, 900.0));
  }
}

class BoardGroup {
  final String id;
  final List<String> sourceCardIds;
  final List<String> candidateCardIds;
  final DateTime createdAt;
  Offset position;
  Size size;
  String title;
  String? parentLabel;
  bool dirty;
  String? currentCandidateId;
  String? format;
  String? category;
  String? folderId;

  BoardGroup({
    required this.id,
    required this.sourceCardIds,
    required this.candidateCardIds,
    required this.position,
    required this.size,
    required this.title,
    this.parentLabel,
    this.dirty = false,
    this.currentCandidateId,
    this.format,
    this.category,
    this.folderId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

class Folder {
  final String id;
  String name;
  Folder({required this.id, required this.name});
}

class ChipDecomposition {
  final String chipText;
  final CardKind kind;
  final Map<String, String> axisToPrinciple; // axis name → principle (1-2 sentences)

  ChipDecomposition({
    required this.chipText,
    required this.kind,
    required this.axisToPrinciple,
  });

  static String keyOf(CardKind kind, String text) =>
      '${kind.name}|${text.trim()}';

  Map<String, dynamic> toJson() => {
        'chipText': chipText,
        'kind': kind.name,
        'axes': axisToPrinciple,
      };

  static ChipDecomposition? fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String?;
    final text = json['chipText'] as String?;
    final axes = json['axes'];
    if (kindName == null || text == null || axes is! Map) return null;
    final kind = CardKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => CardKind.note,
    );
    final map = <String, String>{};
    axes.forEach((k, v) {
      if (k is String && v is String) map[k] = v;
    });
    return ChipDecomposition(
      chipText: text,
      kind: kind,
      axisToPrinciple: map,
    );
  }
}

class TopicDecomposition {
  final String topicText;
  final Map<String, String> axisToPrinciple;

  TopicDecomposition({
    required this.topicText,
    required this.axisToPrinciple,
  });

  static String keyOf(String text) => text.trim();

  Map<String, dynamic> toJson() => {
        'topicText': topicText,
        'axes': axisToPrinciple,
      };

  static TopicDecomposition? fromJson(Map<String, dynamic> json) {
    final text = json['topicText'] as String?;
    final axes = json['axes'];
    if (text == null || axes is! Map) return null;
    final map = <String, String>{};
    axes.forEach((k, v) {
      if (k is String && v is String) map[k] = v;
    });
    return TopicDecomposition(
      topicText: text,
      axisToPrinciple: map,
    );
  }
}

class SavedCandidate {
  final String id;
  final String title;
  final String body;
  final DateTime savedAt;
  final List<String> sourceLabels;
  final List<String> sourceCardIds;
  final String resultId;

  SavedCandidate({
    required this.id,
    required this.title,
    required this.body,
    required this.sourceLabels,
    required this.sourceCardIds,
    required this.resultId,
    DateTime? savedAt,
  }) : savedAt = savedAt ?? DateTime.now();
}

class CombinationResult {
  final String id;
  final String content;
  final DateTime createdAt;
  final List<String> sourceLabels;
  final List<String> sourceCardIds;
  final String? parentLabel;

  ParsedResult? _parsed;
  ParsedResult get parsed => _parsed ??= parseCombinationResult(content);

  CombinationResult({
    required this.id,
    required this.content,
    required this.sourceLabels,
    required this.sourceCardIds,
    DateTime? createdAt,
    this.parentLabel,
  }) : createdAt = createdAt ?? DateTime.now();
}
