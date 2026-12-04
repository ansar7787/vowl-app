import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:vowl/core/utils/discovery_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Derives a contrast-safe foreground tint for category/activity icons and tags
/// against dark (`#131A29` / `#0B0F19`) and light (`#FFFFFF`) card surfaces.
Color _accessibleAccent(Color color, bool isDark) {
  final hsl = HSLColor.fromColor(color);
  if (isDark) {
    return hsl
        .withLightness(hsl.lightness < 0.72 ? 0.72 : hsl.lightness)
        .withSaturation(hsl.saturation > 0.85 ? 0.85 : hsl.saturation)
        .toColor();
  }
  return hsl
      .withLightness(hsl.lightness > 0.36 ? 0.36 : hsl.lightness)
      .toColor();
}

/// Discovery Hub / Daily Practice widget presenting curated quest sequences in an Apex Cockpit layout:
/// - Flagship Hero Card: Adaptive "Smart Focus" recommendation.
/// - 3-Cell Superpower Row: Daily Workout, Rapid Recall, and Sentence Lab.
///
/// Features real-world daily completion status:
/// - Completing a sequence records today's date in local storage.
/// - Cards reflect "COMPLETED TODAY ✓" / "COMPLETED ✓" with emerald accents.
/// - Automatically resets the next day at midnight (date-based comparison).
/// - Unlocked for unlimited re-practice at any time without blocking eager learners.
/// - 100% visible with zero horizontal swiping, zero battery-draining loops,
///   and zero text clipping or ellipses on narrow viewports.
class DiscoveryDeck extends StatefulWidget {
  /// Global notifier to trigger UI refresh across any mounted [DiscoveryDeck]
  /// when a sequence finishes without needing full route rebuilding.
  static final ValueNotifier<int> dailyCompletionNotifier = ValueNotifier<int>(
    0,
  );

  /// Notifies all active [DiscoveryDeck] instances to refresh their daily completion state.
  static void notifySequenceCompleted() {
    dailyCompletionNotifier.value++;
  }

  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Callback executed when tapping to launch a discovered quest.
  final ValueChanged<String> onLaunchQuest;

  /// Creates a [DiscoveryDeck] for [user].
  const DiscoveryDeck({
    super.key,
    required this.user,
    required this.onLaunchQuest,
  });

  @override
  State<DiscoveryDeck> createState() => _DiscoveryDeckState();
}

class _DiscoveryDeckState extends State<DiscoveryDeck> {
  Map<String, bool> _completedSequences = const {
    'smart_focus': false,
    'daily_workout': false,
    'rapid_recall': false,
    'sentence_lab': false,
  };

  @override
  void initState() {
    super.initState();
    DiscoveryDeck.dailyCompletionNotifier.addListener(_refreshCompletion);
    _refreshCompletion();
  }

  @override
  void didUpdateWidget(DiscoveryDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _refreshCompletion();
    }
  }

  @override
  void dispose() {
    DiscoveryDeck.dailyCompletionNotifier.removeListener(_refreshCompletion);
    super.dispose();
  }

  Future<void> _refreshCompletion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final userId = widget.user.id;
      final newMap = <String, bool>{};
      for (final id in [
        'smart_focus',
        'daily_workout',
        'rapid_recall',
        'sentence_lab',
      ]) {
        final legacyId = DiscoveryHelper.legacySequenceId(id);
        final val =
            prefs.getString('vowl_sequence_completed_${id}_$userId') ??
            prefs.getString('vowl_sequence_completed_${id}_guest');
        final legacyVal =
            prefs.getString('vowl_sequence_completed_${legacyId}_$userId') ??
            prefs.getString('vowl_sequence_completed_${legacyId}_guest');
        newMap[id] = val == todayStr || legacyVal == todayStr;
      }
      if (mounted) {
        setState(() {
          _completedSequences = newMap;
        });
      }
    } catch (_) {}
  }

  void _triggerHaptic() {
    try {
      di.sl<HapticService>().selection();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmartFocusDone = _completedSequences['smart_focus'] ?? false;
    final isDailyWorkoutDone = _completedSequences['daily_workout'] ?? false;
    final isRapidRecallDone = _completedSequences['rapid_recall'] ?? false;
    final isSentenceLabDone = _completedSequences['sentence_lab'] ?? false;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Flagship Hero Card: Adaptive "Smart Focus"
          _HeroFlagshipQuestCard(
            isDark: isDark,
            isCompleted: isSmartFocusDone,
            title: context.tr(
              'home.discovery_smartfocus_title',
              fallback: 'Smart Focus',
            ),
            badge: isSmartFocusDone
                ? context.tr(
                    'home.discovery_completed_badge',
                    fallback: 'COMPLETED TODAY ✓',
                  )
                : context.tr(
                    'home.discovery_smartfocus_badge',
                    fallback: 'Adaptive AI',
                  ),
            subtitle: context.tr(
              'home.discovery_smartfocus_subtitle',
              fallback: 'Targeted practice for your weakest skills',
            ),
            onTap: () {
              _triggerHaptic();
              widget.onLaunchQuest('smart_focus');
            },
          ),

          SizedBox(height: 10.h),

          // 2. 3-Cell Superpower Row
          Row(
            children: [
              // Cell 1: Daily Workout
              Expanded(
                child: _DiscoverySubCell(
                  isDark: isDark,
                  isCompleted: isDailyWorkoutDone,
                  icon: Icons.auto_awesome_motion_rounded,
                  color: const Color(0xFF06B6D4), // Cyan
                  title: context.tr(
                    'home.discovery_dailyworkout_title',
                    fallback: 'Daily Workout',
                  ),
                  tag: isDailyWorkoutDone
                      ? context.tr(
                          'home.discovery_completed_today',
                          fallback: 'COMPLETED ✓',
                        )
                      : context.tr(
                          'home.discovery_dailyworkout_tag',
                          fallback: '2 Steps',
                        ),
                  onTap: () {
                    _triggerHaptic();
                    widget.onLaunchQuest('daily_workout');
                  },
                ),
              ),
              SizedBox(width: 8.w),

              // Cell 2: Rapid Recall
              Expanded(
                child: _DiscoverySubCell(
                  isDark: isDark,
                  isCompleted: isRapidRecallDone,
                  icon: Icons.bolt_rounded,
                  color: IllustrationColors.warmOrange,
                  title: context.tr(
                    'home.discovery_rapidrecall_title',
                    fallback: 'Rapid Recall',
                  ),
                  tag: isRapidRecallDone
                      ? context.tr(
                          'home.discovery_completed_today',
                          fallback: 'COMPLETED ✓',
                        )
                      : context.tr(
                          'home.discovery_rapidrecall_tag',
                          fallback: 'Speed Drill',
                        ),
                  onTap: () {
                    _triggerHaptic();
                    widget.onLaunchQuest('rapid_recall');
                  },
                ),
              ),
              SizedBox(width: 8.w),

              // Cell 3: Sentence Lab
              Expanded(
                child: _DiscoverySubCell(
                  isDark: isDark,
                  isCompleted: isSentenceLabDone,
                  icon: Icons.architecture_rounded,
                  color: AppColors.emerald500,
                  title: context.tr(
                    'home.discovery_sentencelab_title',
                    fallback: 'Sentence Lab',
                  ),
                  tag: isSentenceLabDone
                      ? context.tr(
                          'home.discovery_completed_today',
                          fallback: 'COMPLETED ✓',
                        )
                      : context.tr(
                          'home.discovery_sentencelab_tag',
                          fallback: 'Syntax',
                        ),
                  onTap: () {
                    _triggerHaptic();
                    widget.onLaunchQuest('sentence_lab');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hero flagship horizon card for personalized adaptive recommendations.
class _HeroFlagshipQuestCard extends StatelessWidget {
  final bool isDark;
  final bool isCompleted;
  final String title;
  final String badge;
  final String subtitle;
  final VoidCallback onTap;

  const _HeroFlagshipQuestCard({
    required this.isDark,
    required this.title,
    required this.badge,
    required this.subtitle,
    required this.onTap,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isMidnight = context.isMidnight;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : tokens.surface);
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final cardBorder = isCompleted
        ? AppColors.emerald500.withValues(alpha: isDark ? 0.30 : 0.24)
        : (isMidnight
              ? Colors.white.withValues(alpha: 0.14)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : tokens.border));

    return Semantics(
      button: true,
      label: '$title, $badge, $subtitle. Double tap to start quest sequence.',
      child: ScaleButton(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(
              color: cardBorder,
              width: 1.r,
            ),
          ),
          child: Row(
            children: [
              // Leading Halo Icon with overlaid completion badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42.r,
                    height: 42.r,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.indigo500.withValues(
                              alpha: isDark ? 0.20 : 0.12,
                            )
                          : AppColors.indigo500.withValues(
                              alpha: isDark ? 0.18 : 0.10,
                            ),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isCompleted
                            ? AppColors.emerald500.withValues(
                                alpha: isDark ? 0.45 : 0.30,
                              )
                            : indigoAccent.withValues(
                                alpha: isDark ? 0.35 : 0.24,
                              ),
                        width: 1.r,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.lightbulb_rounded,
                        size: 22.r,
                        color: indigoAccent,
                      ),
                    ),
                  ),
                  if (isCompleted)
                    PositionedDirectional(
                      top: -4.r,
                      end: -4.r,
                      child: Container(
                        width: 16.r,
                        height: 16.r,
                        decoration: BoxDecoration(
                          color: AppColors.emerald600,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cardBg,
                            width: 2.r,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.emerald500.withValues(
                                alpha: 0.45,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 10.r,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(width: 12.w),

              // Title, Badge, and Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6.w,
                      runSpacing: 2.h,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? AppColors.emerald500.withValues(
                                    alpha: isDark ? 0.22 : 0.14,
                                  )
                                : AppColors.indigo500.withValues(
                                    alpha: isDark ? 0.20 : 0.12,
                                  ),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            badge.toUpperCase(),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w800,
                              color: isCompleted ? emeraldAccent : indigoAccent,
                              letterSpacing: 0.4,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        color: tokens.textSecondary,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      softWrap: true,
                    ),
                  ],
                ),
              ),

              SizedBox(width: 10.w),

              // Action Pill
              Container(
                padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.emerald600
                      : AppColors.indigo500,
                  borderRadius: BorderRadius.circular(100.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr('home.play', fallback: 'Play'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      isCompleted
                          ? Icons.replay_rounded
                          : (isRtl
                                ? Icons.arrow_back_ios_new_rounded
                                : Icons.arrow_forward_ios_rounded),
                      size: isCompleted ? 13.r : 10.r,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact superpower quest cell for the 3-column row.
class _DiscoverySubCell extends StatelessWidget {
  final bool isDark;
  final bool isCompleted;
  final IconData icon;
  final Color color;
  final String title;
  final String tag;
  final VoidCallback onTap;

  const _DiscoverySubCell({
    required this.isDark,
    required this.icon,
    required this.color,
    required this.title,
    required this.tag,
    required this.onTap,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isMidnight = context.isMidnight;
    final accent = _accessibleAccent(color, isDark);
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : tokens.surface);
    final cardBorder = isCompleted
        ? AppColors.emerald500.withValues(alpha: isDark ? 0.30 : 0.24)
        : (isMidnight
              ? Colors.white.withValues(alpha: 0.14)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : tokens.border));

    return Semantics(
      button: true,
      label: '$title, $tag. Double tap to start quest.',
      child: ScaleButton(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 11.h),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: cardBorder,
              width: 1.r,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Halo Icon with overlaid completion badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 30.r,
                    height: 30.r,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? color.withValues(alpha: isDark ? 0.20 : 0.12)
                          : color.withValues(alpha: isDark ? 0.16 : 0.10),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isCompleted
                            ? AppColors.emerald500.withValues(
                                alpha: isDark ? 0.40 : 0.25,
                              )
                            : accent.withValues(alpha: isDark ? 0.32 : 0.22),
                        width: 1.r,
                      ),
                    ),
                    child: Center(
                      child: Icon(icon, size: 16.r, color: accent),
                    ),
                  ),
                  if (isCompleted)
                    PositionedDirectional(
                      top: -4.r,
                      end: -4.r,
                      child: Container(
                        width: 14.r,
                        height: 14.r,
                        decoration: BoxDecoration(
                          color: AppColors.emerald600,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cardBg,
                            width: 1.5.r,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.emerald500.withValues(
                                alpha: 0.45,
                              ),
                              blurRadius: 5,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 9.r,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 6.h),

              // Title (with scale-down fit to prevent any wrapping or overflow)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                ),
              ),
              SizedBox(height: 2.h),

              // Tag / Quest Count / Completion Status
              FittedBox(
                fit: BoxFit.scaleDown,
                child: isCompleted
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 11.r,
                            color: emeraldAccent,
                          ),
                          SizedBox(width: 3.w),
                          Text(
                            tag,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w800,
                              color: emeraldAccent,
                            ),
                            maxLines: 1,
                          ),
                        ],
                      )
                    : Text(
                        tag,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                        maxLines: 1,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
