import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/utils/home_rank_snapshot.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_header.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_lesson_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_kpi_strip.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_priority_banner.dart';
import 'package:vowl/features/home/presentation/widgets/home_quick_practice_strip.dart';

/// Main Home sliver dashboard composing Vowl's Clean-White Swiss Bento layout
/// (`~1.75x` viewport scroll height, zero redundant cards, `16dp` outer grid).
///
/// Pins [HomeHeroHeader] on standard screens (`height >= 580 && scale < 1.45`)
/// with a crisp `1.0px` [AppColorTokens.border] bottom hairline that activates
/// only once the feed scrolls (`offset > 4.0`), keeping Coins/Translate HUD
/// reachable and preventing coin-fly animations from targeting off-screen.
class HomeDashboardScrollView extends StatefulWidget {
  final UserEntity user;
  final GlobalKey coinsHudKey;
  final ValueNotifier<bool> isOffline;
  final ValueNotifier<String?> streakProtectionMessage;
  final ValueNotifier<HomeRankSnapshot> rankSnapshot;
  final VoidCallback? onRetryRank;
  final Future<void> Function()? onRefresh;
  final void Function({required Offset originOffset, required int coins})
  onSpawnCoins;

  const HomeDashboardScrollView({
    super.key,
    required this.user,
    required this.coinsHudKey,
    required this.isOffline,
    required this.streakProtectionMessage,
    required this.rankSnapshot,
    this.onRetryRank,
    this.onRefresh,
    required this.onSpawnCoins,
  });

  @override
  State<HomeDashboardScrollView> createState() =>
      _HomeDashboardScrollViewState();
}

class _HomeDashboardScrollViewState extends State<HomeDashboardScrollView> {
  late final ScrollController _scrollController;
  final ValueNotifier<bool> _isScrolledNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scrollController = di.sl<ScrollController>(instanceName: 'home');
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _isScrolledNotifier.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final next = _scrollController.offset > 4.0;
    if (next != _isScrolledNotifier.value) {
      _isScrolledNotifier.value = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomNavClearance = MediaQuery.paddingOf(context).bottom + 24.0;
    final size = MediaQuery.sizeOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final pinHeader = size.height >= 580 && textScale < 1.45;
    final tokens = context.tokens;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    final scrollView = CustomScrollView(
      controller: _scrollController,
      cacheExtent: 450.0,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (!pinHeader) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 10)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: RepaintBoundary(
                child: HomeHeroHeader(
                  user: widget.user,
                  coinsKey: widget.coinsHudKey,
                ),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: RepaintBoundary(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                widget.isOffline,
                widget.streakProtectionMessage,
              ]),
              builder: (context, _) => HomePriorityBanner(
                user: widget.user,
                streakProtectionMessage: widget.streakProtectionMessage.value,
                isOffline: widget.isOffline.value,
                onClaimedCoins: widget.onSpawnCoins,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, pinHeader ? 8 : 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: RepaintBoundary(
              child: HomeHeroLessonCard(user: widget.user),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 0),
          sliver: SliverToBoxAdapter(
            child: ValueListenableBuilder<HomeRankSnapshot>(
              valueListenable: widget.rankSnapshot,
              builder: (context, snapshot, _) {
                return HomeDailyGoalCard(
                  user: widget.user,
                  globalRank: snapshot.globalRank,
                  rankChase: snapshot.rankChase,
                  onLeaderboardReturned: widget.onRetryRank,
                  onClaimed: widget.onSpawnCoins,
                );
              },
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 0),
          sliver: SliverToBoxAdapter(
            child: RepaintBoundary(
              child: ValueListenableBuilder<HomeRankSnapshot>(
                valueListenable: widget.rankSnapshot,
                builder: (context, snapshot, _) {
                  return HomeKpiStrip(
                    user: widget.user,
                    globalRank: snapshot.allTimeRank,
                    rankChase: snapshot.allTimeChase,
                    allTimeProgress: snapshot.allTimeProgress,
                    isRankLoading: snapshot.isLoading,
                    rankLoadFailed: snapshot.loadFailed,
                    onRetryRank: widget.onRetryRank,
                    onLeaderboardReturned: widget.onRetryRank,
                  );
                },
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 0),
          sliver: SliverToBoxAdapter(
            child: RepaintBoundary(
              child: HomePowerWordCard(user: widget.user),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 9, bottom: bottomNavClearance),
            child: RepaintBoundary(
              child: HomeQuickPracticeStrip(user: widget.user),
            ),
          ),
        ),
      ],
    );

    final refreshableScroll = widget.onRefresh != null
        ? RefreshIndicator(
            onRefresh: widget.onRefresh!,
            color: Theme.of(context).colorScheme.primary,
            displacement: 28,
            child: scrollView,
          )
        : scrollView;

    if (!pinHeader) {
      return SafeArea(bottom: false, child: refreshableScroll);
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _isScrolledNotifier,
            child: RepaintBoundary(
              child: HomeHeroHeader(
                user: widget.user,
                coinsKey: widget.coinsHudKey,
              ),
            ),
            builder: (context, isScrolled, headerChild) => Container(
              key: const Key('home_sticky_header_bar'),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: bgColor,
                border: Border(
                  bottom: BorderSide(
                    color: isScrolled ? tokens.border : Colors.transparent,
                    width: 1.0,
                  ),
                ),
              ),
              child: headerChild,
            ),
          ),
          Expanded(child: refreshableScroll),
        ],
      ),
    );
  }
}
