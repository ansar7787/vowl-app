import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';

typedef CollocationsLearnLoader =
    Future<List<CollocationLearnItem>> Function(int level);

/// Controller managing state and interactions for the Collocations Learn phase.
class CollocationsLearnController {
  final CollocationsLearnLoader? _loader;
  final AssetBundle? _bundle;
  final CollocationMistakeVault _mistakeVault;

  CollocationsLearnController({
    CollocationsLearnLoader? loader,
    AssetBundle? bundle,
    CollocationMistakeVault? mistakeVault,
  }) : _loader = loader,
       _bundle = bundle,
       _mistakeVault = mistakeVault ?? CollocationMistakeVault();

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<CollocationLearnItem>> items = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  final ValueNotifier<String?> testedWord = ValueNotifier(null);
  final ValueNotifier<int> naturalnessScore = ValueNotifier(0);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier(null);
  final ValueNotifier<bool?> lastTestNatural = ValueNotifier(null);
  final ValueNotifier<List<String>> alternativePairs = ValueNotifier(const []);
  final ValueNotifier<bool> isUnlocked = ValueNotifier(false);
  final ValueNotifier<Set<String>> testedWords = ValueNotifier(const {});
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> showLockedNudge = ValueNotifier(false);
  final ValueNotifier<String?> activeAudioLabel = ValueNotifier(null);
  final ValueNotifier<List<String>> trickyPairs = ValueNotifier(const []);
  final ValueNotifier<List<CollocationMistakeEntry>> trickyEntries =
      ValueNotifier(const []);
  final ValueNotifier<String?> weakPatternFamily = ValueNotifier(null);

  Timer? _nudgeTimer;
  Timer? _audioHighlightTimer;
  int _wrongTapsOnCurrentCard = 0;
  bool _disposed = false;

  CollocationLearnItem? get currentItem {
    final list = items.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  Future<void> load(int level) async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = _loader != null
          ? await _loader(level)
          : await CollocationsCurriculumLoader.loadLearnItems(
              level,
              bundle: _bundle,
            );
      if (_disposed) return;
      if (loaded.isEmpty) {
        errorMessage.value =
            'No collocation lessons are available for level $level yet.';
      } else {
        items.value = loaded;
        currentIndex.value = 0;
        _resetCardState();
        unawaited(_loadTrickyPairs());
      }
    } catch (_) {
      if (_disposed) return;
      errorMessage.value =
          'Could not load this collocation lesson. Please try again.';
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  Future<void> _loadTrickyPairs() async {
    final entries = await _mistakeVault.loadEntries();
    if (!_disposed) {
      trickyEntries.value = entries;
      trickyPairs.value = List<String>.unmodifiable(entries.map((e) => e.pair));
      weakPatternFamily.value = CollocationMistakeVault.topWeakFamily(entries);
    }
  }

  void testCandidate(CollocationNaturalnessTest candidate) {
    final item = currentItem;
    if (_disposed || item == null) return;

    testedWord.value = candidate.word;
    naturalnessScore.value = candidate.naturalnessScore.clamp(0, 100);
    feedbackMessage.value = candidate.feedback;
    lastTestNatural.value = candidate.isNatural;
    alternativePairs.value = candidate.isNatural
        ? const []
        : candidate.alternativePairs;
    showLockedNudge.value = false;
    testedWords.value = {...testedWords.value, candidate.word};

    if (candidate.isNatural) {
      isUnlocked.value = true;
      _triggerSuccessHaptic();
      speakText(item.textToSpeak.isNotEmpty ? item.textToSpeak : item.pair);
    } else {
      _wrongTapsOnCurrentCard++;
      if (_wrongTapsOnCurrentCard >= 2) {
        unawaited(
          _mistakeVault.recordDetailedMistake(
            pair: item.pair,
            wrongAttempt: candidate.word,
          ),
        );
      }
      shakeCount.value = shakeCount.value + 1;
      _triggerSelectionHaptic();
    }
  }

  void speakText(String text) {
    if (_disposed || text.trim().isEmpty) return;
    activeAudioLabel.value = text;
    _audioHighlightTimer?.cancel();
    _audioHighlightTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!_disposed) activeAudioLabel.value = null;
    });
    CollocationsTtsHelper.speak(text);
  }

  void triggerLockedNudge() {
    if (_disposed || isUnlocked.value) return;
    showLockedNudge.value = true;
    shakeCount.value = shakeCount.value + 1;
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(const Duration(seconds: 2), () {
      if (!_disposed) showLockedNudge.value = false;
    });
  }

  void nextOrComplete(VoidCallback onComplete) {
    if (_disposed || !isUnlocked.value) return;
    CollocationsTtsHelper.stopAll();
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetCardState();
    } else {
      onComplete();
    }
  }

  void previous() {
    if (_disposed || currentIndex.value <= 0) return;
    CollocationsTtsHelper.stopAll();
    currentIndex.value = currentIndex.value - 1;
    _resetCardState();
  }

  /// Dismisses a reviewed tricky pair from both UI state and local vault.
  Future<void> dismissTrickyPair(String pair) async {
    if (_disposed) return;
    final remaining = await _mistakeVault.clearEntry(pair);
    if (!_disposed) {
      trickyEntries.value = remaining;
      trickyPairs.value = List<String>.unmodifiable(
        remaining.map((e) => e.pair),
      );
      weakPatternFamily.value = CollocationMistakeVault.topWeakFamily(
        remaining,
      );
    }
  }

  void _resetCardState() {
    _nudgeTimer?.cancel();
    _audioHighlightTimer?.cancel();
    _wrongTapsOnCurrentCard = 0;
    testedWord.value = null;
    naturalnessScore.value = 0;
    feedbackMessage.value = null;
    lastTestNatural.value = null;
    alternativePairs.value = const [];
    isUnlocked.value = false;
    testedWords.value = const {};
    showLockedNudge.value = false;
    activeAudioLabel.value = null;
  }

  void _triggerSuccessHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().success();
      } catch (_) {}
    }
  }

  void _triggerSelectionHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }
  }

  void dispose() {
    _disposed = true;
    _nudgeTimer?.cancel();
    _audioHighlightTimer?.cancel();
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    testedWord.dispose();
    naturalnessScore.dispose();
    feedbackMessage.dispose();
    lastTestNatural.dispose();
    alternativePairs.dispose();
    isUnlocked.dispose();
    testedWords.dispose();
    shakeCount.dispose();
    showLockedNudge.dispose();
    activeAudioLabel.dispose();
    trickyPairs.dispose();
    trickyEntries.dispose();
    weakPatternFamily.dispose();
  }
}
