import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:auto_size_text/auto_size_text.dart';

/// Premium glassmorphic dialog panel for success briefings, exit confirmations,
/// and life-rescue actions. Rendering-tick animations are isolated behind
/// [RepaintBoundary] to prevent full-dialog repaints.
class ModernGameDialog extends StatelessWidget {
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onButtonPressed;
  final VoidCallback? onSecondaryPressed;
  final String? secondaryButtonText;
  final VoidCallback? onAdAction;
  final String? adButtonText;
  final bool isSuccess;
  final bool isRescueLife;
  final bool isExitConfirmation;
  final Widget? customIcon;

  const ModernGameDialog({
    super.key,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onButtonPressed,
    this.onSecondaryPressed,
    this.secondaryButtonText,
    this.onAdAction,
    this.adButtonText,
    this.isSuccess = true,
    this.isRescueLife = false,
    this.isExitConfirmation = false,
    this.customIcon,
    this.starsListener, // Optional ValueNotifier for reactive stars
  });

  final ValueNotifier<int>? starsListener;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isSuccess ? AppColors.emerald500 : AppColors.rose500;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: GlassTile(
        borderRadius: BorderRadius.circular(28.r),
        padding: EdgeInsets.zero,
        blur: 20,
        glassOpacity: isDark ? 0.1 : 0.6,
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.cardSpacious),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              // ── Icon / mascot ─────────────────────────────────────────
              RepaintBoundary(
                child:
                    Container(
                      padding: EdgeInsets.all(16.r),
                      decoration: BoxDecoration(
                        color:
                            (isExitConfirmation
                                    ? AppColors.amber500
                                    : (customIcon != null
                                          ? AppColors.amber500
                                          : primaryColor))
                                .withValues(alpha: isExitConfirmation ? 0.14 : 0.1),
                        shape: BoxShape.circle,
                      ),
                      child:
                          customIcon ??
                          (isExitConfirmation
                              ? _CompanionDialogMascot(
                                  size: 82.r,
                                  state: VowlMascotState.sad,
                                )
                              : (isSuccess
                                    ? _CompanionDialogMascot(
                                        size: 80.r,
                                        state: VowlMascotState.happy,
                                      )
                                    : Icon(
                                        Icons.heart_broken_rounded,
                                        color: primaryColor,
                                        size: 48.r,
                                      ))),
                    ).animateIf(
                      context,
                      (w) => w.animate().scale(
                        delay: 200.ms,
                        duration: 500.ms,
                        curve: Curves.elasticOut,
                      ),
                    ),
              ),

              SizedBox(height: 24.h),

              // ── Title ─────────────────────────────────────────────────
              AutoSizeText(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                minFontSize: 16,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : AppColors.slate800,
                ),
              ),

              if (starsListener != null) ...[
                SizedBox(height: 16.h),
                ValueListenableBuilder<int>(
                  valueListenable: starsListener!,
                  builder: (context, stars, _) {
                    return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (index) {
                            final isEarned = index < stars;
                            return Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4.w),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // 1. Static grey background placeholder
                                  Icon(
                                    Icons.star_rounded,
                                    size: index == 1 ? 50.r : 40.r,
                                    color: isDark
                                        ? Colors.white12
                                        : Colors.black12,
                                  ),
                                  // 2. Golden star that sequentially scales in if earned
                                  if (isEarned)
                                    Icon(
                                          Icons.star_rounded,
                                          size: index == 1 ? 50.r : 40.r,
                                          color: AppColors.gold,
                                        ).animateIf(
                                          context,
                                          (w) => w
                                              .animate(key: ValueKey(stars))
                                              .scale(
                                                begin: const Offset(0, 0),
                                                end: const Offset(1, 1),
                                                duration: 400.ms,
                                                curve: Curves.elasticOut,
                                                delay: (200 + index * 150).ms,
                                              )
                                              .then()
                                              .shimmer(
                                                duration: 800.ms,
                                                color: Colors.white54,
                                              ),
                                        ),
                                ],
                              ),
                            );
                          }),
                        ).animateIf(
                          context,
                          (w) => w
                              .animate()
                              .fadeIn(delay: 300.ms, duration: 400.ms)
                              .slideY(begin: 0.2),
                        );
                  },
                ),
              ],

              SizedBox(height: 12.h),

              // ── Description ───────────────────────────────────────────
              AutoSizeText(
                description,
                textAlign: TextAlign.center,
                maxLines: 4,
                minFontSize: 10,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16.sp,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),

              SizedBox(height: 32.h),

              // ── Ad / action button (optional) ─────────────────────────
              if (onAdAction != null) ...[
                RepaintBoundary(
                      child: Semantics(
                        button: true,
                        label:
                            adButtonText ??
                            context.tr(
                              'games.triple_coins_button',
                              fallback: 'TRIPLE COINS',
                            ),
                        child: ScaleButton(
                          onTap: onAdAction!,
                          child: Container(
                            width: double.infinity,
                            height: 56.h,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16.r),
                              gradient: LinearGradient(
                                colors: _adButtonColors,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (isExitConfirmation
                                              ? AppColors.slate600
                                              : (isRescueLife
                                                    ? Colors.blue
                                                    : AppColors.amber600))
                                          .withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16.w),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isExitConfirmation
                                            ? Icons.logout_rounded
                                            : Icons.play_circle_fill_rounded,
                                        color: _adButtonContentColor,
                                        shadows:
                                            (isRescueLife ||
                                                isExitConfirmation)
                                            ? null
                                            : const [
                                                Shadow(
                                                  color: AppColors.goldShadow,
                                                  offset: Offset(0, 1),
                                                  blurRadius: 2,
                                                ),
                                              ],
                                        size: 20.r,
                                      ),
                                      SizedBox(width: 8.w),
                                      Text(
                                        adButtonText ??
                                            context.tr(
                                              'games.triple_coins_button',
                                              fallback: 'TRIPLE COINS',
                                            ),
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                          color: _adButtonContentColor,
                                          shadows:
                                              (isRescueLife ||
                                                  isExitConfirmation)
                                              ? null
                                              : const [
                                                  Shadow(
                                                    color: AppColors.goldShadow,
                                                    offset: Offset(0, 1),
                                                    blurRadius: 2,
                                                  ),
                                                ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ).animateIf(
                      context,
                      (w) => w
                          .animate(
                            onPlay: (c) => (isRescueLife || isExitConfirmation)
                                ? c
                                : c.repeat(),
                          )
                          .shimmer(
                            duration: 2.seconds,
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                    ),
                SizedBox(height: 16.h),
              ],

              // ── Primary button ────────────────────────────────────────
              Semantics(
                button: true,
                label: buttonText,
                child: ScaleButton(
                  onTap: onButtonPressed,
                  child: Container(
                    width: double.infinity,
                    height: 56.h,
                    decoration: BoxDecoration(
                      color: isRescueLife
                          ? (isDark ? Colors.white12 : Colors.grey[200])
                          : primaryColor,
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: AutoSizeText(
                          buttonText,
                          maxLines: 1,
                          minFontSize: 10,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800,
                            color: isRescueLife
                                ? (isDark ? Colors.white54 : Colors.black54)
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Secondary button (optional) ───────────────────────────
              if (onSecondaryPressed != null) ...[
                SizedBox(height: 12.h),
                Semantics(
                  button: true,
                  label:
                      secondaryButtonText ??
                      context.tr('common.cancel', fallback: 'CANCEL'),
                  child: TextButton(
                    onPressed: onSecondaryPressed,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: 24.w,
                        vertical: 12.h,
                      ),
                      minimumSize: Size(48.w, 48.h),
                    ),
                    child: Text(
                      secondaryButtonText ??
                          context
                              .tr('common.cancel', fallback: 'CANCEL')
                              .toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: isSuccess
                            ? (isDark ? Colors.white54 : Colors.black54)
                            : AppColors.gold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ).animateIf(
        context,
        (w) => w.animate().scale(duration: 400.ms, curve: Curves.easeOutCubic),
      ),
    );
  }

  List<Color> get _adButtonColors {
    if (isExitConfirmation) {
      return const [AppColors.slate500, AppColors.slate600];
    }
    if (isRescueLife) {
      return const [AppColors.indigo500, AppColors.blue900];
    }
    return const [AppColors.amber500, AppColors.amber600];
  }

  Color get _adButtonContentColor => Colors.white;
}

// ---------------------------------------------------------------------------
// Private dialog companion mascot
// ---------------------------------------------------------------------------

class _CompanionDialogMascot extends StatelessWidget {
  final double size;
  final VowlMascotState state;
  const _CompanionDialogMascot({required this.size, required this.state});

  @override
  Widget build(BuildContext context) {
    final hasAuthBloc =
        context.findAncestorWidgetOfExactType<BlocProvider<AuthBloc>>() !=
            null ||
        context.findAncestorWidgetOfExactType<MultiBlocProvider>() != null;

    if (hasAuthBloc) {
      return VowlMascot(
        size: size,
        state: state,
        useFloatingAnimation: true,
      );
    }

    return BuddyAvatar(
      buddyKey: 'vowl_prime',
      emotion: state == VowlMascotState.sad ? 'sad' : 'happy',
      size: size,
    );
  }
}
