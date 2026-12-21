import 'package:meta/meta.dart';

/// Immutable snapshot of Weekly League and Global All-Time rank telemetry
/// rendered across Home's `HomeDailyGoalCard` and `HomeKpiStrip`.
@immutable
class HomeRankSnapshot {
  final int? globalRank;
  final ({int? nextRank, int? xpToNext})? rankChase;
  final int? allTimeRank;
  final ({int? nextRank, int? xpToNext})? allTimeChase;
  final double? allTimeProgress;
  final bool isLoading;
  final bool loadFailed;

  const HomeRankSnapshot({
    this.globalRank,
    this.rankChase,
    this.allTimeRank,
    this.allTimeChase,
    this.allTimeProgress,
    this.isLoading = false,
    this.loadFailed = false,
  });

  const HomeRankSnapshot.loading()
    : globalRank = null,
      rankChase = null,
      allTimeRank = null,
      allTimeChase = null,
      allTimeProgress = null,
      isLoading = true,
      loadFailed = false;

  const HomeRankSnapshot.idle()
    : globalRank = null,
      rankChase = null,
      allTimeRank = null,
      allTimeChase = null,
      allTimeProgress = null,
      isLoading = false,
      loadFailed = false;

  HomeRankSnapshot copyWith({
    int? globalRank,
    bool clearGlobalRank = false,
    ({int? nextRank, int? xpToNext})? rankChase,
    bool clearRankChase = false,
    int? allTimeRank,
    bool clearAllTimeRank = false,
    ({int? nextRank, int? xpToNext})? allTimeChase,
    bool clearAllTimeChase = false,
    double? allTimeProgress,
    bool clearAllTimeProgress = false,
    bool? isLoading,
    bool? loadFailed,
  }) {
    return HomeRankSnapshot(
      globalRank: clearGlobalRank ? null : (globalRank ?? this.globalRank),
      rankChase: clearRankChase ? null : (rankChase ?? this.rankChase),
      allTimeRank: clearAllTimeRank ? null : (allTimeRank ?? this.allTimeRank),
      allTimeChase: clearAllTimeChase
          ? null
          : (allTimeChase ?? this.allTimeChase),
      allTimeProgress: clearAllTimeProgress
          ? null
          : (allTimeProgress ?? this.allTimeProgress),
      isLoading: isLoading ?? this.isLoading,
      loadFailed: loadFailed ?? this.loadFailed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeRankSnapshot &&
          globalRank == other.globalRank &&
          rankChase == other.rankChase &&
          allTimeRank == other.allTimeRank &&
          allTimeChase == other.allTimeChase &&
          allTimeProgress == other.allTimeProgress &&
          isLoading == other.isLoading &&
          loadFailed == other.loadFailed;

  @override
  int get hashCode => Object.hash(
    globalRank,
    rankChase,
    allTimeRank,
    allTimeChase,
    allTimeProgress,
    isLoading,
    loadFailed,
  );
}
