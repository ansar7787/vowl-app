import 'dart:async';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/helpers/hatching_helper.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_skip_sheet.dart';
import 'package:vowl/features/onboarding/presentation/widgets/hatching_reveal_card.dart';
import 'package:vowl/features/onboarding/presentation/widgets/hatching_widgets.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';

/// Clean-White Swiss Bento `/hatching` reveal & buddy onboarding screen.
class HatchingPage extends StatefulWidget {
  final String userName;

  const HatchingPage({super.key, required this.userName});

  @override
  State<HatchingPage> createState() => _HatchingPageState();
}

class _HatchingPageState extends State<HatchingPage> {
  final ValueNotifier<bool> _isHatched = ValueNotifier<bool>(false);
  final ConfettiController _confettiController = ConfettiController(duration: const Duration(seconds: 2));
  Timer? _midTickTimer;
  Timer? _peakTimer;
  Timer? _revealTimer;
  Timer? _ttsTimer;

  late SkillTier _skillTier;
  late String _matchedMascotId;
  late int _starterCoins;
  String? _buddyNickname;
  bool _isHatching = false;
  bool _isSpeaking = false;

  String get _effectiveUserName {
    final cached = PreAuthOnboardingCache.userNicknameCached;
    if (cached != null && cached.isNotEmpty) return cached;
    final trimmed = widget.userName.trim();
    if (trimmed.isNotEmpty && trimmed.toLowerCase() != 'traveler' && trimmed.toLowerCase() != 'learner') {
      return trimmed;
    }
    return context.tr('routes.default_traveler_name', fallback: 'friend');
  }

  String get _effectiveBuddyName {
    final custom = _buddyNickname?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return VowlAssets.getMascotName(_matchedMascotId, context: context);
  }

  @override
  void initState() {
    super.initState();
    _skillTier = PreAuthOnboardingCache.skillTierCached ?? SkillTier.beginner;
    _matchedMascotId = VowlAssets.resolveMascotKey(
      PreAuthOnboardingCache.matchedMascotIdCached ?? _skillTier.matchedMascotId,
    );
    _starterCoins = PreAuthOnboardingCache.starterCoinsCached > 0
        ? PreAuthOnboardingCache.starterCoinsCached
        : _skillTier.starterCoins;
    _buddyNickname = PreAuthOnboardingCache.buddyNicknameCached;

    unawaited(HatchingHelper.preWarmTts());
    HatchingHelper.triggerSound((s) => s.precacheEggSounds());
    BuddyAvatar.precache(_matchedMascotId, emotion: 'happy').catchError((_) {});
  }

  @override
  void dispose() {
    _midTickTimer?.cancel();
    _peakTimer?.cancel();
    _revealTimer?.cancel();
    _ttsTimer?.cancel();
    _confettiController.dispose();
    _isHatched.dispose();
    try {
      if (sl.isRegistered<TtsService>()) sl<TtsService>().stop();
    } catch (_) {}
    super.dispose();
  }

  void _triggerHaptic(void Function(HapticService h) call) {
    try {
      if (sl.isRegistered<HapticService>()) call(sl<HapticService>());
    } catch (_) {}
  }

  void _onTapEgg() {
    if (_isHatched.value || _isHatching) return;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    if (reduceMotion) {
      HatchingHelper.triggerSound((s) => s.playEggHatchBurst());
      _triggerHaptic((h) => h.success());
      _completeReveal(instant: true);
      return;
    }

    setState(() => _isHatching = true);
    HatchingHelper.triggerSound((s) => s.playEggHatchBuildup());
    _triggerHaptic((h) => h.selection());

    _midTickTimer?.cancel();
    _midTickTimer = Timer(const Duration(milliseconds: 520), () {
      if (mounted && _isHatching) _triggerHaptic((h) => h.rhythmicTick());
    });

    _peakTimer?.cancel();
    _peakTimer = Timer(const Duration(milliseconds: 960), () {
      if (mounted && _isHatching) _triggerHaptic((h) => h.heavy());
    });

    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      HatchingHelper.triggerSound((s) => s.playEggHatchBurst());
      _triggerHaptic((h) => h.success());
      _completeReveal(instant: false);
    });
  }

  void _completeReveal({required bool instant}) {
    _isHatching = false;
    _isHatched.value = true;
    if (!instant) _confettiController.play();
    PreAuthOnboardingCache.markHatchingCompleted();
    _ttsTimer?.cancel();
    if (instant) {
      unawaited(_speakIntro());
    } else {
      _ttsTimer = Timer(const Duration(milliseconds: 520), () {
        if (mounted) unawaited(_speakIntro());
      });
    }
  }

  String _introText(BuildContext context) => HatchingHelper.buildIntroMessage(
    context,
    skillTier: _skillTier,
    userName: _effectiveUserName,
    buddyName: _effectiveBuddyName,
  );

  Future<void> _speakIntro() {
    final intro = _introText(context);
    return HatchingHelper.speakIntro(
      context: context,
      intro: intro,
      onStart: () => mounted ? setState(() => _isSpeaking = true) : null,
      onEnd: () => mounted ? setState(() => _isSpeaking = false) : null,
    );
  }

  Future<void> _openRenameBuddyDialog() async {
    final result = await BuddyRenameDialog.show(context, mascotId: _matchedMascotId, currentNickname: _buddyNickname);
    if (result == null || !mounted) return;
    final custom = result.customNickname;
    await PreAuthOnboardingCache.saveBuddyNickname(custom);
    if (mounted && HatchingHelper.isAuthenticated(context)) {
      UserPreferencesSync.syncBuddyNickname(custom, mascotId: _matchedMascotId);
    }
    if (mounted) setState(() => _buddyNickname = custom);
  }

  Future<void> _openAdjustLevelSheet() async {
    final picked = await EggChallengeSkipSheet.show(
      context,
      title: context.tr('hatching.adjust_focus_title', fallback: 'Choose Day-1 Focus'),
      subtitle: context.tr(
        'hatching.adjust_level_subtitle_v2',
        fallback: 'Sets your first Home quest — keeps {0} & coins.',
        args: [_effectiveBuddyName],
      ),
      selectedTier: _skillTier,
      showMascotPreviews: false,
    );
    if (picked == null || !mounted) return;
    final fromTier = PlacementEngine.fromManualTier(picked);
    final keptCoins = _starterCoins > 0 ? _starterCoins : fromTier.starterCoins;
    final updated = PlacementResult(tier: picked, score: fromTier.score, matchedMascotId: _matchedMascotId, starterCoins: keptCoins, wasSkipped: true);
    await PreAuthOnboardingCache.savePlacementResult(updated);
    if (mounted) setState(() { _skillTier = picked; _starterCoins = keptCoins; });
  }

  Future<void> _onTapContinue() async {
    try {
      if (sl.isRegistered<TtsService>()) sl<TtsService>().stop();
    } catch (_) {}
    final isAuthed = HatchingHelper.isAuthenticated(context);
    await HatchingHelper.completeAndSync(
      isAuthenticated: isAuthed,
      skillTier: _skillTier,
      buddyNickname: _buddyNickname,
      matchedMascotId: _matchedMascotId,
      starterCoins: _starterCoins,
    );
    if (!mounted) return;
    context.go(isAuthed ? AppRouter.homeRoute : AppRouter.saveProgressRoute);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final isAuthed = HatchingHelper.isAuthenticated(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: const PreHomeStepHeader(currentStep: 3),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _isHatched,
                        builder: (context, hatched, _) {
                          final ctaLabel = hatched
                              ? (isAuthed
                                    ? context.tr('hatching.enter_world', fallback: 'Start Learning!')
                                    : context.tr('onboarding.continue', fallback: 'Continue'))
                              : context.tr('hatching.hatch_now_cta', fallback: 'Hatch Buddy');
                          final note = hatched
                              ? context.tr(
                                  'hatching.switch_buddies_short',
                                  fallback: 'Switch starter buddies anytime',
                                )
                              : null;

                          return HatchingBalancedStage(
                            reduceMotion: reduceMotion,
                            hatched: hatched,
                            buttonLabel: ctaLabel,
                            footerNote: note,
                            onAction: hatched ? _onTapContinue : _onTapEgg,
                            heroChild: hatched
                                ? HatchingRevealCard(
                                    skillTier: _skillTier,
                                    mascotId: _matchedMascotId,
                                    buddyName: _effectiveBuddyName,
                                    starterCoins: _starterCoins,
                                    introMessage: _introText(context),
                                    isSpeaking: _isSpeaking,
                                    onAdjustLevel: _openAdjustLevelSheet,
                                    onRenameBuddy: _openRenameBuddyDialog,
                                    onReplayVoice: _speakIntro,
                                  )
                                : HatchingLockedEggCard(isHatching: _isHatching, onTapEgg: _onTapEgg),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  numberOfParticles: 14,
                  colors: const [AppColors.indigo500, AppColors.amber400, AppColors.emerald500, AppColors.teal500],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
