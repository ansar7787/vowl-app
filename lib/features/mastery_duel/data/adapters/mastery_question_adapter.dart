import 'dart:math';

import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';

/// Normalizes category curriculum mastery JSON batches into validated [MasteryDuelQuestion]s.
///
/// Supports category-agnostic dispatching so additional categories can be plugged
/// in cleanly without modifying UI or duel state logic.
class MasteryQuestionAdapter {
  const MasteryQuestionAdapter();

  static final RegExp _targetPlaceholder = RegExp(
    r'\[TARGET\]|\{\{gap\}\}|(?:_{3,}(?:\s+_{3,})*)',
  );

  /// Parses a single `*_mastery_*.json` map into validated questions restricted
  /// to [allowedLevels]. Malformed items are skipped safely.
  List<MasteryDuelQuestion> parseBatchJson({
    required String categoryId,
    required Map<String, dynamic> jsonMap,
    required Set<int> allowedLevels,
    Random? random,
  }) {
    final normalizedCategory = CategoryGamesLogic.normalizeCategoryKey(
      categoryId,
    );
    if (normalizedCategory != 'vocabulary' &&
        normalizedCategory != 'elitemastery') {
      return const [];
    }

    final gameTypeName = (jsonMap['gameType'] as String? ?? '').trim();
    final rawQuests = jsonMap['quests'];
    if (gameTypeName.isEmpty || rawQuests is! List) {
      return const [];
    }

    final rng = random ?? Random();
    final questMaps = <Map<String, dynamic>>[
      for (final item in rawQuests)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    final results = <MasteryDuelQuestion>[];

    for (final quest in questMaps) {
      final level = (quest['level'] as num?)?.toInt();
      if (level == null || !allowedLevels.contains(level)) continue;

      if (normalizedCategory == 'elitemastery') {
        final parsed = _parseEliteMasteryQuest(
          quest: quest,
          allBatchQuests: questMaps,
          gameTypeName: gameTypeName,
          level: level,
          rng: rng,
        );
        if (parsed != null) results.add(parsed);
        continue;
      }

      if (gameTypeName == 'topicVocab') {
        results.addAll(_parseTopicVocabQuest(quest, gameTypeName, level, rng));
      } else if (gameTypeName == 'collocations') {
        final parsed = _parseCollocationsQuest(quest, gameTypeName, level, rng);
        if (parsed != null) results.add(parsed);
      } else {
        final parsed = _parseStandardQuest(quest, gameTypeName, level, rng);
        if (parsed != null) results.add(parsed);
      }
    }

    return results;
  }

  MasteryDuelQuestion? _parseEliteMasteryQuest({
    required Map<String, dynamic> quest,
    required List<Map<String, dynamic>> allBatchQuests,
    required String gameTypeName,
    required int level,
    required Random rng,
  }) {
    switch (gameTypeName) {
      case 'idiomMatch':
        return _parseBatchDistractorQuest(
          quest: quest,
          allBatchQuests: allBatchQuests,
          gameTypeName: gameTypeName,
          level: level,
          rng: rng,
          answerExtractor: (q) => _firstNonEmpty([q['correctAnswer'], q['idiom']]),
          promptBuilder: (q, correct) {
            final raw =
                _firstNonEmpty([q['question'], q['usageContext']]) ??
                'Choose the matching idiom:';
            return _sanitizePrompt(raw, correct);
          },
          explanationBuilder: (q, correct) =>
              _firstNonEmpty([
                q['explanation'],
                q['idiomOrigin'],
                q['usageContext'],
              ]) ??
              'Correct idiom: "$correct".',
        );
      case 'speedSpelling':
        return _parseBatchDistractorQuest(
          quest: quest,
          allBatchQuests: allBatchQuests,
          gameTypeName: gameTypeName,
          level: level,
          rng: rng,
          answerExtractor: (q) => _firstNonEmpty([q['word'], q['correctAnswer']]),
          promptBuilder: (q, correct) {
            final rawQuestion = (q['question'] as String? ?? '').trim();
            return rawQuestion.isNotEmpty
                ? _sanitizePrompt(rawQuestion, correct)
                : 'Choose the correctly spelled word:';
          },
          explanationBuilder: (q, correct) =>
              _firstNonEmpty([
                q['explanation'],
                q['spellingRule'],
                q['usageContext'],
              ]) ??
              'Correct spelling: "$correct".',
        );
      case 'storyBuilder':
        return _parseStoryBuilderQuest(quest, gameTypeName, level, rng);
      case 'accentShadowing':
        return _parseAccentShadowingQuest(
          quest,
          allBatchQuests,
          gameTypeName,
          level,
          rng,
        );
      default:
        return _parseStandardQuest(quest, gameTypeName, level, rng);
    }
  }

  MasteryDuelQuestion? _parseBatchDistractorQuest({
    required Map<String, dynamic> quest,
    required List<Map<String, dynamic>> allBatchQuests,
    required String gameTypeName,
    required int level,
    required Random rng,
    required String? Function(Map<String, dynamic>) answerExtractor,
    required String Function(Map<String, dynamic>, String) promptBuilder,
    required String Function(Map<String, dynamic>, String) explanationBuilder,
  }) {
    final id = (quest['id'] as String? ?? '').trim();
    final correct = answerExtractor(quest)?.trim() ?? '';
    if (id.isEmpty || correct.isEmpty) return null;

    final distractors = _collectDistractors(
      allBatchQuests: allBatchQuests,
      excludeValue: correct,
      extractor: answerExtractor,
      rng: rng,
    );
    final options = _dedupeOptions([correct, ...distractors]);
    if (options.length < 2 || options.length > 4) return null;

    final prompt = promptBuilder(quest, correct);
    if (prompt.isEmpty) return null;

    return shuffleOptions(
      MasteryDuelQuestion(
        id: id,
        gameTypeName: gameTypeName,
        level: level,
        prompt: prompt,
        options: options,
        correctIndex: 0,
        explanation: explanationBuilder(quest, correct),
        ttsText: null,
      ),
      rng,
    );
  }

  MasteryDuelQuestion? _parseStoryBuilderQuest(
    Map<String, dynamic> quest,
    String gameTypeName,
    int level,
    Random rng,
  ) {
    final id = (quest['id'] as String? ?? '').trim();
    final rawSentences = quest['sentences'];
    final rawOrder = quest['correctOrder'];
    if (id.isEmpty || rawSentences is! List || rawOrder is! List) {
      return null;
    }

    final sentences = [
      for (final s in rawSentences) s.toString().trim(),
    ];
    if (sentences.any((s) => s.isEmpty) ||
        sentences.length < 2 ||
        sentences.length > 4) {
      return null;
    }
    final deduped = _dedupeOptions(sentences);
    if (deduped.length != sentences.length) return null;

    final order = [
      for (final i in rawOrder)
        if (i is num) i.toInt(),
    ];
    if (order.isEmpty ||
        order.any((i) => i < 0 || i >= sentences.length)) {
      return null;
    }

    final askLast = order.length >= 2 && rng.nextBool();
    final correctIndex = askLast ? order.last : order.first;
    final title = (quest['question'] as String? ?? '').trim();
    final header = title.isNotEmpty ? 'Story: "$title"\n' : '';
    final prompt = askLast
        ? '${header}Which sentence concludes the story?'
        : '${header}Which sentence comes first in the story?';

    final explanation =
        _firstNonEmpty([
          quest['explanation'],
          quest['sequenceLogic'],
          quest['usageContext'],
        ]) ??
        'Correct sentence: "${sentences[correctIndex]}".';

    return shuffleOptions(
      MasteryDuelQuestion(
        id: id,
        gameTypeName: gameTypeName,
        level: level,
        prompt: prompt,
        options: sentences,
        correctIndex: correctIndex,
        explanation: explanation,
        ttsText: null,
      ),
      rng,
    );
  }

  MasteryDuelQuestion? _parseAccentShadowingQuest(
    Map<String, dynamic> quest,
    List<Map<String, dynamic>> allBatchQuests,
    String gameTypeName,
    int level,
    Random rng,
  ) {
    final id = (quest['id'] as String? ?? '').trim();
    final phrase =
        _firstNonEmpty([quest['text'], quest['textToSpeak'], quest['word']]) ??
        '';
    if (id.isEmpty || phrase.isEmpty) return null;

    final explanation =
        _firstNonEmpty([quest['explanation'], quest['shadowingFocus']]) ??
        'Natural phrase: "$phrase".';

    final usageContext = (quest['usageContext'] as String? ?? '').trim();
    if (usageContext.isNotEmpty) {
      final distractors = _collectDistractors(
        allBatchQuests: allBatchQuests,
        excludeValue: usageContext,
        extractor: (q) => q['usageContext'] as String?,
        rng: rng,
      );
      final options = _dedupeOptions([usageContext, ...distractors]);
      if (options.length >= 2 && options.length <= 4) {
        return shuffleOptions(
          MasteryDuelQuestion(
            id: id,
            gameTypeName: gameTypeName,
            level: level,
            prompt: '"$phrase"\n\nWhen is this phrase most naturally used?',
            options: options,
            correctIndex: 0,
            explanation: explanation,
            ttsText: phrase,
          ),
          rng,
        );
      }
    }

    // Fallback when batch has no distinct usageContext distractors: key stressed word.
    final rawWords = quest['sentences'];
    final rawAnchors = quest['correctOrder'];
    if (rawWords is List && rawAnchors is List && rawAnchors.isNotEmpty) {
      final words = [for (final w in rawWords) w.toString().trim()];
      final firstAnchor = (rawAnchors.first as num?)?.toInt();
      if (firstAnchor != null &&
          firstAnchor >= 0 &&
          firstAnchor < words.length &&
          words[firstAnchor].isNotEmpty) {
        final targetWord = words[firstAnchor];
        final otherWords = _dedupeOptions(words)
            .where((w) => w.toLowerCase() != targetWord.toLowerCase())
            .take(3)
            .toList();
        final options = _dedupeOptions([targetWord, ...otherWords]);
        if (options.length >= 2 && options.length <= 4) {
          return shuffleOptions(
            MasteryDuelQuestion(
              id: id,
              gameTypeName: gameTypeName,
              level: level,
              prompt: 'In "$phrase", which word carries key stress?',
              options: options,
              correctIndex: 0,
              explanation: explanation,
              ttsText: phrase,
            ),
            rng,
          );
        }
      }
    }

    return null;
  }

  List<String> _collectDistractors({
    required List<Map<String, dynamic>> allBatchQuests,
    required String excludeValue,
    required String? Function(Map<String, dynamic>) extractor,
    required Random rng,
    int count = 3,
  }) {
    final normalizedExclude = excludeValue.trim().toLowerCase();
    final seen = <String>{normalizedExclude};
    final candidates = <String>[];

    for (final q in allBatchQuests) {
      final raw = extractor(q)?.trim() ?? '';
      if (raw.isEmpty) continue;
      if (seen.add(raw.toLowerCase())) {
        candidates.add(raw);
      }
    }

    candidates.shuffle(rng);
    return candidates.take(count).toList();
  }

  List<MasteryDuelQuestion> _parseTopicVocabQuest(
    Map<String, dynamic> quest,
    String gameTypeName,
    int level,
    Random rng,
  ) {
    final idBase = (quest['id'] as String? ?? 'tv_$level').trim();
    final rawClusters = quest['clusters'];
    final rawBuckets = quest['topicBuckets'];
    if (rawClusters is! List || rawBuckets is! List) return const [];

    final buckets = _dedupeOptions(rawBuckets.map((e) => e.toString()).toList());
    if (buckets.length < 2 || buckets.length > 4) return const [];

    final rawRelated = quest['relatedWords'];
    final relatedList = rawRelated is List
        ? rawRelated.map((e) => e.toString()).toList()
        : const <String>[];

    final out = <MasteryDuelQuestion>[];
    for (int cIdx = 0; cIdx < rawClusters.length; cIdx++) {
      final cluster = rawClusters[cIdx];
      if (cluster is! Map) continue;
      final categoryName = (cluster['categoryName'] as String? ?? '').trim();
      final words = cluster['words'];
      if (categoryName.isEmpty || words is! List || words.isEmpty) continue;

      final correctIdx = _findCaseInsensitiveIndex(buckets, categoryName);
      if (correctIdx == -1) continue;

      final wordList = words
          .map((e) => e.toString().trim())
          .where((w) => w.isNotEmpty)
          .toList();
      if (wordList.isEmpty) continue;

      final chosenWord = wordList[rng.nextInt(wordList.length)];
      final matchingNote = relatedList.firstWhere(
        (r) => r.toLowerCase().startsWith('${chosenWord.toLowerCase()}:'),
        orElse: () => '$chosenWord belongs to "$categoryName".',
      );

      out.add(
        shuffleOptions(
          MasteryDuelQuestion(
            id: '${idBase}_c$cIdx',
            gameTypeName: gameTypeName,
            level: level,
            prompt: 'Which topic category does "$chosenWord" belong to?',
            options: buckets,
            correctIndex: correctIdx,
            explanation: matchingNote,
            ttsText: chosenWord,
          ),
          rng,
        ),
      );
    }

    return out;
  }

  MasteryDuelQuestion? _parseCollocationsQuest(
    Map<String, dynamic> quest,
    String gameTypeName,
    int level,
    Random rng,
  ) {
    final id = (quest['id'] as String? ?? '').trim();
    final rawGood = quest['collocations'];
    final rawWrong = quest['wrongCollocations'];
    if (id.isEmpty ||
        rawGood is! List ||
        rawWrong is! List ||
        rawGood.isEmpty ||
        rawWrong.isEmpty) {
      return null;
    }

    final goodPhrase = rawGood.first.toString().trim();
    final wrongPhrase = rawWrong.first.toString().trim();
    if (goodPhrase.isEmpty ||
        wrongPhrase.isEmpty ||
        goodPhrase.toLowerCase() == wrongPhrase.toLowerCase()) {
      return null;
    }

    final rawSentence = (quest['contextSentence'] as String? ?? '').trim();
    final prompt = rawSentence.isNotEmpty
        ? _sanitizePrompt(rawSentence, goodPhrase)
        : 'Choose the natural English collocation:';

    final options = rng.nextBool()
        ? <String>[goodPhrase, wrongPhrase]
        : <String>[wrongPhrase, goodPhrase];
    final correctIndex = _findCaseInsensitiveIndex(options, goodPhrase);
    if (correctIndex == -1 || prompt.isEmpty) return null;

    final explanation = _firstNonEmpty([
      quest['explanation'],
      quest['definition'],
      quest['nuanceDifference'],
    ]);

    return MasteryDuelQuestion(
      id: id,
      gameTypeName: gameTypeName,
      level: level,
      prompt: prompt,
      options: options,
      correctIndex: correctIndex,
      explanation: explanation ?? 'Natural collocation: "$goodPhrase".',
      ttsText: null,
    );
  }

  MasteryDuelQuestion? _parseStandardQuest(
    Map<String, dynamic> quest,
    String gameTypeName,
    int level,
    Random rng,
  ) {
    final id = (quest['id'] as String? ?? '').trim();
    final rawOptions = quest['options'];
    final correctAnswer = (quest['correctAnswer'] as String? ?? '').trim();
    if (id.isEmpty || rawOptions is! List || correctAnswer.isEmpty) {
      return null;
    }

    final options = _dedupeOptions(rawOptions.map((e) => e.toString()).toList());
    if (options.length < 2 || options.length > 4) return null;

    final rawIndex = (quest['correctAnswerIndex'] as num?)?.toInt();
    int correctIndex = -1;
    if (rawIndex != null &&
        rawIndex >= 0 &&
        rawIndex < options.length &&
        options[rawIndex].trim().toLowerCase() == correctAnswer.toLowerCase()) {
      correctIndex = rawIndex;
    } else {
      correctIndex = _findCaseInsensitiveIndex(options, correctAnswer);
    }
    if (correctIndex == -1) return null;

    final prompt = _buildPrompt(quest, gameTypeName, correctAnswer);
    if (prompt.isEmpty) return null;

    final explanation =
        _firstNonEmpty([
          quest['explanation'],
          quest['meaningBreakdown'],
          quest['definition'],
        ]) ??
        'Correct answer: ${options[correctIndex]}';

    // Only expose TTS text when it does not read out the answer itself.
    final rawWord = (quest['word'] as String? ?? '').trim();
    String? ttsText;
    if (rawWord.isNotEmpty &&
        !_answersOverlap(rawWord, options[correctIndex]) &&
        gameTypeName != 'prefixSuffix' &&
        gameTypeName != 'wordFormation') {
      ttsText = rawWord;
    }

    return shuffleOptions(
      MasteryDuelQuestion(
        id: id,
        gameTypeName: gameTypeName,
        level: level,
        prompt: prompt,
        options: options,
        correctIndex: correctIndex,
        explanation: explanation,
        ttsText: ttsText,
      ),
      rng,
    );
  }

  /// Returns a copy of [question] with its `options` shuffled via [random]
  /// and `correctIndex` updated to point to the exact same answer option.
  static MasteryDuelQuestion shuffleOptions(
    MasteryDuelQuestion question,
    Random random,
  ) {
    if (question.options.length <= 1) return question;
    final indices = List<int>.generate(question.options.length, (i) => i);
    indices.shuffle(random);
    final shuffledOptions = [
      for (final i in indices) question.options[i],
    ];
    final newCorrectIndex = indices.indexOf(question.correctIndex);
    if (newCorrectIndex == -1) return question;
    return MasteryDuelQuestion(
      id: question.id,
      gameTypeName: question.gameTypeName,
      level: question.level,
      prompt: question.prompt,
      options: shuffledOptions,
      correctIndex: newCorrectIndex,
      explanation: question.explanation,
      ttsText: question.ttsText,
    );
  }

  String _buildPrompt(
    Map<String, dynamic> quest,
    String gameTypeName,
    String correctAnswer,
  ) {
    final word = (quest['word'] as String? ?? '').trim();
    final passage = (quest['passage'] as String? ?? '').trim();
    final sentence = (quest['sentence'] as String? ?? '').trim();
    final promptField = (quest['prompt'] as String? ?? '').trim();
    final instruction = (quest['instruction'] as String? ?? '').trim();
    final contextSentence = (quest['contextSentence'] as String? ?? '').trim();
    final definition = (quest['definition'] as String? ?? '').trim();

    if (gameTypeName == 'contextClues' && sentence.isNotEmpty && word.isNotEmpty) {
      final masked = _maskVerbatimAnswer(sentence, correctAnswer);
      return '$masked\n\nWhat does "$word" mean here?';
    }

    if (gameTypeName == 'antonymSearch' && word.isNotEmpty) {
      return 'Choose the opposite (antonym) of "$word":';
    }

    if (gameTypeName == 'synonymSearch' && word.isNotEmpty) {
      if (_containsBlank(contextSentence)) {
        return 'Replace "$word": ${_sanitizePrompt(contextSentence, correctAnswer)}';
      }
      return 'Choose the closest synonym for "$word":';
    }

    if (gameTypeName == 'prefixSuffix' && word.isNotEmpty) {
      final target = (quest['sliceTarget'] as String? ?? 'affix').trim();
      return 'Identify the $target in "$word":';
    }

    // Priority order strictly favors fields that contain explicit blanks.
    final candidates = <String>[
      if (_containsBlank(passage)) passage,
      if (_containsBlank(sentence)) sentence,
      if (_containsBlank(promptField)) promptField,
      if (_containsBlank(instruction)) instruction,
      if (_containsBlank(contextSentence)) contextSentence,
      if (promptField.isNotEmpty) promptField,
      if (passage.isNotEmpty) passage,
      if (sentence.isNotEmpty) sentence,
      if (contextSentence.isNotEmpty) contextSentence,
      if (definition.isNotEmpty) definition,
    ];

    for (final raw in candidates) {
      final cleaned = _sanitizePrompt(raw, correctAnswer);
      if (cleaned.isNotEmpty) return cleaned;
    }

    return word.isNotEmpty ? 'Choose the matching option for "$word":' : '';
  }

  bool _containsBlank(String text) =>
      text.isNotEmpty && _targetPlaceholder.hasMatch(text);

  String _sanitizePrompt(String raw, String correctAnswer) {
    var result = raw.replaceAll(_targetPlaceholder, '_____').trim();
    if (!result.contains('_____')) {
      result = _maskVerbatimAnswer(result, correctAnswer);
    }
    return result;
  }

  String _maskVerbatimAnswer(String text, String answer) {
    final trimmed = answer.trim();
    if (trimmed.isEmpty) return text;
    final escaped = RegExp.escape(trimmed);
    final pattern = RegExp(
      '(?<![A-Za-z0-9])$escaped(?![A-Za-z0-9])',
      caseSensitive: false,
    );
    return text.replaceAll(pattern, '_____');
  }

  bool _answersOverlap(String a, String b) {
    final na = a.trim().toLowerCase();
    final nb = b.trim().toLowerCase();
    return na == nb || na.contains(nb) || nb.contains(na);
  }

  List<String> _dedupeOptions(List<String> raw) {
    final seen = <String>{};
    final out = <String>[];
    for (final opt in raw) {
      final trimmed = opt.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) {
        out.add(trimmed);
      }
    }
    return out;
  }

  int _findCaseInsensitiveIndex(List<String> options, String target) {
    final norm = target.trim().toLowerCase();
    for (int i = 0; i < options.length; i++) {
      if (options[i].trim().toLowerCase() == norm) {
        return i;
      }
    }
    return -1;
  }

  String? _firstNonEmpty(List<dynamic> values) {
    for (final v in values) {
      if (v is String && v.trim().isNotEmpty) {
        return v.trim();
      }
    }
    return null;
  }
}
