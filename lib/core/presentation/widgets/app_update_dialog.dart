import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_update_service.dart';
import 'package:vowl/core/utils/app_version_helper.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Modal dialog presenting a flexible or forced application update.
class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo updateInfo;
  final AppUpdateService? updateService;

  /// Tracks whether an [AppUpdateDialog] is currently displayed via [show]
  /// so concurrent update checks or post-game prompts never stack over it.
  static bool isShowing = false;

  const AppUpdateDialog({
    super.key,
    required this.updateInfo,
    this.updateService,
  });

  /// Displays the [AppUpdateDialog] on top of [context].
  static Future<void> show(
    BuildContext context, {
    required AppUpdateInfo updateInfo,
    AppUpdateService? updateService,
  }) async {
    if (isShowing || !context.mounted) return;
    isShowing = true;
    if (di.sl.isRegistered<AnalyticsService>()) {
      di.sl<AnalyticsService>().logAppUpdatePromptShown(
        updateType: updateInfo.type.name,
        targetVersion: AppVersionHelper.cleanDisplayVersion(
          updateInfo.latestVersion,
        ),
      );
    }
    try {
      return await showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: !updateInfo.isForced,
        barrierColor: Colors.black.withValues(alpha: 0.68),
        builder: (dialogContext) => AppUpdateDialog(
          updateInfo: updateInfo,
          updateService: updateService,
        ),
      );
    } finally {
      isShowing = false;
    }
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isLaunching = false;
  bool _isDismissing = false;
  bool _didAcceptUpdate = false;
  bool _didRecordDismissal = false;

  AppUpdateInfo get updateInfo => widget.updateInfo;

  Future<void> _handleUpdateTap(AppUpdateService service) async {
    if (_isLaunching || _isDismissing) return;
    HapticFeedback.mediumImpact();
    setState(() => _isLaunching = true);

    if (di.sl.isRegistered<AnalyticsService>()) {
      di.sl<AnalyticsService>().logAppUpdateAccepted(
        updateType: updateInfo.type.name,
        targetVersion: AppVersionHelper.cleanDisplayVersion(
          updateInfo.latestVersion,
        ),
      );
    }

    final launched = await service.launchStore(
      customUrl: updateInfo.storeUrl,
    );

    if (!mounted) return;
    setState(() => _isLaunching = false);

    if (!launched) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'update.store_launch_error',
          fallback:
              'Could not open the store automatically. Please update from Google Play.',
        ),
        type: CustomSnackBarType.error,
      );
      return;
    }

    _didAcceptUpdate = true;
    if (!updateInfo.isForced && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleDismissTap(AppUpdateService service) async {
    if (_isLaunching || _isDismissing || updateInfo.isForced) return;
    HapticFeedback.lightImpact();
    setState(() => _isDismissing = true);
    _didRecordDismissal = true;
    await service.recordDismissal(updateInfo.latestVersion);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final service = widget.updateService ?? di.sl<AppUpdateService>();

    final cleanCurrent = AppVersionHelper.cleanDisplayVersion(
      updateInfo.currentVersion,
    );
    final cleanLatest = AppVersionHelper.cleanDisplayVersion(
      updateInfo.latestVersion,
    );

    final accentColor =
        updateInfo.isForced ? AppColors.rose500 : AppColors.indigo500;
    final secondaryAccent = updateInfo.isForced
        ? IllustrationColors.warmOrange
        : AppColors.blue500;

    final title = updateInfo.isForced
        ? context.tr('update.required_title', fallback: 'Update Required')
        : context.tr(
            'update.available_title',
            fallback: 'New Version Available!',
          );

    final subtitle = updateInfo.isForced
        ? context.tr(
            'update.required_subtitle',
            fallback:
                'A critical update is needed to keep your progress synced and secure.',
          )
        : context.tr(
            'update.available_subtitle',
            fallback:
                'Discover the latest quests, enhancements, and speed upgrades!',
          );

    final notes = updateInfo.releaseNotes.trim().isNotEmpty
        ? updateInfo.releaseNotes.trim()
        : context.tr(
            'update.default_notes',
            fallback:
                '• Performance enhancements & smoother animations\n• Stability upgrades & user experience polish\n• Bug fixes to keep your learning seamless',
          );

    final availableWidth = MediaQuery.sizeOf(context).width - 36.w;
    final maxDialogWidth = availableWidth <= 0
        ? 340.0
        : availableWidth.clamp(240.0, 380.0).toDouble();

    final card = PopScope(
      canPop: !updateInfo.isForced,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop &&
            !updateInfo.isForced &&
            !_didAcceptUpdate &&
            !_didRecordDismissal) {
          _didRecordDismissal = true;
          service.recordDismissal(updateInfo.latestVersion);
        }
      },
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 24.h),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxDialogWidth),
            child: Material(
              color: Colors.transparent,
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                label: title,
                child: GlassTile(
                  padding: EdgeInsets.all(20.r),
                  borderRadius: BorderRadius.circular(28.r),
                  blur: 18,
                  showShadow: true,
                  glassOpacity: isDark ? 0.14 : 0.78,
                  borderColor: updateInfo.isForced
                      ? AppColors.rose500.withValues(alpha: 0.5)
                      : (isDark
                            ? AppColors.blue500.withValues(alpha: 0.42)
                            : AppColors.indigo500.withValues(alpha: 0.32)),
                  color: isMidnight
                      ? AppColors.midnightSurface
                      : (isDark ? AppColors.midnightNavy : Colors.white),
                  borderWidth: 1.5,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Hero status badge with ambient halo
                      _buildHeaderBadge(
                        context,
                        reduceMotion: reduceMotion,
                        accentColor: accentColor,
                        secondaryAccent: secondaryAccent,
                      ),
                      SizedBox(height: 16.h),

                      // Status + Version comparison pill
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 6.h,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 5.h,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Text(
                              'v$cleanCurrent  →  v$cleanLatest',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w900,
                                color: updateInfo.isForced
                                    ? AppColors.rose500
                                    : (isDark
                                          ? AppColors.blue300
                                          : AppColors.indigo600),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          if (updateInfo.isForced)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9.w,
                                vertical: 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.rose500.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                context
                                    .tr(
                                      'update.required_badge',
                                      fallback: 'REQUIRED',
                                    )
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.rose500,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 12.h),

                      // Title
                      AutoSizeText(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        minFontSize: 15,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 21.sp,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : AppColors.slate900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 6.h),

                      // Subtitle
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white70 : AppColors.slate600,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 16.h),

                      // What's new scrollable card
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: isMidnight
                              ? Colors.black.withValues(alpha: 0.45)
                              : (isDark
                                    ? Colors.black.withValues(alpha: 0.25)
                                    : AppColors.slate100.withValues(alpha: 0.78)),
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.07),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 14.r,
                                  color: IllustrationColors.premiumGold,
                                ),
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    context.tr(
                                      'update.whats_new',
                                      fallback: "What's New",
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8.h),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: 130.h),
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Text(
                                  notes,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white70
                                        : AppColors.slate600,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),

                      // Primary Tactile CTA Button
                      ScaleButton(
                        onTap: _isLaunching
                            ? null
                            : () => _handleUpdateTap(service),
                        child: Container(
                          width: double.infinity,
                          constraints: BoxConstraints(minHeight: 50.h),
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [accentColor, secondaryAccent],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16.r),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isLaunching)
                                SizedBox(
                                  width: 18.r,
                                  height: 18.r,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              else
                                Icon(
                                  Icons.system_update_rounded,
                                  size: 19.r,
                                  color: Colors.white,
                                ),
                              SizedBox(width: 8.w),
                              Flexible(
                                child: Text(
                                  context.tr(
                                    'update.update_now',
                                    fallback: 'Update Now',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (!updateInfo.isForced) ...[
                        SizedBox(height: 6.h),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: _isDismissing
                                ? null
                                : () => _handleDismissTap(service),
                            style: TextButton.styleFrom(
                              minimumSize: Size(double.infinity, 44.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: Text(
                              context.tr(
                                'update.maybe_later',
                                fallback: 'Maybe Later',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white60
                                    : AppColors.slate500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (reduceMotion) return card;
    return card
        .animate()
        .fadeIn(duration: 240.ms)
        .scaleXY(begin: 0.94, end: 1.0, curve: Curves.easeOutCubic);
  }

  Widget _buildHeaderBadge(
    BuildContext context, {
    required bool reduceMotion,
    required Color accentColor,
    required Color secondaryAccent,
  }) {
    final badge = Container(
      width: 72.r,
      height: 72.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accentColor.withValues(alpha: 0.12),
      ),
      child: Center(
        child: Container(
          width: 56.r,
          height: 56.r,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accentColor, secondaryAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.38),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              updateInfo.isForced
                  ? Icons.security_update_warning_rounded
                  : Icons.rocket_launch_rounded,
              color: Colors.white,
              size: 27.r,
            ),
          ),
        ),
      ),
    );

    if (reduceMotion || VowlMotion.lowAnimationModeOverride.value) {
      return badge;
    }

    return badge
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: -2.5, end: 2.5, duration: 1600.ms, curve: Curves.easeInOut);
  }
}
