import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Clean Swiss Bento top bar + 2-segment switcher for `/referral`.
class ReferralBentoHeader extends StatelessWidget {
  final int selectedTab;
  final ValueChanged<int> onSelectTab;
  final bool hasUnclaimedPastMonth;

  const ReferralBentoHeader({
    super.key,
    required this.selectedTab,
    required this.onSelectTab,
    this.hasUnclaimedPastMonth = false,
  });

  void _selectionHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  void _handleBack(BuildContext context) {
    _selectionHaptic();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRouter.homeRoute);
      }
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Back',
                child: Material(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _handleBack(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.border, width: 1.0),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ambassador Hub',
                  softWrap: true,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    letterSpacing: -0.25,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: tokens.brandTint,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: brandAccent.withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  '+100 / invite',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: brandAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _HeaderTabSegment(
                      icon: LucideIcons.gift,
                      label: 'Invite & Earn',
                      isSelected: selectedTab == 0,
                      onTap: () {
                        if (selectedTab == 0) return;
                        _selectionHaptic();
                        onSelectTab(0);
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _HeaderTabSegment(
                      icon: LucideIcons.trophy,
                      label: 'Monthly Cup',
                      isSelected: selectedTab == 1,
                      showDot: hasUnclaimedPastMonth,
                      onTap: () {
                        if (selectedTab == 1) return;
                        _selectionHaptic();
                        onSelectTab(1);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderTabSegment extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool showDot;
  final VoidCallback onTap;

  const _HeaderTabSegment({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.showDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected ? tokens.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: isSelected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: brandAccent.withValues(alpha: 0.35),
                      width: 1.0,
                    ),
                  )
                : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isSelected ? brandAccent : tokens.textSecondary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? brandAccent : tokens.textSecondary,
                    ),
                  ),
                ),
                if (showDot) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: goldAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
