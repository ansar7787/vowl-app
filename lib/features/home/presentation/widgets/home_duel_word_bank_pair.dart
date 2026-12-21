import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/home/presentation/widgets/home_quick_practice_cards.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';

/// Symmetric top-placed Clean Swiss Bento pair (`1v1 Word Duel` vs `Word Bank`)
/// featuring 1:1 visual symmetry, authentic `You vs Players · AI` & `<Buddy> vs Revo`
/// icon pairings, real SRS metrics from [DailyWordsService], and dynamic category
/// resolution across [MasteryDuelRepository.kEnabledCategories].
class HomeDuelWordBankPair extends StatefulWidget {
  final UserEntity user;
  final bool singleColumn;

  const HomeDuelWordBankPair({
    super.key,
    required this.user,
    required this.singleColumn,
  });

  /// Returns every category enabled in [MasteryDuelRepository.kEnabledCategories]
  /// where the learner has completed at least 1 level (scales automatically as
  /// future categories are added).
  static List<String> resolveUnlockedRevoCategories(UserEntity user) {
    final unlocked = <String>[];
    for (final cat in MasteryDuelRepository.kEnabledCategories) {
      final games = CategoryGamesLogic.getGamesForCategory(cat);
      for (final game in games) {
        if ((user.completedLevels[game.name]?.isNotEmpty ?? false)) {
          unlocked.add(cat);
          break;
        }
      }
    }
    return unlocked;
  }

  /// Resolves the first unlocked category in [MasteryDuelRepository.kEnabledCategories].
  static String? resolveRevoDuelCategory(UserEntity user) {
    final unlocked = resolveUnlockedRevoCategories(user);
    return unlocked.isNotEmpty ? unlocked.first : null;
  }

  /// Caps companion name to 9 chars without ellipsis so `1v1 Word Duel`
  /// footer fits on a single crisp line beside Revo.
  static String formatDuelBuddyName(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length <= 9) return trimmed;
    final firstWord = trimmed.split(' ').first;
    if (firstWord.length <= 9) return firstWord;
    return firstWord.substring(0, 9);
  }

  @override
  State<HomeDuelWordBankPair> createState() => _HomeDuelWordBankPairState();
}

class _HomeDuelWordBankPairState extends State<HomeDuelWordBankPair> {
  final math.Random _rng = math.Random();
  List<String> _shuffledQueue = <String>[];
  String _lastUnlockedSignature = '';
  String? _lastPickedCategory;

  @override
  void didUpdateWidget(covariant HomeDuelWordBankPair oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _shuffledQueue = <String>[];
      _lastUnlockedSignature = '';
      _lastPickedCategory = null;
    }
  }

  String? _pickNextCategory(List<String> unlocked) {
    if (unlocked.isEmpty) return null;
    if (unlocked.length == 1) {
      _lastPickedCategory = unlocked.first;
      return unlocked.first;
    }
    final sig = unlocked.join('|');
    if (sig != _lastUnlockedSignature || _shuffledQueue.isEmpty) {
      _lastUnlockedSignature = sig;
      _shuffledQueue = List<String>.from(unlocked)..shuffle(_rng);
      if (_shuffledQueue.last == _lastPickedCategory) {
        final swap = _shuffledQueue.first;
        _shuffledQueue[0] = _shuffledQueue.last;
        _shuffledQueue[_shuffledQueue.length - 1] = swap;
      }
    }
    final next = _shuffledQueue.removeLast();
    _lastPickedCategory = next;
    return next;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final singleColumn = widget.singleColumn;
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldFill = isDark ? AppColors.emerald500 : AppColors.emerald600;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final service = di.sl.isRegistered<DailyWordsService>()
        ? di.sl<DailyWordsService>()
        : null;
    final unlockedCategories = HomeDuelWordBankPair.resolveUnlockedRevoCategories(user);
    final mascotKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final buddyName = HomeDuelWordBankPair.formatDuelBuddyName(
      VowlAssets.resolveBuddyDisplayName(
        mascotKey,
        customNickname: user.getBuddyNickname(),
      ),
    );

    Widget buildPair(int bankSize, int dueCount) {
      final hasArenaRecord = user.duelWins > 0 || user.duelLosses > 0;
      final arenaBadge = hasArenaRecord
          ? '${user.duelWins}W · ${user.duelLosses}L'
          : context.tr('home.arena_mode_badge', fallback: 'PvP · AI');
      final arenaSubtitle = user.dailyDuelsPlayedToday > 0
          ? context.tr('home.arena_played_today', args: [user.dailyDuelsPlayedToday.toString()], fallback: '${user.dailyDuelsPlayedToday} played today')
          : (user.totalDuelsPlayed > 0
                ? context.tr('home.arena_win_rate_summary', args: [user.duelWinRate.round().toString(), user.totalDuelsPlayed.toString()], fallback: '${user.duelWinRate.round()}% win · ${user.totalDuelsPlayed} duels')
                : context.tr('home.arena_players_or_ai', fallback: 'Players or AI match'));
      final arenaFooterText = unlockedCategories.isNotEmpty
          ? '$buddyName vs ${VowlAssets.opponentDefaultName} ›'
          : context.tr('home.arena_history_cta', fallback: 'Match History ›');

      final bankBadge = context.tr('home.word_bank_saved_badge', args: [bankSize.toString()], fallback: '$bankSize saved');
      final bankSubtitle = dueCount > 0
          ? context.tr('home.word_bank_due_subtitle', args: [dueCount.toString()], fallback: '$dueCount due for review')
          : (bankSize > 0
                ? context.tr('home.word_bank_caught_up_plain', fallback: 'All caught up')
                : context.tr('home.word_bank_empty_hint', fallback: 'No saved words yet'));
      final bankFooterText = dueCount > 0
          ? context.tr('home.word_bank_start_review', fallback: 'Start Review ›')
          : context.tr('home.word_bank_todays_words', fallback: "Today's Words ›");

      final subStyle = textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600, color: tokens.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]);
      final footStyle = textTheme.labelSmall?.copyWith(fontSize: 10.5, height: 1.15, fontWeight: FontWeight.w800, color: tokens.textPrimary, letterSpacing: -0.2, fontFeatures: const [FontFeature.tabularFigures()]);

      final arenaLeadingVs = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(8)),
            foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: tokens.border, width: 1.0)),
            clipBehavior: Clip.antiAlias,
            child: UserAvatar(photoUrl: user.photoUrl, size: 28, borderRadius: 8, backgroundColor: tokens.bentoCompartment, fallbackIcon: Icons.person_rounded, iconColor: indigoInk, iconSize: 15),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Text('VS', style: textTheme.labelSmall?.copyWith(fontSize: 9.5, fontWeight: FontWeight.w900, color: tokens.textSecondary, letterSpacing: 0.25)),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: emeraldFill, borderRadius: BorderRadius.circular(8)),
                foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: tokens.border, width: 1.0)),
                clipBehavior: Clip.antiAlias,
                child: const Icon(Icons.bolt_rounded, size: 16, color: Colors.white),
              ),
              Positioned(
                top: -2.5,
                right: -2.5,
                child: ExcludeSemantics(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: indigoInk, shape: BoxShape.circle, border: Border.all(color: tokens.surface, width: 1.5)),
                  ),
                ),
              ),
            ],
          ),
        ],
      );

      final arenaFooterSlot = unlockedCategories.isNotEmpty
          ? Row(
              children: [
                ExcludeSemantics(child: BuddyAvatar(buddyKey: mascotKey, emotion: 'happy', equipped: user.effectiveEquippedAccessories, size: 14)),
                const SizedBox(width: 2.5),
                Text(buddyName, maxLines: 1, softWrap: false, style: footStyle),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text('vs', maxLines: 1, softWrap: false, style: footStyle?.copyWith(fontSize: 10.0, color: tokens.textSecondary, fontWeight: FontWeight.w700)),
                ),
                const ExcludeSemantics(child: OpponentBuddy(mood: OpponentMood.determined, size: 14, enableMotion: false)),
                const SizedBox(width: 2.5),
                Text('${VowlAssets.opponentDefaultName} ›', maxLines: 1, softWrap: false, style: footStyle?.copyWith(color: amberInk)),
              ],
            )
          : null;

      final arenaCard = HomeBentoToolCard(
        icon: Icons.bolt_rounded,
        leadingSlot: arenaLeadingVs,
        accentColor: amberInk,
        badgeText: arenaBadge,
        title: context.tr('home.arena_duel_title', fallback: '1v1 Word Duel'),
        subtitle: arenaSubtitle,
        subtitleWidget: Text(arenaSubtitle, softWrap: true, style: subStyle),
        onCardTap: () => context.push(AppRouter.arenaRoute),
        footerLinkText: arenaFooterText,
        footerSlot: arenaFooterSlot,
        onFooterTap: () {
          final picked = _pickNextCategory(unlockedCategories);
          context.push(
            picked != null
                ? '${AppRouter.masteryDuelRoute}?categoryId=${Uri.encodeQueryComponent(picked)}'
                : AppRouter.arenaHistoryRoute,
          );
        },
      );

      final wordBankCard = HomeBentoToolCard(
        icon: Icons.style_rounded,
        accentColor: emeraldInk,
        badgeText: bankBadge,
        title: context.tr('home.word_bank_title', fallback: 'Word Bank'),
        subtitle: bankSubtitle,
        subtitleColor: dueCount > 0 ? emeraldInk : null,
        onCardTap: () => context.push(AppRouter.wordBankRoute),
        footerLinkText: bankFooterText,
        onFooterTap: () => context.push(dueCount > 0 ? '${AppRouter.wordBankRoute}?filter=practice' : '${AppRouter.wordBankRoute}?filter=today'),
      );

      if (singleColumn) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [arenaCard, const SizedBox(height: 10), wordBankCard]);
      }
      return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: arenaCard), const SizedBox(width: 10), Expanded(child: wordBankCard)]),
      );
    }

    if (service == null) return buildPair(0, 0);
    return ValueListenableBuilder<int>(
      valueListenable: DailyWordsService.changeNotifier,
      builder: (_, _, _) {
        final matchesUser = service.activeUserId == null || service.activeUserId == user.id;
        return buildPair(matchesUser ? service.wordBankSize : 0, matchesUser ? service.wordsForReview.length : 0);
      },
    );
  }
}
