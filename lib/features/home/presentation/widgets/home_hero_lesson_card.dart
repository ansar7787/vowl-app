import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_helpers.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_buddy_streak_split.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_lesson_actions.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_lesson_logic.dart';

/// Distraction-free Clean-White Swiss Bento Hero Lesson Stage (`HomeHeroLessonCard`).
class HomeHeroLessonCard extends StatefulWidget {
  final UserEntity? user;
  final bool isLoading;

  const HomeHeroLessonCard({
    super.key,
    required UserEntity this.user,
    this.isLoading = false,
  });

  const HomeHeroLessonCard.shimmer({super.key}) : user = null, isLoading = true;

  @override
  State<HomeHeroLessonCard> createState() => _HomeHeroLessonCardState();
}

class _HomeHeroLessonCardState extends State<HomeHeroLessonCard> {
  late ResumeTarget _target;

  @override
  void initState() {
    super.initState();
    _target = widget.user != null && !widget.isLoading
        ? ResumeTargetResolver.resolvePrimary(widget.user!)
        : const ResumeTarget(
            category: QuestType.vocabulary,
            subtype: null,
            nextLevel: 1,
            progressCount: 0,
            progressMax: 20,
          );
  }

  @override
  void didUpdateWidget(covariant HomeHeroLessonCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final prev = oldWidget.user;
    final curr = widget.user;
    if (curr != null && !widget.isLoading) {
      final targetInputsChanged =
          oldWidget.isLoading != widget.isLoading ||
          prev == null ||
          prev.id != curr.id ||
          prev.totalLevelsCompleted != curr.totalLevelsCompleted ||
          prev.completedLevels != curr.completedLevels ||
          prev.recentActivities != curr.recentActivities ||
          prev.phaseProgress != curr.phaseProgress ||
          prev.skillTier != curr.skillTier;
      if (targetInputsChanged) {
        _target = ResumeTargetResolver.resolvePrimary(curr);
      }
    }
  }

  void _openBuddyNest() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playMascotInteraction();
      }
    } catch (_) {}
    context.push(AppRouter.vowlMascotRoute);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading || widget.user == null) {
      return const HomeHeroLessonSkeleton();
    }

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final user = widget.user!;
    final view = HeroLessonViewData.resolve(
      context,
      user: user,
      target: _target,
      isDark: isDark,
    );

    final brandIndigo = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final brandIndigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final categoryAccent = CategoryColors.accessibleAccent(
      CategoryColors.forCategory(_target.category.name),
      isDark: isDark,
    );
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final goldInk = amberInk;
    Color resolveToneColor(HeroTelemetryTone tone, Color neutral) {
      return switch (tone) {
        HeroTelemetryTone.brand => brandIndigoInk,
        HeroTelemetryTone.positive => emeraldInk,
        HeroTelemetryTone.warning => amberInk,
        HeroTelemetryTone.gold => goldInk,
        HeroTelemetryTone.neutral => neutral,
      };
    }

    final telemetryColor = resolveToneColor(
      view.telemetryTone,
      tokens.textSecondary,
    );
    final signalColor = view.isSignalPositive
        ? emeraldInk
        : (view.isSignalWarning ? amberInk : goldInk);

    return RepaintBoundary(
      child: VowlBentoCard(
        borderRadius: 16,
        borderColor: tokens.border,
        backgroundColor: tokens.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroLessonMetaRow(
              realmLabel: view.realmBadgeLabel,
              realmDotColor: categoryAccent,
              telemetryLabel: view.telemetryBadge,
              telemetryColor: telemetryColor,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    view.title,
                    softWrap: true,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      letterSpacing: -0.35,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  VowlSegmentedBar(
                    progress: view.progress,
                    segments: 10,
                    height: 7,
                    gap: 4,
                    radius: 3,
                    activeColor: brandIndigo,
                    trackColor: tokens.surfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          view.metaLine,
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          view.progressBadge,
                          softWrap: true,
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: view.progress > 0
                                ? brandIndigoInk
                                : tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (view.signalLine != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: signalColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            view.signalLine!,
                            softWrap: true,
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: signalColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            HeroBuddyStreakSplit(
              user: user,
              buddyName: view.buddyName,
              buddyCount: view.buddyCount,
              buddyStatus: view.buddyStatus,
              buddyStatusColor: view.gearReady
                  ? tokens.textPrimary
                  : tokens.textSecondary,
              streakValue: view.streakValue,
              streakStatus: view.streakStatus,
              streakStatusColor: resolveToneColor(
                view.streakTone,
                tokens.textSecondary,
              ),
              mascotKey: view.mascotKey,
              emotion: view.emotion,
              gearReady: view.gearReady,
              emeraldInk: emeraldInk,
              onBuddyTap: _openBuddyNest,
              onStreakTap: () {
                if (di.sl.isRegistered<HapticService>()) {
                  di.sl<HapticService>().selection();
                }
                context.push(AppRouter.streakRoute);
              },
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                border: Border(
                  top: BorderSide(color: tokens.border, width: 1.0),
                ),
              ),
              child: HeroStageActionsRow(
                ctaLabel: view.ctaLabel,
                isTollLocked: view.isTollLocked,
                brandIndigo: brandIndigo,
                onPrimaryTap: () => ContinueLearningHelpers.launchPrimaryTarget(
                  context,
                  user: user,
                  target: _target,
                  shouldPlayStreakFlame: view.isStreakUrgent,
                ),
                onMapTap: () =>
                    ContinueLearningHelpers.openLevelMap(context, _target),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
