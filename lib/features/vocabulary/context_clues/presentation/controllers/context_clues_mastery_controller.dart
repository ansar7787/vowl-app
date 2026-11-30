import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_weak_vault.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Manages Letter Rack tile selection, duplicate-letter index tracking,
/// accepted synonyms, hint reveal, combo streak, and weak-word vault state.
class ContextCluesMasteryController {
  final ContextCluesWeakVault _vault;

  ContextCluesMasteryController({ContextCluesWeakVault? vault})
    : _vault = vault ?? const ContextCluesWeakVault();

  final ValueNotifier<List<String>> answerChars = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<List<String>> rackLetters = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<List<int?>> placedRackIndices = ValueNotifier<List<int?>>(
    const [],
  );
  final ValueNotifier<bool> hintIlluminated = ValueNotifier<bool>(false);
  final ValueNotifier<int> streakNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> shakeTick = ValueNotifier<int>(0);
  final ValueNotifier<List<WeakClueEntry>> weakEntries =
      ValueNotifier<List<WeakClueEntry>>(const []);
  final ValueNotifier<List<ClueTypeAccuracy>> clueStats =
      ValueNotifier<List<ClueTypeAccuracy>>(const []);

  String? _activeQuestId;
  Set<String> _acceptedAnswers = const {};
  bool _disposed = false;

  List<String> get acceptedAnswers => _acceptedAnswers.toList(growable: false);

  Future<void> loadVault() async {
    final loadedEntries = await _vault.loadWeakEntries();
    final loadedStats = await _vault.loadClueStats();
    if (_disposed) return;
    weakEntries.value = loadedEntries;
    clueStats.value = loadedStats;
  }

  Future<void> clearVault() async {
    await _vault.clearVault();
    if (_disposed) return;
    weakEntries.value = const [];
    clueStats.value = const [];
  }

  String get currentGuess {
    final rack = rackLetters.value;
    final buffer = StringBuffer();
    for (final rackIdx in placedRackIndices.value) {
      if (rackIdx != null && rackIdx >= 0 && rackIdx < rack.length) {
        buffer.write(rack[rackIdx]);
      }
    }
    return buffer.toString();
  }

  bool get isGuessComplete =>
      placedRackIndices.value.isNotEmpty &&
      placedRackIndices.value.every((idx) => idx != null);

  bool isRackIndexUsed(int rackIndex) =>
      placedRackIndices.value.contains(rackIndex);

  void syncQuest(VocabularyQuest quest) {
    if (_activeQuestId == quest.id && answerChars.value.isNotEmpty) return;
    _activeQuestId = quest.id;
    _buildRackForQuest(quest);
  }

  void _buildRackForQuest(VocabularyQuest quest) {
    final sanitized = _sanitizeAnswer(
      quest.correctAnswer ?? quest.definition ?? 'MEANING',
    );
    final chars = sanitized.split('');

    final decoys = <String>[];
    for (final raw in quest.wrongCollocations ?? const <String>[]) {
      final clean = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
      if (clean.isNotEmpty) decoys.add(clean[0]);
    }

    const fallbackPool = ['R', 'S', 'T', 'N', 'L', 'M', 'P', 'D', 'B', 'C'];
    final targetRackSize = max(10, chars.length + 2);
    for (final letter in fallbackPool) {
      if (chars.length + decoys.length >= targetRackSize) break;
      if (!chars.contains(letter) && !decoys.contains(letter)) {
        decoys.add(letter);
      }
    }
    for (final letter in fallbackPool) {
      if (chars.length + decoys.length >= targetRackSize) break;
      decoys.add(letter);
    }

    final rack = <String>[...chars, ...decoys].take(10).toList();
    // Ensure every required answer char exists in rack even if sanitized > 8
    rack.shuffle(Random(quest.id.hashCode ^ chars.length));

    answerChars.value = chars;
    rackLetters.value = rack;
    placedRackIndices.value = List<int?>.filled(chars.length, null);
    hintIlluminated.value = false;

    final accepted = <String>{sanitized};
    for (final syn in quest.synonyms ?? const <String>[]) {
      final cleanSyn = syn.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
      if (cleanSyn.length == sanitized.length && cleanSyn.isNotEmpty) {
        accepted.add(cleanSyn);
      }
    }
    _acceptedAnswers = accepted;
  }

  String _sanitizeAnswer(String raw) {
    final upper = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
    if (upper.isEmpty) return 'MEANING';
    if (upper.length > 8) return upper.substring(0, 8);
    return upper;
  }

  void tapRackTile(int rackIndex) {
    if (rackIndex < 0 || rackIndex >= rackLetters.value.length) return;
    if (isRackIndexUsed(rackIndex)) return;

    final slots = List<int?>.from(placedRackIndices.value);
    final emptyIdx = slots.indexOf(null);
    if (emptyIdx == -1) return;
    slots[emptyIdx] = rackIndex;
    placedRackIndices.value = slots;
  }

  void tapSlot(int slotIndex) {
    final slots = List<int?>.from(placedRackIndices.value);
    if (slotIndex < 0 || slotIndex >= slots.length) return;
    if (slots[slotIndex] == null) return;
    slots[slotIndex] = null;
    placedRackIndices.value = slots;
  }

  void backspace() {
    final slots = List<int?>.from(placedRackIndices.value);
    for (int i = slots.length - 1; i >= 0; i--) {
      if (slots[i] != null) {
        slots[i] = null;
        placedRackIndices.value = slots;
        return;
      }
    }
  }

  void clearSlots() {
    placedRackIndices.value = List<int?>.filled(answerChars.value.length, null);
  }

  void applyHintLockFirstLetter() {
    hintIlluminated.value = true;
    final chars = answerChars.value;
    final rack = rackLetters.value;
    if (chars.isEmpty || rack.isEmpty) return;

    final slots = List<int?>.from(placedRackIndices.value);
    if (slots[0] != null && rack[slots[0]!] == chars[0]) return;

    // Find an index of chars[0] in rack; if already used elsewhere, free it first
    final targetRackIdx = rack.indexOf(chars[0]);
    if (targetRackIdx == -1) return;
    final existingSlot = slots.indexOf(targetRackIdx);
    if (existingSlot != -1) {
      slots[existingSlot] = null;
    }
    slots[0] = targetRackIdx;
    placedRackIndices.value = slots;
  }

  bool evaluateGuess({VocabularyQuest? quest}) {
    if (!isGuessComplete) return false;
    final expected = answerChars.value.join();
    final matched =
        currentGuess == expected || _acceptedAnswers.contains(currentGuess);
    if (matched) {
      streakNotifier.value++;
    } else {
      streakNotifier.value = 0;
      shakeTick.value++;
    }
    if (quest != null) {
      unawaited(_recordAttempt(quest, isCorrect: matched));
    }
    return matched;
  }

  void recordTimeoutOrMistake({VocabularyQuest? quest}) {
    streakNotifier.value = 0;
    shakeTick.value++;
    if (quest != null) {
      unawaited(_recordAttempt(quest, isCorrect: false));
    }
  }

  Future<void> _recordAttempt(
    VocabularyQuest quest, {
    required bool isCorrect,
  }) async {
    await _vault.recordAttempt(
      word: quest.word ?? '',
      meaning: quest.definition ?? quest.correctAnswer ?? '',
      clueType: quest.clueType ?? 'Context',
      isCorrect: isCorrect,
    );
    await loadVault();
  }

  void resetForRetry() {
    clearSlots();
  }

  void resetForNewQuest(VocabularyQuest quest) {
    _activeQuestId = quest.id;
    _buildRackForQuest(quest);
  }

  void resetSession() {
    _activeQuestId = null;
    streakNotifier.value = 0;
    hintIlluminated.value = false;
    placedRackIndices.value = List<int?>.filled(answerChars.value.length, null);
  }

  void dispose() {
    _disposed = true;
    answerChars.dispose();
    rackLetters.dispose();
    placedRackIndices.dispose();
    hintIlluminated.dispose();
    streakNotifier.dispose();
    shakeTick.dispose();
    weakEntries.dispose();
    clueStats.dispose();
  }
}
