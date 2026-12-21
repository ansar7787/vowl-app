import 'package:flutter/material.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_unclaimed_banner.dart';

/// Home wrapper delegating to the shared DRY [WeeklyLeagueRewardBanner] so
/// Home and Leaderboard render the exact same Weekly Prize design & state.
class WeeklyLeagueRewardHomeCard extends StatelessWidget {
  final UserEntity user;

  const WeeklyLeagueRewardHomeCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return WeeklyLeagueRewardBanner(user: user);
  }
}
