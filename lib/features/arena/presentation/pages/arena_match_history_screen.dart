import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_ledger_match_card.dart';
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

/// Displays the player's last 50 completed 1v1 Arena duels with
/// opponent rank badges, scores, per-round breakdowns, and coin-ledger fallbacks.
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
    setState(() {
      _historyFuture = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight = AppTheme.isMidnight(context);
    final bgColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.ultraDeep : AppColors.slate50);
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate600;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: isMidnight
            ? Colors.black
            : (isDark ? AppColors.slate900 : Colors.white),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          context.tr('arena.match_history', fallback: 'Match History'),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 17.sp,
            fontWeight: FontWeight.w900,
            color: textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<_MatchHistoryPayload>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: VowlMicroLoader(color: AppColors.indigo500, size: 28),
            );
          }

          final payload = snapshot.data ?? const _MatchHistoryPayload();
          final richRecords = payload.records;
          final allLedger = ArenaLedgerHistoryHelper.extractFromUser(
            widget.user,
            limit: 50,
          );
          final ledgerRecords = ArenaLedgerHistoryHelper.filterUnrecorded(
            allLedger,
            richRecords,
          );

          if (richRecords.isEmpty && ledgerRecords.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24.r),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      payload.loadError
                          ? LucideIcons.wifiOff
                          : LucideIcons.swords,
                      size: 36.r,
                      color: AppColors.indigo500,
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      payload.loadError
                          ? 'Could Not Load Match History'
                          : context.tr(
                              'arena.match_history_empty',
                              fallback: 'No Match History Yet',
                            ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      payload.loadError
                          ? 'Check your connection and try again.'
                          : 'Complete a 7-round match to see detailed round-by-round results here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        color: textSecondary,
                      ),
                    ),
                    if (payload.loadError) ...[
                      SizedBox(height: 14.h),
                      TextButton.icon(
                        onPressed: _refresh,
                        icon: Icon(LucideIcons.refreshCw, size: 15.r),
                        label: const Text('Retry'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          final items = <Widget>[];
          for (final record in richRecords) {
            final isHighlighted = widget.initialRecordId == record.id;
            items.add(
              Container(
                decoration: isHighlighted
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(19.r),
                        border: Border.all(
                          color: AppColors.indigo500,
                          width: 1.5,
                        ),
                      )
                    : null,
                child: ArenaMatchHistoryTile(
                  record: record,
                  isDark: isDark,
                  isMidnight: isMidnight,
                ),
              ),
            );
          }

          if (ledgerRecords.isNotEmpty) {
            if (richRecords.isEmpty) {
              items.add(
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.indigo500.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.info,
                        size: 15.r,
                        color: AppColors.indigo500,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Showing summary from your coin ledger. Tap any match for payout details.',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } else {
              items.add(
                Padding(
                  padding: EdgeInsets.only(top: 6.h, bottom: 2.h),
                  child: Text(
                    'Earlier Coin-Ledger Matches',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: textSecondary,
                    ),
                  ),
                ),
              );
            }

            for (int i = 0; i < ledgerRecords.length; i++) {
              items.add(
                ArenaLedgerMatchCard(
                  entry: ledgerRecords[i],
                  isDark: isDark,
                  isMidnight: isMidnight,
                  expandable: true,
                  initiallyExpanded:
                      richRecords.isEmpty && widget.initialHighlightIndex == i,
                ),
              );
            }
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.all(16.r),
              itemCount: items.length,
              separatorBuilder: (_, _) => SizedBox(height: 10.h),
              itemBuilder: (_, index) => items[index],
            ),
          );
        },
      ),
    );
  }
}
