import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento sheet detailing offline quota and quick recovery actions.
class OfflineBannerSheet extends StatefulWidget {
  final int remaining;
  final int max;

  const OfflineBannerSheet({
    super.key,
    required this.remaining,
    required this.max,
  });

  @override
  State<OfflineBannerSheet> createState() => _OfflineBannerSheetState();
}

class _OfflineBannerSheetState extends State<OfflineBannerSheet> {
  bool _checking = false;

  Future<void> _recheckConnection() async {
    if (_checking) return;
    setState(() => _checking = true);
    var online = false;
    if (di.sl.isRegistered<NetworkInfo>()) {
      try {
        online = await di.sl<NetworkInfo>().isConnected;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _checking = false);
    if (online) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accentColor = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final onlineColor = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tokens.warningContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      LucideIcons.wifiOff,
                      color: accentColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'connectivity.offline_info_sheet_title',
                            fallback: 'Offline Free Plays',
                          ),
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr(
                            'connectivity.offline_info_sheet_quota',
                            args: [
                              widget.remaining.toString(),
                              widget.max.toString(),
                            ],
                            fallback:
                                '${widget.remaining} of ${widget.max} free offline plays left',
                          ),
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoRowCard(
                icon: LucideIcons.infinity,
                iconColor: onlineColor,
                text: context.tr(
                  'connectivity.offline_info_sheet_online_perk',
                  fallback:
                      'Connect to Wi-Fi or mobile data anytime to restore unlimited free play!',
                ),
              ),
              const SizedBox(height: 10),
              _InfoRowCard(
                icon: LucideIcons.crown,
                iconColor: accentColor,
                text: context.tr(
                  'connectivity.offline_info_sheet_premium_perk',
                  fallback:
                      'Premium members enjoy unlimited offline play with zero ads.',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: VowlBentoButton(
                      label: _checking
                          ? context.tr('common.checking', fallback: 'Checking…')
                          : context.tr(
                              'connectivity.check_connection',
                              fallback: 'Check Network',
                            ),
                      backgroundColor: tokens.surface,
                      foregroundColor: tokens.textPrimary,
                      borderColor: tokens.border,
                      onTap: _checking ? null : _recheckConnection,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: VowlBentoButton(
                      label: context.tr(
                        'connectivity.go_premium',
                        fallback: 'View Premium',
                      ),
                      backgroundColor: AppColors.indigo600,
                      onTap: () {
                        Navigator.of(context).pop();
                        AppRouter.router.push(AppRouter.premiumRoute);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRowCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;

  const _InfoRowCard({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return VowlBentoCard(
      borderRadius: 12,
      backgroundColor: tokens.bentoCompartment,
      borderColor: tokens.border,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w500,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
