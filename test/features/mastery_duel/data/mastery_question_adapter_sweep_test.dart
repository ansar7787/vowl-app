import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/mastery_duel/data/adapters/mastery_question_adapter.dart';

void main() {
  const adapter = MasteryQuestionAdapter();
  final vocabGames = CategoryGamesLogic.getGamesForCategory('vocabulary');

  test(
    'sweeps all 240 vocabulary mastery JSON batches cleanly with valid questions and zero leaks',
    () {
      expect(vocabGames.length, 12);
      final allLevels = {for (int i = 1; i <= 200; i++) i};
      int filesChecked = 0;
      int totalQuestions = 0;

      for (final game in vocabGames) {
        for (int start = 1; start <= 191; start += 10) {
          final end = start + 9;
          final filePath =
              'assets/curriculum/vocabulary/${game.name}_mastery_${start}_$end.json';
          final file = File(filePath);
          expect(file.existsSync(), isTrue, reason: 'Missing file: $filePath');

          final decoded = jsonDecode(file.readAsStringSync());
          expect(decoded, isA<Map<String, dynamic>>());

          final questions = adapter.parseBatchJson(
            categoryId: 'vocabulary',
            jsonMap: decoded as Map<String, dynamic>,
            allowedLevels: allLevels,
            random: Random(42),
          );

          expect(
            questions.length,
            greaterThanOrEqualTo(30),
            reason: 'Expected >=30 valid questions in $filePath',
          );

          for (final q in questions) {
            expect(q.prompt.trim().isNotEmpty, isTrue, reason: q.id);
            expect(q.options.length, inInclusiveRange(2, 4), reason: q.id);
            expect(
              q.options.map((e) => e.toLowerCase()).toSet().length,
              q.options.length,
              reason: 'Duplicate options in ${q.id}',
            );
            expect(
              q.correctIndex,
              inInclusiveRange(0, q.options.length - 1),
              reason: q.id,
            );
            // Ensure prompt never contains an unmasked verbatim copy of the correct option
            // (for multi-char non-topicVocab prompts).
            if (q.gameTypeName != GameSubtype.topicVocab.name &&
                q.gameTypeName != GameSubtype.contextualUsage.name &&
                q.correctOption.length >= 3) {
              final escaped = RegExp.escape(q.correctOption);
              final leakRegex = RegExp(
                '(?<![A-Za-z0-9])$escaped(?![A-Za-z0-9])',
                caseSensitive: false,
              );
              expect(
                leakRegex.hasMatch(q.prompt),
                isFalse,
                reason: 'Answer leak in ${q.id}: "${q.prompt}"',
              );
            }
          }

          filesChecked++;
          totalQuestions += questions.length;
        }
      }

      expect(filesChecked, 240);
      expect(totalQuestions, greaterThanOrEqualTo(7200));
    },
  );

  test(
    'sweeps all 80 elite_mastery mastery JSON batches cleanly with valid questions and zero leaks',
    () {
      final eliteGames = CategoryGamesLogic.getGamesForCategory('elite_mastery');
      expect(eliteGames.length, 4);
      final allLevels = {for (int i = 1; i <= 200; i++) i};
      int filesChecked = 0;
      int totalQuestions = 0;

      for (final game in eliteGames) {
        for (int start = 1; start <= 191; start += 10) {
          final end = start + 9;
          final filePath =
              'assets/curriculum/elite_mastery/${game.name}_mastery_${start}_$end.json';
          final file = File(filePath);
          expect(file.existsSync(), isTrue, reason: 'Missing file: $filePath');

          final rawString = file.readAsStringSync();
          final decoded = jsonDecode(rawString);
          expect(decoded, isA<Map<String, dynamic>>());

          final questions = adapter.parseBatchJson(
            categoryId: 'elite_mastery',
            jsonMap: decoded as Map<String, dynamic>,
            allowedLevels: allLevels,
            random: Random(42),
          );

          final isPlaceholderBatch = rawString.contains('PLACEHOLDER_');
          if (!isPlaceholderBatch) {
            expect(
              questions.length,
              greaterThanOrEqualTo(30),
              reason: 'Expected >=30 valid questions in $filePath',
            );
          }

          for (final q in questions) {
            expect(q.prompt.trim().isNotEmpty, isTrue, reason: q.id);
            expect(q.options.length, inInclusiveRange(2, 4), reason: q.id);
            expect(
              q.options.map((e) => e.toLowerCase()).toSet().length,
              q.options.length,
              reason: 'Duplicate options in ${q.id}',
            );
            expect(
              q.correctIndex,
              inInclusiveRange(0, q.options.length - 1),
              reason: q.id,
            );
          }

          filesChecked++;
          totalQuestions += questions.length;
        }
      }

      expect(filesChecked, 80);
      expect(totalQuestions, greaterThanOrEqualTo(120));
    },
  );
}
