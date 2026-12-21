import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Milestone & Buddy calendar helpers extracted from `ContinueLearningCard`
/// (`P-04`) to keep every Home widget crisp and under 400 lines.
class ContinueLearningHelpers {
  ContinueLearningHelpers._();

  static ({int baseTarget, int target}) computeNextMilestone(
    int cleared,
    int max,
  ) {
    const steps = <int>[5, 10, 20, 35, 50, 75, 100, 150, 200];
    int base = 0;
    int target = steps.last;
    bool found = false;
    for (final step in steps) {
      if (cleared < step) {
        target = (step == 5 && max > 0 && max < 5) ? max : step;
        found = true;
        break;
      }
      base = step;
    }
    if (!found) {
      base = (cleared ~/ 100) * 100;
      target = base + 100;
    }
    if (max > 0 && target > max) target = max;
    return (baseTarget: base, target: target);
  }

  static String? formatDoubleXpLabel(BuildContext context, UserEntity user) {
    if (!user.isDoubleXPActive) return null;
    final expiresAt = user.doubleXPExpiry;
    if (expiresAt == null) {
      return context.tr('home.double_xp_active', fallback: '2× XP Active');
    }
    final remaining = expiresAt.difference(DateTime.now());
    if (remaining.inMinutes >= 60) {
      return context.tr(
        'home.double_xp_hours',
        args: [remaining.inHours.toString()],
        fallback: '2× XP · {}h',
      );
    }
    return context.tr(
      'home.double_xp_mins',
      args: [remaining.inMinutes.clamp(1, 59).toString()],
      fallback: '2× XP · {}m',
    );
  }

  static void triggerAudioHaptics({required bool shouldPlayStreakFlame}) {
    try {
      di.sl<HapticService>().selection();
      if (shouldPlayStreakFlame && di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playStreakFlameIgnite();
      }
    } catch (_) {}
  }

  static void launchPrimaryTarget(
    BuildContext context, {
    required UserEntity user,
    required ResumeTarget target,
    required bool shouldPlayStreakFlame,
  }) {
    triggerAudioHaptics(shouldPlayStreakFlame: shouldPlayStreakFlame);
    final subtype = target.subtype;
    if (subtype != null) {
      final level = target.nextLevel;
      if (TollGateHelper.handleTollGateIfNeeded(
        context: context,
        user: user,
        gameType: subtype.name,
        level: level,
      )) {
        return;
      }
      final route = PhaseNavigator.resolveEntryRoute(
        user: user,
        category:
            QuestRegistry.gameToCategory[subtype.name] ??
            target.category.serializedName,
        gameType: subtype.name,
        level: level,
      );
      context.push(route);
      return;
    }
    context.push(
      '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(target.category.name)}',
    );
  }

  static void openLevelMap(BuildContext context, ResumeTarget target) {
    triggerAudioHaptics(shouldPlayStreakFlame: false);
    final subtype = target.subtype;
    if (subtype != null) {
      context.push(
        '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(target.category.name)}&gameType=${Uri.encodeQueryComponent(subtype.name)}',
      );
      return;
    }
    context.push(
      '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(target.category.name)}',
    );
  }
}
