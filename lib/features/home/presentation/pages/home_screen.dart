import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/discovery_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_permission_helper.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/home/presentation/utils/home_rank_snapshot.dart';
import 'package:vowl/features/home/presentation/utils/home_screen_services.dart';
import 'package:vowl/features/home/presentation/widgets/home_coin_fly_overlay.dart';
import 'package:vowl/features/home/presentation/widgets/home_dashboard_scroll_view.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';

/// Primary home dashboard screen presenting daily activities, streak stats, and arenas.
class HomeScreen extends StatefulWidget {
  /// Creates a [HomeScreen].
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ValueNotifier<HomeRankSnapshot> _rankSnapshot = ValueNotifier(
    const HomeRankSnapshot.loading(),
  );
  final ValueNotifier<bool> _isOffline = ValueNotifier(false);
  final ValueNotifier<String?> _streakProtectionMessage = ValueNotifier(null);

  final GlobalKey _coinsHudKey = GlobalKey();
  Timer? _midnightTimer;
  AppLifecycleListener? _lifecycleListener;
  StreamSubscription<AppNetworkStatus>? _networkSub;
  String _lastActiveDateKey = _formatLocalDateKey(DateTime.now());
  String? _lastPrewarmedBuddySignature;
  String? _lastUserId;
  int? _lastLevelsCompleted;
  List<UserEntity>? _cachedLeaderboardUsers;
  bool _isFetchingRank = false;

  static String _formatLocalDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: _handleDayRolloverCheck,
      onShow: _handleDayRolloverCheck,
    );
    _initNetworkMonitor();
    _scheduleMidnightRollover();
    // Initial check for reward availability, rank sync & buddy pre-warm
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authState = context.read<AuthBloc>().state;
      if (authState.status == AuthStatus.authenticated && authState.user != null) {
        final u = authState.user!;
        _lastUserId = u.id;
        _lastLevelsCompleted = u.totalLevelsCompleted;
        _fetchGlobalRank();
        context.read<EconomyBloc>().add(const EconomyCheckDailyRewardRequested());
        OnboardingService.evaluateUserProgress(u.totalLevelsCompleted);
        _prewarmBuddyEmotions(u);
        unawaited(NotificationPermissionHelper.maybePromptOnHome(context, u));
      }
    });
  }

  void _initNetworkMonitor() {
    if (!di.sl.isRegistered<NetworkInfo>()) return;
    final networkInfo = di.sl<NetworkInfo>();
    _isOffline.value = networkInfo.isCurrentlyOffline;
    _networkSub = networkInfo.onStatusChange.listen((status) {
      if (!mounted) return;
      final offlineNow =
          status == AppNetworkStatus.offline && networkInfo.isCurrentlyOffline;
      final wasOffline = _isOffline.value;
      _isOffline.value = offlineNow;
      if (wasOffline && !offlineNow) {
        _fetchGlobalRank();
        context.read<EconomyBloc>().add(
          const EconomyCheckDailyRewardRequested(),
        );
      }
    });
  }

  void _handleDayRolloverCheck() {
    if (!mounted) return;
    final currentDateKey = _formatLocalDateKey(DateTime.now());
    if (currentDateKey == _lastActiveDateKey) return;
    _lastActiveDateKey = currentDateKey;

    DiscoveryHelper.clearTrackCache();
    if (di.sl.isRegistered<DailyWordsService>()) {
      di.sl<DailyWordsService>().init().catchError((_) {});
    }
    context.read<AuthBloc>().add(const AuthReloadUser());
    context.read<EconomyBloc>().add(
      const EconomyCheckDailyRewardRequested(),
    );
    _fetchGlobalRank();
    _scheduleMidnightRollover();
  }

  void _scheduleMidnightRollover() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(delay, () {
      if (mounted) _handleDayRolloverCheck();
    });
  }

  void _prewarmBuddyEmotions(UserEntity user) {
    _lastPrewarmedBuddySignature = HomeScreenServices.prewarmBuddyEmotions(user, _lastPrewarmedBuddySignature);
  }

  Future<void> _fetchGlobalRank() async {
    if (_isFetchingRank) return;
    _isFetchingRank = true;
    try {
      await HomeScreenServices.fetchGlobalRank(
        context: context,
        isMounted: () => mounted,
        rankSnapshot: _rankSnapshot,
        onUsersCached: (users) => _cachedLeaderboardUsers = users,
      );
    } finally {
      _isFetchingRank = false;
    }
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _networkSub?.cancel();
    _lifecycleListener?.dispose();
    _rankSnapshot.dispose();
    _isOffline.dispose();
    _streakProtectionMessage.dispose();
    super.dispose();
  }

  void _showCoinsClaimedSnackBar(int coins) {
    if (!mounted) return;
    CustomSnackBar.show(
      context: context,
      message: context.tr('home.chest_coins_claimed_snackbar', fallback: 'Awesome! You received +{0} coins!', args: [coins.toString()]),
      type: CustomSnackBarType.success,
    );
  }

  void _spawnCoins({required Offset originOffset, required int coins}) {
    HomeCoinFlyOverlay.launch(context, originOffset: originOffset, targetKey: _coinsHudKey, coins: coins);
    _showCoinsClaimedSnackBar(coins);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: MultiBlocListener(
        listeners: [
          BlocListener<AuthBloc, AuthState>(
            listenWhen: (previous, current) =>
                previous.status != current.status ||
                previous.user != current.user,
            listener: (context, state) {
              if (state.status == AuthStatus.authenticated) {
                if (state.user != null) {
                  final u = state.user!;
                  final switchedUser = _lastUserId != null && _lastUserId != u.id;
                  final firstUserLoad = _lastUserId == null;
                  final levelsChanged = _lastLevelsCompleted != u.totalLevelsCompleted;
                  _lastUserId = u.id;
                  _lastLevelsCompleted = u.totalLevelsCompleted;
                  if (switchedUser) {
                    _streakProtectionMessage.value = null;
                    _lastPrewarmedBuddySignature = null;
                  }
                  if (firstUserLoad || switchedUser || levelsChanged) {
                    OnboardingService.evaluateUserProgress(u.totalLevelsCompleted);
                    unawaited(NotificationPermissionHelper.maybePromptOnHome(context, u));
                  }
                  _prewarmBuddyEmotions(u);
                  if (_cachedLeaderboardUsers != null && !switchedUser) {
                    _rankSnapshot.value = HomeScreenServices.computeRankSnapshotFromUsers(
                      rawUsers: _cachedLeaderboardUsers!,
                      currentUser: u,
                    );
                  } else if (_cachedLeaderboardUsers == null || switchedUser) {
                    _cachedLeaderboardUsers = null;
                    _rankSnapshot.value = const HomeRankSnapshot.loading();
                    _fetchGlobalRank();
                  }
                  if (firstUserLoad || switchedUser) {
                    context.read<EconomyBloc>().add(const EconomyCheckDailyRewardRequested());
                  }
                }
              } else if (state.status == AuthStatus.unauthenticated) {
                context.read<EconomyBloc>().add(const EconomyResetRequested());
                context.read<ProgressionBloc>().add(const ProgressionResetRequested());
                _lastUserId = null;
                _lastLevelsCompleted = null;
                _rankSnapshot.value = const HomeRankSnapshot.idle();
                _cachedLeaderboardUsers = null;
                _streakProtectionMessage.value = null;
                _lastPrewarmedBuddySignature = null;
              }
            },
          ),
          BlocListener<ProgressionBloc, ProgressionState>(
            listenWhen: (previous, current) =>
                previous.message != current.message &&
                current.message != null,
            listener: (context, state) {
              final msg = state.message;
              if (msg == 'progression.streak_lost_reset' ||
                  msg == 'progression.streak_shield_activated' ||
                  msg == 'progression.elite_shield_protected') {
                _streakProtectionMessage.value = msg;
                if (di.sl.isRegistered<HapticService>()) {
                  di.sl<HapticService>().light();
                }
              }
            },
          ),
        ],
        // BlocBuilder with buildWhen prevents unrelated AuthState changes
        // from forcing a full rebuild of the heavy widget tree below.
        child: BlocBuilder<AuthBloc, AuthState>(
          buildWhen: (previous, current) =>
              previous.user != current.user ||
              (previous.user == null &&
                  (previous.message != current.message ||
                      previous.status != current.status)),
          builder: (context, state) {
            if (state.user == null &&
                (state.message != null ||
                    state.status == AuthStatus.unauthenticated)) {
              return HomeLoadErrorView(
                message: state.message,
                isUnauthenticated:
                    state.status == AuthStatus.unauthenticated &&
                    state.message == null,
                onRetry: () {
                  context.read<AuthBloc>().add(const AuthReloadUser());
                  context.read<EconomyBloc>().add(
                    const EconomyCheckDailyRewardRequested(),
                  );
                  _fetchGlobalRank();
                },
              );
            }

            final user = state.user;
            if (user == null) return const HomeShimmerLoading();

            return ColoredBox(
              color: bgColor,
              child: HomeDashboardScrollView(
                user: user,
                coinsHudKey: _coinsHudKey,
                isOffline: _isOffline,
                streakProtectionMessage: _streakProtectionMessage,
                rankSnapshot: _rankSnapshot,
                onRetryRank: _fetchGlobalRank,
                onRefresh: () => HomeScreenServices.refreshDashboard(
                  context: context,
                  fetchGlobalRank: _fetchGlobalRank,
                ),
                onSpawnCoins: _spawnCoins,
              ),
            );
          },
        ),
      ),
    );
  }
}
