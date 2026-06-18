class ParsedCandidate {
  final int index;
  final String title;
  final String body;
  final List<String> collisionElements;
  ParsedCandidate({
    required this.index,
    required this.title,
    required this.body,
    this.collisionElements = const [],
  });
}

List<String> extractCollisionElements(String body) {
  final lines = body.split('\n');
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (!line.contains('사용한 분해 요소')) continue;
    // Value may be on the same line after ':' or on the next line
    final afterColon = line.contains(':')
        ? line.substring(line.indexOf(':') + 1).trim()
        : '';
    final searchIn = afterColon.isNotEmpty
        ? afterColon
        : (i + 1 < lines.length ? lines[i + 1].trim() : '');
    if (searchIn.isEmpty) return const [];
    return RegExp(r'\[([^\]]+)\]')
        .allMatches(searchIn)
        .map((m) => m.group(1)!.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
  return const [];
}

class ParsedResult {
  final String header;
  final List<ParsedCandidate> candidates;
  final String footer;
  ParsedResult({
    required this.header,
    required this.candidates,
    required this.footer,
  });

  bool get hasCandidates => candidates.isNotEmpty;
}

ParsedResult parseCombinationResult(String markdown) {
  final lines = markdown.split('\n');
  int sectionStart = -1;
  int sectionEnd = lines.length;

  for (int i = 0; i < lines.length; i++) {
    final line = lines[i].trimLeft();
    if (sectionStart < 0 &&
        line.startsWith('## ') &&
        line.contains('이상한 조합 후보')) {
      sectionStart = i;
    } else if (sectionStart >= 0 &&
        i > sectionStart &&
        line.startsWith('## ')) {
      sectionEnd = i;
      break;
    }
  }

  if (sectionStart < 0) {
    return ParsedResult(
      header: markdown.trim(),
      candidates: const [],
      footer: '',
    );
  }

  final headerLines = lines.sublist(0, sectionStart);
  final candidateLines = lines.sublist(sectionStart + 1, sectionEnd);
  final footerLines = lines.sublist(sectionEnd);

  final candidates = <ParsedCandidate>[];
  int blockStart = -1;
  String blockTitle = '';
  int blockIndex = 0;
  int counter = 0;

  void flush(int endExclusive) {
    if (blockStart < 0) return;
    final body = candidateLines
        .sublist(blockStart + 1, endExclusive)
        .join('\n')
        .trim();
    candidates.add(ParsedCandidate(
      index: blockIndex,
      title: blockTitle,
      body: body,
      collisionElements: extractCollisionElements(body),
    ));
  }

  for (int i = 0; i < candidateLines.length; i++) {
    final line = candidateLines[i].trimLeft();
    if (line.startsWith('### ')) {
      flush(i);
      blockStart = i;
      blockTitle = candidateLines[i].trim().replaceFirst('### ', '');
      counter++;
      final match = RegExp(r'^(\d+)').firstMatch(blockTitle);
      blockIndex = match != null ? int.parse(match.group(1)!) : counter;
    }
  }
  flush(candidateLines.length);

  return ParsedResult(
    header: headerLines.join('\n').trim(),
    candidates: candidates,
    footer: footerLines.join('\n').trim(),
  );
}

String candidatePillLabel(ParsedCandidate c) {
  return '후보 ${c.index}';
}
