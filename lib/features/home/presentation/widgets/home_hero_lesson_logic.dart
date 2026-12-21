import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vowl/core/data/constants/category_journey_catalog.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_helpers.dart';

/// Semantic accent tone for Swiss Bento telemetry labels.
enum HeroTelemetryTone { neutral, brand, positive, warning, gold }

/// Pure view-model resolved from [UserEntity] & [ResumeTarget] for `HomeHeroLessonCard`.
class HeroLessonViewData {
  final String title;
  final String metaLine;
  final String progressBadge;
  final String realmBadgeLabel;
  final String telemetryBadge;
  final HeroTelemetryTone telemetryTone;
  final String ctaLabel;
  final String? signalLine;
  final bool isSignalPositive;
  final bool isSignalWarning;
  final String buddyName;
  final String buddyCount;
  final String buddyStatus;
  final HeroTelemetryTone buddyTone;
  final String streakValue;
  final String streakStatus;
  final HeroTelemetryTone streakTone;
  final String mascotKey;
  final String emotion;
  final double progress;
  final int segmentCount;
  final bool isTollLocked;
  final bool isStreakUrgent;
  final bool gearReady;

  const HeroLessonViewData({
    required this.title,
    required this.metaLine,
    required this.progressBadge,
    required this.realmBadgeLabel,
    required this.telemetryBadge,
    required this.telemetryTone,
    required this.ctaLabel,
    required this.signalLine,
    required this.isSignalPositive,
    required this.isSignalWarning,
    required this.buddyName,
    required this.buddyCount,
    required this.buddyStatus,
    required this.buddyTone,
    required this.streakValue,
    required this.streakStatus,
    required this.streakTone,
    required this.mascotKey,
    required this.emotion,
    required this.progress,
    required this.segmentCount,
    required this.isTollLocked,
    required this.isStreakUrgent,
    required this.gearReady,
  });

  static bool canAffordNewGear(UserEntity user) {
    for (final e in VowlAssets.accessoryPrices.entries) {
      if (!user.vowlOwnedAccessories.contains(e.key) && user.coins >= e.value) {
        return true;
      }
    }
    for (final e in VowlAssets.mascotPrices.entries) {
      if (e.value > 0 &&
          !user.vowlOwnedMascots.contains(e.key) &&
          user.coins >= e.value) {
        return true;
      }
    }
    return false;
  }

  static ({String label, HeroTelemetryTone tone}) _resolveTelemetry(
    BuildContext context, {
    required UserEntity user,
    required ResumeTarget target,
    required int lessonNum,
    required bool showReferralHint,
    required String? doubleXpLabel,
  }) {
    if (doubleXpLabel != null) {
      return (label: doubleXpLabel.toUpperCase(), tone: HeroTelemetryTone.gold);
    }
    if (showReferralHint) {
      return (
        label: context.tr('home.referral_lv1_badge', fallback: '+100 COINS · LV.1'),
        tone: HeroTelemetryTone.positive,
      );
    }
    if (target.subtype != null && QuestRegistry.isPhasedGame(target.subtype!.name)) {
      final done = user.getCompletedPhases(target.subtype!.name, lessonNum);
      final label = !done.contains('learn')
          ? context.tr('home.step_phase_learn', fallback: 'STEP 1/3 · LEARN')
          : (!done.contains('practice')
                ? context.tr('home.step_phase_practice', fallback: 'STEP 2/3 · PRACTICE')
                : context.tr('home.step_phase_mastery', fallback: 'STEP 3/3 · MASTERY'));
      return (label: label, tone: HeroTelemetryTone.brand);
    }
    final maxLv = target.progressMax > 0 ? target.progressMax : 200;
    return (
      label: context.tr(
        'home.level_of_total',
        args: [lessonNum.toString(), maxLv.toString()],
        fallback: 'LV.$lessonNum OF $maxLv',
      ),
      tone: HeroTelemetryTone.neutral,
    );
  }

  static HeroLessonViewData resolve(
    BuildContext context, {
    required UserEntity user,
    required ResumeTarget target,
    required bool isDark,
  }) {
    final isNewUser = user.totalLevelsCompleted == 0;
    final isTodayActive = user.hasCompletedDailyGoal;
    final hasLostStreak = user.currentStreak == 0 && user.previousStreak > 0;
    final isStreakUrgent = !isTodayActive && user.currentStreak > 0;
    final isTollLocked =
        target.subtype != null &&
        TollGateHelper.isTollGate(
          user: user,
          gameType: target.subtype!.name,
          level: target.nextLevel,
        );

    final title = isNewUser && target.subtype == null
        ? context.tr('home.start_your_journey', fallback: 'Start Your Journey')
        : (target.subtype != null
              ? GameHelper.toDisplayTitleCase(
                  LevelThemeHelper.getTheme(target.subtype!.name, isDark: isDark).title,
                )
              : context.tr(
                  'categories.${target.category.name}',
                  fallback: CategoryJourneyCatalog.formatCategoryTitle(target.category),
                ));

    final cleared = target.progressCount;
    final maxLevels = target.progressMax > 0 ? target.progressMax : 200;
    final stageSize = maxLevels < 10 ? maxLevels : 10;
    final stageStart = cleared >= maxLevels
        ? (maxLevels > stageSize ? ((maxLevels - 1) ~/ 10) * 10 : 0)
        : (cleared ~/ 10) * 10;
    final stageEnd = math.min(stageStart + 10, maxLevels);
    final stageSpan = (stageEnd - stageStart).clamp(1, 10);
    final stageCleared = (cleared - stageStart).clamp(0, stageSpan);
    final progress = (stageCleared / stageSpan).clamp(0.0, 1.0);
    final lessonNum = target.nextLevel;
    final rawStars = target.subtype != null
        ? user.starRatings[target.subtype!.name]
        : null;
    var earnedStars = 0;
    rawStars?.forEach((key, value) {
      final lv = int.tryParse(key);
      if (lv != null && lv >= 1 && lv <= maxLevels && value > 0) {
        earnedStars += value.clamp(0, 3);
      }
    });
    final pct = (progress * 100).round();

    final mascotKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final buddyName = VowlAssets.resolveBuddyDisplayName(
      mascotKey,
      customNickname: user.getBuddyNickname(),
    );
    final gearReady = canAffordNewGear(user);
    final showReferralHint =
        isNewUser &&
        user.pendingReferralCode != null &&
        user.pendingReferralCode!.isNotEmpty &&
        !user.hasClaimedReferral;
    final doubleXpLabel = ContinueLearningHelpers.formatDoubleXpLabel(context, user);
    final telemetry = _resolveTelemetry(
      context,
      user: user,
      target: target,
      lessonNum: lessonNum,
      showReferralHint: showReferralHint,
      doubleXpLabel: doubleXpLabel,
    );

    final totalBuddies = VowlAssets.mascotMap.length;
    final unlockedBuddies = VowlAssets.mascotMap.keys
        .where((id) => user.vowlOwnedMascots.contains(id))
        .length;
    final buddyCount = '$unlockedBuddies/$totalBuddies';
    final (buddyStatus, buddyTone) = gearReady
        ? (
            context.tr('home.buddy_new_gear', fallback: 'new gear'),
            HeroTelemetryTone.positive,
          )
        : (
            context.tr('home.buddy_unlocked_label', fallback: 'unlocked'),
            HeroTelemetryTone.neutral,
          );

    final (streakStatus, streakTone) = user.currentStreak > 0
        ? (isTodayActive
              ? (context.tr('home.streak_safe_short', fallback: 'Safe'), HeroTelemetryTone.positive)
              : (context.tr('home.streak_play_short', fallback: 'Play'), HeroTelemetryTone.warning))
        : (hasLostStreak
              ? (context.tr('home.streak_restore_short', fallback: 'Restore'), HeroTelemetryTone.warning)
              : (context.tr('home.streak_start_short', fallback: 'Start'), HeroTelemetryTone.neutral));

    final ctaLabel = isTollLocked
        ? context.tr('home.unlock_lesson_cta', args: [lessonNum.toString()], fallback: 'Unlock Lesson $lessonNum')
        : ((isNewUser || cleared == 0)
              ? context.tr('home.start_lesson_cta', args: [lessonNum.toString()], fallback: 'Start Lesson $lessonNum')
              : context.tr('home.play_lesson_cta', args: [lessonNum.toString()], fallback: 'Play Lesson $lessonNum'));
    final categoryUpper = context
        .tr('categories.${target.category.name}', fallback: CategoryJourneyCatalog.formatCategoryTitle(target.category))
        .toUpperCase();
    final skillTierRaw = user.skillTier?.trim();

    final metaLine = stageStart > 0
        ? context.tr(
            'home.stage_levels_line',
            args: [
              (stageStart + 1).toString(),
              stageEnd.toString(),
              stageCleared.toString(),
              stageSpan.toString(),
            ],
            fallback: 'Lv.${stageStart + 1}–$stageEnd · $stageCleared of $stageSpan',
          )
        : context.tr(
            'home.levels_milestone_line',
            args: [stageCleared.toString(), stageEnd.toString()],
            fallback: '$stageCleared of $stageEnd levels',
          );

    return HeroLessonViewData(
      title: title,
      metaLine: metaLine,
      progressBadge: earnedStars > 0 ? '★ $earnedStars · $pct%' : '$pct%',
      realmBadgeLabel: (isNewUser && skillTierRaw != null && skillTierRaw.isNotEmpty)
          ? '${skillTierRaw.toUpperCase()} · $categoryUpper'
          : categoryUpper,
      telemetryBadge: telemetry.label,
      telemetryTone: telemetry.tone,
      ctaLabel: ctaLabel,
      signalLine: showReferralHint
          ? context.tr('home.referral_lv1_nudge', fallback: 'Complete Level 1 to unlock +100 Referral Bonus Coins')
          : null,
      isSignalPositive: showReferralHint,
      isSignalWarning: false,
      buddyName: buddyName,
      buddyCount: buddyCount,
      buddyStatus: buddyStatus,
      buddyTone: buddyTone,
      streakValue: '${user.currentStreak}d',
      streakStatus: streakStatus,
      streakTone: streakTone,
      mascotKey: mascotKey,
      emotion: hasLostStreak ? 'sad' : (isStreakUrgent ? 'worried' : ((isTodayActive || isNewUser) ? 'happy' : 'thinking')),
      progress: progress,
      segmentCount: 10,
      isTollLocked: isTollLocked,
      isStreakUrgent: isStreakUrgent,
      gearReady: gearReady,
    );
  }
}
