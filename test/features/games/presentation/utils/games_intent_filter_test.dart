import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/utils/games_intent_filter.dart';

void main() {
  group('GamesIntentFilter', () {
    test('separates quietNoMic vs voiceAndMic cleanly with no overlap', () {
      const user = UserEntity(id: 'u1', email: 'a@vowl.app');
      final quiet = GamesIntentFilter.filterGames(
        GamesPlayIntent.quietNoMic,
        user,
      ).toSet();
      final voice = GamesIntentFilter.filterGames(
        GamesPlayIntent.voiceAndMic,
        user,
      ).toSet();

      expect(quiet, isNotEmpty);
      expect(voice, isNotEmpty);
      expect(quiet.intersection(voice), isEmpty);
      expect(
        quiet.every(
          (g) =>
              g.category == QuestType.vocabulary ||
              g.category == QuestType.reading ||
              g.category == QuestType.writing ||
              g.category == QuestType.grammar,
        ),
        isTrue,
      );
      expect(
        voice.every(
          (g) =>
              g.category == QuestType.speaking ||
              g.category == QuestType.accent ||
              g.category == QuestType.roleplay,
        ),
        isTrue,
      );
    });

    test('findStarHuntTargets extracts 1-2 star cleared levels only', () {
      const user = UserEntity(
        id: 'u1',
        email: 'a@vowl.app',
        starRatings: {
          'flashcards': {'1': 3, '2': 2},
          'grammarQuest': {'1': 1},
          'idioms': {'1': 3},
        },
      );

      final targets = GamesIntentFilter.findStarHuntTargets(user);
      expect(targets.length, 2);
      expect(targets.any((t) => t.subtype == GameSubtype.flashcards && t.level == 2), isTrue);
      expect(targets.any((t) => t.subtype == GameSubtype.grammarQuest && t.level == 1), isTrue);
      expect(targets.any((t) => t.subtype == GameSubtype.idioms), isFalse);
    });

    test('untried excludes completed games and featuredRun rotates by day', () {
      const user = UserEntity(
        id: 'u1',
        email: 'a@vowl.app',
        completedLevels: {'flashcards': [1]},
      );
      final untried = GamesIntentFilter.filterGames(GamesPlayIntent.untried, user);
      expect(untried.contains(GameSubtype.flashcards), isFalse);
      expect(untried.contains(GameSubtype.grammarQuest), isTrue);

      final day1 = GamesIntentFilter.resolveFeaturedRun(
        now: DateTime(2026, 12, 19),
      );
      final day2 = GamesIntentFilter.resolveFeaturedRun(
        now: DateTime(2026, 12, 20),
      );
      expect(day1.sequenceId, isNot(day2.sequenceId));
    });
  });
}
