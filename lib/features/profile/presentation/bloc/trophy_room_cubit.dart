import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/models/trophy_catalog_helper.dart';

/// Filter tiers for badges in the trophy room.
enum TrophyFilter { standard, legendary }

/// State representing badges, filters, claimables, and next-trophy radar (`<= 215` lines).
class TrophyRoomState {
  final List<String> allEarnedBadges;
  final List<String> filteredEarnedBadges;
  final List<String> filteredLockedBadges;
  final TrophyFilter currentFilter;
  final String activeCategory;
  final int totalPossibleBadges;
  final UserEntity? user;
  final List<String> pinnedBadgeIds;
  final String? nextInReachBadgeId;
  final double nextInReachProgress;

  const TrophyRoomState({
    required this.allEarnedBadges,
    required this.filteredEarnedBadges,
    required this.filteredLockedBadges,
    required this.currentFilter,
    required this.totalPossibleBadges,
    this.activeCategory = 'all',
    this.user,
    this.pinnedBadgeIds = const [],
    this.nextInReachBadgeId,
    this.nextInReachProgress = 0.0,
  });

  factory TrophyRoomState.initial(List<String> earnedBadges, {UserEntity? user}) {
    final canonicalEarned = earnedBadges.map(TrophyRoomCubit.canonicalizeBadgeId).toSet().toList();
    final earnedStandard = TrophyCatalogHelper.sortEarned(
      canonicalEarned.where((b) => !TrophyRoomCubit.isLegendary(b)).toList(),
      user,
    );
    final lockedStandard = TrophyCatalogHelper.filterAndSortLocked(
      canonicalEarned,
      legendary: false,
      category: 'all',
      user: user,
    );
    final pinned = TrophyCatalogHelper.computeDefaultPinned(canonicalEarned);
    final (nextBadge, nextProgress) = TrophyCatalogHelper.computeNextInReach(user, canonicalEarned);

    return TrophyRoomState(
      allEarnedBadges: canonicalEarned,
      filteredEarnedBadges: earnedStandard,
      filteredLockedBadges: lockedStandard,
      currentFilter: TrophyFilter.standard,
      activeCategory: 'all',
      totalPossibleBadges: TrophyRoomCubit.allAppBadges.length,
      user: user,
      pinnedBadgeIds: pinned,
      nextInReachBadgeId: nextBadge,
      nextInReachProgress: nextProgress,
    );
  }

  TrophyRoomState copyWith({
    List<String>? allEarnedBadges,
    List<String>? filteredEarnedBadges,
    List<String>? filteredLockedBadges,
    TrophyFilter? currentFilter,
    String? activeCategory,
    int? totalPossibleBadges,
    UserEntity? user,
    List<String>? pinnedBadgeIds,
    String? nextInReachBadgeId,
    double? nextInReachProgress,
  }) {
    return TrophyRoomState(
      allEarnedBadges: allEarnedBadges ?? this.allEarnedBadges,
      filteredEarnedBadges: filteredEarnedBadges ?? this.filteredEarnedBadges,
      filteredLockedBadges: filteredLockedBadges ?? this.filteredLockedBadges,
      currentFilter: currentFilter ?? this.currentFilter,
      activeCategory: activeCategory ?? this.activeCategory,
      totalPossibleBadges: totalPossibleBadges ?? this.totalPossibleBadges,
      user: user ?? this.user,
      pinnedBadgeIds: pinnedBadgeIds ?? this.pinnedBadgeIds,
      nextInReachBadgeId: nextInReachBadgeId ?? this.nextInReachBadgeId,
      nextInReachProgress: nextInReachProgress ?? this.nextInReachProgress,
    );
  }

  bool isBadgeClaimed(String badgeId) => TrophyCatalogHelper.isBadgeClaimed(badgeId, user);

  List<String> get claimableBadgeIds =>
      allEarnedBadges.where((id) => !isBadgeClaimed(id)).toList(growable: false);
}

/// Cubit managing trophy room badge categorization, claimables, pins, and live progress.
class TrophyRoomCubit extends Cubit<TrophyRoomState> {
  static const String _kPinnedBadgesKey = 'trophy_pinned_badge_ids';
  static const List<String> allAppBadges = TrophyCatalogHelper.allAppBadges;

  TrophyRoomCubit(List<String> initialBadges, {UserEntity? user})
    : super(TrophyRoomState.initial(initialBadges, user: user)) {
    _loadSavedPins();
  }

  Future<void> _loadSavedPins() async {
    try {
      final prefs = di.sl.isRegistered<SharedPreferences>() ? di.sl<SharedPreferences>() : await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_kPinnedBadgesKey);
      if (saved != null && saved.isNotEmpty) {
        final valid = saved.map(canonicalizeBadgeId).where((b) => state.allEarnedBadges.contains(b)).take(3).toList();
        if (valid.isNotEmpty && !isClosed) emit(state.copyWith(pinnedBadgeIds: valid));
      }
    } catch (_) {}
  }

  void updateFilter(TrophyFilter filter) => _applyFilter(filter: filter, category: state.activeCategory);

  void updateCategory(String category) => _applyFilter(filter: state.currentFilter, category: category);

  void _applyFilter({required TrophyFilter filter, required String category}) {
    final List<String> earnedPool;
    if (category == 'claimable') {
      earnedPool = state.claimableBadgeIds;
    } else {
      earnedPool = filter == TrophyFilter.legendary
          ? state.allEarnedBadges.where(isLegendary).toList()
          : state.allEarnedBadges.where((b) => !isLegendary(b)).toList();
    }

    final earnedFiltered = (category == 'claimable' || filter == TrophyFilter.legendary || category == 'all')
        ? TrophyCatalogHelper.sortEarned(earnedPool, state.user)
        : TrophyCatalogHelper.sortEarned(
            earnedPool.where((b) => TrophyCatalogHelper.matchesCategory(b, category)).toList(),
            state.user,
          );

    final lockedFiltered = TrophyCatalogHelper.filterAndSortLocked(
      state.allEarnedBadges,
      legendary: filter == TrophyFilter.legendary,
      category: category,
      user: state.user,
    );

    emit(
      state.copyWith(
        currentFilter: filter,
        activeCategory: category,
        filteredEarnedBadges: earnedFiltered,
        filteredLockedBadges: lockedFiltered,
      ),
    );
  }

  void updateUser({required List<String> badges, UserEntity? user}) {
    final canonicalEarned = badges.map(canonicalizeBadgeId).toSet().toList();
    final (nextBadge, nextProgress) = TrophyCatalogHelper.computeNextInReach(user, canonicalEarned);
    final pinned = state.pinnedBadgeIds.isNotEmpty
        ? state.pinnedBadgeIds.where(canonicalEarned.contains).toList()
        : TrophyCatalogHelper.computeDefaultPinned(canonicalEarned);

    emit(
      state.copyWith(
        allEarnedBadges: canonicalEarned,
        user: user,
        pinnedBadgeIds: pinned,
        nextInReachBadgeId: nextBadge,
        nextInReachProgress: nextProgress,
      ),
    );
    _applyFilter(filter: state.currentFilter, category: state.activeCategory);
  }

  void togglePin(String badgeId) {
    final canonical = canonicalizeBadgeId(badgeId);
    if (!state.allEarnedBadges.contains(canonical)) return;
    final current = List<String>.from(state.pinnedBadgeIds);
    if (current.contains(canonical)) {
      current.remove(canonical);
    } else {
      if (current.length >= 3) current.removeLast();
      current.insert(0, canonical);
    }
    emit(state.copyWith(pinnedBadgeIds: current));
    _persistPins(current);
  }

  Future<void> _persistPins(List<String> pins) async {
    try {
      final prefs = di.sl.isRegistered<SharedPreferences>() ? di.sl<SharedPreferences>() : await SharedPreferences.getInstance();
      await prefs.setStringList(_kPinnedBadgesKey, pins);
    } catch (_) {}
  }

  static String canonicalizeBadgeId(String badgeId) => TrophyCatalogHelper.canonicalizeBadgeId(badgeId);
  static bool isLegendary(String badgeId) => TrophyCatalogHelper.isLegendary(badgeId);
  static String? getMilestoneBadge(String category, int level) => TrophyCatalogHelper.getMilestoneBadge(category, level);
}
