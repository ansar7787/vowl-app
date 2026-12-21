import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/games/presentation/utils/games_intent_filter.dart';
import 'package:vowl/features/games/presentation/widgets/games_bento_header.dart';
import 'package:vowl/features/games/presentation/widgets/games_catalog_grid.dart';
import 'package:vowl/features/games/presentation/widgets/games_filter_rails.dart';
import 'package:vowl/features/games/presentation/widgets/games_hub_shimmer.dart';
import 'package:vowl/features/games/presentation/widgets/games_quick_launcher_pair.dart';
import 'package:vowl/features/games/presentation/widgets/games_star_radar_strip.dart';
import 'package:vowl/features/games/presentation/widgets/games_trophy_footer_card.dart';
import 'package:vowl/features/games/presentation/widgets/games_worlds_grid.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';

/// Clean-Slate 2027 Swiss Bento Games Hub (`/games`, `/all-games`, `/library`).
///
/// Supports both the above-the-fold Skill Worlds overview and the unified
/// All-100 scannable Bento Catalog with commuter intent & instant search.
class GamesScreen extends StatefulWidget {
  final bool showBackButton;
  final bool initialCatalogMode;

  const GamesScreen({
    super.key,
    this.showBackButton = false,
    this.initialCatalogMode = false,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  late final ScrollController _scrollController;
  bool _ownsScrollController = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  late bool _isCatalogMode = widget.initialCatalogMode;
  bool _isSearchOpen = false;
  QuestType? _selectedCategory;
  GamesPlayIntent _selectedIntent = GamesPlayIntent.all;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (di.sl.isRegistered<ScrollController>(instanceName: 'games')) {
      _scrollController = di.sl<ScrollController>(instanceName: 'games');
    } else {
      _scrollController = ScrollController();
      _ownsScrollController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsScrollController) _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  void _resetFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedIntent = GamesPlayIntent.all;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  bool get _showsCatalog =>
      _isCatalogMode ||
      _searchQuery.trim().isNotEmpty ||
      _selectedCategory != null ||
      _selectedIntent != GamesPlayIntent.all;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state.status == AuthStatus.unknown && state.user == null) {
            return const GamesHubShimmer();
          }
          final user = state.user;
          if (user == null) {
            return const HomeLoadErrorView();
          }

          final bottomClearance = MediaQuery.paddingOf(context).bottom + 24.0;

          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                GamesBentoHeader(
                  user: user,
                  showBackButton: widget.showBackButton,
                  isCatalogMode: _isCatalogMode,
                  isSearchOpen: _isSearchOpen,
                  searchController: _searchController,
                  searchFocusNode: _searchFocusNode,
                  onToggleSearch: () {
                    setState(() {
                      _isSearchOpen = !_isSearchOpen;
                      if (!_isSearchOpen) {
                        _searchQuery = '';
                        _searchController.clear();
                        _searchFocusNode.unfocus();
                      }
                    });
                    if (_isSearchOpen) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _searchFocusNode.requestFocus();
                      });
                    }
                  },
                  onToggleCatalogMode: () {
                    setState(() => _isCatalogMode = !_isCatalogMode);
                  },
                  onSearchChanged: (val) => setState(() => _searchQuery = val),
                  onClearSearch: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: indigoAccent,
                    backgroundColor: tokens.surface,
                    onRefresh: () async {
                      _haptic();
                      context.read<AuthBloc>().add(const AuthRefreshUser());
                      await Future<void>.delayed(
                        const Duration(milliseconds: 300),
                      );
                    },
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: GamesFilterRails(
                            selectedCategory: _selectedCategory,
                            selectedIntent: _selectedIntent,
                            onSelectCategory: (cat) {
                              _haptic();
                              setState(() => _selectedCategory = cat);
                            },
                            onSelectIntent: (intent) {
                              _haptic();
                              setState(() => _selectedIntent = intent);
                            },
                          ),
                        ),
                        if (_showsCatalog)
                          SliverToBoxAdapter(
                            child: GamesCatalogGrid(
                              user: user,
                              selectedCategory: _selectedCategory,
                              selectedIntent: _selectedIntent,
                              searchQuery: _searchQuery,
                              onHaptic: _haptic,
                              onResetFilters: _resetFilters,
                            ),
                          )
                        else ...[
                          SliverToBoxAdapter(
                            child: GamesQuickLauncherPair(
                              user: user,
                              onHaptic: _haptic,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: GamesStarRadarStrip(
                              user: user,
                              onHaptic: _haptic,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: GamesWorldsGrid(
                              user: user,
                              onHaptic: _haptic,
                              onSwitchToCatalog: () {
                                setState(() => _isCatalogMode = true);
                              },
                            ),
                          ),
                        ],
                        SliverToBoxAdapter(
                          child: GamesTrophyFooterCard(
                            user: user,
                            onHaptic: _haptic,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: SizedBox(height: bottomClearance),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
