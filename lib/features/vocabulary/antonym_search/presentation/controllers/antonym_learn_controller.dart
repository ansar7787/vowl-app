import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_phase_data_source.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_models.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';

export 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_models.dart';

/// Controller managing Learn phase loading, curtain wipe position, SFX, and TTS.
class AntonymLearnController {
  final AntonymPhaseDataSource _dataSource;

  AntonymLearnController({AntonymPhaseDataSource? dataSource})
    : _dataSource = dataSource ?? const AssetAntonymPhaseDataSource();

  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<List<AntonymLearnPair>> pairs =
      ValueNotifier<List<AntonymLearnPair>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);

  /// 1.0 = Left (base word) full view; 0.0 = Right (opposite word) full view.
  final ValueNotifier<double> curtainFraction = ValueNotifier<double>(1.0);
  final ValueNotifier<bool> showConfusable = ValueNotifier<bool>(false);
  final ValueNotifier<bool> hasExploredOpposite = ValueNotifier<bool>(false);

  bool _isDisposed = false;

  /// Parses raw JSON batch string cleanly for both runtime and unit testing.
  static List<AntonymLearnPair> parseBatchForLevel(
    String rawJson,
    int targetLevel,
  ) => AssetAntonymPhaseDataSource.parseLearnBatch(rawJson, targetLevel);

  /// Loads Learn pairs for [level] via [_dataSource] with resilient fallback.
  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    final loaded = await _dataSource.loadLearnPairs(level, bundle: bundle);
    if (_isDisposed) return;
    pairs.value = loaded;
    currentIndex.value = 0;
    _resetCardState();
    isLoading.value = false;
  }

  void _resetCardState() {
    curtainFraction.value = 1.0;
    showConfusable.value = false;
    hasExploredOpposite.value = false;
  }

  /// Updates curtain wipe fraction during interactive drag.
  void updateCurtain(double fraction) {
    if (_isDisposed) return;
    final clamped = fraction.clamp(0.0, 1.0);
    curtainFraction.value = clamped;
    if (clamped <= 0.35) {
      hasExploredOpposite.value = true;
    }
  }

  /// Snaps curtain cleanly to full Left (`1.0`) or full Right (`0.0`).
  void snapCurtain({required bool showOpposite}) {
    if (_isDisposed) return;
    curtainFraction.value = showOpposite ? 0.0 : 1.0;
    if (showOpposite) {
      hasExploredOpposite.value = true;
    }
    _selectionFeedback();
  }

  /// Releases drag gesture and snaps to the nearest pole.
  void releaseCurtainDrag() {
    final showOpposite = curtainFraction.value < 0.5;
    snapCurtain(showOpposite: showOpposite);
  }

  /// Toggles the confusable-word nuance drawer.
  void toggleConfusable() {
    if (_isDisposed) return;
    showConfusable.value = !showConfusable.value;
    _selectionFeedback();
  }

  /// Advances to the next opposite pair, returning `false` when finished.
  bool nextPair() {
    if (_isDisposed) return false;
    AntonymTtsHelper.stopAll();
    if (currentIndex.value < pairs.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetCardState();
      _selectionFeedback();
      return true;
    }
    return false;
  }

  /// Steps back to the previous opposite pair.
  void previousPair() {
    if (_isDisposed) return;
    AntonymTtsHelper.stopAll();
    if (currentIndex.value > 0) {
      currentIndex.value = currentIndex.value - 1;
      _resetCardState();
      _selectionFeedback();
    }
  }

  /// Speaks [text] on demand using [AntonymTtsHelper].
  void speak(String text) {
    AntonymTtsHelper.speak(text);
  }

  void _selectionFeedback() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playClick();
    }
  }

  void dispose() {
    _isDisposed = true;
    AntonymTtsHelper.stopAll();
    isLoading.dispose();
    pairs.dispose();
    currentIndex.dispose();
    curtainFraction.dispose();
    showConfusable.dispose();
    hasExploredOpposite.dispose();
  }
}
