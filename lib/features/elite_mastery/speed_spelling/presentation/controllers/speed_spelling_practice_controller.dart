import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Single spoken sound beat and its expected grapheme chunk in Practice.
@immutable
class SpeedSpellingSoundBeat {
  final String beatAudio;
  final String targetChunk;
  final String soundExample;
  final String note;

  const SpeedSpellingSoundBeat({
    required this.beatAudio,
    required this.targetChunk,
    this.soundExample = '',
    required this.note,
  });

  factory SpeedSpellingSoundBeat.fromJson(Map<String, dynamic> json) {
    return SpeedSpellingSoundBeat(
      beatAudio: (json['beatAudio'] ?? '').toString(),
      targetChunk: (json['targetChunk'] ?? '').toString(),
      soundExample: (json['soundExample'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
    );
  }
}

/// Typed representation of a Practice phase Sound-Beat Chunk Forge exercise.
@immutable
class SpeedSpellingPracticeItem {
  final String id;
  final int level;
  final String cefr;
  final String word;
  final String ipa;
  final String difficultyTier;
  final String spellingRule;
  final String contextSentence;
  final List<SpeedSpellingSoundBeat> soundBeats;
  final List<String> chunkPool;
  final String hint;
  final String confusableTrap;
  final String explanation;
  final String realLifeTip;

  const SpeedSpellingPracticeItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.word,
    required this.ipa,
    required this.difficultyTier,
    required this.spellingRule,
    required this.contextSentence,
    required this.soundBeats,
    required this.chunkPool,
    required this.hint,
    this.confusableTrap = '',
    required this.explanation,
    required this.realLifeTip,
  });

  /// Returns [contextSentence] with the `____` blank filled by [word].
  String get completedSentence => contextSentence.contains('____')
      ? contextSentence.replaceFirst('____', word)
      : word;

  factory SpeedSpellingPracticeItem.fromJson(
    Map<String, dynamic> json, {
    required int fallbackLevel,
  }) {
    final word = (json['word'] ?? '').toString().trim();
    final level = (json['level'] as num?)?.toInt() ?? fallbackLevel;
    final rawBeats = json['soundBeats'] as List<dynamic>?;
    final beats = rawBeats != null && rawBeats.isNotEmpty
        ? rawBeats
              .whereType<Map>()
              .map(
                (e) => SpeedSpellingSoundBeat.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .where((b) => b.targetChunk.isNotEmpty)
              .toList()
        : <SpeedSpellingSoundBeat>[
            for (final ch in word.split(''))
              SpeedSpellingSoundBeat(
                beatAudio: ch,
                targetChunk: ch,
                note: 'Letter $ch in $word',
              ),
          ];

    final rawPool = (json['chunkPool'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final pool = (rawPool != null && rawPool.isNotEmpty)
        ? rawPool
        : beats.map((b) => b.targetChunk).toList();

    final cefrRaw = (json['cefr'] ?? '').toString().trim();
    final cefr = cefrRaw.isNotEmpty
        ? cefrRaw.toUpperCase()
        : PhasedQuest.getCefrForLevel(level);

    return SpeedSpellingPracticeItem(
      id: (json['id'] ?? '').toString(),
      level: level,
      cefr: cefr,
      word: word,
      ipa: (json['ipa'] ?? '').toString(),
      difficultyTier: (json['difficultyTier'] ?? 'Common').toString(),
      spellingRule: (json['spellingRule'] ?? 'Spelling Pattern').toString(),
      contextSentence: (json['contextSentence'] ?? '').toString(),
      soundBeats: beats,
      chunkPool: pool,
      hint: (json['hint'] ?? '').toString(),
      confusableTrap: (json['confusableTrap'] ?? '').toString(),
      explanation: (json['explanation'] ?? '').toString(),
      realLifeTip: (json['realLifeTip'] ?? '').toString(),
    );
  }
}

/// Controller for the Speed Spelling Practice phase ("Sound-Beat Chunk Forge").
class SpeedSpellingPracticeController {
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);
  final ValueNotifier<List<SpeedSpellingPracticeItem>> items =
      ValueNotifier<List<SpeedSpellingPracticeItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);

  /// For each beat index `0..soundBeats.length - 1`, holds the selected index
  /// inside [SpeedSpellingPracticeItem.chunkPool], or `null` if unfilled.
  final ValueNotifier<List<int?>> placedPoolIndices = ValueNotifier<List<int?>>(
    const [],
  );
  final ValueNotifier<int> activeBeatIndex = ValueNotifier<int>(0);
  final ValueNotifier<Set<int>> lockedCorrectBeats = ValueNotifier<Set<int>>(
    const {},
  );
  final ValueNotifier<Set<int>> highlightedWrongBeats = ValueNotifier<Set<int>>(
    const {},
  );
  final ValueNotifier<bool> isVerifiedCorrect = ValueNotifier<bool>(false);
  final ValueNotifier<bool> showHint = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isSlowAudio = ValueNotifier<bool>(false);
  final ValueNotifier<int> shakeCount = ValueNotifier<int>(0);
  final ValueNotifier<String?> coachingNote = ValueNotifier<String?>(null);

  bool _disposed = false;

  SpeedSpellingPracticeItem? get currentItem {
    final list = items.value;
    if (list.isEmpty) return null;
    return list[currentIndex.value.clamp(0, list.length - 1)];
  }

  bool get isAllBeatsFilled {
    final placed = placedPoolIndices.value;
    return placed.isNotEmpty && placed.every((idx) => idx != null);
  }

  /// Loads Practice quests for [level] from bundled assets or [assetLoader].
  Future<void> loadCurriculum({
    required int level,
    Future<String> Function(String path)? assetLoader,
  }) async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final rawList = await ElitePhaseHelper.loadQuests(
        gameType: 'speedSpelling',
        phase: 'practice',
        level: level,
        assetLoader: assetLoader,
      );
      if (_disposed) return;

      final parsed = rawList
          .map(
            (e) => SpeedSpellingPracticeItem.fromJson(e, fallbackLevel: level),
          )
          .where((item) => item.word.isNotEmpty && item.soundBeats.isNotEmpty)
          .toList();

      if (parsed.isEmpty) {
        errorMessage.value =
            'We could not load the practice exercises for this level.';
        isLoading.value = false;
        return;
      }

      items.value = parsed;
      currentIndex.value = 0;
      _resetForItem(parsed.first);
      isLoading.value = false;
    } catch (_) {
      if (_disposed) return;
      errorMessage.value =
          'We could not load this level right now. Please try again.';
      isLoading.value = false;
    }
  }

  void _resetForItem(SpeedSpellingPracticeItem item) {
    placedPoolIndices.value = List<int?>.filled(item.soundBeats.length, null);
    activeBeatIndex.value = 0;
    lockedCorrectBeats.value = const {};
    highlightedWrongBeats.value = const {};
    isVerifiedCorrect.value = false;
    showHint.value = false;
    coachingNote.value = null;
  }

  /// Selects a beat slot to target for the next chunk or removes an unverified chunk.
  void tapBeatSlot(int beatIndex) {
    final item = currentItem;
    if (item == null || isVerifiedCorrect.value) return;
    if (beatIndex < 0 || beatIndex >= item.soundBeats.length) return;
    if (lockedCorrectBeats.value.contains(beatIndex)) return;

    _hapticSelection();
    final updated = List<int?>.from(placedPoolIndices.value);
    if (updated[beatIndex] != null) {
      updated[beatIndex] = null;
      placedPoolIndices.value = updated;
    }
    if (highlightedWrongBeats.value.contains(beatIndex)) {
      final nextWrong = Set<int>.from(highlightedWrongBeats.value)
        ..remove(beatIndex);
      highlightedWrongBeats.value = nextWrong;
    }
    activeBeatIndex.value = beatIndex;
  }

  /// Places chunk at [poolIndex] into the active (or next empty) sound beat.
  void tapPoolChunk(int poolIndex) {
    final item = currentItem;
    if (item == null || isVerifiedCorrect.value) return;
    if (poolIndex < 0 || poolIndex >= item.chunkPool.length) return;
    if (placedPoolIndices.value.contains(poolIndex)) return;

    final updated = List<int?>.from(placedPoolIndices.value);
    var targetSlot = activeBeatIndex.value.clamp(0, updated.length - 1);
    if (updated[targetSlot] != null ||
        lockedCorrectBeats.value.contains(targetSlot)) {
      targetSlot = updated.indexWhere((v) => v == null);
      if (targetSlot == -1) return;
    }

    _hapticLight();
    updated[targetSlot] = poolIndex;
    placedPoolIndices.value = updated;
    coachingNote.value = null;

    if (highlightedWrongBeats.value.contains(targetSlot)) {
      final nextWrong = Set<int>.from(highlightedWrongBeats.value)
        ..remove(targetSlot);
      highlightedWrongBeats.value = nextWrong;
    }

    final nextEmpty = updated.indexWhere((v) => v == null);
    if (nextEmpty != -1) {
      activeBeatIndex.value = nextEmpty;
    }
  }

  /// Checks all placed beats. Correct beats lock in; only wrong beats bounce
  /// back with beat-specific coaching.
  void checkAnswer() {
    final item = currentItem;
    if (item == null || isVerifiedCorrect.value || !isAllBeatsFilled) return;

    final placed = List<int?>.from(placedPoolIndices.value);
    final nextLocked = Set<int>.from(lockedCorrectBeats.value);
    final wrongSlots = <int>{};
    String? firstNote;

    for (var i = 0; i < item.soundBeats.length; i++) {
      final poolIdx = placed[i];
      final chosen = (poolIdx != null && poolIdx < item.chunkPool.length)
          ? item.chunkPool[poolIdx]
          : '';
      if (chosen == item.soundBeats[i].targetChunk) {
        nextLocked.add(i);
      } else {
        wrongSlots.add(i);
        placed[i] = null;
        firstNote ??= item.soundBeats[i].note;
      }
    }

    if (wrongSlots.isEmpty) {
      _hapticSuccess();
      lockedCorrectBeats.value = nextLocked;
      highlightedWrongBeats.value = const {};
      coachingNote.value = null;
      isVerifiedCorrect.value = true;
    } else {
      _hapticError();
      lockedCorrectBeats.value = nextLocked;
      highlightedWrongBeats.value = wrongSlots;
      placedPoolIndices.value = placed;
      activeBeatIndex.value = wrongSlots.first;
      coachingNote.value = firstNote?.isNotEmpty == true
          ? firstNote
          : 'Try a different piece in the highlighted spot.';
      shakeCount.value++;
    }
  }

  /// Toggles the on-demand hint banner.
  void toggleHint() {
    if (isVerifiedCorrect.value) return;
    _hapticSelection();
    showHint.value = !showHint.value;
  }

  /// Toggles normal (1.0x) vs slow (0.7x) audio playback and replays current word.
  void toggleAudioSpeed() {
    _haptic((h) => h.selection());
    isSlowAudio.value = !isSlowAudio.value;
    final item = currentItem;
    if (item != null) playAudio(item.word);
  }

  /// Speaks [text] safely via [PhaseTtsHelper] at the active playback speed.
  void playAudio(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _haptic((h) => h.light());
    PhaseTtsHelper.speak(trimmed, rate: isSlowAudio.value ? 0.34 : 0.46);
  }

  /// Advances to the next exercise or invokes [onFinished] on completion.
  void next(VoidCallback onFinished) {
    PhaseTtsHelper.stopAll();
    if (currentIndex.value < items.value.length - 1) {
      _haptic((h) => h.light());
      final nextIdx = currentIndex.value + 1;
      currentIndex.value = nextIdx;
      _resetForItem(items.value[nextIdx]);
      PhaseTtsHelper.preWarm();
    } else {
      _haptic((h) => h.success());
      onFinished();
    }
  }

  void _haptic(Future<void> Function(HapticService service) action) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        action(di.sl<HapticService>());
      }
    } catch (_) {}
  }

  void _hapticSelection() => _haptic((h) => h.selection());
  void _hapticLight() => _haptic((h) => h.light());
  void _hapticSuccess() => _haptic((h) => h.success());
  void _hapticError() => _haptic((h) => h.error());

  /// Releases all notifiers and stops pending TTS.
  void dispose() {
    _disposed = true;
    PhaseTtsHelper.stopAll();
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    placedPoolIndices.dispose();
    activeBeatIndex.dispose();
    lockedCorrectBeats.dispose();
    highlightedWrongBeats.dispose();
    isVerifiedCorrect.dispose();
    showHint.dispose();
    isSlowAudio.dispose();
    shakeCount.dispose();
    coachingNote.dispose();
  }
}
