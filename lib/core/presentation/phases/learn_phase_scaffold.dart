import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/presentation/widgets/game_dialog_helper.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Standard, zero-stress UI scaffold for all Learn phase screens.
///
/// Unlike the Test phase, this scaffold:
/// - Has NO timer and NO lives
/// - Displays a prominent "🧠 LEARN" phase indicator
/// - Focuses purely on conceptual discovery, comprehension, and exploration
class LearnPhaseScaffold extends StatelessWidget {
  /// Name of the game or topic (e.g. 'Flashcards', 'Big vs Large').
  final String title;

  /// Game subtype or category identifier.
  final String gameType;

  /// Target curriculum level number.
  final int level;

  /// Content widget (teaching cards, interactive exploration, etc.).
  final Widget child;

  /// Callback invoked when the user finishes reviewing the learn material.
  final VoidCallback onComplete;

  /// Optional exit callback. Defaults to popping the current route.
  final VoidCallback? onExit;

  /// Label for the primary forward action button. Defaults to 'Got It! Continue'.
  final String actionLabel;

  /// Whether the complete action is currently enabled.
  final bool isActionEnabled;

  /// Optional action buttons displayed on the trailing side of the AppBar.
  final List<Widget>? actions;

  /// Optional callback invoked when the user navigates back to a previous section or card.
  final VoidCallback? onPrevious;

  /// Optional label for the previous button. Defaults to null (renders back icon).
  final String? previousLabel;

  /// Optional callback invoked if the user taps the footer CTA while gated.
  final VoidCallback? onDisabledActionTap;

  /// Whether the screen is loading and should render a shimmer placeholder CTA.
  final bool isLoading;

  const LearnPhaseScaffold({
    super.key,
    required this.title,
    required this.gameType,
    required this.level,
    required this.child,
    required this.onComplete,
    this.onExit,
    this.actionLabel = 'Got It! Continue',
    this.isActionEnabled = true,
    this.actions,
    this.onPrevious,
    this.previousLabel,
    this.onDisabledActionTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.slate950 : AppColors.slate50;
    final cefr = PhasedQuest.getCefrForLevel(level);
    final mediaQuery = MediaQuery.of(context);
    final rawBottomInset = mediaQuery.viewPadding.bottom > 0
        ? mediaQuery.viewPadding.bottom
        : mediaQuery.padding.bottom;
    final bottomInset = math.max(
      0.0,
      rawBottomInset - mediaQuery.viewInsets.bottom,
    );

    void handleExit() {
      if (di.sl.isRegistered<TtsService>()) {
        try {
          di.sl<TtsService>().stop();
        } catch (_) {}
      }
      if (onExit != null) {
        onExit!();
      } else {
        GameDialogHelper.showExitConfirmation(
          context,
          title: 'LEAVE LEARN PHASE?',
          description:
              'You can return anytime. Your study cards for this session will reset to word 1 when you come back.',
          continueButtonText: 'KEEP LEARNING',
          onQuit: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        );
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) handleExit();
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: actions,
          leading: IconButton(
            icon: Icon(
              Icons.close_rounded,
              color: isDark ? AppColors.slate300 : AppColors.slate700,
            ),
            onPressed: handleExit,
          ),
          title: Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: AppColors.indigo500.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.indigo500.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🧠', style: TextStyle(fontSize: 11.sp)),
                      SizedBox(width: 4.w),
                      Text(
                        'LEARN PHASE • LEVEL $level • $cefr',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.indigo500,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(child: child),
              // Bottom Action Bar
              Container(
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  12.h,
                  20.w,
                  math.max(12.0, 12.h) + bottomInset,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate900 : Colors.white,
                  border: Border(
                    top: BorderSide(
                      color: isDark ? AppColors.slate800 : AppColors.slate200,
                      width: 1,
                    ),
                  ),
                ),
                child: isLoading
                    ? ShimmerLoading.rounded(
                        width: double.infinity,
                        height: math.max(48.0, 52.h),
                        borderRadius: 16,
                      )
                    : SizedBox(
                        width: double.infinity,
                        height: math.max(48.0, 52.h),
                        child: onPrevious != null
                            ? Row(
                                children: [
                                  SizedBox(
                                    width: math.max(48.0, 52.h),
                                    height: math.max(48.0, 52.h),
                                    child: OutlinedButton(
                                      onPressed: onPrevious,
                                      style: OutlinedButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        foregroundColor: isDark
                                            ? AppColors.slate300
                                            : AppColors.slate700,
                                        side: BorderSide(
                                          color: isDark
                                              ? AppColors.slate700
                                              : AppColors.slate300,
                                          width: 1.5,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16.r,
                                          ),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.arrow_back_rounded,
                                        size: 22.r,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: isActionEnabled
                                          ? onComplete
                                          : onDisabledActionTap,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isActionEnabled
                                            ? AppColors.indigo500
                                            : (isDark
                                                  ? AppColors.slate800
                                                  : AppColors.slate200),
                                        foregroundColor: isActionEnabled
                                            ? Colors.white
                                            : (isDark
                                                  ? AppColors.slate300
                                                  : AppColors.slate600),
                                        disabledBackgroundColor: isDark
                                            ? AppColors.slate800
                                            : AppColors.slate200,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16.r,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        actionLabel,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ElevatedButton(
                                onPressed: isActionEnabled
                                    ? onComplete
                                    : onDisabledActionTap,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isActionEnabled
                                      ? AppColors.indigo500
                                      : (isDark
                                            ? AppColors.slate800
                                            : AppColors.slate200),
                                  foregroundColor: isActionEnabled
                                      ? Colors.white
                                      : (isDark
                                            ? AppColors.slate300
                                            : AppColors.slate600),
                                  disabledBackgroundColor: isDark
                                      ? AppColors.slate800
                                      : AppColors.slate200,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16.r),
                                  ),
                                ),
                                child: Text(
                                  actionLabel,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
