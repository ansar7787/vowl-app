import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_page.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_hub_cards.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_hub_hero_card.dart';

/// Clean Swiss Bento Mastery Duel Hub (`/mastery-duel`).
class MasteryDuelHubPage extends StatefulWidget {
  final String categoryId;
  final MasteryDuelRepository? repositoryOverride;

  const MasteryDuelHubPage({
    super.key,
    required this.categoryId,
    this.repositoryOverride,
  });

  @override
  State<MasteryDuelHubPage> createState() => _MasteryDuelHubPageState();
}

class _MasteryDuelHubPageState extends State<MasteryDuelHubPage> {
  late final MasteryDuelRepository _repository;
  MasteryDuelHubSnapshot? _snapshot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repositoryOverride ?? di.sl<MasteryDuelRepository>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_loadAndSync());
    });
  }

  UserEntity? _currentUser(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.user;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadAndSync() async {
    final user = _currentUser(context);
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    await _flushPendingCoinsIfOnline(user.id);
    final snap = await _repository.getHubSnapshot(
      user: user,
      categoryId: widget.categoryId,
    );
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _isLoading = false;
    });
  }

  Future<void> _flushPendingCoinsIfOnline(String uid) async {
    try {
      final isOnline = di.sl.isRegistered<NetworkInfo>()
          ? await di.sl<NetworkInfo>().isConnected
          : false;
      if (!isOnline || !mounted) return;
      final economyBloc = context.read<EconomyBloc>();
      if (economyBloc.state.isLoading) return;
      final pending = await _repository.consumePendingCoins(uid);
      if (pending <= 0) return;
      if (!mounted) {
        await _repository.restorePendingCoins(uid, pending);
        return;
      }
      economyBloc.add(
        EconomyAddCoinsRequested(pending, title: MasteryDuelRepository.winCoinHistoryKey),
      );
    } catch (_) {}
  }

  Future<void> _launchDuel({
    required String gameTitle,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
  }) async {
    await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MasteryDuelPage(
          categoryId: widget.categoryId,
          gameTitle: gameTitle,
          gameType: gameType,
          tier: tier,
        ),
      ),
    );
    if (mounted) unawaited(_loadAndSync());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final isSupported = MasteryDuelRepository.isCategorySupported(widget.categoryId);
    final catTheme = LevelThemeHelper.getCategoryTheme(widget.categoryId, isDark: isDark);
    final categoryLabel = catTheme.title
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
    final titleText = catTheme.category == GameCategory.eliteMastery
        ? context.tr('mastery_duel.hub_title_duel', args: [categoryLabel], fallback: '$categoryLabel Duel')
        : context.tr('mastery_duel.hub_title', args: [categoryLabel], fallback: '$categoryLabel Mastery');

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: Material(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => context.canPop() ? context.pop() : context.go(AppRouter.homeRoute),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border)),
                          child: Icon(
                            isRtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titleText, softWrap: true, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary)),
                        Text(context.tr('mastery_duel.hub_subtitle', fallback: 'Completed levels only'), softWrap: true, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary)),
                      ],
                    ),
                  ),
                  if (_snapshot != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: tokens.rewardContainer, borderRadius: BorderRadius.circular(10), border: Border.all(color: goldAccent.withValues(alpha: 0.30))),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const VowlCoinIcon(size: 13),
                          const SizedBox(width: 4),
                          Text('${_snapshot!.dailyRewardedWins}/${_snapshot!.dailyRewardCap} today', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: goldAccent, fontFeatures: const [FontFeature.tabularFigures()])),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: !isSupported
                  ? Center(
                      child: Text(
                        context.tr('mastery_duel.coming_soon', args: [catTheme.title], fallback: 'Coming soon for ${catTheme.title}!'),
                        style: textTheme.titleSmall?.copyWith(color: tokens.textSecondary),
                      ),
                    )
                  : (_isLoading || _snapshot == null)
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Container(height: 110, decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(18), border: Border.all(color: tokens.borderSubtle))),
                          const SizedBox(height: 12),
                          Container(height: 76, decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(16), border: Border.all(color: tokens.borderSubtle))),
                        ],
                      ),
                    )
                  : _buildLoadedList(context, _snapshot!, catTheme, categoryLabel, tokens, textTheme, goldAccent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadedList(
    BuildContext context,
    MasteryDuelHubSnapshot snap,
    ThemeResult catTheme,
    String categoryLabel,
    AppColorTokens tokens,
    TextTheme textTheme,
    Color goldAccent,
  ) {
    final unlockedCount = snap.games.where((g) => g.isUnlocked).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        if (snap.pendingCoins > 0) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: tokens.rewardContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: goldAccent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                const VowlCoinIcon.stack(size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('mastery_duel.pending_coins_banner', args: ['${snap.pendingCoins}'], fallback: '+${snap.pendingCoins} coins saved offline — syncing next time you\'re online.'),
                    softWrap: true,
                    style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: goldAccent),
                  ),
                ),
              ],
            ),
          ),
        ],
        MasteryDuelHubHeroCard(
          snap: snap,
          catTheme: catTheme,
          categoryLabel: categoryLabel,
          onTap: snap.mixUnlocked
              ? () => _launchDuel(gameTitle: context.tr('mastery_duel.mix_duel_title', args: [categoryLabel], fallback: '$categoryLabel Mix Duel'))
              : () => MasteryDuelHubActions.openLockedMixSheet(
                  context,
                  snap: snap,
                  catTheme: catTheme,
                  categoryId: widget.categoryId,
                  categoryLabel: categoryLabel,
                  onLevelsReturned: () { if (mounted) unawaited(_loadAndSync()); },
                ),
        ),
        const SizedBox(height: 16),
        Text(
          context.tr('mastery_duel.games_header', args: ['$unlockedCount', '${snap.games.length}'], fallback: 'GAMES ($unlockedCount/${snap.games.length} UNLOCKED)'),
          style: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: tokens.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 10),
        for (final g in snap.games) ...[
          MasteryDuelGameCard(
            status: g,
            onTap: () => MasteryDuelHubActions.handleGameTap(
              context,
              status: g,
              title: LevelThemeHelper.getTheme(g.gameType.name, isDark: context.isDark).title,
              categoryId: widget.categoryId,
              onLevelsReturned: () {
                if (mounted) unawaited(_loadAndSync());
              },
              onLaunchDuel: _launchDuel,
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
