import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Immutable representation of one pole in an antonym split-curtain scene.
@immutable
class LearnSideData {
  final String word;
  final String ipa;
  final String partOfSpeech;
  final String headline;
  final String sentence;
  final String outcome;

  const LearnSideData({
    required this.word,
    required this.ipa,
    required this.partOfSpeech,
    required this.headline,
    required this.sentence,
    required this.outcome,
  });

  factory LearnSideData.fromJson(Map<String, dynamic> json) => LearnSideData(
    word: (json['word'] as String? ?? '').trim(),
    ipa: (json['ipa'] as String? ?? '').trim(),
    partOfSpeech: (json['partOfSpeech'] as String? ?? '').trim(),
    headline: (json['headline'] as String? ?? '').trim(),
    sentence: (json['sentence'] as String? ?? '').trim(),
    outcome: (json['outcome'] as String? ?? '').trim(),
  );
}

/// Immutable Learn phase quest item powering the Split-Curtain Wipe Card.
@immutable
class AntonymLearnPair {
  final String id;
  final int level;
  final String cefr;
  final String topicEmoji;
  final String sceneContext;
  final LearnSideData leftSide;
  final LearnSideData rightSide;
  final String confusableWord;
  final String confusableNote;
  final String nativeTip;

  const AntonymLearnPair({
    required this.id,
    required this.level,
    required this.cefr,
    required this.topicEmoji,
    required this.sceneContext,
    required this.leftSide,
    required this.rightSide,
    required this.confusableWord,
    required this.confusableNote,
    required this.nativeTip,
  });

  factory AntonymLearnPair.fromJson(Map<String, dynamic> json) {
    final leftJson = json['leftSide'] as Map<String, dynamic>? ?? const {};
    final rightJson = json['rightSide'] as Map<String, dynamic>? ?? const {};
    return AntonymLearnPair(
      id: json['id'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr'] as String? ?? 'A2',
      topicEmoji: json['topicEmoji'] as String? ?? '🔄',
      sceneContext: json['sceneContext'] as String? ?? 'Real-Life Contrast',
      leftSide: LearnSideData.fromJson(leftJson),
      rightSide: LearnSideData.fromJson(rightJson),
      confusableWord: json['confusableWord'] as String? ?? '',
      confusableNote: json['confusableNote'] as String? ?? '',
      nativeTip: json['nativeTip'] as String? ?? '',
    );
  }
}

/// Controller managing Learn phase loading, curtain wipe position, trap peeks, and TTS.
class AntonymLearnController {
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
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawList = decoded['quests'] as List<dynamic>? ?? const [];
    final all = rawList
        .whereType<Map<String, dynamic>>()
        .map(AntonymLearnPair.fromJson)
        .where((p) => p.leftSide.word.isNotEmpty && p.rightSide.word.isNotEmpty)
        .toList();
    final matched = all.where((p) => p.level == targetLevel).toList();
    return matched.isNotEmpty ? matched : all;
  }

  /// Loads Learn pairs for [level] from local curriculum JSON with safe fallback.
  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    final batchIndex = ((level - 1) ~/ 10) + 1;
    final start = (batchIndex - 1) * 10 + 1;
    final end = batchIndex * 10;
    final path =
        'assets/curriculum/vocabulary/antonymSearch_learn_${start}_$end.json';

    try {
      final raw = await (bundle ?? rootBundle).loadString(path);
      final loaded = parseBatchForLevel(raw, level);
      if (_isDisposed) return;
      pairs.value = loaded.isNotEmpty ? loaded : _fallbackPairs(level);
    } catch (_) {
      if (_isDisposed) return;
      pairs.value = _fallbackPairs(level);
    } finally {
      if (!_isDisposed) {
        currentIndex.value = 0;
        _resetCardState();
        isLoading.value = false;
      }
    }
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
    _selectionHaptic();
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
    _selectionHaptic();
  }

  /// Advances to the next opposite pair, returning `false` when finished.
  bool nextPair() {
    if (_isDisposed) return false;
    if (currentIndex.value < pairs.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetCardState();
      _selectionHaptic();
      return true;
    }
    return false;
  }

  /// Steps back to the previous opposite pair.
  void previousPair() {
    if (_isDisposed) return;
    if (currentIndex.value > 0) {
      currentIndex.value = currentIndex.value - 1;
      _resetCardState();
      _selectionHaptic();
    }
  }

  /// Speaks [text] on demand using [TtsService] if registered.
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

  List<AntonymLearnPair> _fallbackPairs(int level) => [
    AntonymLearnPair(
      id: 'FALLBACK_LEARN_L${level}_1',
      level: level,
      cefr: 'A2',
      topicEmoji: '🎁',
      sceneContext: 'Splitting the Dinner Bill',
      leftSide: const LearnSideData(
        word: 'Generous',
        ipa: '/ˈdʒɛnərəs/',
        partOfSpeech: 'adjective',
        headline: 'Gives freely without keeping score',
        sentence: "Maya was generous enough to cover everyone's coffee.",
        outcome: 'Warm, welcoming, happy to share',
      ),
      rightSide: const LearnSideData(
        word: 'Stingy',
        ipa: '/ˈstɪndʒi/',
        partOfSpeech: 'adjective',
        headline: 'Unwilling to share or spend',
        sentence: 'Her neighbor was too stingy to leave even a small tip.',
        outcome: 'Tight-fisted, refuses to share',
      ),
      confusableWord: 'Frugal',
      confusableNote:
          "'Frugal' means smart with money (positive); 'stingy' means unwilling to share with others (negative).",
      nativeTip:
          "Opposite pairs often carry opposite social feelings: 'generous' praises, while 'stingy' criticizes.",
    ),
  ];

  void dispose() {
    _isDisposed = true;
    isLoading.dispose();
    pairs.dispose();
    currentIndex.dispose();
    curtainFraction.dispose();
    showConfusable.dispose();
    hasExploredOpposite.dispose();
  }
}
