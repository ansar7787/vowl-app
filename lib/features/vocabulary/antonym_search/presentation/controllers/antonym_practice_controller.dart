import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Single segment inside a Story Sentiment Reverser sentence.
@immutable
class StorySegment {
  final String text;
  final bool isSlot;
  final String? slotId;

  const StorySegment({required this.text, this.isSlot = false, this.slotId});

  factory StorySegment.fromJson(Map<String, dynamic> json) => StorySegment(
    text: json['text'] as String? ?? '',
    isSlot: json['isSlot'] as bool? ?? false,
    slotId: json['slotId'] as String?,
  );
}

/// Guided Practice exercise item supporting Story Reverser and Counter-Dialogue.
@immutable
class PracticeExerciseItem {
  final String mechanic;
  final String storyTitle;
  final List<StorySegment> segments;
  final Map<String, List<String>> slotOptions;
  final Map<String, String> correctAnswers;
  final String instruction;
  final String speakerALine;
  final String speakerBTemplate;
  final List<String> wordPool;
  final List<String> correctSequence;
  final String hint;
  final String explanation;

  const PracticeExerciseItem({
    required this.mechanic,
    this.storyTitle = '',
    this.segments = const [],
    this.slotOptions = const {},
    this.correctAnswers = const {},
    this.instruction = '',
    this.speakerALine = '',
    this.speakerBTemplate = '',
    this.wordPool = const [],
    this.correctSequence = const [],
    this.hint = '',
    this.explanation = '',
  });

  bool get isStoryReverser => mechanic == 'storyReverser';

  factory PracticeExerciseItem.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slotOptions'] as Map<String, dynamic>? ?? const {};
    final parsedSlots = <String, List<String>>{
      for (final e in rawSlots.entries)
        e.key: (e.value as List<dynamic>? ?? const [])
            .map((v) => v.toString())
            .toList(),
    };
    final rawCorrect =
        json['correctAnswers'] as Map<String, dynamic>? ?? const {};
    final parsedCorrect = <String, String>{
      for (final e in rawCorrect.entries) e.key: e.value.toString(),
    };

    return PracticeExerciseItem(
      mechanic: json['mechanic'] as String? ?? 'storyReverser',
      storyTitle: json['storyTitle'] as String? ?? '',
      segments: (json['segments'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StorySegment.fromJson)
          .toList(),
      slotOptions: parsedSlots,
      correctAnswers: parsedCorrect,
      instruction: json['instruction'] as String? ?? '',
      speakerALine: json['speakerALine'] as String? ?? '',
      speakerBTemplate: json['speakerBTemplate'] as String? ?? '',
      wordPool: (json['wordPool'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      correctSequence: (json['correctSequence'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      hint: json['hint'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
    );
  }
}

/// Controller managing guided Practice exercises with localized [ValueNotifier] state.
class AntonymPracticeController {
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<List<PracticeExerciseItem>> exercises =
      ValueNotifier<List<PracticeExerciseItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<bool> showHint = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isExerciseComplete = ValueNotifier<bool>(false);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier<String?>(null);
  final ValueNotifier<bool> feedbackIsSuccess = ValueNotifier<bool>(false);

  // Story Reverser state
  final ValueNotifier<String?> activeSlotId = ValueNotifier<String?>(null);
  final ValueNotifier<Map<String, String>> solvedSlots =
      ValueNotifier<Map<String, String>>(const {});
  final ValueNotifier<int> storyShakeCount = ValueNotifier<int>(0);

  // Counter-Dialogue state
  final ValueNotifier<List<String?>> placedWords = ValueNotifier<List<String?>>(
    const [],
  );
  final ValueNotifier<Set<int>> lockedDialogueIndices = ValueNotifier<Set<int>>(
    const {},
  );
  final ValueNotifier<int> dialogueShakeCount = ValueNotifier<int>(0);

  bool _isDisposed = false;

  /// Parses raw Practice batch JSON string into level-matched exercises.
  static List<PracticeExerciseItem> parseBatchForLevel(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final quests = decoded['quests'] as List<dynamic>? ?? const [];
    final all = <PracticeExerciseItem>[];
    final matched = <PracticeExerciseItem>[];

    for (final q in quests.whereType<Map<String, dynamic>>()) {
      final lvl = (q['level'] as num?)?.toInt() ?? 1;
      final items = (q['exercises'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PracticeExerciseItem.fromJson)
          .toList();
      all.addAll(items);
      if (lvl == targetLevel) {
        matched.addAll(items);
      }
    }
    return matched.isNotEmpty ? matched : all;
  }

  /// Loads Practice exercises for [level] with resilient fallback.
  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    final batchIndex = ((level - 1) ~/ 10) + 1;
    final start = (batchIndex - 1) * 10 + 1;
    final end = batchIndex * 10;
    final path =
        'assets/curriculum/vocabulary/antonymSearch_practice_${start}_$end.json';

    try {
      final raw = await (bundle ?? rootBundle).loadString(path);
      final loaded = parseBatchForLevel(raw, level);
      if (_isDisposed) return;
      exercises.value = loaded.isNotEmpty ? loaded : _fallbackExercises();
    } catch (_) {
      if (_isDisposed) return;
      exercises.value = _fallbackExercises();
    } finally {
      if (!_isDisposed) {
        currentIndex.value = 0;
        _initCurrentExerciseState();
        isLoading.value = false;
      }
    }
  }

  PracticeExerciseItem? get currentExercise {
    final list = exercises.value;
    final idx = currentIndex.value;
    return (idx >= 0 && idx < list.length) ? list[idx] : null;
  }

  void _initCurrentExerciseState() {
    showHint.value = false;
    isExerciseComplete.value = false;
    feedbackMessage.value = null;
    feedbackIsSuccess.value = false;

    final ex = currentExercise;
    if (ex == null) return;

    if (ex.isStoryReverser) {
      solvedSlots.value = const {};
      final firstSlot = ex.segments
          .where((s) => s.isSlot && s.slotId != null)
          .map((s) => s.slotId!)
          .firstOrNull;
      activeSlotId.value = firstSlot;
    } else {
      placedWords.value = List<String?>.filled(
        ex.correctSequence.length,
        null,
        growable: false,
      );
      lockedDialogueIndices.value = const {};
    }
  }

  void toggleHint() {
    if (_isDisposed) return;
    showHint.value = !showHint.value;
    _selectionHaptic();
  }

  // ── Story Reverser Actions ──────────────────────────────────────────────

  void selectStorySlot(String slotId) {
    if (_isDisposed || solvedSlots.value.containsKey(slotId)) return;
    activeSlotId.value = slotId;
    feedbackMessage.value = null;
    _selectionHaptic();
  }

  void pickStoryReplacement(String option) {
    final ex = currentExercise;
    final slotId = activeSlotId.value;
    if (_isDisposed || ex == null || slotId == null || !ex.isStoryReverser) {
      return;
    }
    if (isExerciseComplete.value) return;

    final expected = ex.correctAnswers[slotId];
    if (expected != null &&
        option.trim().toLowerCase() == expected.trim().toLowerCase()) {
      final updated = Map<String, String>.from(solvedSlots.value)
        ..[slotId] = expected;
      solvedSlots.value = updated;

      final nextUnsolved = ex.segments
          .where(
            (s) =>
                s.isSlot && s.slotId != null && !updated.containsKey(s.slotId),
          )
          .map((s) => s.slotId!)
          .firstOrNull;
      activeSlotId.value = nextUnsolved;

      if (updated.length >= ex.correctAnswers.length) {
        isExerciseComplete.value = true;
        feedbackIsSuccess.value = true;
        feedbackMessage.value = ex.explanation.isNotEmpty
            ? ex.explanation
            : 'Great work reversing the story meaning!';
        _successHaptic();
      } else {
        feedbackIsSuccess.value = true;
        feedbackMessage.value =
            'Nice! "$expected" flipped that piece. Keep going!';
        _selectionHaptic();
      }
    } else {
      storyShakeCount.value = storyShakeCount.value + 1;
      feedbackIsSuccess.value = false;
      feedbackMessage.value =
          '"$option" does not reverse that word in context. Try another opposite!';
      _errorHaptic();
    }
  }

  String buildCompletedStoryText(PracticeExerciseItem ex) {
    final solved = solvedSlots.value;
    return ex.segments.map((s) {
      if (s.isSlot && s.slotId != null && solved.containsKey(s.slotId)) {
        return solved[s.slotId]!;
      }
      return s.text;
    }).join();
  }

  // ── Counter-Dialogue Actions ────────────────────────────────────────────

  bool get canCheckDialogue {
    final ex = currentExercise;
    if (ex == null || ex.isStoryReverser || isExerciseComplete.value) {
      return false;
    }
    return placedWords.value.every((w) => w != null && w.isNotEmpty);
  }

  void tapPoolWord(String word) {
    final ex = currentExercise;
    if (_isDisposed || ex == null || ex.isStoryReverser) return;
    if (isExerciseComplete.value) return;

    final current = List<String?>.from(placedWords.value);
    // Avoid duplicates if already placed in an unlocked slot.
    if (current.contains(word)) return;

    final emptyIdx = current.indexWhere((w) => w == null);
    if (emptyIdx == -1) return;

    current[emptyIdx] = word;
    placedWords.value = current;
    feedbackMessage.value = null;
    _selectionHaptic();
  }

  void clearDialogueSlot(int slotIndex) {
    if (_isDisposed || isExerciseComplete.value) return;
    if (lockedDialogueIndices.value.contains(slotIndex)) return;
    final current = List<String?>.from(placedWords.value);
    if (slotIndex < 0 || slotIndex >= current.length) return;
    current[slotIndex] = null;
    placedWords.value = current;
    feedbackMessage.value = null;
    _selectionHaptic();
  }

  void checkDialogueAnswer() {
    final ex = currentExercise;
    if (_isDisposed || ex == null || ex.isStoryReverser) return;
    if (!canCheckDialogue) return;

    final current = List<String?>.from(placedWords.value);
    final newLocked = Set<int>.from(lockedDialogueIndices.value);
    var hasMismatch = false;

    for (int i = 0; i < ex.correctSequence.length; i++) {
      final expected = ex.correctSequence[i].trim().toLowerCase();
      final actual = (current[i] ?? '').trim().toLowerCase();
      if (actual == expected) {
        newLocked.add(i);
      } else {
        current[i] = null;
        hasMismatch = true;
      }
    }

    lockedDialogueIndices.value = newLocked;
    placedWords.value = current;

    if (!hasMismatch) {
      isExerciseComplete.value = true;
      feedbackIsSuccess.value = true;
      feedbackMessage.value = ex.explanation.isNotEmpty
          ? ex.explanation
          : 'Spot-on opposite reply!';
      _successHaptic();
    } else {
      dialogueShakeCount.value = dialogueShakeCount.value + 1;
      feedbackIsSuccess.value = false;
      feedbackMessage.value = newLocked.isNotEmpty
          ? 'Correct slots stayed locked! Fix the remaining slot.'
          : 'Check the highlighted words above and pick their exact opposites.';
      _errorHaptic();
    }
  }

  /// Advances to the next Practice exercise, returning `false` when finished.
  bool advanceExercise() {
    if (_isDisposed) return false;
    if (currentIndex.value < exercises.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _initCurrentExerciseState();
      _selectionHaptic();
      return true;
    }
    return false;
  }

  void speak(String text) {
    if (text.trim().isEmpty) return;
    if (di.sl.isRegistered<TtsService>()) {
      di.sl<TtsService>().speak(text);
    }
  }

  void _selectionHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _successHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().success();
    }
  }

  void _errorHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().error();
    }
  }

  List<PracticeExerciseItem> _fallbackExercises() => const [
    PracticeExerciseItem(
      mechanic: 'storyReverser',
      storyTitle: 'Flip this 1★ dinner review into a 5★ review',
      segments: [
        StorySegment(text: 'The host seemed '),
        StorySegment(text: 'stingy', isSlot: true, slotId: 's1'),
        StorySegment(text: ' with bread, and seated us way over '),
        StorySegment(text: 'there', isSlot: true, slotId: 's2'),
        StorySegment(text: '.'),
      ],
      slotOptions: {
        's1': ['generous', 'frugal', 'careful'],
        's2': ['here', 'away', 'outside'],
      },
      correctAnswers: {'s1': 'generous', 's2': 'here'},
      hint:
          "Opposite of 'stingy' is 'generous'; opposite of 'there' is 'here'.",
      explanation:
          "'Generous' and 'here' flip the review from cold and distant to warm and close.",
    ),
  ];

  void dispose() {
    _isDisposed = true;
    isLoading.dispose();
    exercises.dispose();
    currentIndex.dispose();
    showHint.dispose();
    isExerciseComplete.dispose();
    feedbackMessage.dispose();
    feedbackIsSuccess.dispose();
    activeSlotId.dispose();
    solvedSlots.dispose();
    storyShakeCount.dispose();
    placedWords.dispose();
    lockedDialogueIndices.dispose();
    dialogueShakeCount.dispose();
  }
}
