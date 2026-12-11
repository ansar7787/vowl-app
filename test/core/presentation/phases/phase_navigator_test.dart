import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

void main() {
  group('PhaseNavigator.resolveEntryRoute', () {
    test('routes single-phase categories directly to /game', () {
      const user = UserEntity(id: 'u1', email: 'u1@vowl.app');

      expect(
        PhaseNavigator.resolveEntryRoute(
          user: user,
          category: 'grammar',
          gameType: 'grammarQuest',
          level: 4,
        ),
        equals('/game?category=grammar&gameType=grammarQuest&level=4'),
      );
      expect(
        PhaseNavigator.resolveEntryRoute(
          user: user,
          category: 'reading',
          gameType: 'readAndAnswer',
          level: 1,
        ),
        equals('/game?category=reading&gameType=readAndAnswer&level=1'),
      );
    });

    test('routes phased vocabulary and elite_mastery games through /learn -> /practice -> /game', () {
      const freshUser = UserEntity(id: 'u2', email: 'u2@vowl.app');
      expect(
        PhaseNavigator.resolveEntryRoute(
          user: freshUser,
          category: 'elite_mastery',
          gameType: 'storyBuilder',
          level: 1,
        ),
        equals('/learn?category=elite_mastery&gameType=storyBuilder&level=1'),
      );
      expect(
        PhaseNavigator.resolveEntryRoute(
          user: freshUser,
          category: 'vocabulary',
          gameType: 'idioms',
          level: 2,
        ),
        equals('/learn?category=vocabulary&gameType=idioms&level=2'),
      );

      const learnDoneUser = UserEntity(
        id: 'u3',
        email: 'u3@vowl.app',
        phaseProgress: {
          'storyBuilder': {
            '1': {'learn'},
          },
        },
      );
      expect(
        PhaseNavigator.resolveEntryRoute(
          user: learnDoneUser,
          category: 'elite_mastery',
          gameType: 'storyBuilder',
          level: 1,
        ),
        equals('/practice?category=elite_mastery&gameType=storyBuilder&level=1'),
      );

      const practiceDoneUser = UserEntity(
        id: 'u4',
        email: 'u4@vowl.app',
        phaseProgress: {
          'storyBuilder': {
            '1': {'learn', 'practice'},
          },
        },
      );
      expect(
        PhaseNavigator.resolveEntryRoute(
          user: practiceDoneUser,
          category: 'elite_mastery',
          gameType: 'storyBuilder',
          level: 1,
        ),
        equals('/game?category=elite_mastery&gameType=storyBuilder&level=1'),
      );
    });
  });
}
