import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_deep_link_body_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_matching_loader.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean Swiss Bento deep-link landing screen (`/duel/:roomCode`) with auth,
/// offline, 30-coin refuel, and retry recovery states.
class ArenaDeepLinkResolverScreen extends StatefulWidget {
  final String roomCode;

  const ArenaDeepLinkResolverScreen({super.key, required this.roomCode});

  @override
  State<ArenaDeepLinkResolverScreen> createState() =>
      _ArenaDeepLinkResolverScreenState();
}

class _ArenaDeepLinkResolverScreenState
    extends State<ArenaDeepLinkResolverScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  bool _isCoinRefuelNeeded = false;
  bool _isAuthNeeded = false;
  bool _isRefuelBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveAndJoin());
  }

  @override
  void didUpdateWidget(covariant ArenaDeepLinkResolverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomCode != widget.roomCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _resolveAndJoin();
      });
    }
  }

  Future<void> _resolveAndJoin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isCoinRefuelNeeded = false;
      _isAuthNeeded = false;
    });

    final authState = context.read<AuthBloc>().state;
    final user = authState.user;

    if (authState.status != AuthStatus.authenticated || user == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isAuthNeeded = true;
          _errorMessage =
              'Please sign in or create an account to accept this 1v1 duel.';
        });
      }
      return;
    }

    if (di.sl.isRegistered<NetworkInfo>()) {
      final isOnline = await di.sl<NetworkInfo>().hasRealConnection;
      if (!isOnline && mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'An active internet connection is required to join an Arena Duel.';
        });
        return;
      }
    }

    if (user.coins < 30) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isCoinRefuelNeeded = true;
        });
      }
      return;
    }

    try {
      final session = await di.sl<ArenaRepository>().joinRoom(
        roomCode: widget.roomCode.trim().toUpperCase(),
        currentUser: user,
      );
      if (mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushReplacement(ArenaDuelScreen.route(session: session));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  Future<void> _watchAdForRefuel() async {
    if (_isRefuelBusy) return;
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    _isRefuelBusy = true;
    try {
      if (user.isPremium) {
        await _creditDeepLinkRefuel(
          title: 'VIP Arena Refuel',
          successMessage: '+30 VIP coins added! Joining match...',
        );
        return;
      }

      if (!di.sl.isRegistered<AdService>()) return;
      final completer = Completer<void>();
      var rewardEarned = false;

      try {
        await di.sl<AdService>().showRewardedAd(
          context: context,
          isPremium: user.isPremium,
          onUserEarnedReward: (_) => rewardEarned = true,
          onDismissed: () async {
            if (rewardEarned) {
              await _creditDeepLinkRefuel(
                title: 'Arena Duel Refuel',
                successMessage: '+30 Coins added! Entering the duel...',
              );
            }
            if (!completer.isCompleted) completer.complete();
          },
        );
      } catch (e) {
        debugPrint('[ArenaDeepLinkResolverScreen] Rewarded ad error: $e');
        if (!completer.isCompleted) completer.complete();
      }
      await completer.future;
    } finally {
      _isRefuelBusy = false;
    }
  }

  Future<void> _creditDeepLinkRefuel({
    required String title,
    required String successMessage,
  }) async {
    try {
      if (di.sl.isRegistered<UpdateUserCoins>()) {
        final res = await di.sl<UpdateUserCoins>()(
          UpdateUserCoinsParams(
            amountChange: 30,
            title: title,
            isEarned: true,
          ),
        );
        if (res.isLeft()) {
          if (mounted) {
            CustomSnackBar.show(
              context: context,
              message: 'Could not add coins. Please try again.',
              type: CustomSnackBarType.error,
            );
          }
          return;
        }
      }
      if (!mounted) return;
      try {
        final authBloc = context.read<AuthBloc>();
        authBloc.add(AuthCoinsAwardedOptimistic(amount: 30, titleKey: title));
        authBloc.add(const AuthRefreshUser());
      } catch (_) {}
      CustomSnackBar.show(
        context: context,
        message: successMessage,
        type: CustomSnackBarType.success,
      );
      _resolveAndJoin();
    } catch (e) {
      debugPrint('[ArenaDeepLinkResolverScreen] Refuel error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveUser = context.watch<AuthBloc>().state.user;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: ArenaMatchingLoader(
            roomCode: widget.roomCode.toUpperCase(),
            customMessage: 'Connecting to 1v1 duel room...',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ArenaDeepLinkBodyCard(
              roomCode: widget.roomCode,
              userCoins: liveUser?.coins ?? 0,
              isPremium: liveUser?.isPremium ?? false,
              isCoinRefuelNeeded: _isCoinRefuelNeeded,
              isAuthNeeded: _isAuthNeeded,
              errorMessage: _errorMessage,
              onWatchAd: _watchAdForRefuel,
              onGoHome: () => context.go(AppRouter.homeRoute),
              onSignIn: () => context.go(AppRouter.loginRoute),
              onRetry: _resolveAndJoin,
            ),
          ),
        ),
      ),
    );
  }
}
