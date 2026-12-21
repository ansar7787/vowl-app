import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/data/services/asset_quest_service.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/bento_level_chapter_list.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/bento_level_vault_divider.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/bento_map_header.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/star_vault_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/toll_gate_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/story_dialogue_box.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/story_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean-Slate 2027 Swiss Bento Level Matrix for `/levels` (`<= 280` lines).
class ModernCategoryMap extends StatefulWidget {
  final String gameType;
  final String categoryId;

  const ModernCategoryMap({
    super.key,
    required this.gameType,
    required this.categoryId,
  });

  @override
  State<ModernCategoryMap> createState() => _ModernCategoryMapState();
}

class _ModernCategoryMapState extends State<ModernCategoryMap> {
  late int _totalLevels;
  StoryBeat? _activeStoryBeat;
  final GlobalKey _activeChapterKey = GlobalKey();
  bool _hasScrolledToActive = false;

  @override
  void initState() {
    super.initState();
    _totalLevels = CurriculumManifest.getLevels(widget.gameType);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initStoryAndPreload());
  }

  @override
  void didUpdateWidget(covariant ModernCategoryMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gameType != widget.gameType) {
      _totalLevels = CurriculumManifest.getLevels(widget.gameType);
    }
  }

  @override
  void dispose() {
    if (di.sl.isRegistered<TtsService>()) di.sl<TtsService>().stop();
    super.dispose();
  }

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  void _initStoryAndPreload() {
    if (!mounted) return;
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final unlocked = (user.unlockedLevels[widget.gameType] ?? 1).clamp(
      1,
      _totalLevels > 0 ? _totalLevels : 1,
    );
    if (di.sl.isRegistered<AssetQuestService>() && unlocked < _totalLevels) {
      di.sl<AssetQuestService>().preloadBatch(widget.gameType, unlocked);
    }
    if (di.sl.isRegistered<StoryService>()) {
      final beat = di.sl<StoryService>().getStoryBeat(
        context,
        widget.gameType,
        unlocked,
      );
      if (beat != null && mounted) setState(() => _activeStoryBeat = beat);
    }
    _scrollToActiveChapterIfNeeded(user.completedLevels[widget.gameType]?.length ?? 0);
  }

  void _scrollToActiveChapterIfNeeded(int completedCount) {
    if (_hasScrolledToActive || completedCount < 5) return;
    _hasScrolledToActive = true;
    final ctx = _activeChapterKey.currentContext;
    if (ctx == null || !mounted) return;
    final duration = VowlMotion.shouldReduceMotion(context) ? Duration.zero : const Duration(milliseconds: 280);
    Scrollable.ensureVisible(ctx, alignment: 0.15, duration: duration, curve: Curves.easeOutCubic);
  }

  Future<void> _onTapLevel({
    required int level,
    required int completedCount,
    required int unlockedLevels,
    required bool isPremium,
    required List<int> completedList,
  }) async {
    _haptic();
    final isCompleted = completedList.contains(level) || level <= completedCount;
    final isPlayable =
        level == completedCount + 1 && (level <= unlockedLevels || isPremium);
    final isTollGate =
        level == completedCount + 1 && level > unlockedLevels && !isPremium;

    if (isTollGate) {
      TollGateBottomSheet.show(
        context: context,
        level: level,
        gameType: widget.gameType,
      );
      return;
    }

    if (!isCompleted && !isPlayable) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'games.level_locked_hint',
          fallback: 'Finish earlier levels to unlock Level $level.',
        ),
        type: CustomSnackBarType.info,
      );
      return;
    }

    final route = PhaseNavigator.resolveEntryRoute(
      user: context.read<AuthBloc>().state.user,
      category: widget.categoryId,
      gameType: widget.gameType,
      level: level,
    );
    await context.push(route);
    if (mounted) context.read<AuthBloc>().add(const AuthRefreshUser());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final gameTheme = LevelThemeHelper.getTheme(widget.gameType, isDark: isDark);
    final accent = CategoryColors.accessibleAccent(
      gameTheme.primaryColor,
      isDark: isDark,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          final user = authState.user;
          final completedList =
              user?.completedLevels[widget.gameType] ?? const <int>[];
          final completedCount = completedList.length;
          final unlockedLevels = user?.unlockedLevels[widget.gameType] ?? 1;
          final isPremium = user?.isPremium ?? false;
          final starRatings =
              user?.starRatings[widget.gameType] ?? const <String, int>{};

          int gameplayStars = 0;
          starRatings.forEach((k, v) {
            if (k != 'magic_stars' && k != 'claimed_chests') gameplayStars += v;
          });
          final totalStars = gameplayStars + (starRatings['magic_stars'] ?? 0);
          final claimedTier = starRatings['claimed_chests'] ?? 0;
          final isClaimedAll = claimedTier >= StarVaultBottomSheet.chestCount;
          final nextRequirement = isClaimedAll
              ? 0
              : StarVaultBottomSheet.chestRequirementAt(claimedTier);
          final hasClaimableVault =
              !isClaimedAll && totalStars >= nextRequirement;
          final nextLevel = (completedCount + 1).clamp(
            1,
            _totalLevels > 0 ? _totalLevels : 1,
          );

          return SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    BentoMapHeader(
                      title: gameTheme.title,
                      subtitle: '$completedCount/$_totalLevels Lvls cleared',
                      earnedStars: gameplayStars,
                      maxStars: _totalLevels * 3,
                      accent: accent,
                      hasClaimableVault: hasClaimableVault,
                      onBack: () {
                        _haptic();
                        final router = GoRouter.maybeOf(context);
                        if (router != null && router.canPop()) {
                          router.pop();
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                      onOpenVault: () => StarVaultBottomSheet.show(
                        context,
                        widget.gameType,
                        accent,
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            VowlBentoButton(
                              label: completedCount >= _totalLevels
                                  ? context.tr('games.replay_level', fallback: 'Replay Level 1')
                                  : context.tr('games.play_next_level', args: ['$nextLevel'], fallback: 'Play Level $nextLevel'),
                              backgroundColor: accent,
                              trailingIcon: Icons.play_arrow_rounded,
                              onTap: () => _onTapLevel(level: completedCount >= _totalLevels ? 1 : nextLevel, completedCount: completedCount, unlockedLevels: unlockedLevels, isPremium: isPremium, completedList: completedList),
                            ),
                            const SizedBox(height: 10),
                            BentoLevelVaultDivider(
                              totalStars: totalStars,
                              nextChestRequirement: nextRequirement,
                              hasClaimableChest: hasClaimableVault,
                              isClaimedAll: isClaimedAll,
                              onOpenVault: () => StarVaultBottomSheet.show(context, widget.gameType, accent),
                            ),
                            const SizedBox(height: 12),
                            BentoLevelChapterList(
                              totalLevels: _totalLevels,
                              unlockedLevels: unlockedLevels,
                              completedList: completedList,
                              starRatings: starRatings,
                              isPremium: isPremium,
                              accent: accent,
                              activeChapterKey: _activeChapterKey,
                              onTapLevel: (lvl) => _onTapLevel(level: lvl, completedCount: completedCount, unlockedLevels: unlockedLevels, isPremium: isPremium, completedList: completedList),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_activeStoryBeat != null)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,
                      child: StoryDialogueBox(
                        beat: _activeStoryBeat!,
                        onDismiss: () => setState(() => _activeStoryBeat = null),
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
