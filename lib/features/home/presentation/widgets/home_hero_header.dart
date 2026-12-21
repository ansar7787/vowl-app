import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_helpers.dart';
import 'package:vowl/features/home/presentation/widgets/home_trio_hud.dart';

/// Resolves a whitespace-normalized display name for Home headers.
/// Displays up to 22 characters verbatim without shrinking or truncation;
/// names exceeding 22 characters clip cleanly with trailing ellipsis (`...`).
String resolveHomeDisplayName(BuildContext context, UserEntity user) {
  final rawName =
      (user.displayName != null && user.displayName!.trim().isNotEmpty)
      ? user.displayName!.trim()
      : user.getSafeDisplayName(
          fallback: context.tr(
            'home.default_seeker_name',
            fallback: 'Learner',
          ),
        );
  final normalized = rawName.replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.length <= 22) return normalized;
  return '${normalized.substring(0, 22).trimRight()}...';
}

/// Clean-White Swiss Bento Command Header (`~52dp` single row on standard
/// phones, responsive stacking without ellipsis or overlap on long names / 2.0x).
class HomeHeroHeader extends StatelessWidget {
  final UserEntity user;
  final Key? coinsKey;

  const HomeHeroHeader({super.key, required this.user, this.coinsKey});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;

    final safeExp = user.totalExp > 0 ? user.totalExp : 0;
    const xpPerLevel = UserGameConstants.kXpPerLevel;
    final xpInLevel = safeExp % xpPerLevel;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final goldBorder = isDark ? AppColors.goldLight : AppColors.gold;
    final isProOrElite = user.isPremium || user.level >= 50;
    final accentColor = isProOrElite ? amberInk : colorScheme.primary;
    final frameBorderColor = isProOrElite ? goldBorder : tokens.border;
    final frameBorderWidth = isProOrElite ? 1.25 : 1.0;

    final displayName = resolveHomeDisplayName(context, user);
    final doubleXpLabel = ContinueLearningHelpers.formatDoubleXpLabel(
      context,
      user,
    );
    final String? statusLabel =
        doubleXpLabel ??
        (user.streakFreezes > 0
            ? context.tr(
                'home.shield_count_pill',
                args: [user.streakFreezes.toString()],
                fallback: 'Shield ×${user.streakFreezes}',
              )
            : null);
    final Color statusColor = doubleXpLabel != null
        ? amberInk
        : (isDark ? AppColors.blue300 : AppColors.blue500);

    final avatarTile = Semantics(
      button: true,
      label: context.tr(
        'home.avatar_semantics_label',
        fallback: 'Profile, Level {0}',
        args: [user.level.toString()],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          _triggerHaptic();
          context.go(AppRouter.profileRoute);
        },
        child: Container(
          width: 44,
          height: 44,
          padding: EdgeInsets.all(frameBorderWidth),
          decoration: BoxDecoration(
            color: frameBorderColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: isProOrElite
              ? Container(
                  padding: const EdgeInsets.all(1.25),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(10.75),
                  ),
                  child: UserAvatar(
                    photoUrl: user.photoUrl,
                    size: 39,
                    borderRadius: 9.5,
                    backgroundColor: tokens.bentoCompartment,
                    fallbackIcon: Icons.person_rounded,
                    iconColor: accentColor,
                    iconSize: 20,
                  ),
                )
              : UserAvatar(
                  photoUrl: user.photoUrl,
                  size: 42,
                  borderRadius: 11,
                  backgroundColor: tokens.bentoCompartment,
                  fallbackIcon: Icons.person_rounded,
                  iconColor: tokens.textPrimary,
                  iconSize: 20,
                ),
        ),
      ),
    );

    final hudCluster = HomeTrioHudCapsule(
      user: user,
      coinsKey: coinsKey,
      onHaptic: _triggerHaptic,
      showTranslateLabel: displayName.length <= 12,
    );

    final levelBadgeText = context.tr(
      'home.level_badge_short',
      args: [user.level.toString()],
      fallback: 'Lv.${user.level}',
    );
    final xpLineText = context.tr(
      'home.xp_progress_short',
      args: [xpInLevel.toString(), xpPerLevel.toString()],
      fallback: '$xpInLevel/$xpPerLevel XP',
    );

    final telemetryBase = textTheme.labelSmall?.copyWith(
      fontSize: 11.5,
      height: 1.2,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final levelLine = Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Wrap(
        spacing: 4,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            levelBadgeText,
            style: telemetryBase?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text('·', style: telemetryBase?.copyWith(color: tokens.textTertiary)),
          Text(
            xpLineText,
            softWrap: true,
            style: telemetryBase?.copyWith(color: tokens.textSecondary),
          ),
          if (statusLabel != null)
            Text(
              '· $statusLabel',
              softWrap: true,
              style: telemetryBase?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );

    final nameText = Text(
      displayName,
      softWrap: true,
      style: textTheme.titleSmall?.copyWith(
        fontSize: 15,
        height: 1.2,
        color: tokens.textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final singleRowCommandBar =
            constraints.maxWidth >= 260 && scale < 1.45;

        if (singleRowCommandBar) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              avatarTile,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [nameText, levelLine],
                ),
              ),
              const SizedBox(width: 8),
              hudCluster,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                avatarTile,
                const SizedBox(width: 10),
                Expanded(child: nameText),
                const SizedBox(width: 8),
                hudCluster,
              ],
            ),
            const SizedBox(height: 6),
            levelLine,
          ],
        );
      },
    );
  }

  void _triggerHaptic() {
    try {
      di.sl<HapticService>().selection();
    } catch (e) {
      if (kDebugMode) debugPrint('HomeHeroHeader: haptics unavailable: $e');
    }
  }
}
