import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/offline_banner_sheet.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/offline_play_gate_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean-White Swiss Bento floating status pill shown when a free learner is
/// playing offline with remaining local quota.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    bool isPremium = false;
    try {
      isPremium = context.select(
        (AuthBloc bloc) => bloc.state.user?.isPremium ?? false,
      );
    } catch (_) {}
    if (isPremium) return const SizedBox.shrink();

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: OfflinePlayGateService.instance,
      builder: (context, _) {
        final gate = OfflinePlayGateService.instance;
        final remaining = gate.remainingOfflinePlays;
        final max = OfflinePlayGateService.maxOfflineLevels;
        final isUrgent = remaining <= 1;
        final accentColor = isUrgent ? tokens.error : tokens.warning;

        final bannerText = switch (remaining) {
          0 => context.tr(
            'connectivity.offline_quota_exhausted_pill',
            fallback: 'Offline · 0 plays left',
          ),
          1 => context.tr(
            'connectivity.offline_single_play_left',
            fallback: 'Offline · 1 play left!',
          ),
          _ => context.tr(
            'connectivity.offline_banner_with_count',
            args: [remaining.toString(), max.toString()],
            fallback: 'Playing offline · $remaining/$max plays left',
          ),
        };

        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Material(
                color: tokens.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isUrgent ? accentColor : tokens.border,
                    width: 1.0,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openInfoSheet(context, remaining, max),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isUrgent
                              ? LucideIcons.alertTriangle
                              : LucideIcons.wifiOff,
                          color: accentColor,
                          size: 15,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: Text(
                              bannerText,
                              key: ValueKey<int>(remaining),
                              softWrap: true,
                              style: textTheme.labelMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          LucideIcons.chevronRight,
                          color: tokens.textTertiary,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static void _openInfoSheet(BuildContext context, int remaining, int max) {
    final navContext = AppRouter.rootNavigatorKey.currentContext ??
        (Navigator.maybeOf(context) != null ? context : null);
    if (navContext == null) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    showModalBottomSheet<void>(
      context: navContext,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OfflineBannerSheet(remaining: remaining, max: max),
    );
  }
}
