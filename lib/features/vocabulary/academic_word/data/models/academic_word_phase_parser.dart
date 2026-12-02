import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

/// Parses Learn and Practice JSON batches into typed Academic Word models.
abstract final class AcademicWordPhaseParser {
  static List<AcademicLearnItem> parseLearnBatch(
    Map<String, dynamic> json,
    int level,
  ) {
    final batch = PhasedQuestBatch.fromJson(json);
    final levelQuests = batch.quests.where((q) => q.level == level).toList();
    final source = levelQuests.isNotEmpty ? levelQuests : batch.quests;
    return source.map(AcademicLearnItem.fromPhasedQuest).toList();
  }

  static List<AcademicPracticeExercise> parsePracticeBatch(
    Map<String, dynamic> json,
    int level,
  ) {
    final rawQuests = (json['quests'] as List<dynamic>?) ?? const [];
    final matching = rawQuests
        .whereType<Map<String, dynamic>>()
        .where((q) => (q['level'] as num?)?.toInt() == level)
        .toList();
    final source = matching.isNotEmpty
        ? matching
        : rawQuests.whereType<Map<String, dynamic>>().toList();

    final exercises = <AcademicPracticeExercise>[];
    for (final q in source) {
      final word = (q['word'] ?? 'TERM').toString();
      final field = (q['academicField'] ?? 'General').toString();
      final phonetic = (q['phonetic'] ?? '').toString();
      final rawList = (q['exercises'] as List<dynamic>?) ?? const [];
      for (final rawEx in rawList) {
        if (rawEx is! Map<String, dynamic>) continue;
        final parsed = _parseExercise(
          rawEx,
          word: word,
          field: field,
          phonetic: phonetic,
        );
        if (parsed != null) exercises.add(parsed);
      }
    }
    return exercises;
  }

  static AcademicPracticeExercise? _parseExercise(
    Map<String, dynamic> ex, {
    required String word,
    required String field,
    required String phonetic,
  }) {
    final type = (ex['exerciseType'] ?? '').toString();
    final question = (ex['question'] ?? '').toString();
    final hint = (ex['hint'] ?? '').toString();

    if (type == 'casePairing') {
      final chips =
          (ex['wordChips'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      final rawMap = ex['correctMapping'] is Map
          ? Map<String, dynamic>.from(ex['correctMapping'] as Map)
          : <String, dynamic>{};
      return CasePairingExercise(
        word: word,
        academicField: field,
        phonetic: phonetic,
        question: question,
        hint: hint,
        scenarioA: (ex['scenarioA'] ?? '').toString(),
        scenarioB: (ex['scenarioB'] ?? '').toString(),
        wordChips: chips,
        correctMapping: {
          'A': (rawMap['A'] ?? (chips.isNotEmpty ? chips.first : ''))
              .toString(),
          'B': (rawMap['B'] ?? (chips.length > 1 ? chips[1] : '')).toString(),
        },
        feedbackCorrect: (ex['feedbackCorrect'] ?? 'Correct!').toString(),
        feedbackWrong:
            (ex['feedbackWrong'] ?? 'Check both scenarios carefully.')
                .toString(),
      );
    }

    if (type == 'clauseSkeleton') {
      final chunks =
          (ex['orderedChunks'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      final rawIdx = (ex['targetChunkIndex'] as num?)?.toInt() ?? 0;
      return ClauseSkeletonExercise(
        word: word,
        academicField: field,
        phonetic: phonetic,
        question: question,
        hint: hint,
        anchorConnector: (ex['anchorConnector'] ?? '').toString(),
        orderedChunks: chunks,
        targetChunkIndex: chunks.isEmpty
            ? 0
            : rawIdx.clamp(0, chunks.length - 1),
        explanation: (ex['explanation'] ?? '').toString(),
      );
    }

    if (type == 'logicRadar') {
      final rawTokens = (ex['abstractTokens'] as List<dynamic>?) ?? const [];
      final tokens = rawTokens.whereType<Map>().map((t) {
        return RadarToken(
          text: (t['text'] ?? '').toString(),
          isAcademic: t['isAcademic'] == true,
          isFlawed: t['isFlawed'] == true,
        );
      }).toList();
      final repairOpts =
          (ex['repairOptions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      final feedback =
          (ex['feedbackPerOption'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      return LogicRadarExercise(
        word: word,
        academicField: field,
        phonetic: phonetic,
        question: question,
        hint: hint,
        tokens: tokens,
        flawedWord: (ex['flawedWord'] ?? '').toString(),
        repairOptions: repairOpts,
        correctRepair: (ex['correctRepair'] ?? word).toString(),
        feedbackPerOption: feedback,
      );
    }

    return null;
  }
}
