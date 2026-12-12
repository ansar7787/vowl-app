import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Immutable word-level breakdown inside an Idiom Match Learn item.
@immutable
class IdiomWordToken {
  final String word;
  final String role;
  final String note;

  const IdiomWordToken({
    required this.word,
    required this.role,
    required this.note,
  });

  factory IdiomWordToken.fromJson(Map<String, dynamic> json) {
    return IdiomWordToken(
      word: json['word']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Phrase Note',
      note: json['note']?.toString() ?? '',
    );
  }
}

/// Domain model for one Idiom Match Learn card ("Idiom X-Ray & Misuse Buster").
@immutable
class IdiomLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String idiom;
  final String registerTag;
  final String naturalQuote;
  final List<IdiomWordToken> wordBreakdown;
  final String realMeaning;
  final String literalTrap;
  final String wrongVariant;
  final String whyWrong;
  final String sayItTip;

  const IdiomLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.idiom,
    required this.registerTag,
    required this.naturalQuote,
    required this.wordBreakdown,
    required this.realMeaning,
    required this.literalTrap,
    required this.wrongVariant,
    required this.whyWrong,
    required this.sayItTip,
  });

  factory IdiomLearnItem.fromJson(
    Map<String, dynamic> json, {
    required int fallbackLevel,
  }) {
    final lv = (json['level'] as num?)?.toInt() ?? fallbackLevel;
    final idiom = json['idiom']?.toString().trim() ?? '';
    final rawTokens = json['wordBreakdown'] as List<dynamic>? ?? const [];
    final tokens = rawTokens
        .whereType<Map>()
        .map((m) => IdiomWordToken.fromJson(Map<String, dynamic>.from(m)))
        .where((t) => t.word.isNotEmpty)
        .toList();

    final fallbackTokens = tokens.isNotEmpty
        ? tokens
        : idiom
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .map(
                (w) => IdiomWordToken(
                  word: w,
                  role: 'Phrase Word',
                  note: json['realMeaning']?.toString() ?? '',
                ),
              )
              .toList();

    return IdiomLearnItem(
      id: json['id']?.toString() ?? 'ELT_IDIOMMATCH_L${lv}_LEARN',
      level: lv,
      cefr: (json['cefr']?.toString().trim().isNotEmpty ?? false)
          ? json['cefr'].toString().trim().toUpperCase()
          : PhasedQuest.getCefrForLevel(lv),
      idiom: idiom,
      registerTag: json['registerTag']?.toString() ?? 'Everyday English',
      naturalQuote: json['naturalQuote']?.toString() ?? idiom,
      wordBreakdown: fallbackTokens,
      realMeaning: json['realMeaning']?.toString() ?? '',
      literalTrap: json['literalTrap']?.toString() ?? '',
      wrongVariant: json['wrongVariant']?.toString() ?? '',
      whyWrong: json['whyWrong']?.toString() ?? '',
      sayItTip: json['sayItTip']?.toString() ?? '',
    );
  }
}

/// Controller managing state and interactions for Idiom Match Learn Phase.
class IdiomLearnController {
  static const double kNormalTtsRate = 0.45;
  static const double kSlowTtsRate = 0.30;

  final int level;
  final Future<String> Function(String path)? assetLoader;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<IdiomLearnItem>> items = ValueNotifier(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> revealedTokenIndices = ValueNotifier(const {});
  final ValueNotifier<int?> activeTokenIndex = ValueNotifier(null);
  final ValueNotifier<bool> isSlowSpeed = ValueNotifier(false);
  final ValueNotifier<bool> isPlayingAudio = ValueNotifier(false);
  final ValueNotifier<String?> activeAudioSource = ValueNotifier(null);
  final ValueNotifier<bool> misuseBusted = ValueNotifier(false);
  final ValueNotifier<String?> busterFeedback = ValueNotifier(null);
  final ValueNotifier<int> busterShakeCount = ValueNotifier(0);
  final ValueNotifier<bool> showActionNudge = ValueNotifier(false);

  Timer? _audioResetTimer;
  Timer? _nudgeResetTimer;
  bool _disposed = false;

  IdiomLearnController({required this.level, this.assetLoader});

  IdiomLearnItem? get currentItem {
    final list = items.value;
    if (list.isEmpty) return null;
    return list[currentIndex.value.clamp(0, list.length - 1)];
  }

  bool get canGoPrevious => currentIndex.value > 0;

  bool get isLastItem {
    final list = items.value;
    if (list.isEmpty) return true;
    return currentIndex.value >= list.length - 1;
  }

  /// Action unlocks once the user completes the 1-tap Misuse Buster on the card.
  bool get isActionEnabled => currentItem != null && misuseBusted.value;

  String get actionLabel => isLastItem ? 'Start Practice' : 'Next Idiom';

  void preWarmTts() => ElitePhaseHelper.preWarmTts();

  void stopAudio() {
    _audioResetTimer?.cancel();
    isPlayingAudio.value = false;
    activeAudioSource.value = null;
    ElitePhaseHelper.stopAudio();
  }

  Future<void> load() async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final rawQuests = await ElitePhaseHelper.loadQuests(
        gameType: 'idiomMatch',
        phase: 'learn',
        level: level,
        assetLoader: assetLoader,
      );
      if (_disposed) return;

      final parsed = rawQuests
          .map((q) => IdiomLearnItem.fromJson(q, fallbackLevel: level))
          .where((item) => item.idiom.isNotEmpty)
          .toList();

      if (parsed.isEmpty) {
        errorMessage.value = 'No idiom cards found for Level $level.';
      } else {
        items.value = parsed;
        currentIndex.value = 0;
        _resetCardState();
      }
    } catch (_) {
      if (!_disposed) {
        errorMessage.value =
            'Could not load idioms for Level $level. Please try again.';
      }
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void toggleSpeed() {
    isSlowSpeed.value = !isSlowSpeed.value;
    ElitePhaseHelper.playSelectionHaptic();
  }

  void speakText(String text, {String source = 'quote'}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _disposed) return;
    final rate = isSlowSpeed.value ? kSlowTtsRate : kNormalTtsRate;
    ElitePhaseHelper.playAudio(trimmed, speed: rate);
    isPlayingAudio.value = true;
    activeAudioSource.value = source;
    _audioResetTimer?.cancel();
    final estimatedMs = (trimmed.length * (isSlowSpeed.value ? 85 : 58)).clamp(
      900,
      4500,
    );
    _audioResetTimer = Timer(Duration(milliseconds: estimatedMs), () {
      if (!_disposed) {
        isPlayingAudio.value = false;
        activeAudioSource.value = null;
      }
    });
  }

  void tapWordToken(int index) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.wordBreakdown.length) {
      return;
    }
    ElitePhaseHelper.playSelectionHaptic();
    activeTokenIndex.value = index;
    if (!revealedTokenIndices.value.contains(index)) {
      revealedTokenIndices.value = {...revealedTokenIndices.value, index};
    }
    speakText(item.wordBreakdown[index].word, source: 'token');
  }

  void tapVariantOption({required bool isBrokenVariant}) {
    final item = currentItem;
    if (item == null || misuseBusted.value) return;

    if (isBrokenVariant) {
      misuseBusted.value = true;
      showActionNudge.value = false;
      busterFeedback.value = item.whyWrong;
      _triggerHaptic(success: true);
    } else {
      busterShakeCount.value = busterShakeCount.value + 1;
      busterFeedback.value =
          'That one is natural! Tap the awkward phrasing to bust the mistake.';
      _triggerHaptic(success: false);
    }
  }

  void triggerDisabledNudge() {
    if (misuseBusted.value) return;
    busterShakeCount.value = busterShakeCount.value + 1;
    showActionNudge.value = true;
    busterFeedback.value =
        'Spot and tap the broken phrasing below to unlock the next card.';
    _triggerHaptic(success: false);
    _nudgeResetTimer?.cancel();
    _nudgeResetTimer = Timer(const Duration(milliseconds: 900), () {
      if (!_disposed) showActionNudge.value = false;
    });
  }

  void nextItem({required VoidCallback onComplete}) {
    if (!isActionEnabled) {
      triggerDisabledNudge();
      return;
    }
    stopAudio();
    ElitePhaseHelper.playSelectionHaptic();
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetCardState();
    } else {
      onComplete();
    }
  }

  void previousItem() {
    if (!canGoPrevious) return;
    stopAudio();
    ElitePhaseHelper.playSelectionHaptic();
    currentIndex.value = currentIndex.value - 1;
    _resetCardState();
  }

  void _resetCardState() {
    final item = currentItem;
    revealedTokenIndices.value = item != null && item.wordBreakdown.isNotEmpty
        ? const {0}
        : const {};
    activeTokenIndex.value = item != null && item.wordBreakdown.isNotEmpty
        ? 0
        : null;
    misuseBusted.value = false;
    busterFeedback.value = null;
    showActionNudge.value = false;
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
    _audioResetTimer?.cancel();
    _nudgeResetTimer?.cancel();
    stopAudio();
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    revealedTokenIndices.dispose();
    activeTokenIndex.dispose();
    isSlowSpeed.dispose();
    isPlayingAudio.dispose();
    activeAudioSource.dispose();
    misuseBusted.dispose();
    busterFeedback.dispose();
    busterShakeCount.dispose();
    showActionNudge.dispose();
  }
}
