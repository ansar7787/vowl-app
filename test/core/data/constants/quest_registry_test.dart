import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';

void main() {
  group('QuestRegistry', () {
    test('marks only active phasedCategories as phased', () {
      expect(QuestRegistry.isPhasedCategory('vocabulary'), isTrue);
      expect(QuestRegistry.isPhasedCategory('VOCABULARY'), isTrue);
      expect(QuestRegistry.isPhasedCategory('elite_mastery'), isTrue);
      expect(QuestRegistry.isPhasedCategory('ELITE_MASTERY'), isTrue);

      for (final category in const [
        'grammar',
        'reading',
        'writing',
        'speaking',
        'listening',
        'accent',
        'roleplay',
      ]) {
        expect(QuestRegistry.isPhasedCategory(category), isFalse);
      }
    });

    test('isPhasedGame resolves case-insensitively across all 100 games', () {
      expect(QuestRegistry.gameToCategory.length, equals(100));

      for (final entry in QuestRegistry.gameToCategory.entries) {
        final expected =
            entry.value == 'vocabulary' || entry.value == 'elite_mastery';
        expect(
          QuestRegistry.isPhasedGame(entry.key),
          equals(expected),
          reason: '${entry.key} (${entry.value})',
        );
        expect(
          QuestRegistry.isPhasedGame(entry.key.toLowerCase()),
          equals(expected),
          reason: 'lowercase ${entry.key}',
        );
      }

      expect(QuestRegistry.isPhasedGame('unknown_game'), isFalse);
    });

    test('getAssetPath resolves mastery only for phased categories', () {
      expect(
        QuestRegistry.getAssetPath('flashcards', 1),
        equals('assets/curriculum/vocabulary/flashcards_mastery_1_10.json'),
      );
      expect(
        QuestRegistry.getAssetPath('flashcards', 1, phase: 'learn'),
        equals('assets/curriculum/vocabulary/flashcards_learn_1_10.json'),
      );
      expect(
        QuestRegistry.getAssetPath('grammarQuest', 1),
        equals('assets/curriculum/grammar/grammarQuest_1_10.json'),
      );
      expect(
        QuestRegistry.getAssetPath('readAndAnswer', 15),
        equals('assets/curriculum/reading/readAndAnswer_11_20.json'),
      );
      expect(
        QuestRegistry.getAssetPath('storyBuilder', 200),
        equals('assets/curriculum/elite_mastery/storyBuilder_mastery_191_200.json'),
      );
      expect(
        QuestRegistry.getAssetPath('storyBuilder', 1, phase: 'learn'),
        equals('assets/curriculum/elite_mastery/storyBuilder_learn_1_10.json'),
      );
      expect(
        QuestRegistry.getAssetPath('accentShadowing', 15, phase: 'practice'),
        equals(
          'assets/curriculum/elite_mastery/accentShadowing_practice_11_20.json',
        ),
      );
    });

    test('all 100 games have existing JSON files for batches 1-20', () {
      for (final gameType in QuestRegistry.gameToCategory.keys) {
        for (int level = 1; level <= 200; level += 10) {
          final assetPath = QuestRegistry.getAssetPath(gameType, level);
          expect(
            File(assetPath).existsSync(),
            isTrue,
            reason: 'Missing asset on disk: $assetPath',
          );
        }
      }
    });
  });
}
