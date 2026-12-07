import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:auto_size_text/auto_size_text.dart';

import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/presentation/painters/modern_segment_path_painter.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/toll_gate_bottom_sheet.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_text_cleaner.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/presentation/phases/phase_progress_indicator.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color00f0ff = Color(0xFF00F0FF);
  static const Color colorcd7f32 = Color(0xFFCD7F32);
}

/// Interactive level node on the category quest map showing status, rank, and connection paths.
class ModernMapNode extends StatefulWidget {
  final int index;
  final int levelNumber;
  final int totalLevels;
  final Offset point;
  final List<Offset> points;
  final double rowSpacing;

  final int unlockedLevels;
  final int completedLevels;
  final bool isPremium;

  final int? justUnlockedLevel;
  final int? celebratingLevel;

  final AnimationController unlockPathController;
  final AnimationController glowController;
  final ConfettiController confettiController;

  final ThemeResult theme;
  final bool isDark;

  final String categoryId;
  final String gameType;

  const ModernMapNode({
    super.key,
    required this.index,
    required this.levelNumber,
    required this.totalLevels,
    required this.point,
    required this.points,
    required this.rowSpacing,
    required this.unlockedLevels,
    required this.completedLevels,
    required this.isPremium,
    required this.justUnlockedLevel,
    required this.celebratingLevel,
    required this.unlockPathController,
    required this.glowController,
    required this.confettiController,
    required this.theme,
    required this.isDark,

    required this.categoryId,
    required this.gameType,
  });

  @override
  State<ModernMapNode> createState() => _ModernMapNodeState();
}

class _ModernMapNodeState extends State<ModernMapNode> {
  final ValueNotifier<({String message, String mascotName})?> _buddySpeechNotifier =
      ValueNotifier(null);
  Timer? _buddyMessageTimer;
  int? _lastCheerIndex;

  @override
  void dispose() {
    _buddyMessageTimer?.cancel();
    if (di.sl.isRegistered<TtsService>()) {
      di.sl<TtsService>().stop();
    }
    _buddySpeechNotifier.dispose();
    super.dispose();
  }

  void _dismissBuddySpeech() {
    _buddyMessageTimer?.cancel();
    _buddySpeechNotifier.value = null;
  }

  Color _getTierColor(int level, bool isTollGate, Color baseColor) {
    if (isTollGate) {
      return Colors.amber;
    } else if (level == 200) {
      return _LocalPalette.color00f0ff; // Legendary / Diamond
    } else if (level >= 150) {
      return AppColors.gold; // Gold
    } else if (level >= 100) {
      return const Color(
        0xFFA0B2C6,
      ); // Premium Ice-Silver (Distinct from locked nodes)
    } else if (level >= 50) {
      return _LocalPalette.colorcd7f32; // Bronze
    }
    return baseColor;
  }

  void _showLockedFeedback(BuildContext context, Color color) {
    HapticFeedback.mediumImpact();
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'category_map.master_previous_levels',
        fallback: 'MASTER PREVIOUS LEVELS TO UNLOCK',
      ),
      type: CustomSnackBarType.info,
    );
  }

  Widget _buildModernSpeechBubble({
    required Color primaryColor,
    required bool isLeft,
    required String message,
    required String mascotName,
  }) {
    final isMidnight =
        widget.isDark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final accentColor = CategoryColors.accessibleAccent(
      primaryColor,
      isDark: widget.isDark,
    );
    final surfaceColor = isMidnight
        ? AppColors.midnightSurface
        : (widget.isDark ? AppColors.slate800 : Colors.white);
    final borderColor = accentColor.withValues(
      alpha: widget.isDark ? 0.42 : 0.30,
    );
    final textColor = widget.isDark ? Colors.white : AppColors.slate900;

    final card = GestureDetector(
      onTap: _dismissBuddySpeech,
      child: CustomPaint(
        painter: _SpeechBubbleCardPainter(
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          isDark: widget.isDark,
          isLeft: isLeft,
        ),
        child: Container(
          padding: EdgeInsets.only(
            top: 10.h,
            bottom: 10.h,
            left: isLeft ? 20.w : 12.w,
            right: !isLeft ? 20.w : 12.w,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.volume_up_rounded,
                    size: 12.r,
                    color: accentColor,
                  ),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        mascotName,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                          letterSpacing: 0.3,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3.h),
              AutoSizeText(
                message,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: textColor,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
                maxLines: 4,
                minFontSize: 9,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );

    return card
        .animate()
        .fadeIn(duration: 180.ms)
        .scale(
          begin: const Offset(0.92, 0.92),
          end: const Offset(1, 1),
          alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
          curve: Curves.easeOutCubic,
          duration: 220.ms,
        );
  }

  Widget _buildMascotMarker(BuildContext context) {
    final user = context.read<AuthBloc>().state.user;
    final mascotId = user?.vowlMascot ?? 'vowl_prime';

    return Semantics(
      button: true,
      label: context.tr(
        'category_map.mascot_marker_action',
        fallback: 'Get a cheer from your mascot',
      ),
      child: GestureDetector(
        onTap: () {
          _buddyMessageTimer?.cancel();
          final mascotName = VowlAssets.resolveBuddyDisplayName(
            mascotId,
            customNickname: user?.getBuddyNickname(mascotId),
            context: context,
          );
          final levelStr = widget.levelNumber.toString();
          final hasCompletedProgress =
              widget.completedLevels > 0 || widget.levelNumber > 1;

          final cheers = <({String key, String fallback, List<String> args})>[
            (
              key: 'category_map.cheer_ready',
              fallback: "Ready for Level {0}? Let's go!",
              args: [levelStr],
            ),
            (
              key: 'category_map.cheer_got_this',
              fallback: "You've got this!",
              args: const [],
            ),
            (
              key: 'category_map.cheer_do_this',
              fallback: "Let's do this!",
              args: const [],
            ),
            (
              key: 'category_map.cheer_looking_good',
              fallback: "Looking good! Let's play!",
              args: const [],
            ),
            (
              key: 'category_map.cheer_here_we_go',
              fallback: 'Level {0}, here we go!',
              args: [levelStr],
            ),
            (
              key: 'category_map.cheer_with_you',
              fallback: '{0} is ready when you are!',
              args: [mascotName],
            ),
            (
              key: 'category_map.cheer_time_for',
              fallback: 'Time for Level {0}!',
              args: [levelStr],
            ),
            if (hasCompletedProgress) ...[
              (
                key: 'category_map.cheer_next_up',
                fallback: 'Nice work! Level {0} is up!',
                args: [levelStr],
              ),
              (
                key: 'category_map.cheer_on_a_roll',
                fallback: 'On a roll! Keep it up!',
                args: const [],
              ),
              (
                key: 'category_map.cheer_waiting',
                fallback: "Great job! Next one's waiting!",
                args: const [],
              ),
            ],
          ];

          final rng = math.Random();
          var pick = rng.nextInt(cheers.length);
          if (cheers.length > 1 && pick == _lastCheerIndex) {
            pick = (pick + 1 + rng.nextInt(cheers.length - 1)) % cheers.length;
          }
          _lastCheerIndex = pick;

          final entry = cheers[pick];
          final fallbackResolved = entry.args.isEmpty
              ? entry.fallback
              : entry.fallback.replaceAll('{0}', entry.args.first);
          final message = context.tr(
            entry.key,
            args: entry.args,
            fallback: fallbackResolved,
          );

          _buddySpeechNotifier.value = (
            message: message,
            mascotName: mascotName,
          );

          final cleanMessage = TtsTextCleaner.clean(message);
          if (cleanMessage.isNotEmpty && di.sl.isRegistered<TtsService>()) {
            di.sl<TtsService>().speak(cleanMessage);
          }

          HapticFeedback.lightImpact();
          _buddyMessageTimer = Timer(const Duration(seconds: 4), () {
            if (mounted) _buddySpeechNotifier.value = null;
          });
        },
        child: ExcludeSemantics(
          child: VowlMascot(
            size: 55.r,
            useFloatingAnimation: true,
            mascotId: mascotId,
            equippedAccessories: user?.effectiveEquippedAccessories,
            level: user?.level ?? 1,
          ).animate().scale(curve: Curves.elasticOut, duration: 500.ms),
        ),
      ),
    );
  }

  Widget _buildMascotSpeechOverlay(BuildContext context, Color fallbackColor) {
    final theme = LevelThemeHelper.of(context, widget.gameType);
    final primaryColor = theme.primaryColor;
    final screenWidth = ScreenUtil().screenWidth;
    final double edgeMargin = 12.w;
    final double mascotGap = 36.r;

    // Pick side cleanly: Left nodes open right, Right nodes open left, and Center
    // nodes lean away from the outgoing path curve (or toward the wider side).
    final bool showOnRight;
    if (widget.point.dx < screenWidth * 0.44) {
      showOnRight = true;
    } else if (widget.point.dx > screenWidth * 0.56) {
      showOnRight = false;
    } else {
      final double rightRoom = screenWidth - widget.point.dx;
      final double leftRoom = widget.point.dx;
      if ((rightRoom - leftRoom).abs() > 8.0) {
        showOnRight = rightRoom >= leftRoom;
      } else if (widget.index + 1 < widget.points.length) {
        showOnRight = widget.points[widget.index + 1].dx <= widget.point.dx;
      } else {
        showOnRight = true;
      }
    }

    final double sideAnchor = showOnRight
        ? (widget.point.dx + mascotGap)
        : ((screenWidth - widget.point.dx) + mascotGap);
    final double availableWidth = (screenWidth - sideAnchor - edgeMargin).clamp(
      96.w,
      204.w,
    );
    final double cardTop = ((widget.rowSpacing - 220.h) / 2 - 4.h).clamp(
      2.h,
      math.max(2.h, widget.rowSpacing - 64.h),
    );

    return ValueListenableBuilder<({String message, String mascotName})?>(
      valueListenable: _buddySpeechNotifier,
      builder: (context, speech, child) {
        if (speech == null) return const SizedBox.shrink();
        return Positioned(
          top: cardTop,
          left: showOnRight ? sideAnchor : null,
          right: !showOnRight ? sideAnchor : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: availableWidth),
            child: _buildModernSpeechBubble(
              primaryColor: primaryColor,
              isLeft: showOnRight,
              message: speech.message,
              mascotName: speech.mascotName,
            ),
          ),
        );
      },
    );
  }

  Widget _buildNodeCircle(
    BuildContext context,
    bool isCurrent,
    bool isCompleted,
    bool isPlayable,
    bool isHalfUnlocked,
    bool isTollGate,
    bool isNextZone,
    Color tierColor,
    Color tierInkColor,
  ) {
    final isMidnight =
        widget.isDark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final darkNodeTop = isMidnight
        ? const Color(0xFF1A1E28)
        : const Color(0xFF262B38);
    final darkNodeBottom = isMidnight
        ? const Color(0xFF12151D)
        : const Color(0xFF1D212B);
    final accentColor = CategoryColors.accessibleAccent(
      widget.theme.primaryColor,
      isDark: widget.isDark,
    );

    Widget circleWidget = Container(
      width: isCurrent ? 96.r : 88.r,
      height: isCurrent ? 96.r : 88.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: (isCompleted || isPlayable || isHalfUnlocked)
              ? [Colors.white, AppColors.slate100]
              : isTollGate
              ? [Colors.amber.shade200, Colors.amber.shade400]
              : isNextZone
              ? [
                  Colors.amber.withValues(alpha: 0.1),
                  Colors.amber.withValues(alpha: 0.3),
                ]
              : [
                  widget.isDark
                      ? Color.lerp(
                          darkNodeTop,
                          accentColor,
                          0.18,
                        )!
                      : Color.lerp(
                          AppColors.slate100,
                          accentColor,
                          0.08,
                        )!,
                  widget.isDark
                      ? Color.lerp(
                          darkNodeBottom,
                          accentColor,
                          0.08,
                        )!
                      : Color.lerp(
                          AppColors.slate100,
                          accentColor,
                          0.03,
                        )!,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color:
                ((isCompleted || isPlayable || isHalfUnlocked)
                        ? tierColor
                        : isTollGate
                        ? Colors.amber
                        : Colors.black)
                    .withValues(alpha: widget.isDark ? 0.45 : 0.2),
            offset: Offset(0, 8.h),
            blurRadius: 15.r,
          ),
        ],
        border: Border.all(
          color: (isCompleted || isPlayable || isHalfUnlocked)
              ? tierColor
              : isTollGate
              ? Colors.amber.shade600
              : isNextZone
              ? Colors.amber.withValues(alpha: 0.4)
              : accentColor.withValues(
                  alpha: widget.isDark ? 0.72 : 0.45,
                ),
          width: 3.r,
        ),
      ),
      child: Container(
        margin: EdgeInsets.all(4.r),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(
                alpha: widget.isDark &&
                        !(isCompleted || isPlayable || isHalfUnlocked)
                    ? 0.08
                    : 0.35,
              ),
              Colors.transparent,
              Colors.black.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: Center(
          child: isTollGate
              ? Icon(
                  Icons.lock_rounded,
                  size: 36.r,
                  color: Colors.white,
                  shadows: const [
                    Shadow(
                      color: Colors.black38,
                      offset: Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                )
              : (isCompleted || isPlayable || isHalfUnlocked)
              ? Padding(
                  padding: EdgeInsets.all(4.r),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          context.tr('home.level_label', fallback: 'LEVEL'),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 8.sp,
                            fontWeight: FontWeight.w900,
                            color: tierInkColor,
                            letterSpacing: 2,
                          ),
                          maxLines: 1,
                        ),
                        Text(
                          "${widget.levelNumber}",
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: (isPlayable || isCompleted ? 32 : 26).sp,
                            fontWeight: FontWeight.w900,
                            color: tierInkColor,
                            height: 0.9,
                            shadows: [
                              Shadow(
                                color: Colors.black38,
                                offset: Offset(0, 2.h),
                                blurRadius: (4.r).clamp(0.0, 50.0),
                              ),
                            ],
                          ),
                          maxLines: 1,
                        ),
                        if (isCompleted) ...[
                          SizedBox(height: 2.h),
                          BlocSelector<AuthBloc, AuthState, int>(
                            selector: (state) =>
                                state.user?.starRatings[widget.gameType]?[widget
                                    .levelNumber
                                    .toString()] ??
                                0,
                            builder: (context, earnedStars) {
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(3, (index) {
                                  final isEarned = index < earnedStars;
                                  return Icon(
                                    Icons.star_rounded,
                                    size: index == 1 ? 14.r : 10.r,
                                    color: isEarned
                                        ? Colors.amber
                                        : Colors.black26,
                                  );
                                }),
                              );
                            },
                          ),
                        ] else if (QuestRegistry.isPhasedGame(
                          widget.gameType,
                        )) ...[
                          SizedBox(height: 2.h),
                          BlocSelector<AuthBloc, AuthState, Set<String>>(
                            selector: (state) =>
                                state.user?.getCompletedPhases(
                                  widget.gameType,
                                  widget.levelNumber,
                                ) ??
                                const {},
                            builder: (context, completedPhases) {
                              return PhaseProgressIndicator(
                                completedPhases: completedPhases,
                                hideIfEmpty: false,
                                activeColor: tierColor,
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : Icon(
                  Icons.lock_rounded,
                  size: 32.r,
                  color: widget.isDark
                      ? accentColor.withValues(alpha: 0.85)
                      : accentColor.withValues(alpha: 0.48),
                ),
        ),
      ),
    );

    if (isCurrent) {
      return AnimatedBuilder(
        animation: widget.glowController,
        builder: (context, child) {
          final glowValue = Curves.easeInOutSine.transform(
            widget.glowController.value,
          );
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: (102 + 16 * glowValue).r,
                height: (102 + 16 * glowValue).r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tierColor.withValues(
                    alpha: 0.12 * (1.0 - glowValue * 0.5),
                  ),
                  border: Border.all(
                    color: tierColor.withValues(alpha: 0.25 + 0.25 * glowValue),
                    width: 2.r,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tierColor.withValues(
                        alpha: 0.15 + 0.15 * glowValue,
                      ),
                      blurRadius: 18.r + 10.r * glowValue,
                      spreadRadius: 2.r + 3.r * glowValue,
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: Offset(0, -6.h * glowValue),
                child: Transform.scale(
                  scale: 1.0 + 0.08 * glowValue,
                  child: child!,
                ),
              ),
            ],
          );
        },
        child: circleWidget,
      );
    }

    return circleWidget;
  }

  @override
  Widget build(BuildContext context) {
    final bool isNodeCompleted = widget.levelNumber <= widget.completedLevels;
    final bool isPrevNodeCompleted = widget.index == 0
        ? true
        : (widget.index <= widget.completedLevels);
    final bool isPlayable =
        widget.levelNumber == widget.completedLevels + 1 &&
        (widget.levelNumber <= widget.unlockedLevels || widget.isPremium);
    final bool isTollGateSegment =
        widget.levelNumber == widget.completedLevels + 1 &&
        widget.levelNumber > widget.unlockedLevels &&
        !widget.isPremium;
    final bool isCurrent = isPlayable || isTollGateSegment;
    final bool isJustUnlocked = widget.levelNumber == widget.justUnlockedLevel;
    final bool isPrevToJustUnlocked =
        widget.justUnlockedLevel != null &&
        widget.levelNumber == widget.justUnlockedLevel! - 1;
    final bool isHalfUnlocked =
        widget.levelNumber > widget.completedLevels + 1 &&
        widget.levelNumber <= widget.unlockedLevels &&
        widget.unlockedLevels > 10;
    final bool isNextZone =
        widget.levelNumber > widget.unlockedLevels + 1 &&
        widget.levelNumber <= widget.unlockedLevels + 3 &&
        !widget.isPremium &&
        widget.completedLevels >= widget.unlockedLevels;
    final bool isUnlockedForClick = isNodeCompleted || isPlayable;
    final Color accentColor = CategoryColors.accessibleAccent(
      widget.theme.primaryColor,
      isDark: widget.isDark,
    );
    final Color circleInkBase = CategoryColors.accessibleAccent(
      widget.theme.primaryColor,
      isDark: false,
    );
    final Color tierColor = _getTierColor(
      widget.levelNumber,
      isTollGateSegment,
      accentColor,
    );
    final Color tierInkColor = _getTierColor(
      widget.levelNumber,
      isTollGateSegment,
      circleInkBase,
    );

    final Animation<double> nodeAnimation;
    if (isCurrent) {
      nodeAnimation = widget.glowController;
    } else {
      nodeAnimation = const AlwaysStoppedAnimation(0);
    }

    // Path progress will be calculated inside the AnimatedBuilder

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([
          nodeAnimation,
          widget.unlockPathController,
        ]),
        builder: (context, child) {
          Widget nodeWidget = child!;

          double incomingProgress = 1.0;
          double outgoingProgress = 1.0;

          if (widget.justUnlockedLevel != null) {
            final double rawValue = Curves.easeInOutSine.transform(
              widget.unlockPathController.value,
            );
            if (isJustUnlocked) {
              incomingProgress = ((rawValue - 0.5) * 2).clamp(0.0, 1.0);
            } else if (isPrevToJustUnlocked) {
              outgoingProgress = (rawValue * 2).clamp(0.0, 1.0);
            }
          }

          if (isJustUnlocked) {
            final double rawValue = Curves.easeInOutSine.transform(
              widget.unlockPathController.value,
            );
            final double popProgress = ((rawValue - 0.74) * (1.0 / 0.26)).clamp(
              0.0,
              1.0,
            );
            final double pulseScale = math.sin(popProgress * math.pi);

            nodeWidget = Transform.scale(
              scale: 1.0 + 0.3 * pulseScale,
              child: nodeWidget,
            );
          }

          return CustomPaint(
            painter: ModernSegmentPathPainter(
              currentPoint: Offset(widget.point.dx, widget.rowSpacing / 2),
              prevPoint: widget.index > 0
                  ? Offset(widget.points[widget.index - 1].dx, 0)
                  : null,
              nextPoint: widget.index < widget.totalLevels - 1
                  ? Offset(
                      widget.points[widget.index + 1].dx,
                      widget.rowSpacing,
                    )
                  : null,
              prevPrevX: widget.index > 1
                  ? widget.points[widget.index - 2].dx
                  : null,
              nextNextX: widget.index < widget.totalLevels - 2
                  ? widget.points[widget.index + 2].dx
                  : null,
              activeColor: tierColor,
              baseColor: accentColor,
              isCompleted: isNodeCompleted,
              isPrevCompleted: isPrevNodeCompleted,
              isFirst: widget.index == 0,
              isLast: widget.index == widget.totalLevels - 1,
              isDark: widget.isDark,
              isTollGate: isTollGateSegment,
              incomingPathProgress: incomingProgress,
              outgoingPathProgress: outgoingProgress,
              glowAnimation: isCurrent ? widget.glowController : null,
            ),
            child: nodeWidget,
          );
        },
        child: SizedBox(
          width: double.infinity,
          height: widget.rowSpacing,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: Offset(
                  widget.point.dx - ScreenUtil().screenWidth / 2,
                  0,
                ),
                child: SizedBox(
                  width: 160.r,
                  height: 220.h,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                    Semantics(
                      button: true,
                      label: context.tr(
                        'games.level_label_short',
                        args: [widget.levelNumber.toString()],
                        fallback: 'Level ${widget.levelNumber}',
                      ),
                      child: ScaleButton(
                        onTap: () async {
                          _dismissBuddySpeech();
                          if (di.sl.isRegistered<TtsService>()) {
                            di.sl<TtsService>().stop();
                          }
                          if (isTollGateSegment) {
                            if (widget.levelNumber >
                                widget.completedLevels + 1) {
                              _showLockedFeedback(context, Colors.amber);
                              return;
                            }
                            TollGateBottomSheet.show(
                              context: context,
                              level: widget.levelNumber,
                              gameType: widget.gameType,
                            );
                            return;
                          }

                          if (!isUnlockedForClick) {
                            _showLockedFeedback(
                              context,
                              widget.theme.primaryColor,
                            );
                            return;
                          }

                          final user = context.read<AuthBloc>().state.user;
                          final completedPhases =
                              user?.getCompletedPhases(
                                widget.gameType,
                                widget.levelNumber,
                              ) ??
                              const {};

                          final isPhasedGame = QuestRegistry.isPhasedGame(
                            widget.gameType,
                          );

                          String targetRoute;
                          if (isPhasedGame &&
                              !completedPhases.contains('learn')) {
                            targetRoute =
                                '/learn?category=${Uri.encodeQueryComponent(widget.categoryId)}&gameType=${Uri.encodeQueryComponent(widget.gameType)}&level=${widget.levelNumber}';
                          } else if (isPhasedGame &&
                              !completedPhases.contains('practice')) {
                            targetRoute =
                                '/practice?category=${Uri.encodeQueryComponent(widget.categoryId)}&gameType=${Uri.encodeQueryComponent(widget.gameType)}&level=${widget.levelNumber}';
                          } else {
                            targetRoute =
                                '/game?category=${Uri.encodeQueryComponent(widget.categoryId)}&gameType=${Uri.encodeQueryComponent(widget.gameType)}&level=${widget.levelNumber}';
                          }

                          await context.push(targetRoute);
                          if (context.mounted) {
                            context.read<AuthBloc>().add(
                              const AuthRefreshUser(),
                            );
                          }
                        },
                        child: ExcludeSemantics(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (isCurrent ||
                                  widget.celebratingLevel == widget.levelNumber)
                                Builder(
                                  builder: (context) {
                                    final isMilestone =
                                        widget.levelNumber == 10 ||
                                        widget.levelNumber == 50 ||
                                        widget.levelNumber == 100 ||
                                        widget.levelNumber == 200;
                                    return IgnorePointer(
                                      child: ConfettiWidget(
                                        confettiController:
                                            widget.confettiController,
                                        blastDirectionality:
                                            BlastDirectionality.explosive,
                                        shouldLoop: false,
                                        emissionFrequency: isMilestone
                                            ? 0.05
                                            : 0.1,
                                        numberOfParticles: isMilestone ? 20 : 5,
                                        gravity: isMilestone ? 0.1 : 0.2,
                                        colors: const [
                                          Colors.green,
                                          Colors.blue,
                                          Colors.pink,
                                          Colors.orange,
                                          Colors.purple,
                                          Colors.amber,
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              _buildNodeCircle(
                                context,
                                isCurrent,
                                isNodeCompleted,
                                isPlayable,
                                isHalfUnlocked,
                                isTollGateSegment,
                                isNextZone,
                                tierColor,
                                tierInkColor,
                              ),
                              PositionedDirectional(
                                top: isCurrent ? 12.r : 10.r,
                                start: isCurrent ? 12.r : 10.r,
                                child: Container(
                                  width: isCurrent ? 40.r : 35.r,
                                  height: isCurrent ? 18.r : 15.r,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.white.withValues(
                                          alpha: widget.isDark &&
                                                  !(isNodeCompleted ||
                                                      isPlayable ||
                                                      isHalfUnlocked)
                                              ? 0.10
                                              : 0.50,
                                        ),
                                        Colors.white.withValues(
                                          alpha: widget.isDark &&
                                                  !(isNodeCompleted ||
                                                      isPlayable ||
                                                      isHalfUnlocked)
                                              ? 0.0
                                              : 0.05,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isCurrent)
                      Positioned(
                        top: 5.h,
                        child: _buildMascotMarker(context)
                            .animate()
                            .fadeIn(duration: 600.milliseconds)
                            .scale(
                              delay: 200.milliseconds,
                              curve: Curves.elasticOut,
                            ),
                      ),
                  ],
                ),
              ),
            ),
              if (isCurrent)
                _buildMascotSpeechOverlay(context, widget.theme.primaryColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeechBubbleClipper extends CustomClipper<Path> {
  final bool isLeft;
  _SpeechBubbleClipper({required this.isLeft});

  @override
  Path getClip(Size size) {
    final double r = 14.r;
    final double tailW = 8.w;

    final path = Path();
    if (isLeft) {
      path.moveTo(tailW + r, 0);
      path.lineTo(size.width - r, 0);
      path.arcToPoint(Offset(size.width, r), radius: Radius.circular(r));
      path.lineTo(size.width, size.height - r);
      path.arcToPoint(
        Offset(size.width - r, size.height),
        radius: Radius.circular(r),
      );
      path.lineTo(tailW + r, size.height);
      path.arcToPoint(
        Offset(tailW, size.height - r),
        radius: Radius.circular(r),
      );
      path.lineTo(tailW, size.height - r - 6.h);
      path.lineTo(0, size.height - r - 2.h);
      path.lineTo(tailW, size.height - r - 18.h);
      path.lineTo(tailW, r);
      path.arcToPoint(Offset(tailW + r, 0), radius: Radius.circular(r));
    } else {
      path.moveTo(r, 0);
      path.lineTo(size.width - tailW - r, 0);
      path.arcToPoint(
        Offset(size.width - tailW, r),
        radius: Radius.circular(r),
      );
      path.lineTo(size.width - tailW, size.height - r - 18.h);
      path.lineTo(size.width, size.height - r - 2.h);
      path.lineTo(size.width - tailW, size.height - r - 6.h);
      path.lineTo(size.width - tailW, size.height - r);
      path.arcToPoint(
        Offset(size.width - tailW - r, size.height),
        radius: Radius.circular(r),
      );
      path.lineTo(r, size.height);
      path.arcToPoint(Offset(0, size.height - r), radius: Radius.circular(r));
      path.lineTo(0, r);
      path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _SpeechBubbleClipper oldClipper) =>
      oldClipper.isLeft != isLeft;
}

class _SpeechBubbleCardPainter extends CustomPainter {
  final Color surfaceColor;
  final Color borderColor;
  final bool isDark;
  final bool isLeft;

  const _SpeechBubbleCardPainter({
    required this.surfaceColor,
    required this.borderColor,
    required this.isDark,
    required this.isLeft,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _SpeechBubbleClipper(isLeft: isLeft).getClip(size);

    canvas.drawPath(
      path.shift(Offset(0, 3.h)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.34 : 0.10)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7.r),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = surfaceColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25.r,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechBubbleCardPainter oldDelegate) =>
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.isDark != isDark ||
      oldDelegate.isLeft != isLeft;
}
