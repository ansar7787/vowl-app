import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_stats_store.dart';

/// Immutable grapheme-to-sound segment inside a Learn phase word.
@immutable
class SpeedSpellingPatternGroup {
  final String letters;
  final String sound;
  final bool highlight;
  final String note;

  const SpeedSpellingPatternGroup({
    required this.letters,
    required this.sound,
    required this.highlight,
    required this.note,
  });

  factory SpeedSpellingPatternGroup.fromJson(Map<String, dynamic> json) {
    return SpeedSpellingPatternGroup(
      letters: (json['letters'] ?? '').toString(),
      sound: (json['sound'] ?? '').toString(),
      highlight: json['highlight'] == true,
      note: (json['note'] ?? '').toString(),
    );
  }
}

/// Interactive memory-check prompt shown when the Learn shutter covers the word.
@immutable
class SpeedSpellingShutterPrompt {
  final String question;
  final String focusLetters;
  final List<String> choices;
  final String answer;

  const SpeedSpellingShutterPrompt({
    required this.question,
    required this.focusLetters,
    required this.choices,
    required this.answer,
  });

  factory SpeedSpellingShutterPrompt.fromJson(
    Map<String, dynamic> json, {
    required String fallbackWord,
  }) {
    final rawChoices = (json['choices'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final answer = (json['answer'] ?? '').toString();
    final choices = (rawChoices != null && rawChoices.isNotEmpty)
        ? rawChoices
        : <String>[if (answer.isNotEmpty) answer else fallbackWord];
    return SpeedSpellingShutterPrompt(
      question: (json['question'] ?? 'Recall the tricky spelling pattern.')
          .toString(),
      focusLetters: (json['focusLetters'] ?? fallbackWord).toString(),
      choices: choices,
      answer: answer.isNotEmpty ? answer : choices.first,
    );
  }
}

/// Common real-world misspelling contrast for the Learn phase.
@immutable
class SpeedSpellingTrapInfo {
  final String wrong;
  final String why;

  const SpeedSpellingTrapInfo({required this.wrong, required this.why});

  factory SpeedSpellingTrapInfo.fromJson(Map<String, dynamic> json) {
    return SpeedSpellingTrapInfo(
      wrong: (json['wrong'] ?? '').toString(),
      why: (json['why'] ?? '').toString(),
    );
  }
}

/// Typed representation of a single Learn phase entry for Speed Spelling.
@immutable
class SpeedSpellingLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String word;
  final String ipa;
  final String partOfSpeech;
  final List<String> syllables;
  final List<String> relatedWords;
  final String difficultyTier;
  final String spellingRule;
  final List<SpeedSpellingPatternGroup> patternGroups;
  final SpeedSpellingShutterPrompt shutterPrompt;
  final String realLifeContext;
  final SpeedSpellingTrapInfo commonTrap;
  final String memoryHook;

  const SpeedSpellingLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.word,
    required this.ipa,
    this.partOfSpeech = '',
    this.syllables = const [],
    this.relatedWords = const [],
    required this.difficultyTier,
    required this.spellingRule,
    required this.patternGroups,
    required this.shutterPrompt,
    required this.realLifeContext,
    required this.commonTrap,
    required this.memoryHook,
  });

  factory SpeedSpellingLearnItem.fromJson(
    Map<String, dynamic> json, {
    required int fallbackLevel,
  }) {
    final word = (json['word'] ?? json['targetWord'] ?? '').toString().trim();
    final level = (json['level'] as num?)?.toInt() ?? fallbackLevel;
    final rawGroups = json['patternGroups'] as List<dynamic>?;
    final groups = rawGroups != null && rawGroups.isNotEmpty
        ? rawGroups
              .whereType<Map>()
              .map(
                (e) => SpeedSpellingPatternGroup.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .where((g) => g.letters.isNotEmpty)
              .toList()
        : <SpeedSpellingPatternGroup>[
            SpeedSpellingPatternGroup(
              letters: word,
              sound: (json['ipa'] ?? '').toString(),
              highlight: true,
              note: (json['spellingRule'] ?? 'Core spelling unit').toString(),
            ),
          ];

    final rawShutter = json['shutterPrompt'] is Map
        ? Map<String, dynamic>.from(json['shutterPrompt'] as Map)
        : const <String, dynamic>{};
    final rawTrap = json['commonTrap'] is Map
        ? Map<String, dynamic>.from(json['commonTrap'] as Map)
        : const <String, dynamic>{};

    final cefrRaw = (json['cefr'] ?? '').toString().trim();
    final cefr = cefrRaw.isNotEmpty
        ? cefrRaw.toUpperCase()
        : PhasedQuest.getCefrForLevel(level);

    final rawSyllables = (json['syllables'] as List<dynamic>?)
        ?.map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final rawRelated = (json['relatedWords'] as List<dynamic>?)
        ?.map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return SpeedSpellingLearnItem(
      id: (json['id'] ?? '').toString(),
      level: level,
      cefr: cefr,
      word: word,
      ipa: (json['ipa'] ?? '').toString(),
      partOfSpeech: (json['partOfSpeech'] ?? '').toString(),
      syllables: rawSyllables ?? const [],
      relatedWords: rawRelated ?? const [],
      difficultyTier: (json['difficultyTier'] ?? 'Common').toString(),
      spellingRule: (json['spellingRule'] ?? 'Spelling Pattern').toString(),
      patternGroups: groups,
      shutterPrompt: SpeedSpellingShutterPrompt.fromJson(
        rawShutter,
        fallbackWord: word,
      ),
      realLifeContext: (json['realLifeContext'] ?? '').toString(),
      commonTrap: SpeedSpellingTrapInfo.fromJson(rawTrap),
      memoryHook: (json['memoryHook'] ?? '').toString(),
    );
  }
}

/// Controller for the Speed Spelling Learn phase ("Look-Cover-Flash Memory Shutter").
///
/// Manages curriculum loading, pattern-group spotlighting, audio rate toggle,
/// sliding memory-shutter recall checks, and safe resource disposal.
class SpeedSpellingLearnController {
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);
  final ValueNotifier<List<SpeedSpellingLearnItem>> items =
      ValueNotifier<List<SpeedSpellingLearnItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<int?> activeGroupIndex = ValueNotifier<int?>(null);
  final ValueNotifier<bool> isShutterClosed = ValueNotifier<bool>(false);
  final ValueNotifier<String?> selectedShutterChoice = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<bool?> isShutterCorrect = ValueNotifier<bool?>(null);
  final ValueNotifier<int> shutterShakeCount = ValueNotifier<int>(0);
  final ValueNotifier<bool> isSlowAudio = ValueNotifier<bool>(false);
  final ValueNotifier<Set<String>> recalledIds = ValueNotifier<Set<String>>(
    const {},
  );
  final ValueNotifier<List<SpeedSpellingTroubleWord>> troubleWords =
      ValueNotifier<List<SpeedSpellingTroubleWord>>(const []);

  final SpeedSpellingStatsStore _statsStore = SpeedSpellingStatsStore();
  bool _disposed = false;

  SpeedSpellingLearnItem? get currentItem {
    final list = items.value;
    if (list.isEmpty) return null;
    return list[currentIndex.value.clamp(0, list.length - 1)];
  }

  /// Loads Learn-phase quests for [level] from bundled assets or [assetLoader].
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
        phase: 'learn',
        level: level,
        assetLoader: assetLoader,
      );
      if (_disposed) return;

      final parsed = rawList
          .map((e) => SpeedSpellingLearnItem.fromJson(e, fallbackLevel: level))
          .where((item) => item.word.isNotEmpty)
          .toList();

      if (parsed.isEmpty) {
        errorMessage.value =
            'We could not load the spelling cards for this level. Please try again.';
        isLoading.value = false;
        return;
      }

      items.value = parsed;
      currentIndex.value = 0;
      _resetPerWordState(parsed.first);
      isLoading.value = false;
      _statsStore.loadTroubleWords().then((saved) {
        if (!_disposed) troubleWords.value = saved;
      });
    } catch (_) {
      if (_disposed) return;
      errorMessage.value =
          'We could not load this level right now. Please try again.';
      isLoading.value = false;
    }
  }

  void _resetPerWordState(SpeedSpellingLearnItem item) {
    final highlightIdx = item.patternGroups.indexWhere((g) => g.highlight);
    activeGroupIndex.value = highlightIdx >= 0 ? highlightIdx : 0;
    isShutterClosed.value = false;
    selectedShutterChoice.value = null;
    isShutterCorrect.value = null;
  }

  /// Highlights a grapheme group and pronounces the word or chunk.
  void selectPatternGroup(int index) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.patternGroups.length) return;
    _haptic((h) => h.selection);
    activeGroupIndex.value = index;
    playWordAudio(item.word);
  }

  /// Toggles normal (1.0x) vs slow (0.7x) speech playback and replays the word.
  void toggleAudioSpeed() {
    _haptic((h) => h.selection);
    isSlowAudio.value = !isSlowAudio.value;
    final item = currentItem;
    if (item != null) {
      playWordAudio(item.word);
    }
  }

  /// Pronounces [text] via [PhaseTtsHelper] safely at the active speed.
  void playWordAudio(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _haptic((h) => h.light);
    PhaseTtsHelper.speak(trimmed, rate: isSlowAudio.value ? 0.35 : 0.5);
  }

  /// Opens or closes the Look-Cover-Flash memory shutter.
  void toggleShutter() {
    _haptic((h) => h.selection);
    final nextClosed = !isShutterClosed.value;
    isShutterClosed.value = nextClosed;
    if (nextClosed && isShutterCorrect.value != true) {
      selectedShutterChoice.value = null;
      isShutterCorrect.value = null;
    }
  }

  /// Evaluates a zero-stress memory recall answer while the shutter is closed.
  void answerShutterPrompt(String choice) {
    final item = currentItem;
    if (item == null || isShutterCorrect.value == true) return;
    selectedShutterChoice.value = choice;

    if (choice == item.shutterPrompt.answer) {
      _haptic((h) => h.success);
      isShutterCorrect.value = true;
      isShutterClosed.value = false;
      recalledIds.value = {...recalledIds.value, item.id};
    } else {
      _haptic((h) => h.light);
      isShutterCorrect.value = false;
      shutterShakeCount.value++;
    }
  }

  /// Advances to the next word, or triggers [onFinished] on the final word.
  void next(VoidCallback onFinished) {
    PhaseTtsHelper.stopAll();
    if (currentIndex.value < items.value.length - 1) {
      _haptic((h) => h.light);
      final nextIdx = currentIndex.value + 1;
      currentIndex.value = nextIdx;
      _resetPerWordState(items.value[nextIdx]);
      PhaseTtsHelper.preWarm();
    } else {
      _haptic((h) => h.success);
      onFinished();
    }
  }

  /// Moves back to the previous word in the Learn deck.
  void previous() {
    if (currentIndex.value <= 0) return;
    PhaseTtsHelper.stopAll();
    _haptic((h) => h.selection);
    final prevIdx = currentIndex.value - 1;
    currentIndex.value = prevIdx;
    _resetPerWordState(items.value[prevIdx]);
    PhaseTtsHelper.preWarm();
  }

  void _haptic(VoidCallback Function(HapticService) trigger) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        trigger(di.sl<HapticService>())();
      }
    } catch (_) {}
  }

  /// Releases all notifiers and stops pending TTS playback.
  void dispose() {
    _disposed = true;
    PhaseTtsHelper.stopAll();
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    activeGroupIndex.dispose();
    isShutterClosed.dispose();
    selectedShutterChoice.dispose();
    isShutterCorrect.dispose();
    shutterShakeCount.dispose();
    isSlowAudio.dispose();
    recalledIds.dispose();
    troubleWords.dispose();
  }
}
