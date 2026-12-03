import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_models.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_models.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';

/// Contract for loading Antonym Search Learn and Practice phase data.
abstract class AntonymPhaseDataSource {
  Future<List<AntonymLearnPair>> loadLearnPairs(
    int level, {
    AssetBundle? bundle,
  });

  Future<List<PracticeExerciseItem>> loadPracticeExercises(
    int level, {
    AssetBundle? bundle,
  });
}

/// Asset-backed curriculum loader for Antonym Search Learn and Practice phases.
class AssetAntonymPhaseDataSource implements AntonymPhaseDataSource {
  const AssetAntonymPhaseDataSource();

  static List<AntonymLearnPair> _parseLearnDecoded(
    Map<String, dynamic> decoded,
    int targetLevel,
  ) {
    final rawList = decoded['quests'] as List<dynamic>? ?? const [];
    final all = rawList
        .whereType<Map<String, dynamic>>()
        .map(AntonymLearnPair.fromJson)
        .where((p) => p.leftSide.word.isNotEmpty && p.rightSide.word.isNotEmpty)
        .toList();
    final matched = all.where((p) => p.level == targetLevel).toList();
    return matched.isNotEmpty ? matched : all;
  }

  /// Parses raw Learn JSON batch string into level-matched [AntonymLearnPair]s.
  static List<AntonymLearnPair> parseLearnBatch(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return _parseLearnDecoded(decoded, targetLevel);
  }

  static List<PracticeExerciseItem> _parsePracticeDecoded(
    Map<String, dynamic> decoded,
    int targetLevel,
  ) {
    final quests = decoded['quests'] as List<dynamic>? ?? const [];
    final all = <PracticeExerciseItem>[];
    final matched = <PracticeExerciseItem>[];

    for (final q in quests.whereType<Map<String, dynamic>>()) {
      final lvl = (q['level'] as num?)?.toInt() ?? 1;
      final items = (q['exercises'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PracticeExerciseItem.fromJson)
          .toList();
      all.addAll(items);
      if (lvl == targetLevel) {
        matched.addAll(items);
      }
    }
    return matched.isNotEmpty ? matched : all;
  }

  /// Parses raw Practice JSON batch string into level-matched exercises.
  static List<PracticeExerciseItem> parsePracticeBatch(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return _parsePracticeDecoded(decoded, targetLevel);
  }

  @override
  Future<List<AntonymLearnPair>> loadLearnPairs(
    int level, {
    AssetBundle? bundle,
  }) async {
    try {
      final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
        gameType: 'antonymSearch',
        phase: 'learn',
        level: level,
        bundle: bundle,
      );
      final loaded = _parseLearnDecoded(
        decoded,
        VocabularyPhaseCurriculumLoader.clampLevel(level),
      );
      return loaded.isNotEmpty ? loaded : _fallbackLearnPairs(level);
    } catch (_) {
      return _fallbackLearnPairs(level);
    }
  }

  @override
  Future<List<PracticeExerciseItem>> loadPracticeExercises(
    int level, {
    AssetBundle? bundle,
  }) async {
    try {
      final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
        gameType: 'antonymSearch',
        phase: 'practice',
        level: level,
        bundle: bundle,
      );
      final loaded = _parsePracticeDecoded(
        decoded,
        VocabularyPhaseCurriculumLoader.clampLevel(level),
      );
      return loaded.isNotEmpty ? loaded : _fallbackPracticeExercises();
    } catch (_) {
      return _fallbackPracticeExercises();
    }
  }

  List<AntonymLearnPair> _fallbackLearnPairs(int level) => [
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
        sideEmoji: '🎁',
        headline: 'Gives freely without keeping score',
        sentence: "Maya was generous enough to cover everyone's coffee.",
        outcome: 'Warm, welcoming, happy to share',
      ),
      rightSide: const LearnSideData(
        word: 'Stingy',
        ipa: '/ˈstɪndʒi/',
        partOfSpeech: 'adjective',
        sideEmoji: '✊',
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

  List<PracticeExerciseItem> _fallbackPracticeExercises() => const [
    PracticeExerciseItem(
      mechanic: 'storyReverser',
      storyTitle: 'Flip this 1★ dinner review into a 5★ review',
      segments: [
        StorySegment(text: 'The host seemed '),
        StorySegment(text: 'stingy', isSlot: true, slotId: 's1'),
        StorySegment(text: ' with bread, and seated us way over '),
        StorySegment(text: 'there', isSlot: true, slotId: 's2'),
        StorySegment(text: '.'),
      ],
      slotOptions: {
        's1': ['generous', 'frugal', 'careful'],
        's2': ['here', 'away', 'outside'],
      },
      correctAnswers: {'s1': 'generous', 's2': 'here'},
      hint:
          "Opposite of 'stingy' is 'generous'; opposite of 'there' is 'here'.",
      explanation:
          "'Generous' and 'here' flip the review from cold and distant to warm and close.",
      distractorFeedback: {
        'frugal':
            "'Frugal' means careful with your own budget — only 'generous' means giving freely to others.",
        'careful':
            "'Careful' describes caution, not warm generosity toward guests.",
        'away':
            "'Away' still puts guests at a distance, matching 'there' instead of reversing it to 'here'.",
        'outside':
            "'Outside' changes location instead of bringing guests 'here' beside you.",
      },
    ),
  ];
}
