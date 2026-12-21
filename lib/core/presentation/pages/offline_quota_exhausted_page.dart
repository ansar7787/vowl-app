import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/pages/offline_quota_actions.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/offline_play_gate_service.dart';
import 'package:vowl/core/utils/offline_reward_sync_service.dart';

/// Clean-White Swiss Bento screen shown when a free user uses their offline
/// level allowance, offering Reconnect, Watch Ad (+3 levels), or Go Premium.
class OfflineQuotaExhaustedPage extends StatefulWidget {
  final Future<void> Function() onRetry;
  final VoidCallback onAdWatched;
  final VoidCallback onClose;

  const OfflineQuotaExhaustedPage({
    super.key,
    required this.onRetry,
    required this.onAdWatched,
    required this.onClose,
  });

  @override
  State<OfflineQuotaExhaustedPage> createState() =>
      _OfflineQuotaExhaustedPageState();
}

class _OfflineQuotaExhaustedPageState extends State<OfflineQuotaExhaustedPage> {
  final ValueNotifier<bool> _isChecking = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isLoadingAd = ValueNotifier<bool>(false);
  late final ValueNotifier<bool> _hasAdReady;
  Timer? _adPollTimer;
  Timer? _loadingAdTimeout;

  @override
  void initState() {
    super.initState();
    final loaded = di.sl<AdService>().isRewardedAdLoaded;
    _hasAdReady = ValueNotifier<bool>(loaded);
    if (!loaded) {
      _adPollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (!mounted) return;
        if (di.sl<AdService>().isRewardedAdLoaded) {
          _hasAdReady.value = true;
          _adPollTimer?.cancel();
        }
      });
    }
  }

  @override
  void dispose() {
    _adPollTimer?.cancel();
    _loadingAdTimeout?.cancel();
    _isChecking.dispose();
    _isLoadingAd.dispose();
    _hasAdReady.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  Future<void> _handleRetry() async {
    if (_isChecking.value) return;
    _isChecking.value = true;
    _hapticSelection();
    try {
      await widget.onRetry();
      if (!mounted) return;
      if (di.sl.isRegistered<NetworkInfo>() &&
          di.sl<NetworkInfo>().isCurrentlyOffline) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'connectivity.still_offline',
            fallback:
                'No internet connection detected. Please check Wi-Fi or data.',
          ),
          type: CustomSnackBarType.warning,
        );
      } else if (di.sl.isRegistered<OfflineRewardSyncService>()) {
        unawaited(di.sl<OfflineRewardSyncService>().syncPendingRewards());
      }
    } finally {
      if (mounted) _isChecking.value = false;
    }
  }

  void _handleWatchAd() {
    if (_isLoadingAd.value) return;
    _hapticSelection();
    final adService = di.sl<AdService>();
    if (!adService.isRewardedAdLoaded) {
      _hasAdReady.value = false;
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'connectivity.no_ad_cached',
          fallback: 'No ad available offline. Please reconnect to continue.',
        ),
        type: CustomSnackBarType.warning,
      );
      return;
    }
    _isLoadingAd.value = true;
    _loadingAdTimeout?.cancel();
    _loadingAdTimeout = Timer(const Duration(seconds: 15), () {
      if (mounted) _isLoadingAd.value = false;
    });
    adService.showRewardedAd(
      context: context,
      isPremium: false,
      onUserEarnedReward: (_) {
        OfflinePlayGateService.instance.grantBonusOfflinePlays();
        widget.onAdWatched();
      },
      onDismissed: () {
        _loadingAdTimeout?.cancel();
        if (mounted) {
          _isLoadingAd.value = false;
          _hasAdReady.value = adService.isRewardedAdLoaded;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final gate = OfflinePlayGateService.instance;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: IconButton(
                  onPressed: widget.onClose,
                  tooltip: context.tr('common.close', fallback: 'Close'),
                  icon: Icon(Icons.close_rounded, color: tokens.textPrimary),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _hasAdReady,
                      builder: (context, hasAd, _) {
                        final subtitle = hasAd
                            ? context.tr(
                                'connectivity.quota_subtitle',
                                args: ['${gate.offlineLevelsPlayed}'],
                                fallback:
                                    "You've played ${gate.offlineLevelsPlayed} levels offline. Reconnect or watch an ad to keep playing.",
                              )
                            : context.tr(
                                'connectivity.quota_subtitle_no_ad',
                                args: ['${gate.offlineLevelsPlayed}'],
                                fallback:
                                    "You've played ${gate.offlineLevelsPlayed} levels offline. Reconnect to restore unlimited free play.",
                              );

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            VowlBentoCard(
                              borderRadius: 18,
                              backgroundColor: tokens.surfaceVariant,
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: indigo.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.wifi_off_rounded,
                                      size: 28,
                                      color: indigo,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    context.tr(
                                      'connectivity.quota_title',
                                      fallback: 'Offline Limit Reached',
                                    ),
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: tokens.textPrimary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: tokens.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            ValueListenableBuilder<bool>(
                              valueListenable: _isChecking,
                              builder: (context, checking, _) {
                                return ValueListenableBuilder<bool>(
                                  valueListenable: _isLoadingAd,
                                  builder: (context, loadingAd, _) {
                                    return OfflineQuotaActions(
                                      isChecking: checking,
                                      isLoadingAd: loadingAd,
                                      hasAdReady: hasAd,
                                      onRetry: _handleRetry,
                                      onWatchAd: _handleWatchAd,
                                      onGoPremium: () =>
                                          context.push(AppRouter.premiumRoute),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
