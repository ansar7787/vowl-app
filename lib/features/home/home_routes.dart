import 'package:go_router/go_router.dart';
import 'package:vowl/core/utils/navigation_helpers.dart';
import 'package:vowl/core/utils/locale_service.dart';

import 'package:vowl/features/splash/presentation/pages/splash_page.dart';
import 'package:vowl/features/onboarding/presentation/pages/egg_challenge_page.dart';
import 'package:vowl/features/onboarding/presentation/pages/hatching_page.dart';
import 'package:vowl/features/onboarding/presentation/pages/save_progress_page.dart';
import 'package:vowl/features/onboarding/presentation/pages/welcome_setup_page.dart';
import 'package:vowl/features/home/presentation/pages/main_wrapper.dart';
import 'package:vowl/features/home/presentation/pages/home_screen.dart';
import 'package:vowl/features/games/presentation/pages/games_screen.dart';
import 'package:vowl/features/leaderboard/presentation/pages/leaderboard_screen.dart';
import 'package:vowl/features/profile/presentation/pages/profile_screen.dart';
import 'package:vowl/features/settings/presentation/pages/settings_screen.dart';
import 'package:vowl/features/settings/presentation/pages/about_screen.dart';
import 'package:vowl/features/home/presentation/pages/vowl_mascot_screen.dart';
import 'package:vowl/features/premium/presentation/pages/premium_screen.dart';
import 'package:vowl/features/home/presentation/pages/streak_screen.dart';
import 'package:vowl/features/profile/presentation/pages/trophy_room_screen.dart';
import 'package:vowl/features/profile/presentation/pages/progress_dashboard_screen.dart';
import 'package:vowl/features/referral/presentation/pages/referral_hub_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/arena/presentation/pages/arena_matchmaking_screen.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_deep_link_resolver_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_match_history_screen.dart';
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_hub_page.dart';

import 'package:vowl/core/utils/app_router.dart';

/// Central route registry configuring root tabs, navigation shells, and deep links for Home.
class HomeRoutes {
  HomeRoutes._(); // Prevent instantiation of utility class

  /// Splash screen route path.
  static const String splashRoute = '/splash';

  /// Home dashboard route path.
  static const String homeRoute = '/home';

  /// Games hub route path.
  static const String gamesRoute = '/games';

  /// Premium subscription paywall route path.
  static const String premiumRoute = '/premium';

  /// User profile screen route path.
  static const String profileRoute = '/profile';

  /// Settings and configuration route path.
  static const String settingsRoute = '/settings';

  /// App info and legal screen route path.
  static const String aboutRoute = '/about';

  /// Competitive leaderboard route path.
  static const String leaderboardRoute = '/leaderboard';

  /// Ranks tab branch route path in bottom navigation shell.
  static const String ranksRoute = '/ranks';

  /// Curriculum quest library route path.
  static const String libraryRoute = '/library';

  /// Streak calendar and stats route path.
  static const String streakRoute = '/streak';

  /// Post-onboarding one-time language welcome setup route path.
  static const String welcomeSetupRoute = '/welcome-setup';

  /// Interactive Egg-Crack placement mini-game route path.
  static const String eggChallengeRoute = '/egg-challenge';

  /// Post-onboarding pet hatching route path.
  static const String hatchingRoute = '/hatching';

  /// Post-hatching loss-aversion conversion checkpoint before account creation.
  static const String saveProgressRoute = '/save-progress';

  /// Companion mascot showcase and customization route path.
  static const String vowlMascotRoute = '/vowl-mascot';

  /// Achievements and trophies route path.
  static const String trophyRoomRoute = '/trophy-room';

  // Deep links (e.g. /hatching?name=...) carry untrusted, remotely/user
  // suppliable input. Capped length + trim prevents a pathological query
  // param from forcing oversized text layout on the hatching screen.
  static const int _maxDeepLinkNameLength = 30;

  static String _sanitizeDeepLinkName(String? raw, String fallback) {
    if (raw == null) return fallback;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    return trimmed.length > _maxDeepLinkNameLength
        ? trimmed.substring(0, _maxDeepLinkNameLength)
        : trimmed;
  }

  /// Global list of route definitions for the main application shell and pages.
  static final List<RouteBase> routes = [
    GoRoute(path: splashRoute, builder: (context, state) => const SplashPage()),
    GoRoute(
      path: welcomeSetupRoute,
      builder: (context, state) {
        final fallback = context.tr(
          'routes.default_traveler_name',
          fallback: 'Traveler',
        );
        final name = _sanitizeDeepLinkName(
          state.uri.queryParameters['name'],
          fallback,
        );
        final isReturning = state.uri.queryParameters['returning'] == '1';
        return WelcomeSetupPage(
          userName: name,
          isReturningUser: isReturning,
        );
      },
    ),
    GoRoute(
      path: eggChallengeRoute,
      builder: (context, state) {
        final fallback = context.tr(
          'routes.default_traveler_name',
          fallback: 'Traveler',
        );
        final name = _sanitizeDeepLinkName(
          state.uri.queryParameters['name'],
          fallback,
        );
        return EggChallengePage(userName: name);
      },
    ),
    GoRoute(
      path: hatchingRoute,
      builder: (context, state) {
        final fallback = context.tr(
          'routes.default_traveler_name',
          fallback: 'Traveler',
        );
        final name = _sanitizeDeepLinkName(
          state.uri.queryParameters['name'],
          fallback,
        );
        return HatchingPage(userName: name);
      },
    ),
    GoRoute(
      path: saveProgressRoute,
      builder: (context, state) => const SaveProgressPage(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainWrapper(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: homeRoute,
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: gamesRoute,
              builder: (context, state) => const GamesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: ranksRoute,
              builder: (context, state) =>
                  const LeaderboardScreen(showBackButton: false),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: profileRoute,
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRouter.allGamesRoute,
      parentNavigatorKey: AppRouter.rootNavigatorKey,
      pageBuilder: (context, state) => fadeTransitionPage(
        child: const GamesScreen(showBackButton: true),
        state: state,
      ),
    ),
    GoRoute(
      path: settingsRoute,
      pageBuilder: (context, state) =>
          fadeTransitionPage(child: const SettingsScreen(), state: state),
    ),
    GoRoute(
      path: aboutRoute,
      pageBuilder: (context, state) =>
          fadeTransitionPage(child: const AboutScreen(), state: state),
    ),
    GoRoute(
      path: vowlMascotRoute,
      pageBuilder: (context, state) =>
          fadeTransitionPage(child: const VowlMascotScreen(), state: state),
    ),
    GoRoute(
      path: libraryRoute,
      pageBuilder: (context, state) => fadeTransitionPage(
        child: const GamesScreen(
          showBackButton: true,
          initialCatalogMode: true,
        ),
        state: state,
      ),
    ),
    GoRoute(
      path: premiumRoute,
      pageBuilder: (context, state) =>
          fadeTransitionPage(child: const PremiumScreen(), state: state),
    ),
    GoRoute(
      path: streakRoute,
      pageBuilder: (context, state) =>
          fadeTransitionPage(child: const StreakScreen(), state: state),
    ),

    GoRoute(
      path: trophyRoomRoute,
      pageBuilder: (context, state) =>
          fadeTransitionPage(child: const TrophyRoomScreen(), state: state),
    ),
    GoRoute(
      path: AppRouter.progressDashboardRoute,
      pageBuilder: (context, state) => fadeTransitionPage(
        child: const ProgressDashboardScreen(),
        state: state,
      ),
    ),
    GoRoute(
      path: leaderboardRoute,
      parentNavigatorKey: AppRouter.rootNavigatorKey,
      pageBuilder: (context, state) {
        final isGlobal =
            state.uri.queryParameters['tab'] == 'global' ||
            state.extra == LeaderboardTimeframe.allTime;
        return fadeTransitionPage(
          child: LeaderboardScreen(
            initialTimeframe: isGlobal
                ? LeaderboardTimeframe.allTime
                : LeaderboardTimeframe.thisWeek,
            showBackButton: true,
          ),
          state: state,
        );
      },
    ),
    GoRoute(
      path: AppRouter.referralRoute,
      pageBuilder: (context, state) {
        final initialTab = (state.extra is int) ? (state.extra as int) : 0;
        final inviteCode = (state.extra is String)
            ? (state.extra as String)
            : null;
        return fadeTransitionPage(
          child: ReferralHubScreen(
            initialInviteCode: inviteCode,
            initialTab: initialTab,
          ),
          state: state,
        );
      },
    ),
    GoRoute(
      path: AppRouter.arenaRoute,
      parentNavigatorKey: AppRouter.rootNavigatorKey,
      pageBuilder: (context, state) {
        final session = state.extra as ArenaDuelSession?;
        if (session == null) {
          final authUser = context.read<AuthBloc>().state.user;
          if (authUser != null) {
            return fadeTransitionPage(
              child: ArenaMatchmakingScreen(user: authUser),
              state: state,
            );
          }
          return fadeTransitionPage(
            child: const LeaderboardScreen(),
            state: state,
          );
        }
        return fadeTransitionPage(
          child: ArenaDuelScreen(initialSession: session),
          state: state,
        );
      },
    ),
    GoRoute(
      path: AppRouter.arenaHistoryRoute,
      parentNavigatorKey: AppRouter.rootNavigatorKey,
      pageBuilder: (context, state) {
        final authUser = context.read<AuthBloc>().state.user;
        if (authUser == null) {
          return fadeTransitionPage(
            child: const LeaderboardScreen(),
            state: state,
          );
        }
        return fadeTransitionPage(
          child: ArenaMatchHistoryScreen(user: authUser),
          state: state,
        );
      },
    ),
    GoRoute(
      path: AppRouter.masteryDuelRoute,
      parentNavigatorKey: AppRouter.rootNavigatorKey,
      pageBuilder: (context, state) {
        final categoryId =
            state.uri.queryParameters['categoryId'] ?? 'vocabulary';
        return fadeTransitionPage(
          child: MasteryDuelHubPage(categoryId: categoryId),
          state: state,
        );
      },
    ),
    GoRoute(
      path: AppRouter.duelRoute,
      pageBuilder: (context, state) {
        final roomCode = state.pathParameters['roomCode'] ?? '';
        return fadeTransitionPage(
          child: ArenaDeepLinkResolverScreen(roomCode: roomCode),
          state: state,
        );
      },
    ),
    GoRoute(
      path: AppRouter.inviteRoute,
      pageBuilder: (context, state) {
        final code = state.pathParameters['code'];
        return fadeTransitionPage(
          child: ReferralHubScreen(initialInviteCode: code),
          state: state,
        );
      },
    ),
  ];
}
