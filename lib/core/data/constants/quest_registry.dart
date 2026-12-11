import 'package:flutter/foundation.dart';
import 'package:vowl/core/error/exceptions.dart';

/// Registry mapping game types to curriculum skill categories and asset paths.
///
/// This class is abstract to prevent instantiation and subclassing.
@immutable
abstract class QuestRegistry {
  // Private constructor to prevent instantiation.
  const QuestRegistry._();

  /// Maps each gameType to its corresponding category (skill) folder in `assets/curriculum`.
  ///
  /// Lookups operate in constant O(1) time complexity.
  static const Map<String, String> gameToCategory = {
    // Accent
    'consonantClarity': 'accent',
    'dialectDrill': 'accent',
    'intonationMimic': 'accent',
    'minimalPairs': 'accent',
    'pitchPatternMatch': 'accent',
    'shadowingChallenge': 'accent',
    'speedVariance': 'accent',
    'syllableStress': 'accent',
    'vowelDistinction': 'accent',
    'wordLinking': 'accent',
    'pitchModulation': 'accent',
    'connectedSpeech': 'accent',

    // Grammar
    'articleInsertion': 'grammar',
    'clauseConnector': 'grammar',
    'grammarQuest': 'grammar',
    'modifierPlacement': 'grammar',
    'partsOfSpeech': 'grammar',
    'questionFormatter': 'grammar',
    'sentenceCorrection': 'grammar',
    'subjectVerbAgreement': 'grammar',
    'tenseMastery': 'grammar',
    'voiceSwap': 'grammar',
    'wordReorder': 'grammar',
    'modalsSelection': 'grammar',
    'prepositionChoice': 'grammar',
    'pronounResolution': 'grammar',
    'punctuationMastery': 'grammar',
    'relativeClauses': 'grammar',
    'conditionals': 'grammar',
    'conjunctions': 'grammar',
    'directIndirectSpeech': 'grammar',

    // Listening
    'ambientId': 'listening',
    'audioFillBlanks': 'listening',
    'audioMultipleChoice': 'listening',
    'audioSentenceOrder': 'listening',
    'audioTrueFalse': 'listening',
    'detailSpotlight': 'listening',
    'emotionRecognition': 'listening',
    'fastSpeechDecoder': 'listening',
    'listeningInference': 'listening',
    'soundImageMatch': 'listening',

    // Reading
    'findWordMeaning': 'reading',
    'guessTitle': 'reading',
    'paragraphSummary': 'reading',
    'readAndAnswer': 'reading',
    'readAndMatch': 'reading',
    'readingConclusion': 'reading',
    'readingInference': 'reading',
    'readingSpeedCheck': 'reading',
    'sentenceOrderReading': 'reading',
    'trueFalseReading': 'reading',
    'skimmingScanning': 'reading',
    'clozeTest': 'reading',

    // Roleplay
    'branchingDialogue': 'roleplay',
    'conflictResolver': 'roleplay',
    'elevatorPitch': 'roleplay',
    'emergencyHub': 'roleplay',
    'gourmetOrder': 'roleplay',
    'jobInterview': 'roleplay',
    'medicalConsult': 'roleplay',
    'situationalResponse': 'roleplay',
    'socialSpark': 'roleplay',
    'travelDesk': 'roleplay',

    // Speaking
    'dailyExpression': 'speaking',
    'dialogueRoleplay': 'speaking',
    'pronunciationFocus': 'speaking',
    'repeatSentence': 'speaking',
    'sceneDescriptionSpeaking': 'speaking',
    'situationSpeaking': 'speaking',
    'speakMissingWord': 'speaking',
    'speakOpposite': 'speaking',
    'speakSynonym': 'speaking',
    'yesNoSpeaking': 'speaking',

    // Vocabulary
    'academicWord': 'vocabulary',
    'antonymSearch': 'vocabulary',
    'contextClues': 'vocabulary',
    'flashcards': 'vocabulary',
    'idioms': 'vocabulary',
    'phrasalVerbs': 'vocabulary',
    'prefixSuffix': 'vocabulary',
    'synonymSearch': 'vocabulary',
    'topicVocab': 'vocabulary',
    'wordFormation': 'vocabulary',
    'contextualUsage': 'vocabulary',
    'collocations': 'vocabulary',

    // Writing
    'completeSentence': 'writing',
    'correctionWriting': 'writing',
    'dailyJournal': 'writing',
    'describeSituationWriting': 'writing',
    'essayDrafting': 'writing',
    'fixTheSentence': 'writing',
    'opinionWriting': 'writing',
    'sentenceBuilder': 'writing',
    'shortAnswerWriting': 'writing',
    'summarizeStoryWriting': 'writing',
    'writingEmail': 'writing',

    // Elite Mastery
    'storyBuilder': 'elite_mastery',
    'idiomMatch': 'elite_mastery',
    'speedSpelling': 'elite_mastery',
    'accentShadowing': 'elite_mastery',
  };

  /// Skill categories whose 3-phase Learn -> Practice -> Mastery loop is live.
  ///
  /// Single source of truth used by [getAssetPath], map navigation, briefing
  /// badges, exit confirmations, and route guards. Add a category here as it ships.
  static const Set<String> phasedCategories = {
    'vocabulary',
    'elite_mastery',
  };

  static final Map<String, String> _lowercaseGameToCategory = {
    for (final entry in gameToCategory.entries)
      entry.key.toLowerCase(): entry.value,
  };

  /// Whether [category] uses the 3-phase Learn -> Practice -> Mastery architecture.
  static bool isPhasedCategory(String category) =>
      phasedCategories.contains(category.toLowerCase());

  /// Whether [gameType] (case-insensitive) belongs to an active phased category.
  static bool isPhasedGame(String gameType) {
    final category =
        gameToCategory[gameType] ??
        _lowercaseGameToCategory[gameType.toLowerCase()];
    return category != null && phasedCategories.contains(category);
  }

  /// Gets the full local bundle asset path for a specific game and level batch.
  ///
  /// Batch size is 10 levels (30 questions) per file.
  /// Uses a constant O(1) mathematical index mapping to locate boundaries instantly.
  /// Optional [phase] specifies 'learn', 'practice', or 'mastery'. If null,
  /// resolves to 'mastery' only for categories in [phasedCategories].
  static String getAssetPath(String gameType, int level, {String? phase}) {
    final category = gameToCategory[gameType];
    if (category == null) {
      throw ValidationException(
        'Unknown gameType: $gameType',
        'UNKNOWN_GAME_TYPE',
      );
    }

    // O(1) mathematical mapping instead of N-iteration scanning
    final batchIndex = ((level - 1) ~/ 10) + 1;
    final startLevel = (batchIndex - 1) * 10 + 1;
    final endLevel = batchIndex * 10;

    final resolvedPhase =
        phase ?? (isPhasedCategory(category) ? 'mastery' : null);

    if (resolvedPhase != null) {
      return 'assets/curriculum/$category/${gameType}_${resolvedPhase}_${startLevel}_$endLevel.json';
    }

    return 'assets/curriculum/$category/${gameType}_${startLevel}_$endLevel.json';
  }
}
