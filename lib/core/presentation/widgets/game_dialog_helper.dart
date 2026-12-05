import 'dart:async';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/praise_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialogs.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/offline_play_gate_service.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/domain/usecases/purchase_hint.dart';
import 'package:vowl/core/presentation/widgets/victory_flight_overlay.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/features/auth/data/repositories/gamification_repository_impl.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/layout/game_briefing_scope.dart';
import 'package:vowl/core/presentation/widgets/game_briefing_layer.dart';
import 'package:vowl/core/presentation/widgets/voice_discovery_card.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/app_update_dialog.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/review_service.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  GameDialogHelper — Shared completion & game-over dialogs for ALL games.
//
//  Usage:
//    GameDialogHelper.showCompletion(context, xp: 5, coins: 10);
//    GameDialogHelper.showGameOver(context, onRestore: () => bloc.add(...));
// ═══════════════════════════════════════════════════════════════════════════

/// Utility providing standard dialogs for level completion, game over, and stage transitions.
class GameDialogHelper {
  GameDialogHelper._();

  // Lazy getters resolve from DI at call-time (not class-load time).
  // This keeps the helper fully testable via DI overrides and avoids
  // hidden initialisation-order dependencies.
  static SoundService get _sound => di.sl<SoundService>();
  static HapticService get _haptic => di.sl<HapticService>();
  static int _activeCompletionDialogs = 0;

  static Future<void> _schedulePostGamePrompts({
    required String? gameType,
    required int stars,
    required bool isSequenceCompletion,
  }) async {
    // 1. Voice discovery takes priority when eligible so two sheets never stack.
    if (VoiceDiscoveryService.shouldPromptForGameType(gameType)) {
      await VoiceDiscoveryCard.maybeScheduleAfterGame(gameType);
      return;
    }

    // 2. Organic Play Store in-app review after a positive level/sequence finish.
    if (gameType == null && !isSequenceCompletion) return;
    if (!di.sl.isRegistered<ReviewService>()) return;

    // Synchronously verify an active root navigator overlay exists before
    // scheduling any delayed future (keeps isolated widget tests timer-free).
    final initialOverlayCtx =
        AppRouter.rootNavigatorKey.currentState?.overlay?.context;
    if (initialOverlayCtx == null || !initialOverlayCtx.mounted) return;

    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final overlayCtx =
        AppRouter.rootNavigatorKey.currentState?.overlay?.context;
    if (overlayCtx == null || !overlayCtx.mounted) return;
    if (_activeCompletionDialogs > 0 || AppUpdateDialog.isShowing) return;

    // Do not interrupt mid-way through a multi-step QuestSequencePage;
    // wait until the full sequence completes and returns to Home.
    if (!isSequenceCompletion) {
      try {
        final currentPath =
            AppRouter.router.routerDelegate.currentConfiguration.uri.path;
        if (currentPath == AppRouter.questSequenceRoute) return;
      } catch (_) {}
    }

    final effectiveStars = isSequenceCompletion ? 3 : stars;
    await di.sl<ReviewService>().notifyQuestCompleted(stars: effectiveStars);
  }

  // ─── Level Complete ───────────────────────────────────────────────────

  /// Shows the level-completion dialog with optional "TRIPLE COINS" ad action.
  ///
  /// [enableDoubleUp] — when true, adds an ad button that triples coins.
  /// [popResult] — value passed to `Navigator.pop()` when the CTA is pressed.
  static void showCompletion(
    BuildContext context, {
    required int xp,
    required int coins,
    String? title,
    String? description,
    String? buttonText,
    Object? popResult = true,
    bool enableDoubleUp = false,
    int mistakesMade = 0,
    String? gameType,
    int? level,
    bool isSequenceCompletion = false,
  }) {
    if (!context.mounted) return;

    if (gameType != null && level != null) {
      try {
        context.read<AuthBloc>().add(
          AuthLevelCompletedOptimistic(
            gameType: gameType,
            level: level,
            xp: xp,
            coins: coins,
            stars: GamificationRepositoryImpl.lastEarnedStars.value,
          ),
        );
      } catch (_) {}
    }

    _sound.playLevelComplete();
    _haptic.success();

    final stars = GamificationRepositoryImpl.lastEarnedStars.value;
    final int effectiveMistakes = mistakesMade > 0
        ? mistakesMade
        : (stars > 0 ? (3 - stars).clamp(0, 3) : 0);

    if (effectiveMistakes == 0 &&
        stars == 3 &&
        di.sl.isRegistered<PraiseService>()) {
      Timer(const Duration(milliseconds: 1400), () {
        try {
          di.sl<PraiseService>().givePraise(context: PraiseContext.flawless);
        } catch (_) {}
      });
    } else if (stars > 0 && di.sl.isRegistered<PraiseService>()) {
      Timer(const Duration(milliseconds: 1400), () {
        try {
          di.sl<PraiseService>().givePraise(context: PraiseContext.standard);
        } catch (_) {}
      });
    }

    final authState = context.read<AuthBloc>().state;
    final userLevel = authState.user?.level ?? 1;
    final isPremium = authState.user?.isPremium ?? false;

    // ── Offline play quota tracking ──────────────────────────────────────
    // When a free user completes a level while offline, increment the gate
    // counter immediately. After [OfflinePlayGateService.maxOfflineLevels] completions,
    // the ConnectivityWrapper will block further gameplay until reconnection.
    // Premium users are unaffected: they have unlimited offline play with NO
    // internet requirement.
    if (!isPremium && di.sl.isRegistered<NetworkInfo>()) {
      try {
        final network = di.sl<NetworkInfo>();
        if (network.isCurrentlyOffline == true) {
          OfflinePlayGateService.instance.recordOfflineLevel(isPremium: false);
        } else {
          network.isConnected
              .then((connected) {
                if (!connected) {
                  OfflinePlayGateService.instance.recordOfflineLevel(
                    isPremium: false,
                  );
                }
              })
              .catchError((_) {
                // Network check failed — treat as offline to be safe
                OfflinePlayGateService.instance.recordOfflineLevel(
                  isPremium: false,
                );
              });
        }
      } catch (_) {}
    }

    // Premium VIPs automatically receive the 3x coins multiplier (30 coins) natively
    // inside the authoritative updateUserRewards Firestore transaction. No secondary
    // BLoC event is needed, eliminating race conditions and duplicate writes.

    final resolvedTitle =
        title ??
        context.tr('games.level_complete_caps', fallback: 'LEVEL COMPLETE!');
    final resolvedButtonText =
        buttonText ?? context.tr('common.ok', fallback: 'OK').toUpperCase();

    final int effectiveCoins = isPremium ? coins * 3 : coins;
    String coinDesc = context.tr(
      'games.reward_earned_title',
      args: ['$xp', '$effectiveCoins'],
      fallback: 'You earned $xp XP and $effectiveCoins Coins!',
    );
    if (isPremium && coins > 0) {
      coinDesc +=
          '\n${context.tr('games.vip_bonus_line', fallback: 'VIP Member Perk: 3x Coin Bonus Applied!')}';
    } else if (userLevel >= 100 && coins > 0) {
      coinDesc +=
          '\n${context.tr('games.mastery_bonus_line', fallback: 'XP Level 100 Mastery: 2x Coin Bonus Applied!')}';
    } else if (enableDoubleUp && coins > 0) {
      coinDesc +=
          '\n${context.tr('games.triple_coins_line', args: ['${coins * 3}'], fallback: 'Watch an ad to TRIPLE your COINS to ${coins * 3}!')}';
    }
    final desc = description ?? coinDesc;

    // ── Victory fly-over overlay ─────────────────────────────────────────
    // Hold a reference to safely remove the entry from inside the callback.
    OverlayEntry? overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (_) => VictoryFlightOverlay(
        level: userLevel,
        accessoryId: authState.user?.vowlEquippedAccessory,
        equippedAccessories: authState.user?.effectiveEquippedAccessories,
        onFinished: () {
          // Guard: entry may already be removed if context disposed mid-flight.
          if (overlayEntry?.mounted == true) {
            overlayEntry!.remove();
          }
        },
      ),
    );

    if (context.mounted) {
      Overlay.of(context).insert(overlayEntry);
    }

    Timer? coinTallyTimer;
    if (effectiveCoins > 0) {
      coinTallyTimer = Timer(const Duration(milliseconds: 450), () {
        try {
          // Keep tactile feedback synced with visual coin counter without
          // drowning out the hero level_completed victory fanfare.
          _haptic.selection();
        } catch (_) {}
      });
    }

    _activeCompletionDialogs++;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Stack(
        children: [
          ModernGameDialog(
            title: resolvedTitle,
            description: desc,
            buttonText: resolvedButtonText,
            starsListener: GamificationRepositoryImpl.lastEarnedStars,
            onSecondaryPressed: null,
            secondaryButtonText: null,
            onButtonPressed: () {
              Navigator.of(dialogCtx).pop();
              if (context.mounted) {
                context.read<AuthBloc>().add(const AuthRefreshUser());

                final adService = di.sl<AdService>();
                adService.recordLevelCompletion();

                adService.showInterstitialAd(
                  isPremium: isPremium,
                  onDismissed: () {
                    if (context.mounted) {
                      try {
                        if (GoRouter.of(context).canPop()) {
                          GoRouter.of(context).pop(popResult);
                        } else {
                          Navigator.of(context).pop(popResult);
                        }
                      } catch (_) {
                        Navigator.of(context).pop(popResult);
                      }
                    }
                    unawaited(
                      _schedulePostGamePrompts(
                        gameType: gameType,
                        stars: stars,
                        isSequenceCompletion: isSequenceCompletion,
                      ),
                    );
                  },
                );
              }
            },
            onAdAction: (enableDoubleUp && !isPremium)
                ? () {
                    final adService = di.sl<AdService>();
                    Navigator.of(dialogCtx).pop();
                    final isPrem =
                        context.read<AuthBloc>().state.user?.isPremium ?? false;

                    bool rewardEarned = false;
                    adService.showRewardedAd(
                      context: context,
                      isPremium: isPrem,
                      onUserEarnedReward: (_) {
                        rewardEarned = true;
                      },
                      onDismissed: () {
                        // They just watched a rewarded ad, so we definitely record the level
                        // but we DO NOT show an interstitial.
                        adService.recordLevelCompletion();

                        if (!context.mounted) return;
                        if (rewardEarned) {
                          context.read<EconomyBloc>().add(
                            EconomyTripleUpRewardsRequested(0, coins * 2),
                          );
                          showPremiumSnackBar(
                            context,
                            context.tr(
                              'games.coins_tripled',
                              fallback: 'COINS TRIPLED!',
                            ),
                            icon: Icons.auto_awesome_rounded,
                            color: AppColors.emerald500,
                          );
                        }
                        try {
                          if (GoRouter.of(context).canPop()) {
                            GoRouter.of(context).pop(popResult);
                          } else {
                            Navigator.of(context).pop(popResult);
                          }
                        } catch (_) {
                          Navigator.of(context).pop(popResult);
                        }
                        unawaited(
                          _schedulePostGamePrompts(
                            gameType: gameType,
                            stars: stars,
                            isSequenceCompletion: isSequenceCompletion,
                          ),
                        );
                      },
                    );
                  }
                : null,
            adButtonText: context.tr(
              'games.triple_coins_button',
              fallback: 'TRIPLE COINS',
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(child: GameConfetti(shouldPop: false)),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      _activeCompletionDialogs =
          (_activeCompletionDialogs - 1).clamp(0, 999);
      coinTallyTimer?.cancel();
    });
  }

  // ─── Game Over ────────────────────────────────────────────────────────

  /// Shows the game-over dialog with an optional rewarded-ad rescue button.
  ///
  /// [onRestore] — when provided, shows "WATCH AD TO CONTINUE". The callback
  ///   should dispatch a `RestoreLife` event to the feature's BLoC.
  static void showGameOver(
    BuildContext context, {
    String? title,
    String? description,
    String? buttonText,
    VoidCallback? onRestore,
    String? adButtonText,
  }) {
    if (!context.mounted) return;
    // Play dedicated gentle, non-punitive defeat sting with tactile warning cue.
    try {
      _sound.playGameOver();
    } catch (_) {}
    try {
      _haptic.warning();
    } catch (_) {}

    final resolvedTitle =
        title ?? context.tr('games.game_over_title', fallback: 'Game Over');
    final resolvedDescription =
        description ??
        context.tr(
          'games.game_over_desc',
          fallback: 'Out of hearts. Try again!',
        );
    final resolvedButtonText =
        buttonText ?? context.tr('games.give_up', fallback: 'GIVE UP');
    final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;

    final resolvedAdButtonText =
        adButtonText ??
        (isPremium
            ? context.tr('games.free_rescue', fallback: 'FREE RESCUE')
            : context.tr('games.watch_ad', fallback: 'WATCH AD'));

    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        // PRODUCTION DEFENSE: Prevents double-tap routing bugs where users spam-click
        // the button, causing Flutter to pop multiple screens and black-screen the app.
        bool isActionTaken = false;

        return ModernGameDialog(
          title: resolvedTitle,
          description: resolvedDescription,
          buttonText: resolvedButtonText,
          isSuccess: false,
          isRescueLife: onRestore != null,
          onSecondaryPressed: null,
          secondaryButtonText: null,
          onButtonPressed: () {
            if (isActionTaken) return;
            isActionTaken = true;
            // Pass true to signal the user wants to give up
            Navigator.of(dialogCtx).pop(true);
          },
          onAdAction: onRestore != null
              ? () {
                  if (isActionTaken) return;
                  isActionTaken = true;

                  final isPremium =
                      context.read<AuthBloc>().state.user?.isPremium ?? false;
                  if (isPremium) {
                    onRestore();
                    Navigator.of(dialogCtx).pop(false);
                    return;
                  }

                  final adService = di.sl<AdService>();
                  bool rewardEarned = false;
                  adService.showRewardedAd(
                    context: context,
                    isPremium: false,
                    onUserEarnedReward: (_) {
                      rewardEarned = true;
                    },
                    onDismissed: () {
                      if (rewardEarned) {
                        onRestore();
                        if (dialogCtx.mounted) {
                          Navigator.of(dialogCtx).pop(false);
                        }
                      } else {
                        // User closed the ad early without getting the reward.
                        // Reset the lock so they can click Give Up or try the ad again.
                        isActionTaken = false;
                      }
                    },
                  );
                }
              : null,
          adButtonText: onRestore != null ? resolvedAdButtonText : null,
        );
      },
    ).then((gaveUp) {
      if (!context.mounted) return;

      // If the user tapped "Give Up" (true) OR pressed the system Back button (null),
      // we cleanly exit the game screen.
      if (gaveUp == true || gaveUp == null) {
        Navigator.of(context).maybePop();
      }
    });
  }

  // ─── Exit Confirmation ────────────────────────────────────────────────

  /// Confirms before abandoning a game session.
  static void showExitConfirmation(
    BuildContext context, {
    required VoidCallback onQuit,
    String? title,
    String? description,
    String? continueButtonText,
    String? exitButtonText,
  }) {
    final resolvedTitle =
        title ?? context.tr('games.quit_game_title', fallback: 'QUIT GAME?');
    final resolvedDescription =
        description ??
        context.tr(
          'games.quit_game_desc',
          fallback:
              'Your current progress for this level will be lost. Are you sure?',
        );
    final resolvedContinue =
        continueButtonText ??
        context.tr('games.keep_playing', fallback: 'KEEP PLAYING');
    final resolvedExit =
        exitButtonText ??
        context.tr('common.exit', fallback: 'EXIT').toUpperCase();

    _activeCompletionDialogs++;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => ModernGameDialog(
        title: resolvedTitle,
        description: resolvedDescription,
        buttonText: resolvedContinue,
        isSuccess: true,
        onButtonPressed: () => Navigator.of(dialogCtx).pop(),
        isExitConfirmation: true,
        adButtonText: resolvedExit,
        onAdAction: () {
          Navigator.of(dialogCtx).pop();
          onQuit();
        },
      ),
    );
  }

  // ─── Delete Confirmation ──────────────────────────────────────────────

  /// Confirms before deleting a resource (e.g. offline translation language pack).
  static Future<bool?> showDeleteConfirmation(
    BuildContext context, {
    required String title,
    required String description,
    String? confirmText,
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return SettingsDialogs.showDeleteConfirmation(
      context,
      title: title,
      description: description,
      confirmLabel: confirmText,
      cancelLabel: cancelText,
      onConfirm: onConfirm,
    );
  }

  // ─── Hint dialog ──────────────────────────────────────────────────────

  /// Shows a hint card with the provided [hint] string.
  static void showHintDialog(
    BuildContext context, {
    required String hint,
    String? title,
  }) {
    final resolvedTitle =
        title ?? context.tr('games.hint', fallback: 'Hint').toUpperCase();

    _activeCompletionDialogs++;
    showDialog(
      context: context,
      builder: (dialogCtx) => ModernGameDialog(
        title: resolvedTitle,
        description: hint,
        buttonText: context.tr('games.got_it', fallback: 'GOT IT'),
        onButtonPressed: () => Navigator.of(dialogCtx).pop(),
      ),
    );
  }

  // ─── Mission Briefing ─────────────────────────────────────────────────

  /// Shows the mission briefing overlay for the given game level.
  /// If inside [GameBriefingScope], activates the integrated overlay layer;
  /// otherwise opens the briefing in a modal dialog.
  static void showMissionBriefing(
    BuildContext context, {
    required GameSubtype gameType,
    required int level,
    dynamic theme,
  }) {
    final scopeCallback = GameBriefingScope.of(context);
    if (scopeCallback != null) {
      scopeCallback();
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedTheme =
        theme ??
        LevelThemeHelper.getTheme(gameType.name, isDark: isDark, level: level);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Mission Briefing',
      pageBuilder: (dialogCtx, anim1, anim2) {
        return GameBriefingLayer(
          gameType: gameType,
          level: level,
          theme: resolvedTheme,
          onStart: () => Navigator.of(dialogCtx).pop(),
        );
      },
    );
  }

  // ─── Premium SnackBar ─────────────────────────────────────────────────

  /// Displays a floating app-wide snack bar notification.
  static void showPremiumSnackBar(
    BuildContext context,
    String message, {
    IconData icon = Icons.info_outline_rounded,
    Color? color,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!context.mounted) return;
    // BUG FIX: `icon`, `color`, and `duration` were accepted by this
    // method's signature but never forwarded to CustomSnackBar.show(),
    // which always received a hardcoded `type: CustomSnackBarType.info`
    // regardless of what the caller passed. Every call site in this file
    // requesting a warning/success-styled toast (e.g. "ad not ready" with
    // an orange hourglass icon, or "coins tripled" with a green sparkle
    // icon) was silently rendered as a generic blue "info" toast instead,
    // losing the caller's intended severity signal. CustomSnackBar's
    // public API themes by a fixed 4-value `type` enum rather than an
    // arbitrary icon/color pair, so this infers the closest matching type
    // from the requested `color` instead of changing this method's own
    // signature, which would be a breaking change for call sites outside
    // this file.
    CustomSnackBar.show(
      context: context,
      message: message,
      type: _inferSnackBarType(color),
      duration: duration,
    );
  }

  /// Maps a caller-provided accent [color] to the closest matching
  /// [CustomSnackBarType]. Falls back to [CustomSnackBarType.info] for
  /// `null` or any color that doesn't match one of the four semantic
  /// accent colors defined in `custom_snack_bar.dart`.
  static CustomSnackBarType _inferSnackBarType(Color? color) {
    if (color == null) return CustomSnackBarType.info;
    if (color == AppColors.emerald500 || color == Colors.green) {
      return CustomSnackBarType.success;
    }
    if (color == AppColors.red500 || color == Colors.red) {
      return CustomSnackBarType.error;
    }
    if (color == Colors.orange || color == AppColors.amber500) {
      return CustomSnackBarType.warning;
    }
    return CustomSnackBarType.info;
  }

  // ─── Hint Ad Dialog ───────────────────────────────────────────────────

  /// Prompts the user to watch an ad to earn a free hint.
  static void showHintAdDialog(
    BuildContext context, {
    VoidCallback? onHintEarned,
    bool persistToAccount = true,
  }) {
    _activeCompletionDialogs++;
    showDialog(
      context: context,
      builder: (dialogCtx) => ModernGameDialog(
        title: context.tr('games.hint_needed_title', fallback: 'NEED A HINT?'),
        description: context.tr(
          'games.hint_needed_desc',
          fallback:
              'You have no hints left. Watch a short video to unlock a hint for this question.',
        ),
        buttonText: context
            .tr('notification_card.not_now', fallback: 'Not Now')
            .toUpperCase(),
        onButtonPressed: () => Navigator.of(dialogCtx).pop(),
        onAdAction: () {
          final isPremium =
              context.read<AuthBloc>().state.user?.isPremium ?? false;
          final adService = di.sl<AdService>();

          Navigator.of(dialogCtx).pop();
          bool rewardEarned = false;
          adService.showHintRewardedAd(
            context: context,
            isPremium: isPremium,
            onHintEarned: () {
              rewardEarned = true;
            },
            onDismissed: () async {
              if (!rewardEarned) return;
              if (!context.mounted) return;
              if (persistToAccount) {
                try {
                  await di.sl<PurchaseHint>()(
                    const PurchaseHintParams(cost: 0, hintAmount: 1),
                  );
                  if (context.mounted) {
                    context.read<AuthBloc>().add(const AuthRefreshUser());
                  }
                } catch (e) {
                  debugPrint(
                    'GameDialogHelper: Failed to credit rewarded hint: $e',
                  );
                }
              }
              if (onHintEarned != null) {
                onHintEarned();
              } else if (context.mounted) {
                showPremiumSnackBar(
                  context,
                  context.tr(
                    'games.hint_reward_earned',
                    fallback: '1 hint added to your inventory.',
                  ),
                  icon: Icons.lightbulb_rounded,
                  color: AppColors.amber500,
                );
              }
            },
          );
        },
        adButtonText: context.tr(
          'games.watch_ad_for_hint_button',
          fallback: (context.read<AuthBloc>().state.user?.isPremium ?? false)
              ? 'Get Free Hint'
              : 'Watch Video',
        ),
        isRescueLife: true,
        customIcon: Icon(
          Icons.lightbulb_rounded,
          color: AppColors.amber500,
          size: 48.r,
        ),
      ),
    );
  }

  // ─── Honesty nudge ────────────────────────────────────────────────────

  static void showHonestyNudge(BuildContext context) {
    if (!context.mounted) return;
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'games.honesty_is_mastery',
        fallback: 'HONESTY IS MASTERY',
      ),
      type: CustomSnackBarType.warning,
    );
  }
}
