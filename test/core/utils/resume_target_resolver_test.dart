import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

void main() {
  group('ResumeTargetResolver', () {
    test('honors Day-1 advanced skillTier placement', () {
      const user = UserEntity(
        id: 'adv_1',
        email: 'adv@vowl.app',
        skillTier: 'advanced',
      );
      final target = ResumeTargetResolver.resolvePrimary(user);
      expect(target.category, equals(QuestType.roleplay));
      expect(target.subtype, equals(GameSubtype.situationalResponse));
      expect(target.nextLevel, equals(1));
      expect(target.isPlacementStarter, isTrue);
    });

    test('honors Day-1 intermediate skillTier placement', () {
      const user = UserEntity(
        id: 'int_1',
        email: 'int@vowl.app',
        skillTier: 'intermediate',
      );
      final target = ResumeTargetResolver.resolvePrimary(user);
      expect(target.category, equals(QuestType.grammar));
      expect(target.subtype, equals(GameSubtype.tenseMastery));
      expect(target.nextLevel, equals(1));
    });

    test('prioritizes most recent unmastered recentActivities entry', () {
      const user = UserEntity(
        id: 'recent_1',
        email: 'r@vowl.app',
        completedLevels: {
          'tenseMastery': [1, 2, 3],
        },
        recentActivities: [
          {'type': 'quest', 'gameType': 'tenseMastery'},
        ],
      );
      final target = ResumeTargetResolver.resolvePrimary(user);
      expect(target.subtype, equals(GameSubtype.tenseMastery));
      expect(target.nextLevel, equals(4));
      expect(target.progressCount, equals(3));
    });

    test('picks started phaseProgress game when no recentActivities exist', () {
      const user = UserEntity(
        id: 'phase_1',
        email: 'p@vowl.app',
        phaseProgress: {
          'flashcards': {
            '1': {'learn'},
          },
        },
      );
      final target = ResumeTargetResolver.resolvePrimary(user);
      expect(target.subtype, equals(GameSubtype.flashcards));
      expect(target.nextLevel, equals(1));
    });

    test('resolveQuickStrip returns distinct tier-matched starters on Day 1', () {
      const user = UserEntity(
        id: 'strip_1',
        email: 's@vowl.app',
        skillTier: 'advanced',
      );
      final strip = ResumeTargetResolver.resolveQuickStrip(user, limit: 3);
      expect(strip.length, equals(3));
      expect(strip.first.subtype, equals(GameSubtype.situationalResponse));
      expect(strip.map((t) => t.subtype).toSet().length, equals(3));
    });
  });
}
