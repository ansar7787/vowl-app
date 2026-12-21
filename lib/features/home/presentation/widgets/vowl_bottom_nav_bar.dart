import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Edge-to-edge Clean Swiss Bento docked bottom navigation rail shared across
/// `/home`, `/games`, `/ranks`, and `/profile` (`MainWrapper`).
///
/// Mirrors [HomeStickyHeaderBar] as a crisp solid `tokens.surface` dock with
/// a `1.0px tokens.border` top hairline, flush `32×2.5` Brand-Indigo top-rail
/// active indicator bars, subtle `16dp` vertical Swiss grid micro-dividers,
/// `>= 48dp` touch targets, zero badge noise, and active-tab scroll-to-top.
class VowlBottomNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const VowlBottomNavBar({
    super.key,
    required this.navigationShell,
  });

  static const double _minRailHeight = 58.0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final current = navigationShell.currentIndex;

    Widget railDivider() => Center(
      child: Container(width: 1.0, height: 16.0, color: tokens.divider),
    );

    return RepaintBoundary(
      child: Material(
        color: tokens.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minRailHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _NavTabItem(
                          icon: LucideIcons.home,
                          label: context.tr('nav.home', fallback: 'Home'),
                          isSelected: current == 0,
                          onTap: () => _handleTap(context, 0),
                        ),
                        railDivider(),
                        _NavTabItem(
                          icon: LucideIcons.gamepad2,
                          label: context.tr('nav.games', fallback: 'Games'),
                          isSelected: current == 1,
                          onTap: () => _handleTap(context, 1),
                        ),
                        railDivider(),
                        _NavTabItem(
                          icon: LucideIcons.trophy,
                          label: context.tr('nav.ranks', fallback: 'Ranks'),
                          isSelected: current == 2,
                          onTap: () => _handleTap(context, 2),
                        ),
                        railDivider(),
                        _NavTabItem(
                          icon: LucideIcons.user,
                          label: context.tr('nav.profile', fallback: 'Profile'),
                          isSelected: current == 3,
                          onTap: () => _handleTap(context, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleTap(BuildContext context, int index) {
    HapticFeedback.selectionClick();

    if (navigationShell.currentIndex == index) {
      final String? controllerName = switch (index) {
        0 => 'home',
        1 => 'games',
        2 =>
          di.sl.isRegistered<ScrollController>(instanceName: 'leaderboard')
              ? 'leaderboard'
              : 'ranks',
        3 => 'profile',
        _ => null,
      };

      if (controllerName != null &&
          di.sl.isRegistered<ScrollController>(instanceName: controllerName)) {
        final controller = di.sl<ScrollController>(
          instanceName: controllerName,
        );
        if (controller.hasClients) {
          controller.animateTo(
            0.0,
            duration: VowlMotion.slow,
            curve: Curves.fastOutSlowIn,
          );
        }
      }
    }

    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}

class _NavTabItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final textTheme = Theme.of(context).textTheme;
    final activeColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final inactiveColor = tokens.textSecondary;
    final labelStyle = textTheme.labelSmall?.copyWith(
      fontSize: 11.0,
      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
      color: isSelected ? activeColor : inactiveColor,
      letterSpacing: 0.05,
      height: 1.15,
    );

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 54),
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: isSelected ? activeColor : Colors.transparent,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Center(
                      child: Icon(
                        icon,
                        color: isSelected ? activeColor : inactiveColor,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    softWrap: true,
                    style: labelStyle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
