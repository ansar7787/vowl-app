import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// 50/50 Split Clean Swiss Bento Telemetry Strip (`Buddy` | `Streak`) inside
/// `HomeHeroLessonCard`, giving both companions equal `1px`-hairlined space.
class HeroBuddyStreakSplit extends StatelessWidget {
  final UserEntity user;
  final String buddyName;
  final String buddyCount;
  final String buddyStatus;
  final Color buddyStatusColor;
  final String streakValue;
  final String streakStatus;
  final Color streakStatusColor;
  final String mascotKey;
  final String emotion;
  final bool gearReady;
  final Color emeraldInk;
  final VoidCallback onBuddyTap;
  final VoidCallback onStreakTap;

  const HeroBuddyStreakSplit({
    super.key,
    required this.user,
    required this.buddyName,
    required this.buddyCount,
    required this.buddyStatus,
    required this.buddyStatusColor,
    required this.streakValue,
    required this.streakStatus,
    required this.streakStatusColor,
    required this.mascotKey,
    required this.emotion,
    required this.gearReady,
    required this.emeraldInk,
    required this.onBuddyTap,
    required this.onStreakTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final flameColor = isDark ? AppColors.amber400 : AppColors.amber600;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    final buddyCell = Semantics(
      button: true,
      label: gearReady
          ? '$buddyName · $buddyCount $buddyStatus · ${context.tr('home.gear_ready', fallback: 'Gear ready')}'
          : '$buddyName · $buddyCount $buddyStatus',
      child: InkWell(
        onTap: onBuddyTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Center(
                      child: BuddyAvatar(
                        buddyKey: mascotKey,
                        emotion: emotion,
                        equipped: user.effectiveEquippedAccessories,
                        size: 26,
                      ),
                    ),
                    if (gearReady)
                      PositionedDirectional(
                        top: -3,
                        end: -3,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: emeraldInk,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: tokens.surface,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      buddyName.toUpperCase(),
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: buddyCount,
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: emeraldInk,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          TextSpan(
                            text: ' $buddyStatus',
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: buddyStatusColor,
                            ),
                          ),
                        ],
                      ),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final streakCell = Semantics(
      button: true,
      label: context.tr(
        'home.streak_label',
        fallback: 'Current Streak: {0} days',
        args: [user.currentStreak.toString()],
      ),
      child: InkWell(
        onTap: onStreakTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: 16,
                  color: flameColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr('home.streak_kpi_label', fallback: 'STREAK'),
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: streakValue,
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          TextSpan(
                            text: ' · $streakStatus',
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: streakStatusColor,
                            ),
                          ),
                        ],
                      ),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 305 || textScale >= 1.35) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                buddyCell,
                Container(height: 1.0, color: tokens.border),
                streakCell,
              ],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: buddyCell),
                Container(width: 1.0, color: tokens.border),
                Expanded(child: streakCell),
              ],
            ),
          );
        },
      ),
    );
  }
}
