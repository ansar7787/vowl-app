import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_ledger_match_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_filters.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_tile.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

class _MatchHistoryPayload {
  final List<ArenaMatchRecord> records;
  final bool loadError;

  const _MatchHistoryPayload({
    this.records = const [],
    this.loadError = false,
  });
}

/// Clean Swiss Bento Match History screen with outcome filter pills
/// (`All | Wins | Losses | Draws`), round reviews, and pull-to-refresh.
class ArenaMatchHistoryScreen extends StatefulWidget {
  final UserEntity user;
  final int? initialHighlightIndex;
  final String? initialRecordId;

  const ArenaMatchHistoryScreen({
    super.key,
    required this.user,
    this.initialHighlightIndex,
    this.initialRecordId,
  });

  static Route<void> route({
    required UserEntity user,
    int? initialHighlightIndex,
    String? initialRecordId,
  }) {
    return MaterialPageRoute<void>(
      builder: (_) => ArenaMatchHistoryScreen(
        user: user,
        initialHighlightIndex: initialHighlightIndex,
        initialRecordId: initialRecordId,
      ),
    );
  }

  @override
  State<ArenaMatchHistoryScreen> createState() =>
      _ArenaMatchHistoryScreenState();
}

class _ArenaMatchHistoryScreenState extends State<ArenaMatchHistoryScreen> {
  late Future<_MatchHistoryPayload> _historyFuture;
  ArenaHistoryFilter _filter = ArenaHistoryFilter.all;

  @override
  void initState() {
    super.initState();
    _historyFuture = _loadHistory();
  }

  Future<_MatchHistoryPayload> _loadHistory() async {
    if (!di.sl.isRegistered<ArenaRepository>() || widget.user.id.isEmpty) {
      return const _MatchHistoryPayload();
    }
    try {
      final records = await di.sl<ArenaRepository>().getMatchHistory(
        userId: widget.user.id,
        limit: 50,
      );
      return _MatchHistoryPayload(records: records);
    } catch (e) {
      debugPrint('[ArenaMatchHistoryScreen] _loadHistory error: $e');
      return const _MatchHistoryPayload(loadError: true);
    }
  }

  Future<void> _refresh() async {
    final next = _loadHistory();
    setState(() => _historyFuture = next);
    await next;
  }

  bool _matchesRichFilter(ArenaMatchRecord r) => switch (_filter) {
    ArenaHistoryFilter.all => true,
    ArenaHistoryFilter.wins => r.isWin,
    ArenaHistoryFilter.losses => !r.isWin && !r.isDraw,
    ArenaHistoryFilter.draws => r.isDraw,
  };

  bool _matchesLedgerFilter(ArenaLedgerMatchEntry e) => switch (_filter) {
    ArenaHistoryFilter.all => true,
    ArenaHistoryFilter.wins => e.outcome == ArenaLedgerMatchOutcome.win,
    ArenaHistoryFilter.losses =>
      e.outcome == ArenaLedgerMatchOutcome.loss ||
          e.outcome == ArenaLedgerMatchOutcome.stake,
    ArenaHistoryFilter.draws => e.outcome == ArenaLedgerMatchOutcome.draw,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isMidnight = AppTheme.isMidnight(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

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
                    label: context.tr('common.back', fallback: 'Back'),
                    child: Material(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Icon(
                            isRtl
                                ? Icons.arrow_forward_ios_rounded
                                : Icons.arrow_back_ios_new_rounded,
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
                      context.tr('arena.match_history', fallback: 'Match History'),
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Text(
                      '${widget.user.duelWins}W · ${widget.user.duelLosses}L',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ArenaHistoryFilterStrip(
              selected: _filter,
              onChanged: (next) => setState(() => _filter = next),
            ),
            Expanded(
              child: FutureBuilder<_MatchHistoryPayload>(
                future: _historyFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: VowlMicroLoader(color: brandAccent, size: 28));
                  }

                  final payload = snapshot.data ?? const _MatchHistoryPayload();
                  final richAll = payload.records;
                  final allLedger = ArenaLedgerHistoryHelper.extractFromUser(widget.user, limit: 50);
                  final ledgerUnrecorded = ArenaLedgerHistoryHelper.filterUnrecorded(allLedger, richAll);

                  if (richAll.isEmpty && ledgerUnrecorded.isEmpty) {
                    return ArenaHistoryEmptyCard(loadError: payload.loadError, onRetry: _refresh);
                  }

                  final richFiltered = richAll.where(_matchesRichFilter).toList();
                  final ledgerFiltered = ledgerUnrecorded.where(_matchesLedgerFilter).toList();

                  if (richFiltered.isEmpty && ledgerFiltered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No matches in this filter.',
                          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
                        ),
                      ),
                    );
                  }

                  final items = <Widget>[
                    for (final record in richFiltered)
                      Container(
                        decoration: widget.initialRecordId == record.id
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(17),
                                border: Border.all(color: brandAccent, width: 1.5),
                              )
                            : null,
                        child: ArenaMatchHistoryTile(record: record, isDark: isDark, isMidnight: isMidnight),
                      ),
                    if (ledgerFiltered.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          richFiltered.isEmpty
                              ? 'Coin-Ledger Matches (tap for payout details)'
                              : 'Earlier Coin-Ledger Matches',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    for (int i = 0; i < ledgerFiltered.length; i++)
                      ArenaLedgerMatchCard(
                        entry: ledgerFiltered[i],
                        isDark: isDark,
                        isMidnight: isMidnight,
                        expandable: true,
                        initiallyExpanded: richAll.isEmpty && widget.initialHighlightIndex == i,
                      ),
                  ];

                  return RefreshIndicator(
                    color: AppColors.indigo500,
                    onRefresh: _refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) => items[idx],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
