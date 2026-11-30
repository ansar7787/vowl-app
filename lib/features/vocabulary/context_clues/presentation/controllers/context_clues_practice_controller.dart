import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A target-word + clue-span + meaning tuple in Practice Clue Wire mode.
@immutable
class ClueWirePair {
  final String word;
  final String clueSpan;
  final String meaning;
  final String clueType;

  const ClueWirePair({
    required this.word,
    required this.clueSpan,
    required this.meaning,
    required this.clueType,
  });

  factory ClueWirePair.fromJson(Map<String, dynamic> json) => ClueWirePair(
    word: json['word']?.toString() ?? '',
    clueSpan: json['clueSpan']?.toString() ?? '',
    meaning: json['meaning']?.toString() ?? '',
    clueType: json['clueType']?.toString() ?? 'Context',
  );
}

/// Union item model for Practice exercises (`clueWire` or `clashFixer`).
@immutable
class ContextCluesPracticeItem {
  final String id;
  final int level;
  final String cefr;
  final String mode; // 'clueWire' or 'clashFixer'
  final String passage;
  final String hint;
  final String explanation;

  // clueWire fields
  final List<ClueWirePair> pairs;
  final String decoyMeaning;

  // clashFixer fields
  final String wrongWord;
  final String clashingClue;
  final List<String> repairWords;
  final String correctRepair;
  final Map<String, String> trapReasons;

  const ContextCluesPracticeItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.mode,
    required this.passage,
    required this.hint,
    required this.explanation,
    this.pairs = const [],
    this.decoyMeaning = '',
    this.wrongWord = '',
    this.clashingClue = '',
    this.repairWords = const [],
    this.correctRepair = '',
    this.trapReasons = const {},
  });

  bool get isClueWire => mode == 'clueWire';

  factory ContextCluesPracticeItem.fromJson(Map<String, dynamic> json) {
    final rawTrap = json['trapReasons'] as Map<String, dynamic>? ?? const {};
    return ContextCluesPracticeItem(
      id: json['id']?.toString() ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr']?.toString() ?? 'A2',
      mode: json['mode']?.toString() ?? 'clueWire',
      passage: json['passage']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
      pairs:
          (json['pairs'] as List<dynamic>?)
              ?.map(
                (e) =>
                    ClueWirePair.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList() ??
          const [],
      decoyMeaning: json['decoyMeaning']?.toString() ?? '',
      wrongWord: json['wrongWord']?.toString() ?? '',
      clashingClue: json['clashingClue']?.toString() ?? '',
      repairWords:
          (json['repairWords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      correctRepair: json['correctRepair']?.toString() ?? '',
      trapReasons: rawTrap.map((k, v) => MapEntry(k, v.toString())),
    );
  }
}

/// Manages Visual Clue Wire and Context Clash Fixer state in Practice.
class ContextCluesPracticeController {
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<List<ContextCluesPracticeItem>> items =
      ValueNotifier<List<ContextCluesPracticeItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<bool> hintVisible = ValueNotifier<bool>(false);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isExerciseSolved = ValueNotifier<bool>(false);
  final ValueNotifier<int> shakeTick = ValueNotifier<int>(0);

  // Clue Wire state
  final ValueNotifier<List<String>> rightMeanings = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<int?> activeLeftPin = ValueNotifier<int?>(null);
  final ValueNotifier<Map<int, int>> connectedWires =
      ValueNotifier<Map<int, int>>({});

  // Clash Fixer state
  final ValueNotifier<bool> clashClueSpotted = ValueNotifier<bool>(false);
  final ValueNotifier<String?> chosenRepairWord = ValueNotifier<String?>(null);

  bool _disposed = false;

  ContextCluesPracticeItem? get currentItem {
    final list = items.value;
    if (list.isEmpty || currentIndex.value >= list.length) return null;
    return list[currentIndex.value];
  }

  bool get isLastExercise =>
      items.value.isNotEmpty && currentIndex.value >= items.value.length - 1;

  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    isLoading.value = true;
    try {
      final batchIndex = ((level - 1) ~/ 10) + 1;
      final start = (batchIndex - 1) * 10 + 1;
      final end = batchIndex * 10;
      final path =
          'assets/curriculum/vocabulary/contextClues_practice_${start}_$end.json';
      final loader = bundle ?? rootBundle;
      final raw = await loader.loadString(path);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawQuests = map['quests'] as List<dynamic>? ?? const [];
      final parsed = rawQuests
          .map(
            (e) => ContextCluesPracticeItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .where((item) => item.level == level)
          .toList();

      if (_disposed) return;
      items.value = parsed.isNotEmpty ? parsed : _fallbackItems(level);
      _setupCurrentExercise();
    } catch (_) {
      if (_disposed) return;
      items.value = _fallbackItems(level);
      _setupCurrentExercise();
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void toggleHint() {
    hintVisible.value = true;
    final item = currentItem;
    if (item != null && !item.isClueWire && !clashClueSpotted.value) {
      clashClueSpotted.value = true;
    }
  }

  // ── Clue Wire Actions ──────────────────────────────────────────────────────

  void selectLeftPin(int leftIndex) {
    if (isExerciseSolved.value) return;
    if (connectedWires.value.containsKey(leftIndex)) return;
    activeLeftPin.value = activeLeftPin.value == leftIndex ? null : leftIndex;
    feedbackMessage.value = null;
  }

  void selectRightPin(int rightIndex) {
    final item = currentItem;
    if (item == null || !item.isClueWire || isExerciseSolved.value) return;
    final leftIdx = activeLeftPin.value;
    if (leftIdx == null) {
      feedbackMessage.value = 'Tap a highlighted word card on the left first.';
      return;
    }
    if (connectedWires.value.containsValue(rightIndex)) return;

    final expectedMeaning = item.pairs[leftIdx].meaning;
    final pickedMeaning = rightMeanings.value[rightIndex];

    if (pickedMeaning == expectedMeaning) {
      final next = Map<int, int>.from(connectedWires.value);
      next[leftIdx] = rightIndex;
      connectedWires.value = next;
      activeLeftPin.value = null;

      if (next.length >= item.pairs.length) {
        isExerciseSolved.value = true;
        feedbackMessage.value = item.explanation;
      } else {
        feedbackMessage.value =
            'Nice! "${item.pairs[leftIdx].clueSpan}" proves "${item.pairs[leftIdx].word}". Connect the second word!';
      }
    } else {
      activeLeftPin.value = null;
      shakeTick.value++;
      feedbackMessage.value =
          'Not "$pickedMeaning" — look closely at "${item.pairs[leftIdx].clueSpan}".';
    }
  }

  // ── Clash Fixer Actions ────────────────────────────────────────────────────

  void spotClashingClue() {
    if (isExerciseSolved.value || clashClueSpotted.value) return;
    clashClueSpotted.value = true;
    feedbackMessage.value =
        'Clue spotted! Now pick the word that actually fits this situation.';
  }

  void tapNonCluePassageWord() {
    if (isExerciseSolved.value || clashClueSpotted.value) return;
    shakeTick.value++;
    feedbackMessage.value =
        'Look for the clue that clashes with the bold word.';
  }

  void selectRepairWord(String word) {
    final item = currentItem;
    if (item == null || item.isClueWire || isExerciseSolved.value) return;
    if (!clashClueSpotted.value) {
      clashClueSpotted.value = true;
    }
    chosenRepairWord.value = word;

    if (word.toLowerCase() == item.correctRepair.toLowerCase()) {
      isExerciseSolved.value = true;
      feedbackMessage.value = item.explanation;
    } else {
      shakeTick.value++;
      feedbackMessage.value =
          item.trapReasons[word] ??
          '"$word" still contradicts "${item.clashingClue}". Try another fit.';
    }
  }

  bool advance() {
    if (!isExerciseSolved.value) return false;
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value++;
      _setupCurrentExercise();
      return true;
    }
    return false;
  }

  void _setupCurrentExercise() {
    final item = currentItem;
    hintVisible.value = false;
    feedbackMessage.value = null;
    isExerciseSolved.value = false;
    activeLeftPin.value = null;
    connectedWires.value = {};
    clashClueSpotted.value = false;
    chosenRepairWord.value = null;

    if (item != null && item.isClueWire) {
      final meanings = <String>[
        ...item.pairs.map((p) => p.meaning),
        if (item.decoyMeaning.isNotEmpty) item.decoyMeaning,
      ];
      meanings.shuffle(Random(item.id.hashCode ^ item.level));
      rightMeanings.value = meanings;
    } else {
      rightMeanings.value = const [];
    }
  }

  List<ContextCluesPracticeItem> _fallbackItems(int level) {
    return [
      ContextCluesPracticeItem.fromJson({
        'id': 'FALLBACK_CC_PRAC_L${level}_1',
        'level': level,
        'cefr': 'A2',
        'mode': 'clueWire',
        'passage':
            'Leo asked for a refund, getting his money back for a ripped bag, while Maya stayed polite by saying please and thanking the cashier.',
        'pairs': [
          {
            'word': 'refund',
            'clueSpan': 'getting his money back',
            'meaning': 'money paid back',
            'clueType': 'Restatement',
          },
          {
            'word': 'polite',
            'clueSpan': 'saying please and thanking the cashier',
            'meaning': 'kind and respectful',
            'clueType': 'Example',
          },
        ],
        'decoyMeaning': 'loud and impatient',
        'hint': 'Match each highlighted clue phrase to its plain meaning.',
        'explanation':
            'Context clues let you decode both words in one real scene.',
      }),
    ];
  }

  void dispose() {
    _disposed = true;
    isLoading.dispose();
    items.dispose();
    currentIndex.dispose();
    hintVisible.dispose();
    feedbackMessage.dispose();
    isExerciseSolved.dispose();
    shakeTick.dispose();
    rightMeanings.dispose();
    activeLeftPin.dispose();
    connectedWires.dispose();
    clashClueSpotted.dispose();
    chosenRepairWord.dispose();
  }
}
