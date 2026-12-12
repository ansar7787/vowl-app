import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';

/// Outcome emitted when the player selects the second half on the Idiom Bridge.
enum LinkEvalOutcome { none, matched, mismatched }

/// Controller managing the Split-Half Bridge, shuffle mapping, streak, and
/// timer duration for the Idiom Match Mastery screen ("Idiom Link Rush").
class IdiomMasteryController {
  final Random? random;

  final ValueNotifier<List<String>> shuffledHalves = ValueNotifier(const []);
  final ValueNotifier<List<int>> originalIndices = ValueNotifier(const []);
  final ValueNotifier<int?> firstSlotShuffledIdx = ValueNotifier(null);
  final ValueNotifier<int?> secondSlotShuffledIdx = ValueNotifier(null);
  final ValueNotifier<bool> isStage1Locked = ValueNotifier(false);
  final ValueNotifier<int> comboStreak = ValueNotifier(0);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<int> durationSeconds = ValueNotifier(24);

  String? _loadedQuestKey;
  int _expectedLeftOriginalIdx = 0;
  int _expectedRightOriginalIdx = 1;
  bool _disposed = false;

  IdiomMasteryController({this.random});

  String? get firstSlotText {
    final idx = firstSlotShuffledIdx.value;
    if (idx == null || idx < 0 || idx >= shuffledHalves.value.length) {
      return null;
    }
    return shuffledHalves.value[idx];
  }

  String? get secondSlotText {
    final idx = secondSlotShuffledIdx.value;
    if (idx == null || idx < 0 || idx >= shuffledHalves.value.length) {
      return null;
    }
    return shuffledHalves.value[idx];
  }

  String get assembledIdiom {
    final a = firstSlotText ?? '';
    final b = secondSlotText ?? '';
    return '$a $b'.trim();
  }

  /// Prepares shuffled halves and timer duration for [quest].
  void loadQuest(EliteMasteryQuest quest, {bool forceReset = false}) {
    if (_disposed) return;
    final key = '${quest.id}_${quest.sentences?.join("|") ?? ""}';
    if (!forceReset &&
        _loadedQuestKey == key &&
        shuffledHalves.value.isNotEmpty) {
      return;
    }
    _loadedQuestKey = key;

    final rawHalves = _resolveHalves(quest);
    final rawOrder = quest.correctOrder;
    if (rawOrder != null &&
        rawOrder.length >= 2 &&
        rawOrder[0] >= 0 &&
        rawOrder[0] < rawHalves.length &&
        rawOrder[1] >= 0 &&
        rawOrder[1] < rawHalves.length &&
        rawOrder[0] != rawOrder[1]) {
      _expectedLeftOriginalIdx = rawOrder[0];
      _expectedRightOriginalIdx = rawOrder[1];
    } else {
      _expectedLeftOriginalIdx = 0;
      _expectedRightOriginalIdx = rawHalves.length > 1 ? 1 : 0;
    }

    final paired = List.generate(
      rawHalves.length,
      (i) => (text: rawHalves[i], origIdx: i),
    );
    if (paired.length > 1) {
      paired.shuffle(random ?? Random(quest.id.hashCode));
    }

    shuffledHalves.value = paired.map((e) => e.text).toList();
    originalIndices.value = paired.map((e) => e.origIdx).toList();
    firstSlotShuffledIdx.value = null;
    secondSlotShuffledIdx.value = null;
    isStage1Locked.value = false;

    final mult = (quest.speedMultiplier ?? 1.0).clamp(0.7, 1.8);
    durationSeconds.value = (24 / mult).round().clamp(14, 30);
  }

  List<String> _resolveHalves(EliteMasteryQuest quest) {
    final s = quest.sentences;
    if (s != null && s.length >= 2) {
      return s;
    }
    final phrase = (quest.idiom ?? quest.correctAnswer ?? 'break the ice')
        .trim();
    final words = phrase.split(RegExp(r'\s+'));
    if (words.length >= 2) {
      final mid = (words.length / 2).ceil();
      return [words.sublist(0, mid).join(' '), words.sublist(mid).join(' ')];
    }
    return [phrase, phrase];
  }

  /// Handles tapping a half tile in [shuffledIndex]. Returns evaluation outcome.
  LinkEvalOutcome tapHalfTile(int shuffledIndex) {
    if (_disposed || isStage1Locked.value) return LinkEvalOutcome.none;
    if (shuffledIndex < 0 || shuffledIndex >= shuffledHalves.value.length) {
      return LinkEvalOutcome.none;
    }

    if (firstSlotShuffledIdx.value == null) {
      firstSlotShuffledIdx.value = shuffledIndex;
      return LinkEvalOutcome.none;
    }

    if (firstSlotShuffledIdx.value == shuffledIndex) {
      firstSlotShuffledIdx.value = null;
      return LinkEvalOutcome.none;
    }

    secondSlotShuffledIdx.value = shuffledIndex;
    final orig1 = originalIndices.value[firstSlotShuffledIdx.value!];
    final orig2 = originalIndices.value[shuffledIndex];
    final expLeftPos = originalIndices.value.indexOf(_expectedLeftOriginalIdx);
    final expRightPos = originalIndices.value.indexOf(
      _expectedRightOriginalIdx,
    );
    final expectedLeftText =
        expLeftPos >= 0 && expLeftPos < shuffledHalves.value.length
        ? shuffledHalves.value[expLeftPos]
        : '';
    final expectedRightText =
        expRightPos >= 0 && expRightPos < shuffledHalves.value.length
        ? shuffledHalves.value[expRightPos]
        : '';
    final tappedCombined =
        '${shuffledHalves.value[firstSlotShuffledIdx.value!]} ${shuffledHalves.value[shuffledIndex]}'
            .trim()
            .toLowerCase();
    final expectedCombined = '$expectedLeftText $expectedRightText'
        .trim()
        .toLowerCase();

    final isMatch =
        (orig1 == _expectedLeftOriginalIdx &&
            orig2 == _expectedRightOriginalIdx) ||
        (expectedCombined.isNotEmpty && tappedCombined == expectedCombined);

    if (isMatch) {
      isStage1Locked.value = true;
      comboStreak.value = comboStreak.value + 1;
      return LinkEvalOutcome.matched;
    } else {
      comboStreak.value = 0;
      shakeCount.value = shakeCount.value + 1;
      return LinkEvalOutcome.mismatched;
    }
  }

  void clearSlotsForRetry() {
    if (_disposed) return;
    firstSlotShuffledIdx.value = null;
    secondSlotShuffledIdx.value = null;
    isStage1Locked.value = false;
  }

  void markTimeout() {
    if (_disposed) return;
    comboStreak.value = 0;
    shakeCount.value = shakeCount.value + 1;
  }

  void resetForNewQuestion() {
    _loadedQuestKey = null;
    clearSlotsForRetry();
  }

  void dispose() {
    _disposed = true;
    shuffledHalves.dispose();
    originalIndices.dispose();
    firstSlotShuffledIdx.dispose();
    secondSlotShuffledIdx.dispose();
    isStage1Locked.dispose();
    comboStreak.dispose();
    shakeCount.dispose();
    durationSeconds.dispose();
  }
}
