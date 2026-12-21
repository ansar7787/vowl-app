import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';

/// Master badge registry and pure sorting/categorization helpers for `/trophy-room` (`<= 175` lines).
abstract final class TrophyCatalogHelper {
  static const Set<String> generalMilestoneIds = {
    'first_blood',
    'night_owl',
    'early_bird',
    'speed_demon',
    'flawless_victory',
    'weekend_warrior',
    'unstoppable',
    'social_butterfly',
    'knowledge_sponge',
    'comeback_kid',
  };

  /// Master registry of all 50 possible achievements in VOWL.
  static const List<String> allAppBadges = [
    'novice_speaking', 'scholar_speaking', 'expert_speaking',
    'novice_listening', 'scholar_listening', 'expert_listening',
    'novice_reading', 'scholar_reading', 'expert_reading',
    'novice_writing', 'scholar_writing', 'expert_writing',
    'novice_grammar', 'scholar_grammar', 'expert_grammar',
    'novice_vocabulary', 'scholar_vocabulary', 'expert_vocabulary',
    'novice_accent', 'scholar_accent', 'expert_accent',
    'novice_roleplay', 'scholar_roleplay', 'expert_roleplay',
    'novice_elitemastery', 'scholar_elitemastery', 'expert_elitemastery',
    'streak_7', 'streak_30', 'perfect_week',
    'first_blood', 'night_owl', 'early_bird', 'speed_demon', 'flawless_victory',
    'weekend_warrior', 'unstoppable', 'social_butterfly', 'knowledge_sponge', 'comeback_kid',
    'master_speaking', 'master_listening', 'master_reading',
    'master_writing', 'master_grammar', 'master_vocabulary',
    'master_accent', 'master_roleplay', 'master_elitemastery',
    'streak_100',
  ];

  static String canonicalizeBadgeId(String badgeId) {
    final lower = badgeId.toLowerCase().trim();
    final parts = lower.split('_');
    if (parts.length == 2 && parts[1] == 'master') return 'master_${parts[0]}';
    return lower;
  }

  static bool isLegendary(String badgeId) {
    final canonical = canonicalizeBadgeId(badgeId);
    if (canonical.startsWith('novice_') || canonical.startsWith('scholar_') || canonical.startsWith('expert_')) {
      return false;
    }
    return canonical.startsWith('master_') || canonical.contains('legend') || canonical.contains('100');
  }

  static bool matchesCategory(String badgeId, String category) {
    if (category == 'all') return true;
    if (category == 'skills') {
      return !badgeId.startsWith('streak_') && badgeId != 'perfect_week' && !generalMilestoneIds.contains(badgeId);
    }
    if (category == 'streaks') return badgeId.startsWith('streak_') || badgeId == 'perfect_week';
    if (category == 'milestones') return generalMilestoneIds.contains(badgeId);
    return badgeId.contains(category);
  }

  static int prestigeScore(String id) {
    final lower = id.toLowerCase();
    if (lower.startsWith('master_') || lower == 'streak_100') return 100;
    if (lower.startsWith('expert_')) return 75;
    if (lower.startsWith('scholar_')) return 50;
    if (lower.startsWith('streak_30')) return 40;
    if (lower.startsWith('novice_')) return 25;
    if (lower.startsWith('streak_7') || lower == 'perfect_week') return 20;
    return 10;
  }

  static String? getMilestoneBadge(String category, int level) {
    if (level == 1) return 'first_blood';
    if (level == 5) return 'novice_$category';
    if (level == 25) return 'scholar_$category';
    if (level == 100) return 'expert_$category';
    if (level >= 200) return 'master_$category';
    return null;
  }

  static bool isBadgeClaimed(String badgeId, UserEntity? user) {
    final claimed = user?.claimedBadgeRewards ?? const <String>[];
    return claimed.contains(badgeId) || claimed.contains(canonicalizeBadgeId(badgeId));
  }

  static List<String> sortEarned(List<String> earned, UserEntity? user) {
    final list = List<String>.from(earned);
    list.sort((a, b) {
      final aClaimed = isBadgeClaimed(a, user);
      final bClaimed = isBadgeClaimed(b, user);
      if (aClaimed != bClaimed) return aClaimed ? 1 : -1;
      return prestigeScore(b).compareTo(prestigeScore(a));
    });
    return list;
  }

  static List<String> filterAndSortLocked(
    List<String> earned, {
    required bool legendary,
    required String category,
    UserEntity? user,
  }) {
    if (category == 'claimable') return const [];
    final earnedSet = earned.map(canonicalizeBadgeId).toSet();
    final pool = allAppBadges
        .where((b) => !earnedSet.contains(b))
        .where((b) => legendary ? isLegendary(b) : !isLegendary(b));
    final filtered = (category == 'all' || legendary)
        ? pool.toList()
        : pool.where((b) => matchesCategory(b, category)).toList();

    if (user != null) {
      filtered.sort((a, b) {
        final pa = TrophyMetadata.forId(a).calculateProgress(user, earned);
        final pb = TrophyMetadata.forId(b).calculateProgress(user, earned);
        return pb.compareTo(pa);
      });
    }
    return filtered;
  }

  static List<String> computeDefaultPinned(List<String> earned) {
    if (earned.isEmpty) return const [];
    final sorted = List<String>.from(earned)..sort((a, b) => prestigeScore(b).compareTo(prestigeScore(a)));
    return sorted.take(3).toList();
  }

  static (String?, double) computeNextInReach(UserEntity? user, List<String> earned) {
    final earnedSet = earned.toSet();
    String? best;
    double highest = -1.0;
    for (final id in allAppBadges) {
      if (earnedSet.contains(id)) continue;
      final progress = TrophyMetadata.forId(id).calculateProgress(user, earned);
      if (progress < 1.0 && progress > highest) {
        highest = progress;
        best = id;
      }
    }
    if (best != null && highest > 0.0) return (best, highest);
    final fallback = allAppBadges.firstWhere((b) => !earnedSet.contains(b), orElse: () => 'novice_speaking');
    return (fallback, 0.0);
  }
}
