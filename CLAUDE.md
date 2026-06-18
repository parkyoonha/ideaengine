# idea-engine — Project Context for Claude

Flutter/Dart app (Windows desktop + mobile). AI-powered idea generation tool using OpenAI.

## Architecture overview

```
lib/
  main.dart                         Entry point, ThemeMode provider
  constants/system_prompt.dart      Prompts, axis constants
  models/board_card.dart            Core data models
  services/openai_service.dart      All OpenAI API calls
  services/storage_service.dart     SharedPreferences persistence
  utils/result_parser.dart          Parse LLM output → ParsedResult
  widgets/canvas_input_bar.dart     Bottom input bar (writing + picking modes)
  widgets/board_card_widget.dart    Card renderer + paletteFor()
  screens/combination/
    combination_screen.dart         Main screen state (~2300 lines)
    parts/                          Part files (Dart part/part-of split)
      session_panel.dart            _SessionTabBar, _SessionPanel, _HistoryTile
      saved_candidates_panel.dart   _SavedCandidatesPanel
      destination_picker_dialog.dart _DestinationPickerDialog
      decomposition_terminal.dart   _SplitDecompositionTerminal, panes, _CombineFooter
      decomposition_dialog.dart     _DecompositionDialog
    canvas_board.dart               Infinite canvas (desktop)
    mobile_board.dart               Scrollable board (mobile)
    candidate_browser.dart          Full-screen candidate viewer
```

## Key models (lib/models/board_card.dart)

```dart
enum CardKind { note, industry, psychology, object, memo, candidate }
```

- `BoardCard` — single card on the canvas (text, kind, position, size)
- `BoardGroup` — groups source cards + candidate cards into one session
- `ChipDecomposition` — LLM-decomposed axes for a chip card; cached to prefs
- `TopicDecomposition` — LLM-decomposed axes for a topic (note); cached to prefs
- `CombinationResult` — raw LLM result with parsed candidates

## Axis constants (lib/constants/system_prompt.dart)

```dart
const kTopicAxes = ['주체', '대상', '맥락', '욕구·결핍', '장벽·제약'];   // topic decomp axes
const kIndustryAxes   // 5 axes for industry chips
const kPsychologyAxes // 5 axes for psychology chips
const kObjectAxes     // 4 axes for object chips
```

`axesFor(CardKind kind)` → `List<String>?` returns axes for chip kinds.
Topic decomposition uses `kTopicAxes` directly (NOT via `axesFor`) to avoid contaminating `selectedAxis`/`axisSignature` logic used for chip axis generation.

## OpenAI service (lib/services/openai_service.dart)

Key methods:
- `sendCombination(...)` — main idea generation
- `decomposeChip(...)` → `Map<String,String>` — decompose chip into axis→principle
- `decomposeTopic(...)` → `Map<String,String>` — decompose topic into kTopicAxes
- `combineDecomposedFacets(...)` → `String` — generate idea from selected axis facets only

## Storage keys (lib/services/storage_service.dart)

| Key | Purpose |
|-----|---------|
| `chip_decompositions_v1` | `Map<String, ChipDecomposition>` keyed by `kind\|text` |
| `topic_decompositions_v1` | `Map<String, TopicDecomposition>` keyed by `text.trim()` |
| `user_memos_v1` | memo strings |
| `openai_api_key` / `openai_model` | API settings |

## CombinationScreen state highlights

Located in `combination_screen.dart` + `parts/`:

- `_cards` / `_groups` — all canvas items
- `_decompositions` / `_topicDecompositions` — cached axis breakdowns (in-memory + prefs)
- `_decomposingKeys` / `_topicDecomposingKeys` — in-flight decomposition guards
- `_focusGroupId` — which session tab is active
- `_runGeneration(promptBuilder)` — central generation runner; accepts a custom prompt builder so facet-based generation (`_combineSelectedFacets`) can reuse the same flow
- `_ensureDecomposition(kind, text)` / `_ensureTopicDecomposition(text)` — trigger LLM decomp if not cached

## CanvasInputBar (lib/widgets/canvas_input_bar.dart)

Two modes:
- **Writing mode** — user types topic. Has `_TopicDecomposeIconButton` (left of ENTER).
- **Picking mode** — chips staged, topic locked. Has `_TopicDecomposeIconButton` (right of topic label).

`typedef ChipEntry = MapEntry<CardKind, String>`

`onCombine` callback: `void Function(String topic, List<ChipEntry> chips, List<String> destinations, String? format)?`

## Decomposition terminal (_SplitDecompositionTerminal)

Slides up from board bottom. Left pane = topic axes, right pane = chip axes (either/both visible).
Each axis card is selectable (`_SelectableAxisCard`). Footer (`_CombineFooter`) shows count + "조합 생성" button.
When fired, calls `onCombineFacets` → `_combineSelectedFacets` in main state.

## Part file pattern

`combination_screen.dart` uses `part 'parts/foo.dart'` so all `_`-private classes in part files share the same library scope. Part files start with `part of '../combination_screen.dart'` and need NO import statements.

## Common pitfalls

- Do NOT add `axesFor(CardKind.note)` — it would break `BoardCard` constructor (`selectedAxis = axesFor(kind)?.first`) for note cards.
- `_combineFromInput` signature: `(String, List<MapEntry<CardKind, String>>, List<String> destinations, String?)` — 4 params including destinations.
- Part files inherit all imports from the parent library — no need to re-import flutter or models.
