import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/presentation/widgets/app_update_release_notes.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_update_service.dart';
import 'package:vowl/core/utils/app_version_helper.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento modal dialog presenting flexible or required updates.
class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo updateInfo;
  final AppUpdateService? updateService;

  static bool isShowing = false;

  const AppUpdateDialog({
    super.key,
    required this.updateInfo,
    this.updateService,
  });

  /// Displays the update modal above [context] without stacking duplicates.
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
        barrierColor: context.tokens.scrim,
        builder: (_) => AppUpdateDialog(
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

    final launched = await service.launchStore(customUrl: updateInfo.storeUrl);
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
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final service = widget.updateService ?? di.sl<AppUpdateService>();
    final cleanCurrent = AppVersionHelper.cleanDisplayVersion(
      updateInfo.currentVersion,
    );
    final cleanLatest = AppVersionHelper.cleanDisplayVersion(
      updateInfo.latestVersion,
    );
    final accentColor = updateInfo.isForced
        ? tokens.error
        : (context.isDark ? AppColors.indigo400 : AppColors.indigo600);
    final buttonColor = updateInfo.isForced ? tokens.error : AppColors.indigo600;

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

    return PopScope(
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Material(
              color: Colors.transparent,
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                label: title,
                child: VowlBentoCard(
                  borderRadius: 18,
                  backgroundColor: tokens.surface,
                  borderColor: updateInfo.isForced
                      ? accentColor
                      : tokens.border,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppUpdateHeader(
                        isForced: updateInfo.isForced,
                        cleanCurrent: cleanCurrent,
                        cleanLatest: cleanLatest,
                        accentColor: accentColor,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppUpdateReleaseNotes(notes: notes),
                      const SizedBox(height: 18),
                      VowlBentoButton(
                        label: context.tr(
                          'update.update_now',
                          fallback: 'Update Now',
                        ),
                        backgroundColor: buttonColor,
                        trailingIcon: _isLaunching
                            ? null
                            : Icons.arrow_forward_rounded,
                        loadingChild: _isLaunching
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : null,
                        onTap: _isLaunching
                            ? null
                            : () => _handleUpdateTap(service),
                      ),
                      if (!updateInfo.isForced) ...[
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: _isDismissing
                              ? null
                              : () => _handleDismissTap(service),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            context.tr(
                              'update.maybe_later',
                              fallback: 'Maybe Later',
                            ),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tokens.textSecondary,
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
  }
}
