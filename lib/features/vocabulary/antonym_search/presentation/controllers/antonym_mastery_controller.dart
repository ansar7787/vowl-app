import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Immutable representation of a matched opposite word pair with optional sense cue.
@immutable
class OppositePair {
  final String left;
  final String right;
  final String leftCue;
  final String rightCue;

  const OppositePair({
    required this.left,
    required this.right,
    this.leftCue = '',
    this.rightCue = '',
  });
}

/// Provides disambiguation sense tags for polysemous opposite pairs.
class AntonymContextCueHelper {
  static const Map<String, (String, String)> _pairCues = {
    'HEAVY|LIGHT': ('weight', 'weight'),
    'DARK|LIGHT': ('brightness', 'brightness'),
    'EASY|HARD': ('task', 'task'),
    'HARD|SOFT': ('texture', 'texture'),
    'FAIR|STORMY': ('weather', 'weather'),
    'FAIR|UNFAIR': ('rules', 'rules'),
    'DULL|SHARP': ('edge', 'edge'),
    'CLEAR|CONFUSING': ('meaning', 'meaning'),
    'COOL|WARM': ('temp', 'temp'),
    'COLD|HOT': ('temp', 'temp'),
  };

  /// Returns `(leftCue, rightCue)` when [left] / [right] is polysemous.
  static (String, String) cuesFor(String left, String right) {
    final l = left.trim().toUpperCase();
    final r = right.trim().toUpperCase();
    final sorted = [l, r]..sort();
    final key = '${sorted[0]}|${sorted[1]}';
    final entry = _pairCues[key];
    if (entry == null) return ('', '');
    return l == sorted[0] ? entry : (entry.$2, entry.$1);
  }
}

/// Controller driving the Mastery Speed Pair Board with O(1) lookup, SFX, TTS & Vault.
class AntonymMasteryController {
  final AntonymWeakPairVault _weakPairVault;

  AntonymMasteryController({AntonymWeakPairVault? weakPairVault})
    : _weakPairVault = weakPairVault ?? const AntonymWeakPairVault();

  final ValueNotifier<List<String>> boardWords = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<Map<String, String>> boardCues =
      ValueNotifier<Map<String, String>>(const {});
  final ValueNotifier<List<OppositePair>> solvedPairs =
      ValueNotifier<List<OppositePair>>(const []);
  final ValueNotifier<Set<String>> solvedWords = ValueNotifier<Set<String>>(
    const {},
  );
  final ValueNotifier<String?> selectedWord = ValueNotifier<String?>(null);
  final ValueNotifier<Set<String>> hintHighlightedWords =
      ValueNotifier<Set<String>>(const {});
  final ValueNotifier<Set<String>> matchFlashWords = ValueNotifier<Set<String>>(
    const {},
  );
  final ValueNotifier<Set<String>> mismatchFlashWords =
      ValueNotifier<Set<String>>(const {});
  final ValueNotifier<int> comboStreak = ValueNotifier<int>(0);
  final ValueNotifier<int> shakeCount = ValueNotifier<int>(0);
  final ValueNotifier<int> totalPairsCount = ValueNotifier<int>(0);
  final ValueNotifier<String?> statusBanner = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isTileVoiceEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<List<WeakOppositeEntry>> weakPairs =
      ValueNotifier<List<WeakOppositeEntry>>(const []);
  final ValueNotifier<Set<String>> reviewHighlightWords =
      ValueNotifier<Set<String>>(const {});

  final Map<String, String> _oppositeLookup = <String, String>{};
  List<OppositePair> _orderedPairs = const [];
  String? _loadedQuestKey;
  bool _boardLocked = false;
  bool _isDisposed = false;
  Timer? _flashTimer;
  final Random _random = Random();

  /// Builds canonical pair list from [quest] with defensive single-pair fallback.
  static List<OppositePair> extractPairs(VocabularyQuest quest) {
    final syns = quest.synonyms ?? const <String>[];
    final ants = quest.antonyms ?? const <String>[];
    final pairs = <OppositePair>[];
    final seen = <String>{};

    final len = min(syns.length, ants.length);
    for (int i = 0; i < len; i++) {
      final l = syns[i].trim().toUpperCase();
      final r = ants[i].trim().toUpperCase();
      if (l.isNotEmpty &&
          r.isNotEmpty &&
          l != r &&
          seen.add(l) &&
          seen.add(r)) {
        final cues = AntonymContextCueHelper.cuesFor(l, r);
        pairs.add(
          OppositePair(left: l, right: r, leftCue: cues.$1, rightCue: cues.$2),
        );
      }
    }

    if (pairs.isEmpty) {
      final w = (quest.word ?? '').trim().toUpperCase();
      final a = (quest.correctAnswer ?? '').trim().toUpperCase();
      if (w.isNotEmpty && a.isNotEmpty && w != a) {
        final cues = AntonymContextCueHelper.cuesFor(w, a);
        pairs.add(
          OppositePair(left: w, right: a, leftCue: cues.$1, rightCue: cues.$2),
        );
      }
    }
    return pairs;
  }

  /// Prepares the shuffled board for [quest] when a new quest or retry starts.
  void loadQuest(VocabularyQuest quest, {bool forceReset = false}) {
    final key = '${quest.id}_${quest.word ?? ''}';
    if (!forceReset && _loadedQuestKey == key && boardWords.value.isNotEmpty) {
      return;
    }
    _loadedQuestKey = key;
    _flashTimer?.cancel();
    _boardLocked = false;

    final pairs = extractPairs(quest);
    _orderedPairs = pairs;
    _oppositeLookup.clear();

    final words = <String>[];
    final cues = <String, String>{};
    for (final p in pairs) {
      _oppositeLookup[p.left] = p.right;
      _oppositeLookup[p.right] = p.left;
      words
        ..add(p.left)
        ..add(p.right);
      if (p.leftCue.isNotEmpty) cues[p.left] = p.leftCue;
      if (p.rightCue.isNotEmpty) cues[p.right] = p.rightCue;
    }

    if (words.length > 2) {
      words.shuffle(_random);
    }

    totalPairsCount.value = pairs.length;
    boardWords.value = words;
    boardCues.value = cues;
    solvedPairs.value = const [];
    solvedWords.value = const {};
    selectedWord.value = null;
    hintHighlightedWords.value = const {};
    matchFlashWords.value = const {};
    mismatchFlashWords.value = const {};
    statusBanner.value = null;
    unawaited(refreshWeakPairs());
  }

  /// Reloads the Mistake Vault and marks any overlapping board pairs for review.
  Future<void> refreshWeakPairs() async {
    final loaded = await _weakPairVault.loadWeakPairs();
    if (_isDisposed) return;
    weakPairs.value = loaded;
    final weakWords = <String>{};
    final boardSet = boardWords.value.toSet();
    for (final entry in loaded) {
      if (boardSet.contains(entry.left) && boardSet.contains(entry.right)) {
        weakWords
          ..add(entry.left)
          ..add(entry.right);
      }
    }
    reviewHighlightWords.value = weakWords;
  }

  /// Removes a reviewed entry directly from the Mistake Vault.
  Future<void> dismissWeakPair(String left, String right) async {
    final updated = await _weakPairVault.removePair(left, right);
    if (_isDisposed) return;
    weakPairs.value = updated;
    await refreshWeakPairs();
  }

  /// Toggles non-blocking tile pronunciation on tile selection.
  void toggleTileVoice() {
    if (_isDisposed) return;
    isTileVoiceEnabled.value = !isTileVoiceEnabled.value;
    _selectionHaptic();
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playClick();
    }
  }

  /// Resets session streak and cached quest key (used on Pause -> Restart).
  void resetSession() {
    _loadedQuestKey = null;
    _flashTimer?.cancel();
    _boardLocked = false;
    comboStreak.value = 0;
    selectedWord.value = null;
    solvedPairs.value = const [];
    solvedWords.value = const {};
    hintHighlightedWords.value = const {};
    matchFlashWords.value = const {};
    mismatchFlashWords.value = const {};
    statusBanner.value = null;
  }

  /// Evaluates a tile tap in O(1) time.
  void onTileTapped(
    String word, {
    required VoidCallback onBoardCleared,
    required void Function(String first, String second) onMismatch,
  }) {
    if (_isDisposed || _boardLocked) return;
    final normalized = word.trim().toUpperCase();
    if (solvedWords.value.contains(normalized)) return;

    final currentSelected = selectedWord.value;
    if (currentSelected == null) {
      selectedWord.value = normalized;
      statusBanner.value = null;
      _selectionHaptic();
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playClick();
      }
      if (isTileVoiceEnabled.value) {
        speak(normalized);
      }
      return;
    }

    if (currentSelected == normalized) {
      selectedWord.value = null;
      _selectionHaptic();
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playClick();
      }
      return;
    }

    final expectedOpposite = _oppositeLookup[currentSelected];
    if (expectedOpposite == normalized) {
      selectedWord.value = null;
      final canonical = _orderedPairs.firstWhere(
        (p) =>
            (p.left == currentSelected && p.right == normalized) ||
            (p.right == currentSelected && p.left == normalized),
        orElse: () => OppositePair(left: currentSelected, right: normalized),
      );

      final updatedSolved = Set<String>.from(solvedWords.value)
        ..add(currentSelected)
        ..add(normalized);
      solvedWords.value = updatedSolved;
      solvedPairs.value = [...solvedPairs.value, canonical];
      hintHighlightedWords.value = Set<String>.from(hintHighlightedWords.value)
        ..remove(currentSelected)
        ..remove(normalized);
      comboStreak.value = comboStreak.value + 1;
      statusBanner.value = null;

      unawaited(_syncClearedPairWithVault(canonical.left, canonical.right));

      matchFlashWords.value = {currentSelected, normalized};
      _flashTimer?.cancel();
      _flashTimer = Timer(const Duration(milliseconds: 160), () {
        if (!_isDisposed) {
          matchFlashWords.value = const {};
        }
      });

      _selectionHaptic();
      if (solvedPairs.value.length >= totalPairsCount.value &&
          totalPairsCount.value > 0) {
        _boardLocked = true;
        onBoardCleared();
      } else if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playCorrect(comboStep: comboStreak.value);
      }
    } else {
      selectedWord.value = null;
      comboStreak.value = 0;
      shakeCount.value = shakeCount.value + 1;
      statusBanner.value =
          '"$currentSelected" and "$normalized" are not opposites.';
      mismatchFlashWords.value = {currentSelected, normalized};
      _boardLocked = true;

      if (expectedOpposite != null) {
        unawaited(_recordMismatchInVault(currentSelected, expectedOpposite));
      }

      _flashTimer?.cancel();
      _flashTimer = Timer(const Duration(milliseconds: 220), () {
        if (!_isDisposed) {
          mismatchFlashWords.value = const {};
        }
      });

      onMismatch(currentSelected, normalized);
    }
  }

  Future<void> _syncClearedPairWithVault(String left, String right) async {
    final updated = await _weakPairVault.markPairMastered(left, right);
    if (!_isDisposed) {
      weakPairs.value = updated;
    }
  }

  Future<void> _recordMismatchInVault(String left, String right) async {
    final updated = await _weakPairVault.recordMissedPair(left, right);
    if (!_isDisposed) {
      weakPairs.value = updated;
    }
  }

  /// Locks board interactions after timer expiration.
  void lockOnTimeout() {
    _boardLocked = true;
    selectedWord.value = null;
  }

  /// Highlights the first unsolved opposite pair in amber when Hint is tapped.
  void activateHint() {
    if (_isDisposed || _boardLocked) return;
    final solved = solvedWords.value;
    for (final pair in _orderedPairs) {
      if (!solved.contains(pair.left) && !solved.contains(pair.right)) {
        hintHighlightedWords.value = {pair.left, pair.right};
        selectedWord.value = pair.left;
        statusBanner.value = 'Hint: Pair ${pair.left} with ${pair.right}!';
        _selectionHaptic();
        if (di.sl.isRegistered<SoundService>()) {
          di.sl<SoundService>().playHint();
        }
        return;
      }
    }
  }

  /// Speaks [text] on demand via [TtsService].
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

  void dispose() {
    _isDisposed = true;
    _flashTimer?.cancel();
    boardWords.dispose();
    boardCues.dispose();
    solvedPairs.dispose();
    solvedWords.dispose();
    selectedWord.dispose();
    hintHighlightedWords.dispose();
    matchFlashWords.dispose();
    mismatchFlashWords.dispose();
    comboStreak.dispose();
    shakeCount.dispose();
    totalPairsCount.dispose();
    statusBanner.dispose();
    isTileVoiceEnabled.dispose();
    weakPairs.dispose();
    reviewHighlightWords.dispose();
  }
}
