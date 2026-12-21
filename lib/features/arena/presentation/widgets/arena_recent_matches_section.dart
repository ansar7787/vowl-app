import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_match_history_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_ledger_match_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_tile.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Recent Arena Matches Bento section with payout summary strip and history link.
class ArenaRecentMatches extends StatefulWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;

  const ArenaRecentMatches({
    super.key,
    required this.user,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  State<ArenaRecentMatches> createState() => _ArenaRecentMatchesState();
}

class _ArenaRecentMatchesState extends State<ArenaRecentMatches> {
  Future<List<ArenaMatchRecord>>? _recordsFuture;

  @override
  void initState() {
    super.initState();
    _loadRecentRecords();
  }

  @override
  void didUpdateWidget(covariant ArenaRecentMatches oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id ||
        oldWidget.user.duelWins != widget.user.duelWins ||
        oldWidget.user.duelLosses != widget.user.duelLosses ||
        oldWidget.user.lastDuelDate != widget.user.lastDuelDate ||
        oldWidget.user.coinHistory.length != widget.user.coinHistory.length) {
      _loadRecentRecords();
    }
  }

  void _loadRecentRecords() {
    if (di.sl.isRegistered<ArenaRepository>() && widget.user.id.isEmpty == false) {
      _recordsFuture = di.sl<ArenaRepository>().getMatchHistory(
        userId: widget.user.id,
        limit: 3,
      );
    } else {
      _recordsFuture = null;
    }
  }

  void _openMatchHistory({
    int? initialHighlightIndex,
    String? initialRecordId,
  }) {
    Navigator.of(context, rootNavigator: true)
        .push(
          ArenaMatchHistoryScreen.route(
            user: widget.user,
            initialHighlightIndex: initialHighlightIndex,
            initialRecordId: initialRecordId,
          ),
        )
        .then((_) {
          if (mounted) setState(_loadRecentRecords);
        });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final displayHistory = ArenaLedgerHistoryHelper.extractFromUser(
      widget.user,
      limit: 3,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('arena.recent_matches', fallback: 'Recent Matches'),
                softWrap: true,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            InkWell(
              onTap: () => _openMatchHistory(),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.history, size: 13, color: brandAccent),
                    const SizedBox(width: 5),
                    Text(
                      context.tr(
                        'arena.match_history',
                        fallback: 'Match History',
                      ),
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: brandAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_recordsFuture != null)
          FutureBuilder<List<ArenaMatchRecord>>(
            future: _recordsFuture,
            builder: (context, snapshot) {
              final records = snapshot.data;
              if (records != null && records.isNotEmpty) {
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: records.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) => ArenaMatchHistoryTile(
                    record: records[index],
                    isDark: isDark,
                    isMidnight: widget.isMidnight,
                    onHeaderTap: () =>
                        _openMatchHistory(initialRecordId: records[index].id),
                  ),
                );
              }
              return _buildLedgerFallback(displayHistory, tokens, textTheme, brandAccent);
            },
          )
        else
          _buildLedgerFallback(displayHistory, tokens, textTheme, brandAccent),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.coins, size: 14, color: tokens.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '30 Entry · +50 Win (+5 XP) · +10 Consolation',
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLedgerFallback(
    List<ArenaLedgerMatchEntry> displayHistory,
    AppColorTokens tokens,
    TextTheme textTheme,
    Color brandAccent,
  ) {
    if (displayHistory.isEmpty) {
      return VowlBentoCard(
        borderRadius: 16,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(LucideIcons.swords, size: 26, color: brandAccent),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'arena.no_matches_title',
                fallback: 'No arena matches yet',
              ),
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                'arena.no_matches_subtitle',
                fallback:
                    'Play a 1v1 match to challenge players and earn Coins!',
              ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: displayHistory.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) => ArenaLedgerMatchCard(
        entry: displayHistory[index],
        isDark: widget.isDark,
        isMidnight: widget.isMidnight,
        onTap: () => _openMatchHistory(initialHighlightIndex: index),
      ),
    );
  }
}
