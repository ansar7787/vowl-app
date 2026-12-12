import 'package:flutter/foundation.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_keypad_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_stats_store.dart';

/// Controller managing Mastery Speed Spelling ("Reusable-Key Speed Pad").
///
/// Keys never disappear on tap, preventing double-letter giveaways (`miss`,
/// `bell`, `off`, `classes`) and enabling instant auto-evaluation on the final
/// letter without a Submit button.
class SpeedSpellingMasteryController {
  static const List<String> vowelKeys = ['a', 'e', 'i', 'o', 'u'];
  static const Set<String> _vowelSet = {'a', 'e', 'i', 'o', 'u'};

  final ValueNotifier<List<String>> slots = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<int> activeSlotIndex = ValueNotifier<int>(0);
  final ValueNotifier<Set<int>> lockedHintIndices = ValueNotifier<Set<int>>(
    const {},
  );
  final ValueNotifier<List<String>> consonantKeys = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<int> comboStreak = ValueNotifier<int>(0);
  final ValueNotifier<int> shakeCount = ValueNotifier<int>(0);
  final ValueNotifier<bool> showIpaClue = ValueNotifier<bool>(false);
  final ValueNotifier<String?> lastWrongGuess = ValueNotifier<String?>(null);
  final ValueNotifier<bool> lastSolveWasFast = ValueNotifier<bool>(false);
  final ValueNotifier<int?> bestTimeMs = ValueNotifier<int?>(null);
  final ValueNotifier<bool> isNewBestTime = ValueNotifier<bool>(false);

  final SpeedSpellingStatsStore _statsStore = SpeedSpellingStatsStore();
  String _targetWord = '';
  String? _configuredQuestKey;
  int _accumulatedElapsedMs = 0;
  bool _hintAppliedForCurrentQuest = false;
  bool _disposed = false;

  /// Builds IELTS/Spelling-Bee 3-part spoken cue (`word. sentence. word.`).
  static String buildSpellingBeeSpeech(EliteMasteryQuest quest) {
    final w = (quest.textToSpeak ?? quest.word ?? '').trim();
    final raw = (quest.usageContext ?? '').trim();
    final cut = raw.indexOf('(');
    final cleanSentence = (cut > 0 ? raw.substring(0, cut) : raw).trim();
    if (cleanSentence.isEmpty) return w;
    if (w.isEmpty) return cleanSentence;
    return '$w. $cleanSentence $w.';
  }

  String get targetWord => _targetWord;

  String get currentGuess => slots.value.join();

  bool get hasUnlockedInput {
    for (var i = 0; i < slots.value.length; i++) {
      if (!lockedHintIndices.value.contains(i) && slots.value[i].isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  /// Configures keypad, slots, and target word for [quest].
  /// Returns `true` if this represents a newly loaded/retried quest state.
  bool configureForQuest(EliteMasteryQuest quest, {bool forceReset = false}) {
    final word = (quest.word ?? quest.correctAnswer ?? '').trim().toLowerCase();
    final key = '${quest.id}|$word';
    if (!forceReset &&
        _configuredQuestKey == key &&
        slots.value.length == word.length) {
      return false;
    }
    _configuredQuestKey = key;
    _targetWord = word;
    _hintAppliedForCurrentQuest = false;
    showIpaClue.value = false;
    lastWrongGuess.value = null;
    lockedHintIndices.value = const {};
    slots.value = List<String>.filled(word.length, '');
    activeSlotIndex.value = 0;
    consonantKeys.value = buildSpeedSpellingConsonantKeys(word, quest.options);
    PhaseTtsHelper.preWarm();
    return true;
  }

  /// Clears session state so restarting a level from the pause menu starts fresh.
  void resetSession() {
    _configuredQuestKey = null;
    _accumulatedElapsedMs = 0;
    _hintAppliedForCurrentQuest = false;
    showIpaClue.value = false;
    lastWrongGuess.value = null;
    lastSolveWasFast.value = false;
    isNewBestTime.value = false;
    comboStreak.value = 0;
    lockedHintIndices.value = const {};
    slots.value = const [];
    activeSlotIndex.value = 0;
  }

  /// Loads cached personal-best clear time for [level].
  void loadBestTime(int level) {
    _statsStore.loadBestLevelTimeMs(level).then((ms) {
      if (!_disposed && ms != null) bestTimeMs.value = ms;
    });
  }

  /// Records elapsed time for a solved quest and updates trouble-word store.
  void onQuestSolved(
    EliteMasteryQuest quest,
    int elapsedMs, {
    bool isFast = false,
  }) {
    _accumulatedElapsedMs += elapsedMs.clamp(0, 120000);
    recordCorrect(isFast: isFast);
    final word = (quest.word ?? quest.correctAnswer ?? '').trim();
    if (word.isNotEmpty) {
      _statsStore.clearTroubleWord(word);
    }
  }

  /// Persists personal-best time when the full Mastery level completes.
  void finalizeLevelTime(int level) {
    if (_accumulatedElapsedMs <= 0) return;
    _statsStore.recordLevelClearTime(level, _accumulatedElapsedMs).then((res) {
      if (_disposed) return;
      bestTimeMs.value = res.bestMs;
      isNewBestTime.value = res.isNewRecord;
    });
  }

  /// Records a missed Mastery word for free spaced warm-up in Learn.
  void recordMissedQuest(EliteMasteryQuest quest) {
    recordWrong();
    final word = (quest.word ?? quest.correctAnswer ?? '').trim();
    if (word.isEmpty) return;
    _statsStore.recordTroubleWord(
      SpeedSpellingTroubleWord(
        word: word,
        ipa: quest.targetAccent ?? '',
        rule: quest.spellingRule ?? '',
        usageContext: quest.usageContext ?? '',
      ),
    );
  }

  /// Resets typed slots for the current quest (e.g. on retry after wrong answer).
  void resetSlotsForRetry() {
    _hintAppliedForCurrentQuest = false;
    showIpaClue.value = false;
    lockedHintIndices.value = const {};
    slots.value = List<String>.filled(_targetWord.length, '');
    activeSlotIndex.value = 0;
  }

  /// Toggles the optional IPA pronunciation cue for muted/noisy environments.
  void toggleIpaClue() {
    _haptic((h) => h.selection());
    showIpaClue.value = !showIpaClue.value;
  }

  /// Computes word-length and pace-scaled countdown (8s–20s).
  Duration durationForQuest(EliteMasteryQuest quest) {
    final word = (quest.word ?? quest.correctAnswer ?? '').trim();
    final charCount = word.length < 3 ? 3 : word.length;
    final multiplier = (quest.speedMultiplier ?? 1.0).clamp(0.8, 1.8);
    final baseMs = 5000 + (charCount * 1300);
    final millis = (baseMs / multiplier).round().clamp(8000, 20000);
    return Duration(milliseconds: millis);
  }

  /// Places [letter] into the active unlocked slot. Returns the completed guess
  /// string the instant every slot is filled (enabling zero-Submit auto-check).
  String? tapKey(String letter) {
    if (_targetWord.isEmpty || slots.value.isEmpty) return null;
    final ch = letter.trim().toLowerCase();
    if (ch.isEmpty) return null;

    final nextSlots = List<String>.from(slots.value);
    var targetIdx = activeSlotIndex.value.clamp(0, nextSlots.length - 1);
    if (lockedHintIndices.value.contains(targetIdx) ||
        nextSlots[targetIdx].isNotEmpty) {
      targetIdx = _firstAvailableIndex(nextSlots);
      if (targetIdx == -1) return null;
    }

    _hapticLight();
    nextSlots[targetIdx] = ch;
    slots.value = nextSlots;

    final nextOpen = _firstAvailableIndex(nextSlots, startAfter: targetIdx);
    if (nextOpen != -1) {
      activeSlotIndex.value = nextOpen;
      return null;
    }
    return nextSlots.join();
  }

  int _firstAvailableIndex(List<String> list, {int startAfter = -1}) {
    for (var i = startAfter + 1; i < list.length; i++) {
      if (!lockedHintIndices.value.contains(i) && list[i].isEmpty) {
        return i;
      }
    }
    for (var i = 0; i <= startAfter && i < list.length; i++) {
      if (!lockedHintIndices.value.contains(i) && list[i].isEmpty) {
        return i;
      }
    }
    return -1;
  }

  /// Tapping any unlocked slot clears it (if filled) and focuses it.
  void tapSlot(int index) {
    if (index < 0 || index >= slots.value.length) return;
    if (lockedHintIndices.value.contains(index)) return;
    _hapticSelection();
    final nextSlots = List<String>.from(slots.value);
    if (nextSlots[index].isNotEmpty) {
      nextSlots[index] = '';
      slots.value = nextSlots;
    }
    activeSlotIndex.value = index;
  }

  /// Deletes the last unlocked filled slot.
  void backspace() {
    if (slots.value.isEmpty) return;
    final nextSlots = List<String>.from(slots.value);
    final active = activeSlotIndex.value.clamp(0, nextSlots.length - 1);
    int? removeIdx;
    if (!lockedHintIndices.value.contains(active) &&
        nextSlots[active].isNotEmpty) {
      removeIdx = active;
    } else {
      for (var i = nextSlots.length - 1; i >= 0; i--) {
        if (!lockedHintIndices.value.contains(i) && nextSlots[i].isNotEmpty) {
          removeIdx = i;
          break;
        }
      }
    }
    if (removeIdx == null) return;
    _hapticSelection();
    nextSlots[removeIdx] = '';
    slots.value = nextSlots;
    activeSlotIndex.value = removeIdx;
  }

  /// Clears all unlocked slots while keeping gold hint-locked letters intact.
  void clear() {
    if (!hasUnlockedInput) return;
    _hapticSelection();
    final nextSlots = List<String>.from(slots.value);
    for (var i = 0; i < nextSlots.length; i++) {
      if (!lockedHintIndices.value.contains(i)) {
        nextSlots[i] = '';
      }
    }
    slots.value = nextSlots;
    final firstOpen = _firstAvailableIndex(nextSlots);
    if (firstOpen != -1) activeSlotIndex.value = firstOpen;
  }

  /// Locks 1 doubled/tricky/vowel letter in gold when hint is activated.
  /// Returns completed guess if locking that final slot finishes the word.
  String? applyHintReveal() {
    if (_hintAppliedForCurrentQuest || _targetWord.isEmpty) return null;
    _hintAppliedForCurrentQuest = true;

    final nextSlots = List<String>.from(slots.value);
    final revealIdx = _pickTrickySlotIndex(nextSlots);

    nextSlots[revealIdx] = _targetWord[revealIdx];
    lockedHintIndices.value = {...lockedHintIndices.value, revealIdx};
    slots.value = nextSlots;

    final nextOpen = _firstAvailableIndex(nextSlots);
    if (nextOpen != -1) {
      activeSlotIndex.value = nextOpen;
      return null;
    }
    return nextSlots.join();
  }

  int _pickTrickySlotIndex(List<String> nextSlots) {
    bool eligible(int i) =>
        i >= 0 &&
        i < _targetWord.length &&
        i < nextSlots.length &&
        nextSlots[i] != _targetWord[i] &&
        !lockedHintIndices.value.contains(i);

    for (var i = 1; i < _targetWord.length; i++) {
      if (_targetWord[i] == _targetWord[i - 1] && eligible(i)) return i;
    }
    for (var i = 1; i < _targetWord.length - 1; i++) {
      if (_vowelSet.contains(_targetWord[i]) && eligible(i)) return i;
    }
    final mid = _targetWord.length ~/ 2;
    if (eligible(mid)) return mid;
    for (var i = 0; i < _targetWord.length; i++) {
      if (eligible(i)) return i;
    }
    return 0;
  }

  /// Updates combo streak and speed flag on correct answer.
  void recordCorrect({bool isFast = false}) {
    comboStreak.value = comboStreak.value + 1;
    lastSolveWasFast.value = isFast;
  }

  /// Resets combo streak and triggers slot shake on wrong answer.
  void recordWrong() {
    comboStreak.value = 0;
    lastSolveWasFast.value = false;
    final guess = currentGuess;
    if (guess.isNotEmpty) lastWrongGuess.value = guess;
    shakeCount.value = shakeCount.value + 1;
  }

  /// Speaks [text] safely via [PhaseTtsHelper] (with active speaker cleanup).
  void speakWord(String text, {double rate = 0.48}) {
    if (_disposed) return;
    PhaseTtsHelper.speak(text, rate: rate);
  }

  void _haptic(Future<void> Function(HapticService service) action) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        action(di.sl<HapticService>());
      }
    } catch (_) {}
  }

  void _hapticLight() => _haptic((h) => h.light());
  void _hapticSelection() => _haptic((h) => h.selection());

  /// Releases all ValueNotifiers.
  void dispose() {
    _disposed = true;
    slots.dispose();
    activeSlotIndex.dispose();
    lockedHintIndices.dispose();
    consonantKeys.dispose();
    comboStreak.dispose();
    shakeCount.dispose();
    showIpaClue.dispose();
    lastWrongGuess.dispose();
    lastSolveWasFast.dispose();
    bestTimeMs.dispose();
    isNewBestTime.dispose();
  }
}
