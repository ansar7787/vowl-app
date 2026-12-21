import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/widgets/games_bento_header_actions.dart';

/// Compact sticky Clean Swiss Bento header (`~56dp` row + optional inline search)
/// keeping total top chrome compact so playable worlds start above the fold.
class GamesBentoHeader extends StatelessWidget {
  final UserEntity user;
  final bool showBackButton;
  final bool isCatalogMode;
  final bool isSearchOpen;
  final TextEditingController searchController;
  final FocusNode? searchFocusNode;
  final VoidCallback onToggleSearch;
  final VoidCallback onToggleCatalogMode;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  const GamesBentoHeader({
    super.key,
    required this.user,
    required this.showBackButton,
    required this.isCatalogMode,
    required this.isSearchOpen,
    required this.searchController,
    this.searchFocusNode,
    required this.onToggleSearch,
    required this.onToggleCatalogMode,
    required this.onSearchChanged,
    required this.onClearSearch,
  });

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final titleText = isCatalogMode
        ? context.tr('games.all_games_title', fallback: 'All 100 Games')
        : context.tr('games.hub_title', fallback: 'Games');

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final wrapActions =
        MediaQuery.sizeOf(context).width < 360 || textScale >= 1.5;

    final titleCluster = Row(
      mainAxisSize: wrapActions ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (showBackButton) ...[
          GamesHeaderIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            semanticsLabel: context.tr('common.back', fallback: 'Back'),
            onTap: () {
              _haptic();
              final router = GoRouter.maybeOf(context);
              if (router != null && router.canPop()) {
                router.pop();
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
          const SizedBox(width: 10),
        ],
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: indigoAccent,
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            titleText,
            softWrap: true,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );

    final actionCluster = Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        GamesHeaderIconButton(
          icon: isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
          isActive: isSearchOpen,
          semanticsLabel: context.tr(
            'quest_archive.search_hint',
            fallback: 'Search quests',
          ),
          onTap: () {
            _haptic();
            onToggleSearch();
          },
        ),
        GamesCatalogTogglePill(
          isCatalogMode: isCatalogMode,
          onTap: () {
            _haptic();
            onToggleCatalogMode();
          },
        ),
        GamesCoinHudPill(
          coins: user.coins,
          onTap: () {
            _haptic();
            context.push(AppRouter.questCoinsRoute);
          },
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wrapActions) ...[
            titleCluster,
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: actionCluster,
            ),
          ] else
            Row(
              children: [
                Expanded(child: titleCluster),
                const SizedBox(width: 8),
                actionCluster,
              ],
            ),
          if (isSearchOpen) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: TextField(
                controller: searchController,
                focusNode: searchFocusNode,
                onChanged: onSearchChanged,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  hintText: context.tr(
                    'quest_archive.search_hint',
                    fallback: 'Search 100 English games...',
                  ),
                  hintStyle: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: tokens.textSecondary,
                  ),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            size: 18,
                            color: tokens.textSecondary,
                          ),
                          onPressed: onClearSearch,
                        )
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
