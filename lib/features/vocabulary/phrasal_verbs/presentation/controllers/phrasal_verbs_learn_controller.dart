import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_data_source.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';

/// Modes available in the Learn-phase interactive split tester.
enum LearnSplitMode { nounSplit, nounTogether, pronoun }

/// Coordinates Learn-phase state (`ValueNotifier`s) for Action Timeline & Bridge.
class PhrasalVerbsLearnController {
  final PhrasalVerbsPhaseDataSource _dataSource;
  final PhrasalVerbsVaultStore _vaultStore;
  final Future<List<PhrasalLearnItem>> Function(int level)? _customLoader;
  final void Function(String text)? _customSpeak;

  PhrasalVerbsLearnController({
    PhrasalVerbsPhaseDataSource? dataSource,
    PhrasalVerbsVaultStore? vaultStore,
    Future<List<PhrasalLearnItem>> Function(int level)? customLoader,
    void Function(String text)? customSpeak,
  }) : _dataSource = dataSource ?? const AssetPhrasalVerbsPhaseDataSource(),
       _vaultStore = vaultStore ?? const PhrasalVerbsVaultStore(),
       _customLoader = customLoader,
       _customSpeak = customSpeak;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<PhrasalLearnItem>> items = ValueNotifier(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<int> selectedParticleIndex = ValueNotifier(0);
  final ValueNotifier<bool> showIdiomMode = ValueNotifier(false);
  final ValueNotifier<LearnSplitMode> splitMode = ValueNotifier(
    LearnSplitMode.nounSplit,
  );
  final ValueNotifier<bool> showPronounTrap = ValueNotifier(false);
  final ValueNotifier<List<TrickyVerbEntry>> trickyVerbs = ValueNotifier(
    const [],
  );

  Future<void> loadTrickyVault() async {
    trickyVerbs.value = await _vaultStore.loadEntries();
  }

  Future<void> dismissTrickyVerb(String phrase) async {
    trickyVerbs.value = await _vaultStore.markMastered(phrase);
    _triggerSelectionHaptic();
  }

  PhrasalLearnItem? get currentItem {
    final list = items.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  TimelineParticleOption? get activeParticle {
    final item = currentItem;
    if (item == null || item.timelineParticles.isEmpty) return null;
    final idx = selectedParticleIndex.value.clamp(
      0,
      item.timelineParticles.length - 1,
    );
    return item.timelineParticles[idx];
  }

  Future<void> load(int level) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = _customLoader != null
          ? await _customLoader(level)
          : await _dataSource.loadLearnItems(level);
      if (loaded.isEmpty) {
        errorMessage.value = 'No phrasal verbs available for level $level yet.';
      } else {
        items.value = loaded;
        currentIndex.value = 0;
        _resetCardViewState();
      }
    } catch (_) {
      errorMessage.value =
          'Could not load phrasal verbs for level $level. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  void selectParticle(int index, {bool speakPhrase = true}) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.timelineParticles.length) {
      return;
    }
    selectedParticleIndex.value = index;
    _triggerSelectionHaptic();
    if (speakPhrase) {
      speak(item.timelineParticles[index].textToSpeak);
    }
  }

  void toggleIdiomMode(bool idiom) {
    if (showIdiomMode.value == idiom) return;
    showIdiomMode.value = idiom;
    _triggerSelectionHaptic();
  }

  void setSplitMode(LearnSplitMode mode) {
    splitMode.value = mode;
    showPronounTrap.value = false;
    _triggerSelectionHaptic();
  }

  void togglePronounTrap() {
    showPronounTrap.value = !showPronounTrap.value;
    _triggerSelectionHaptic();
  }

  bool nextVerb() {
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetCardViewState();
      _triggerSelectionHaptic();
      return true;
    }
    return false;
  }

  void previousVerb() {
    if (currentIndex.value > 0) {
      currentIndex.value = currentIndex.value - 1;
      _resetCardViewState();
      _triggerSelectionHaptic();
    }
  }

  void speak(String text) {
    if (text.trim().isEmpty) return;
    if (_customSpeak != null) {
      _customSpeak(text);
      return;
    }
    if (di.sl.isRegistered<TtsService>()) {
      try {
        di.sl<TtsService>().speak(text);
      } catch (_) {}
    }
  }

  void _resetCardViewState() {
    final item = currentItem;
    int targetIdx = 0;
    if (item != null) {
      final found = item.timelineParticles.indexWhere((p) => p.isTarget);
      if (found >= 0) targetIdx = found;
    }
    selectedParticleIndex.value = targetIdx;
    showIdiomMode.value = false;
    splitMode.value = LearnSplitMode.nounSplit;
    showPronounTrap.value = false;
  }

  void _triggerSelectionHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }
  }

  void dispose() {
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    selectedParticleIndex.dispose();
    showIdiomMode.dispose();
    splitMode.dispose();
    showPronounTrap.dispose();
    trickyVerbs.dispose();
  }
}
