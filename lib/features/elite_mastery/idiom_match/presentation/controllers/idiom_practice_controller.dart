import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// One situation-to-idiom match pair inside a Practice board.
@immutable
class IdiomPracticePair {
  final String situation;
  final String idiom;
  final String completedSentence;
  final String trapNote;

  const IdiomPracticePair({
    required this.situation,
    required this.idiom,
    required this.completedSentence,
    required this.trapNote,
  });

  factory IdiomPracticePair.fromJson(Map<String, dynamic> json) {
    return IdiomPracticePair(
      situation: json['situation']?.toString() ?? '',
      idiom: json['idiom']?.toString() ?? '',
      completedSentence: json['completedSentence']?.toString() ?? '',
      trapNote: json['trapNote']?.toString() ?? '',
    );
  }
}

/// Idiom chip entry in the Practice board bank (`pairIndex == -1` denotes decoy).
@immutable
class IdiomChoiceItem {
  final String idiom;
  final int pairIndex;

  const IdiomChoiceItem({required this.idiom, required this.pairIndex});
}

/// Domain model for one Practice board ("Connections Clear + Word Repair").
@immutable
class IdiomPracticeBoard {
  final String id;
  final int level;
  final String cefr;
  final String boardTitle;
  final List<IdiomPracticePair> pairs;
  final String decoyIdiom;
  final String decoyTrapNote;
  final List<String> repairSentenceWords;
  final int brokenWordIndex;
  final String fixedWord;
  final String repairExplanation;
  final String hint;

  const IdiomPracticeBoard({
    required this.id,
    required this.level,
    required this.cefr,
    required this.boardTitle,
    required this.pairs,
    required this.decoyIdiom,
    required this.decoyTrapNote,
    required this.repairSentenceWords,
    required this.brokenWordIndex,
    required this.fixedWord,
    required this.repairExplanation,
    required this.hint,
  });

  String get repairedSentence {
    if (repairSentenceWords.isEmpty) return fixedWord;
    final copy = List<String>.from(repairSentenceWords);
    final safeIdx = brokenWordIndex.clamp(0, copy.length - 1);
    copy[safeIdx] = fixedWord;
    return copy.join(' ');
  }

  factory IdiomPracticeBoard.fromJson(
    Map<String, dynamic> json, {
    required int fallbackLevel,
  }) {
    final lv = (json['level'] as num?)?.toInt() ?? fallbackLevel;
    final rawPairs = json['pairs'] as List<dynamic>? ?? const [];
    final pairs = rawPairs
        .whereType<Map>()
        .map((m) => IdiomPracticePair.fromJson(Map<String, dynamic>.from(m)))
        .where((p) => p.situation.isNotEmpty && p.idiom.isNotEmpty)
        .toList();

    final rawWords = json['repairSentenceWords'] as List<dynamic>? ?? const [];
    final words = rawWords
        .map((w) => w.toString())
        .where((w) => w.isNotEmpty)
        .toList();
    final safeWords = words.isNotEmpty ? words : const ['Idiom', 'phrase'];
    final rawIdx = (json['brokenWordIndex'] as num?)?.toInt() ?? 0;

    return IdiomPracticeBoard(
      id: json['id']?.toString() ?? 'ELT_IDIOMMATCH_L${lv}_PRACTICE',
      level: lv,
      cefr: (json['cefr']?.toString().trim().isNotEmpty ?? false)
          ? json['cefr'].toString().trim().toUpperCase()
          : PhasedQuest.getCefrForLevel(lv),
      boardTitle: json['boardTitle']?.toString() ?? 'Context Match Board',
      pairs: pairs,
      decoyIdiom: json['decoyIdiom']?.toString() ?? '',
      decoyTrapNote: json['decoyTrapNote']?.toString() ?? '',
      repairSentenceWords: safeWords,
      brokenWordIndex: rawIdx.clamp(0, safeWords.length - 1),
      fixedWord: json['fixedWord']?.toString() ?? '',
      repairExplanation: json['repairExplanation']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
    );
  }
}

/// Controller managing Connections Clear and Broken-Word Tap Repair state.
class IdiomPracticeController {
  static const double kTtsRate = 0.45;

  final int level;
  final Future<String> Function(String path)? assetLoader;
  final Random? random;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<IdiomPracticeBoard>> boards = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  final ValueNotifier<List<int>> situationOrder = ValueNotifier(const []);
  final ValueNotifier<List<IdiomChoiceItem>> idiomChoices = ValueNotifier(
    const [],
  );
  final ValueNotifier<int?> selectedSituationIdx = ValueNotifier(null);
  final ValueNotifier<int?> selectedChoiceIdx = ValueNotifier(null);
  final ValueNotifier<Set<int>> matchedPairIndices = ValueNotifier(const {});
  final ValueNotifier<String?> boardFeedback = ValueNotifier(null);
  final ValueNotifier<bool> lastFeedbackWasMatch = ValueNotifier(false);
  final ValueNotifier<int> boardShakeCount = ValueNotifier(0);
  final ValueNotifier<bool> showHint = ValueNotifier(false);

  final ValueNotifier<bool> isRepairSolved = ValueNotifier(false);
  final ValueNotifier<String?> repairFeedback = ValueNotifier(null);
  final ValueNotifier<int> repairShakeCount = ValueNotifier(0);

  bool _disposed = false;

  IdiomPracticeController({required this.level, this.assetLoader, this.random});

  IdiomPracticeBoard? get currentBoard {
    final list = boards.value;
    if (list.isEmpty) return null;
    return list[currentIndex.value.clamp(0, list.length - 1)];
  }

  bool get allPairsMatched {
    final b = currentBoard;
    if (b == null) return false;
    return matchedPairIndices.value.length >= b.pairs.length;
  }

  bool get isLastBoard {
    final list = boards.value;
    if (list.isEmpty) return true;
    return currentIndex.value >= list.length - 1;
  }

  bool get isActionEnabled => currentBoard != null && isRepairSolved.value;

  bool get isHintAvailable {
    final b = currentBoard;
    return b != null && b.hint.trim().isNotEmpty && !isRepairSolved.value;
  }

  String get actionLabel {
    final b = currentBoard;
    if (b == null) return 'Continue';
    if (!allPairsMatched) {
      return 'Match Pairs (${matchedPairIndices.value.length}/${b.pairs.length})';
    }
    if (!isRepairSolved.value) {
      return 'Tap the Broken Word';
    }
    return isLastBoard ? 'Start Mastery' : 'Next Board';
  }

  void preWarmTts() => ElitePhaseHelper.preWarmTts();

  void stopAudio() => ElitePhaseHelper.stopAudio();

  Future<void> load() async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final raw = await ElitePhaseHelper.loadQuests(
        gameType: 'idiomMatch',
        phase: 'practice',
        level: level,
        assetLoader: assetLoader,
      );
      if (_disposed) return;

      final parsed = raw
          .map((q) => IdiomPracticeBoard.fromJson(q, fallbackLevel: level))
          .where((b) => b.pairs.isNotEmpty)
          .toList();

      if (parsed.isEmpty) {
        errorMessage.value = 'No practice boards found for Level $level.';
      } else {
        boards.value = parsed;
        currentIndex.value = 0;
        _prepareBoard();
      }
    } catch (_) {
      if (!_disposed) {
        errorMessage.value =
            'Could not load Practice for Level $level. Please try again.';
      }
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void toggleHint() {
    if (!isHintAvailable) return;
    ElitePhaseHelper.playSelectionHaptic();
    showHint.value = !showHint.value;
  }

  void speakText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _disposed) return;
    ElitePhaseHelper.playAudio(trimmed, speed: kTtsRate);
  }

  void selectSituation(int pairIndex) {
    if (allPairsMatched) return;
    if (matchedPairIndices.value.contains(pairIndex)) return;
    ElitePhaseHelper.playSelectionHaptic();
    selectedSituationIdx.value = selectedSituationIdx.value == pairIndex
        ? null
        : pairIndex;
    _tryEvaluateSelection();
  }

  void selectIdiomChoice(int choiceIndex) {
    if (allPairsMatched) return;
    if (choiceIndex < 0 || choiceIndex >= idiomChoices.value.length) return;
    final choice = idiomChoices.value[choiceIndex];
    if (choice.pairIndex >= 0 &&
        matchedPairIndices.value.contains(choice.pairIndex)) {
      return;
    }
    ElitePhaseHelper.playSelectionHaptic();
    selectedChoiceIdx.value = selectedChoiceIdx.value == choiceIndex
        ? null
        : choiceIndex;
    _tryEvaluateSelection();
  }

  void _tryEvaluateSelection() {
    final sitIdx = selectedSituationIdx.value;
    final chIdx = selectedChoiceIdx.value;
    final board = currentBoard;
    if (sitIdx == null || chIdx == null || board == null) return;
    if (sitIdx < 0 || sitIdx >= board.pairs.length) return;
    if (chIdx < 0 || chIdx >= idiomChoices.value.length) return;

    final choice = idiomChoices.value[chIdx];
    final isMatch = choice.pairIndex == sitIdx;

    selectedSituationIdx.value = null;
    selectedChoiceIdx.value = null;

    if (isMatch) {
      final pair = board.pairs[sitIdx];
      matchedPairIndices.value = {...matchedPairIndices.value, sitIdx};
      lastFeedbackWasMatch.value = true;
      boardFeedback.value = pair.completedSentence;
      _triggerHaptic(success: true);
      speakText(pair.completedSentence);
    } else {
      lastFeedbackWasMatch.value = false;
      boardShakeCount.value = boardShakeCount.value + 1;
      boardFeedback.value = choice.pairIndex == -1
          ? (board.decoyTrapNote.isNotEmpty
                ? board.decoyTrapNote
                : 'Careful — "${choice.idiom}" is a decoy that fits a different context.')
          : board.pairs[sitIdx].trapNote;
      _triggerHaptic(success: false);
    }
  }

  void tapRepairWord(int wordIndex) {
    final board = currentBoard;
    if (board == null || !allPairsMatched || isRepairSolved.value) return;
    if (wordIndex < 0 || wordIndex >= board.repairSentenceWords.length) return;

    if (wordIndex == board.brokenWordIndex) {
      isRepairSolved.value = true;
      repairFeedback.value = board.repairExplanation;
      _triggerHaptic(success: true);
      speakText(board.repairedSentence);
    } else {
      repairShakeCount.value = repairShakeCount.value + 1;
      repairFeedback.value =
          'Not "${board.repairSentenceWords[wordIndex]}" — look for the word inside the idiom that sounds off.';
      _triggerHaptic(success: false);
    }
  }

  void advanceBoard({required VoidCallback onComplete}) {
    if (!isActionEnabled) return;
    stopAudio();
    ElitePhaseHelper.playSelectionHaptic();
    if (currentIndex.value < boards.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _prepareBoard();
    } else {
      onComplete();
    }
  }

  void _prepareBoard() {
    final board = currentBoard;
    if (board == null) return;
    final rng = random ?? Random(board.id.hashCode);

    final sOrder = List<int>.generate(board.pairs.length, (i) => i);
    if (sOrder.length > 1) {
      sOrder.shuffle(rng);
    }

    final choices = <IdiomChoiceItem>[
      for (int i = 0; i < board.pairs.length; i++)
        IdiomChoiceItem(idiom: board.pairs[i].idiom, pairIndex: i),
      if (board.decoyIdiom.trim().isNotEmpty)
        IdiomChoiceItem(idiom: board.decoyIdiom, pairIndex: -1),
    ];
    if (choices.length > 1) {
      choices.shuffle(rng);
    }

    situationOrder.value = sOrder;
    idiomChoices.value = choices;
    selectedSituationIdx.value = null;
    selectedChoiceIdx.value = null;
    matchedPairIndices.value = const {};
    boardFeedback.value = null;
    lastFeedbackWasMatch.value = false;
    showHint.value = false;
    isRepairSolved.value = false;
    repairFeedback.value = null;
  }

  void _triggerHaptic({required bool success}) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        if (success) {
          di.sl<HapticService>().success();
        } else {
          di.sl<HapticService>().error();
        }
      }
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    stopAudio();
    isLoading.dispose();
    errorMessage.dispose();
    boards.dispose();
    currentIndex.dispose();
    situationOrder.dispose();
    idiomChoices.dispose();
    selectedSituationIdx.dispose();
    selectedChoiceIdx.dispose();
    matchedPairIndices.dispose();
    boardFeedback.dispose();
    lastFeedbackWasMatch.dispose();
    boardShakeCount.dispose();
    showHint.dispose();
    isRepairSolved.dispose();
    repairFeedback.dispose();
    repairShakeCount.dispose();
  }
}
