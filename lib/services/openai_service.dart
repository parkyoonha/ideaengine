import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/board_card.dart';
import '../models/message.dart';
import '../constants/system_prompt.dart';

class OpenAIException implements Exception {
  final String message;
  OpenAIException(this.message);
  @override
  String toString() => message;
}

class WireframeScreen {
  final String label;
  final String svg;
  WireframeScreen({required this.label, required this.svg});
}

enum WireframeMode { app, product }

class OpenAIService {
  static const String _endpoint = 'https://api.openai.com/v1/chat/completions';

  Future<String> sendMessage({
    required String apiKey,
    required String model,
    required List<ChatMessage> history,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }

    final messages = [
      {'role': 'system', 'content': kSystemPrompt},
      ...history.map((m) => m.toOpenAIJson()),
    ];

    final body = <String, dynamic>{
      'model': model,
      'messages': messages,
    };

    // o1 family does not accept temperature parameter
    if (!model.startsWith('o1')) {
      body['temperature'] = 0.9;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      return content;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('요청 실패: $e');
    }
  }

  Future<Map<String, String>> decomposeChip({
    required String apiKey,
    required String model,
    required String chipText,
    required CardKind kind,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    final axes = axesFor(kind);
    if (axes == null || axes.isEmpty) {
      throw OpenAIException('이 칩 종류는 분해할 수 없습니다.');
    }
    String kindLabel() {
      switch (kind) {
        case CardKind.industry:
          return '산업/문화';
        case CardKind.psychology:
          return '인간 심리';
        case CardKind.object:
          return '사물·물성';
        default:
          return '';
      }
    }

    final sys = '''
당신은 칩(${kindLabel()})의 각 분해 축이 *이 칩에서 어떻게 작동하는지의 원리*를 한 줄로 정의하는 분석가다.

규칙:
- 각 축마다 1~2문장(20~60자)의 원리만 작성. 추상 설명 금지, 구체 메커니즘으로
- 그 칩이 *그 축의 관점에서* 어떻게 작동하는지의 핵심 조건/매커니즘을 정의
- "X일 때 발동" / "X + Y로 작동" / "X→Y→Z 흐름" 같은 directional 어법
- 일반론·동의어 반복 금지

반드시 다음 JSON 스키마로 응답:
{
  "axes": [
    {"name": "축 이름", "principle": "원리 한 줄"},
    ...
  ]
}
''';

    final user = StringBuffer()
      ..writeln('칩: $chipText')
      ..writeln()
      ..writeln('분해할 축 (이 순서·이름 그대로 유지):')
      ..writeAll(axes.map((a) => '- $a\n'));

    final body = <String, dynamic>{
      'model': model,
      'messages': [
        {'role': 'system', 'content': sys},
        {'role': 'user', 'content': user.toString()},
      ],
      'response_format': {'type': 'json_object'},
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 0.7;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      final parsed = jsonDecode(content);
      if (parsed is! Map || parsed['axes'] is! List) {
        throw OpenAIException('분해 형식이 올바르지 않습니다.');
      }
      final result = <String, String>{};
      for (final item in (parsed['axes'] as List)) {
        if (item is Map) {
          final name = item['name']?.toString();
          final principle = item['principle']?.toString();
          if (name != null && principle != null && name.isNotEmpty) {
            result[name] = principle;
          }
        }
      }
      return result;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('분해 실패: $e');
    }
  }

  Future<Map<String, String>> decomposeTopic({
    required String apiKey,
    required String model,
    required String topicText,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    if (topicText.trim().isEmpty) {
      throw OpenAIException('주제가 비어있습니다.');
    }
    final axes = kTopicAxes;

    final sys = '''
당신은 주제를 *사용자가 겪는 문제* 단위로 분해하는 분석가다.
각 축은 이 주제에서 실제로 존재하는 고통·불편·마찰·제약을 기술한다.

축별 의미:
- 기능 불편: 기능·성능·메커니즘이 부족하거나 안 되는 것 (예: 밤새 샐 만큼 흡수량이 부족함)
- 행동 마찰: 사용 중 번거롭거나 어색하거나 잊게 되는 것 (예: 교체 타이밍을 놓쳐 낭패를 봄)
- 감정 고통: 경험 중 느끼는 부정적 감정·불안·수치 (예: 외출 중 새면 어쩌나 내내 불안함)
- 환경 제약: 장소·상황·물리 조건이 만드는 걸림돌 (예: 화장실이 없는 공간에서 교체 불가)
- 사회적 장벽: 타인·문화·규범이 만드는 걸림돌 (예: 구매·소지를 드러내기 민망한 시선)

규칙:
- 각 축마다 1~2문장(20~60자)으로, *이 주제에서 그 문제가 구체적으로 무엇인지*를 서술
- 절대 해결책·개선 방향·"~해야 한다" 금지 — 문제 사실만
- 일반론 금지. 이 주제 고유의 맥락으로
- 추상 설명 금지, 생생한 구체 상황으로

반드시 다음 JSON 스키마로 응답:
{
  "axes": [
    {"name": "축 이름", "principle": "문제 서술 한 줄"},
    ...
  ]
}
''';

    final user = StringBuffer()
      ..writeln('주제: $topicText')
      ..writeln()
      ..writeln('분해할 축 (이 순서·이름 그대로 유지):')
      ..writeAll(axes.map((a) => '- $a\n'));

    final body = <String, dynamic>{
      'model': model,
      'messages': [
        {'role': 'system', 'content': sys},
        {'role': 'user', 'content': user.toString()},
      ],
      'response_format': {'type': 'json_object'},
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 0.7;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      final parsed = jsonDecode(content);
      if (parsed is! Map || parsed['axes'] is! List) {
        throw OpenAIException('분해 형식이 올바르지 않습니다.');
      }
      final result = <String, String>{};
      for (final item in (parsed['axes'] as List)) {
        if (item is Map) {
          final name = item['name']?.toString();
          final principle = item['principle']?.toString();
          if (name != null && principle != null && name.isNotEmpty) {
            result[name] = principle;
          }
        }
      }
      return result;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('분해 실패: $e');
    }
  }

  Future<String> sendCombination({
    required String apiKey,
    required String model,
    required List<BoardCard> cards,
    String? format,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    if (cards.isEmpty) {
      throw OpenAIException('조합할 카드를 선택하세요.');
    }

    final notes = cards
        .where((c) => c.kind == CardKind.note)
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    String labelKind(CardKind k) {
      switch (k) {
        case CardKind.industry:
          return '산업/문화';
        case CardKind.psychology:
          return '인간 심리';
        case CardKind.object:
          return '사물·물성';
        default:
          return '';
      }
    }
    final buf = StringBuffer();
    buf.writeln('아래 칩들을 강제로 적용해서 아이디어 후보 **1개**를 만들어라.');
    buf.writeln('각 칩은 [축: ...]에 명시된 분해 축으로만 분해해서 이식하라. 다른 축을 끌어오지 마라.');
    buf.writeln();
    if (notes.isNotEmpty) {
      buf.writeln('## 주제');
      for (final n in notes) {
        buf.writeln('- $n');
      }
      buf.writeln();
    }
    if (format != null && format.isNotEmpty) {
      final hint = kFormatHints[format];
      buf.writeln('## 결과물 형식');
      buf.writeln('- $format');
      if (hint != null) buf.writeln('  · $hint');
      buf.writeln(
          '후보 본문은 위 형식에 맞춰 묘사 단위를 잡아라. (예: 모바일 앱이면 화면·플로우 단위, 유튜브면 채널 컨셉·시리즈 단위 등)');
      buf.writeln();
    }
    for (final kind in const [
      CardKind.industry,
      CardKind.psychology,
      CardKind.object,
    ]) {
      final chips = cards.where((c) => c.kind == kind).toList();
      if (chips.isEmpty) continue;
      buf.writeln('## ${labelKind(kind)}');
      for (final c in chips) {
        final axis = c.selectedAxis ?? axesFor(kind)?.first ?? '';
        buf.writeln('- ${c.text.trim()}  [축: $axis]');
      }
      buf.writeln();
    }
    final memos =
        cards.where((c) => c.kind == CardKind.memo).toList();
    if (memos.isNotEmpty) {
      buf.writeln('## 사용자 메모');
      for (final m in memos) {
        buf.writeln('- ${m.text.trim()}');
      }
      buf.writeln('위 메모는 사용자가 직접 작성한 맥락이다. 후보 구성에 자연스럽게 반영하라.');
      buf.writeln();
    }
    buf.writeln('출력 형식의 "## 이상한 조합 후보" 섹션에 "### 1." 단 한 개만 작성하라.');
    buf.writeln('"### 2." 이상은 절대 만들지 말 것. "최소 3개" 규칙은 이 요청에서만 무시한다.');
    buf.writeln('"가장 잠재력 있는 방향" 섹션은 만들지 않아도 된다.');
    buf.writeln();
    buf.writeln('"사용한 분해 요소" 줄에는 위에서 명시한 [축]을 그대로 사용해 facet을 도출하라.');

    final messages = [
      {'role': 'system', 'content': kSystemPrompt},
      {'role': 'user', 'content': buf.toString()},
    ];

    final body = <String, dynamic>{
      'model': model,
      'messages': messages,
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 1.0;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      return content;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('요청 실패: $e');
    }
  }

  Future<String> combineDecomposedFacets({
    required String apiKey,
    required String model,
    required String topicText,
    required List<MapEntry<String, String>> topicFacets,
    required CardKind? chipKind,
    required String? chipText,
    required List<MapEntry<String, String>> chipFacets,
    String? format,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    if (topicFacets.isEmpty && chipFacets.isEmpty) {
      throw OpenAIException('선택된 축이 없습니다.');
    }

    String labelKind(CardKind k) {
      switch (k) {
        case CardKind.industry:
          return '산업/문화';
        case CardKind.psychology:
          return '인간 심리';
        case CardKind.object:
          return '사물·물성';
        default:
          return '';
      }
    }

    final buf = StringBuffer();
    buf.writeln('아래 *분해된 축(facet)들만* 강제로 조합해서 아이디어 후보 **1개**를 만들어라.');
    buf.writeln('축은 변수 단위의 작동 원리다. 전체 칩이나 전체 주제가 아닌, 명시된 축 원리만 이식하라.');
    buf.writeln('다른 축·다른 원리를 끌어오지 마라.');
    buf.writeln();
    buf.writeln('## 주제');
    buf.writeln('- $topicText');
    buf.writeln();
    if (format != null && format.isNotEmpty) {
      final hint = kFormatHints[format];
      buf.writeln('## 결과물 형식');
      buf.writeln('- $format');
      if (hint != null) buf.writeln('  · $hint');
      buf.writeln();
    }

    if (topicFacets.isNotEmpty) {
      buf.writeln('## 주제 분해 변수 (선택된 축)');
      for (final f in topicFacets) {
        buf.writeln('- **${f.key}**: ${f.value}');
      }
      buf.writeln('위 변수들의 원리를 후보 안에 구체적으로 작동시켜라.');
      buf.writeln();
    }
    if (chipFacets.isNotEmpty && chipKind != null && chipText != null) {
      buf.writeln('## 칩 분해 축 — ${labelKind(chipKind)} · $chipText');
      for (final f in chipFacets) {
        buf.writeln('- **${f.key}**: ${f.value}');
      }
      buf.writeln('위 축 원리를 후보 안에 작동 메커니즘으로 이식하라.');
      buf.writeln();
    }

    buf.writeln('출력 형식의 "## 이상한 조합 후보" 섹션에 "### 1." 단 한 개만 작성하라.');
    buf.writeln('"### 2." 이상은 절대 만들지 말 것. "최소 3개" 규칙은 이 요청에서만 무시한다.');
    buf.writeln('"가장 잠재력 있는 방향" 섹션은 만들지 않아도 된다.');
    buf.writeln();
    buf.writeln('"사용한 분해 요소" 줄에는 위에 명시된 축 이름들을 그대로 facet으로 도출하라.');

    final messages = [
      {'role': 'system', 'content': kSystemPrompt},
      {'role': 'user', 'content': buf.toString()},
    ];

    final body = <String, dynamic>{
      'model': model,
      'messages': messages,
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 1.0;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      return content;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('요청 실패: $e');
    }
  }

  Future<List<WireframeScreen>> generateWireframes({
    required String apiKey,
    required String model,
    required String candidateTitle,
    required String candidateBody,
    WireframeMode mode = WireframeMode.app,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    if (candidateBody.trim().isEmpty) {
      throw OpenAIException('대상 후보 본문이 비어있습니다.');
    }

    final sys = mode == WireframeMode.app
        ? _appWireframePrompt
        : _productSketchPrompt;

    final user = StringBuffer()
      ..writeln('아이디어 제목: $candidateTitle')
      ..writeln()
      ..writeln('아이디어 본문:')
      ..writeln(candidateBody);

    final body = <String, dynamic>{
      'model': model,
      'messages': [
        {'role': 'system', 'content': sys},
        {'role': 'user', 'content': user.toString()},
      ],
      'response_format': {'type': 'json_object'},
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 0.7;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      final parsed = jsonDecode(content);
      if (parsed is! Map || parsed['screens'] is! List) {
        throw OpenAIException('와이어프레임 형식이 올바르지 않습니다.');
      }
      final screens = (parsed['screens'] as List)
          .whereType<Map>()
          .map((m) => WireframeScreen(
                label: (m['label'] ?? '화면').toString(),
                svg: (m['svg'] ?? '').toString(),
              ))
          .where((w) => w.svg.contains('<svg'))
          .toList();
      if (screens.isEmpty) {
        throw OpenAIException('생성된 와이어프레임이 없습니다.');
      }
      return screens;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('와이어프레임 생성 실패: $e');
    }
  }

  Future<String> expandCandidate({
    required String apiKey,
    required String model,
    required String candidateTitle,
    required String candidateBody,
    required List<String> sourceLabels,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    if (candidateBody.trim().isEmpty) {
      throw OpenAIException('발전시킬 후보 본문이 비어있습니다.');
    }

    final buf = StringBuffer();
    buf.writeln('아래 "원본 후보" 아이디어를 한 가지 방향으로 깊이 구체화하라.');
    buf.writeln('변형이나 대안을 여러 개 제시하지 말고,');
    buf.writeln('이 후보 자체를 디테일하게 파고드는 단 하나의 발전판을 만들어라.');
    buf.writeln();
    buf.writeln('## 원본 후보');
    buf.writeln('### $candidateTitle');
    buf.writeln(candidateBody);
    buf.writeln();
    if (sourceLabels.isNotEmpty) {
      buf.writeln('## 원본 조합 재료');
      for (final l in sourceLabels) {
        buf.writeln('- $l');
      }
      buf.writeln();
    }
    buf.writeln('출력 형식의 "## 이상한 조합 후보" 섹션에 "### 1." 단 한 개만 작성하라.');
    buf.writeln('"### 2." 이상은 절대 만들지 말 것. "최소 3개" 규칙은 이 요청에서만 무시한다.');
    buf.writeln();
    buf.writeln('그 한 개의 후보 안에 다음 4가지를 모두 채워라:');
    buf.writeln('- **구체 시나리오**: 사용자가 보는 화면·플로우·단계별 인터랙션');
    buf.writeln('- **작동 메커니즘**: 어떤 심리·행동 패턴이 작용해 사용자가 반복하게 되는가');
    buf.writeln('- **운영 로직**: 어떻게 시작·유지·심화시키는가 (단계·리워드·콘텐츠 흐름)');
    buf.writeln('- **부작용·리스크**: 이 메커니즘이 가질 수 있는 실패 가능성·역효과');
    buf.writeln();
    buf.writeln('"왜 섞는가" 같은 추상적 설명 대신 구체적 디테일과 예시를 채워라.');
    buf.writeln('"가장 잠재력 있는 방향" 섹션은 만들지 않아도 된다.');

    final messages = [
      {'role': 'system', 'content': kSystemPrompt},
      {'role': 'user', 'content': buf.toString()},
    ];

    final body = <String, dynamic>{
      'model': model,
      'messages': messages,
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 1.0;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      return content;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('요청 실패: $e');
    }
  }

  Future<String> regenerateCandidate({
    required String apiKey,
    required String model,
    required String candidateTitle,
    required String candidateBody,
    required List<BoardCard> baseCards,
    required List<MapEntry<CardKind, String>> extraChips,
  }) async {
    if (apiKey.isEmpty) {
      throw OpenAIException('API 키가 설정되지 않았습니다. 설정에서 입력해주세요.');
    }
    if (extraChips.isEmpty) {
      throw OpenAIException('추가 칩이 없습니다. 칩을 하나 이상 추가하세요.');
    }

    String labelKind(CardKind k) {
      switch (k) {
        case CardKind.industry:
          return '산업/문화';
        case CardKind.psychology:
          return '인간 심리';
        case CardKind.object:
          return '사물·물성';
        case CardKind.memo:
          return '사용자 메모';
        case CardKind.note:
          return '주제';
        case CardKind.candidate:
          return '후보';
      }
    }

    List<String> extraOf(CardKind k) => extraChips
        .where((e) => e.key == k)
        .map((e) => e.value.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final buf = StringBuffer();
    buf.writeln('아래 "원본 후보"를 출발점으로, **추가 칩까지 강제로 적용해서** 후보를 1개만 재구성하라.');
    buf.writeln('원본의 핵심 흐름은 유지하되, 추가 칩의 분해 요소를 반드시 이식하라.');
    buf.writeln('변형이나 대안을 여러 개 만들지 말 것. 단 하나의 재구성 결과만.');
    buf.writeln();
    buf.writeln('## 원본 후보');
    buf.writeln('### $candidateTitle');
    buf.writeln(candidateBody);
    buf.writeln();

    for (final kind in const [
      CardKind.note,
      CardKind.industry,
      CardKind.psychology,
      CardKind.object,
    ]) {
      final baseChips = baseCards.where((c) => c.kind == kind).toList();
      final extra = extraOf(kind);
      if (baseChips.isEmpty && extra.isEmpty) continue;
      buf.writeln('## ${labelKind(kind)}');
      for (final c in baseChips) {
        final t = c.text.trim();
        if (t.isEmpty) continue;
        final axis = c.selectedAxis;
        if (axis != null && kind != CardKind.note) {
          buf.writeln('- $t  [축: $axis]  _(원본)_');
        } else {
          buf.writeln('- $t  _(원본)_');
        }
      }
      for (final s in extra) {
        buf.writeln('- $s  **(추가 — 반드시 이식)**');
      }
      buf.writeln();
    }

    buf.writeln('출력 형식의 "## 이상한 조합 후보" 섹션에 "### 1." 단 한 개만 작성하라.');
    buf.writeln('"### 2." 이상은 절대 만들지 말 것. "최소 3개" 규칙은 이 요청에서만 무시한다.');
    buf.writeln('"가장 잠재력 있는 방향" 섹션은 만들지 않아도 된다.');
    buf.writeln();
    buf.writeln('"사용한 분해 요소" 줄에 **추가 칩의 분해 요소가 반드시 포함**되어야 한다.');

    final messages = [
      {'role': 'system', 'content': kSystemPrompt},
      {'role': 'user', 'content': buf.toString()},
    ];

    final body = <String, dynamic>{
      'model': model,
      'messages': messages,
    };
    if (!model.startsWith('o1')) {
      body['temperature'] = 1.0;
    }

    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) {
        final errorBody = utf8.decode(response.bodyBytes);
        String detail = errorBody;
        try {
          final decoded = jsonDecode(errorBody);
          if (decoded is Map && decoded['error'] is Map) {
            detail = decoded['error']['message']?.toString() ?? errorBody;
          }
        } catch (_) {}
        throw OpenAIException(
          'OpenAI 응답 오류 (${response.statusCode}): $detail',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw OpenAIException('응답에 메시지가 비어있습니다.');
      }
      final content = choices[0]['message']?['content'];
      if (content is! String || content.isEmpty) {
        throw OpenAIException('응답 메시지가 비어있습니다.');
      }
      return content;
    } on OpenAIException {
      rethrow;
    } catch (e) {
      throw OpenAIException('요청 실패: $e');
    }
  }
}

const String _appWireframePrompt = '''
당신은 모바일 앱 프로토타입의 wireframe sketch를 SVG로 만드는 디자이너다.
주어진 아이디어에서 핵심 화면 3개를 뽑아, 각 화면을 360x640 viewBox의 SVG로 그려라.

규칙:
- 흑백 와이어프레임 스타일: 회색 외곽선, 라운드 사각형으로 컴포넌트, placeholder 텍스트는 한국어
- stroke="#9aa3ad" stroke-width="1.2" fill="none" 기본
- 텍스트는 <text> 태그로 직접 작성. font-family="sans-serif" font-size="14" fill="#cfd3d8"
- 상단 status bar, 메인 컨텐츠, 하단 nav 등 실제 UI 구조 반영
- 각 화면은 화면 자체의 핵심 인터랙션 1개에 집중
- SVG는 반드시 <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 640"> 로 시작

반드시 다음 JSON 스키마로 응답:
{
  "screens": [
    {"label": "화면 이름", "svg": "<svg ...>...</svg>"},
    {"label": "화면 이름", "svg": "<svg ...>...</svg>"},
    {"label": "화면 이름", "svg": "<svg ...>...</svg>"}
  ]
}
''';

const String _productSketchPrompt = r'''
당신은 레오나르도 다빈치의 노트북처럼 물리 제품을 손스케치하는 산업 디자이너다.
주어진 아이디어를 "물리적 제품/장치/구조물"로 해석해, 다빈치 노트북 한 페이지 같은 SVG 3장을 그려라.
각 페이지는 한 가지 관점(전체 형상 / 내부 메커니즘 / 사용 시나리오·디테일)에 집중한다.

규칙:
- viewBox는 반드시 "0 0 640 480" (가로 노트북 페이지 비율)
- SVG는 반드시 <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 480"> 로 시작
- 첫 요소로 양피지 배경을 깔아라: <rect x="0" y="0" width="640" height="480" fill="#f1e6c8"/>
- 잉크 펜 느낌의 선: stroke="#3a2a14" stroke-width="1.3" fill="none" stroke-linecap="round" stroke-linejoin="round"
- 굵기 변주를 위해 강조선은 stroke-width="2", 보조선은 stroke-width="0.8"
- 한 페이지에 여러 sub-sketch 허용: 메인 형상 1개 + 디테일 콜아웃 1~2개 + 단면도/측면도
- 손글씨 주석 라벨을 직접 그려라. font-family="serif" font-style="italic" font-size="13" fill="#3a2a14"
- 라벨에서 부품으로 가는 가는 leader line(stroke-dasharray="2 2") 사용
- 치수선·각도 표기·화살표·기어/링키지 같은 메커니즘 표현 환영
- 모바일 UI 화면(상태바·버튼 등)은 절대 금지. 이건 물리 제품 스케치다.
- 배경 양피지 외에 fill을 쓰는 경우는 잉크 음영용 fill="#3a2a14" opacity="0.12" 정도만 허용

반드시 다음 JSON 스키마로 응답:
{
  "screens": [
    {"label": "전체 형상 (예: 측면도)", "svg": "<svg ...>...</svg>"},
    {"label": "내부 메커니즘", "svg": "<svg ...>...</svg>"},
    {"label": "사용 시나리오·디테일", "svg": "<svg ...>...</svg>"}
  ]
}
''';
