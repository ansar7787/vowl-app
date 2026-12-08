import 'dart:async';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_loader.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/progressive_egg_widget.dart';

/// Playable 3-round arcade prologue ("Wake Up Your Egg") that detects the
/// user's English level (`Beginner` / `Intermediate` / `Advanced`) while
/// progressively cracking their Vowl egg (`33%` -> `66%` -> `100%`).
class EggChallengePage extends StatefulWidget {
  /// Optional display name forwarded to [HatchingPage].
  final String userName;

  /// Optional override bundle for deterministic widget tests.
  final EggChallengeBundle? initialBundle;

  const EggChallengePage({
    super.key,
    this.userName = 'Traveler',
    this.initialBundle,
  });

  @override
  State<EggChallengePage> createState() => _EggChallengePageState();
}

class _EggChallengePageState extends State<EggChallengePage> {
  late EggChallengeBundle _bundle;
  SharedPreferences? _prefs;
  final math.Random _rng = math.Random();
  bool _isLoaded = false;

  /// Active round index (`0`: Echo Bubbles, `1`: Glitch Zap, `2`: Rune Lock).
  int _roundIndex = 0;
  int _crackStage = 0;

  // Adaptive branch keys resolved dynamically from Round 1 & 2 performance.
  String _glitchBranch = 'guided';
  String _runeBranch = 'beginner';

  // Active selected question & shuffled choices for each round.
  late EchoBubblesRound _activeEchoRound;
  late List<BubbleChoice> _shuffledBubbles;
  late GlitchZapRound _activeGlitchRound;
  late List<OrbReplacement> _shuffledOrbs;
  late RuneLockRound _activeRuneRound;

  // Per-round telemetry
  final Stopwatch _roundWatch = Stopwatch();
  int _roundMistakes = 0;
  bool _roundHintUsed = false;
  final List<RoundPerformance> _performances = [];

  // UI feedback state
  String? _nudgeMessage;
  bool _eggReactionShake = false;
  bool _isTransitioning = false;
  bool _isMutedMode = false;
  bool _showAudioCaption = false;
  bool _isSpeaking = false;

  // Round 1 (Echo Bubbles) state
  final Set<String> _poppedBubbleIds = {};
  String? _wrongBubbleId;

  // Round 2 (Glitch Zap) state
  bool _glitchZapped = false;
  String? _snappedOrbWord;

  // Round 3 (Rune Lock) state
  List<String> _scrambledRunes = [];
  final List<String> _lockedRunes = [];

  late final ConfettiController _confettiController;
  Timer? _transitionTimer;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(milliseconds: 900),
    );
    _bundle = widget.initialBundle ?? EggChallengeLoader.fallbackBundle;
    _isLoaded = widget.initialBundle != null;
    _prepareEchoRound(_bundle.entryEcho);
    _prepareGlitchRound(_bundle.glitchForBranch(_glitchBranch));
    _prepareRuneRound(_bundle.runeForBranch(_runeBranch));
    _initStage();
  }

  Future<void> _initStage() async {
    try {
      _prefs = di.sl.isRegistered<SharedPreferences>()
          ? di.sl<SharedPreferences>()
          : await SharedPreferences.getInstance();
      _isMutedMode = !(_prefs?.getBool('sound_enabled') ?? true);
    } catch (_) {}

    if (!_isMutedMode) {
      _triggerSound((s) => s.precacheEggSounds());
    }

    if (widget.initialBundle == null) {
      _bundle = await EggChallengeLoader.load();
    }
    if (!mounted) return;
    final selectedEcho = _pickFromPool(
      pool: _bundle.echoPool,
      prefKey: 'egg_challenge_last_echo_id',
      idOf: (r) => r.id,
    );
    setState(() {
      if (selectedEcho.id != _activeEchoRound.id) {
        _prepareEchoRound(selectedEcho);
      }
      _isLoaded = true;
      _showAudioCaption = _isMutedMode;
    });
    _roundWatch.reset();
    await _speakLine(_activeEchoRound.audioText);
    if (mounted &&
        !_roundWatch.isRunning &&
        _roundIndex == 0 &&
        !_isTransitioning) {
      _roundWatch.start();
    }
  }

  T _pickFromPool<T>({
    required List<T> pool,
    required String prefKey,
    required String Function(T) idOf,
  }) {
    if (pool.length <= 1) return pool.first;
    final lastId = _prefs?.getString(prefKey);
    final candidates = lastId == null
        ? pool
        : pool.where((item) => idOf(item) != lastId).toList();
    final source = candidates.isNotEmpty ? candidates : pool;
    final picked = source[_rng.nextInt(source.length)];
    try {
      unawaited(_prefs?.setString(prefKey, idOf(picked)));
    } catch (_) {}
    return picked;
  }

  List<T> _shuffledDifferentOrder<T>(List<T> items) {
    final copy = List<T>.from(items);
    if (copy.length < 2) return copy;
    for (var attempt = 0; attempt < 10; attempt++) {
      copy.shuffle(_rng);
      if (!listEquals(copy, items)) return copy;
    }
    final first = copy.removeAt(0);
    copy.add(first);
    return copy;
  }

  void _prepareEchoRound(EchoBubblesRound round) {
    _activeEchoRound = round;
    _shuffledBubbles = _shuffledDifferentOrder(round.bubbles);
  }

  void _prepareGlitchRound(GlitchZapRound round) {
    _activeGlitchRound = round;
    _shuffledOrbs = _shuffledDifferentOrder(round.replacementOrbs);
  }

  void _prepareRuneRound(RuneLockRound round) {
    _activeRuneRound = round;
    _prepareRuneOrder(round.orderedChunks);
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _roundWatch.stop();
    _confettiController.dispose();
    try {
      if (!_isTransitioning && di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().stopAudio();
      }
      if (di.sl.isRegistered<TtsService>()) {
        di.sl<TtsService>().stop();
      }
    } catch (_) {}
    super.dispose();
  }

  Future<void> _speakLine(String text) async {
    if (_isMutedMode || text.trim().isEmpty) return;
    try {
      if (!di.sl.isRegistered<TtsService>()) return;
      final tts = di.sl<TtsService>();
      final preset = await TtsVoiceHelper.getSavedPreset();
      final locale = TtsVoiceHelper.resolveLocaleForPreset(preset);
      if (!mounted) return;
      setState(() => _isSpeaking = true);
      await tts.speak(
        text,
        locale: locale,
        rate: TtsVoiceHelper.scaleExplicitRate(0.5),
      );
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    }
  }

  void _triggerLightHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      } else {
        HapticFeedback.lightImpact();
      }
    } catch (_) {}
  }

  void _triggerSuccessHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      } else {
        HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  void _triggerCrackHaptic(int stage) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        final h = di.sl<HapticService>();
        if (stage <= 1) {
          h.rhythmicTick();
        } else if (stage == 2) {
          h.success();
        } else {
          h.heavy();
        }
      } else {
        HapticFeedback.heavyImpact();
      }
    } catch (_) {}
  }

  void _triggerSound(Future<void> Function(SoundService sound) action) {
    if (_isMutedMode) return;
    try {
      if (di.sl.isRegistered<SoundService>()) {
        unawaited(action(di.sl<SoundService>()));
      }
    } catch (_) {}
  }

  void _recordSoftMistake(String hintText, {String? wrongBubbleId}) {
    _triggerLightHaptic();
    _triggerSound((s) => s.playSoftWrong());
    setState(() {
      _roundMistakes++;
      _wrongBubbleId = wrongBubbleId;
      if (_roundMistakes >= 2) {
        _roundHintUsed = true;
        _nudgeMessage = hintText;
      } else {
        _nudgeMessage = context.tr(
          'egg_challenge.soft_nudge',
          fallback: 'Almost there! Try another one.',
        );
      }
    });
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted && _wrongBubbleId == wrongBubbleId) {
        setState(() => _wrongBubbleId = null);
      }
    });
  }

  void _completeCurrentRound() {
    if (_isTransitioning) return;
    _isTransitioning = true;
    _roundWatch.stop();

    final perf = RoundPerformance(
      roundIndex: _roundIndex,
      mistakes: _roundMistakes,
      hintUsed: _roundHintUsed,
      elapsedMs: _roundWatch.elapsedMilliseconds,
    );
    _performances.add(perf);

    final crackStage = _roundIndex + 1;
    try {
      if (di.sl.isRegistered<TtsService>()) {
        di.sl<TtsService>().stop();
      }
    } catch (_) {}
    _triggerCrackHaptic(crackStage);
    _triggerSound((s) => s.playEggCrack(crackStage));
    _confettiController.play();

    setState(() {
      _crackStage = crackStage;
      _eggReactionShake = true;
      _nudgeMessage = null;
    });

    _transitionTimer?.cancel();
    _transitionTimer = Timer(const Duration(milliseconds: 850), () async {
      if (!mounted) return;
      if (_roundIndex == 0) {
        _glitchBranch = PlacementEngine.nextGlitchBranch(perf);
        final glitchRound = _pickFromPool(
          pool: _bundle.glitchPoolForBranch(_glitchBranch),
          prefKey: 'egg_challenge_last_glitch_${_glitchBranch}_id',
          idOf: (r) => r.id,
        );
        _prepareGlitchRound(glitchRound);
        _advanceToRound(1);
      } else if (_roundIndex == 1) {
        _runeBranch = PlacementEngine.nextRuneBranch(_performances[0], perf);
        final runeRound = _pickFromPool(
          pool: _bundle.runePoolForBranch(_runeBranch),
          prefKey: 'egg_challenge_last_rune_${_runeBranch}_id',
          idOf: (r) => r.id,
        );
        _prepareRuneRound(runeRound);
        _advanceToRound(2);
      } else {
        final result = PlacementEngine.evaluate(
          rounds: _performances,
          glitchBranch: _glitchBranch,
          runeBranch: _runeBranch,
        );
        await PreAuthOnboardingCache.savePlacementResult(result);
        if (!mounted) return;
        final encoded = Uri.encodeComponent(widget.userName);
        context.go('${AppRouter.hatchingRoute}?name=$encoded');
      }
    });
  }

  void _advanceToRound(int nextIndex) {
    _roundWatch
      ..reset()
      ..start();
    setState(() {
      _roundIndex = nextIndex;
      _roundMistakes = 0;
      _roundHintUsed = false;
      _eggReactionShake = false;
      _isTransitioning = false;
      _nudgeMessage = null;
    });
  }

  void _prepareRuneOrder(List<String> ordered) {
    _scrambledRunes = _shuffledDifferentOrder(ordered);
    _lockedRunes.clear();
  }

  // ── Round interaction handlers ─────────────────────────────────────────────

  String _resolveHintText(String specificHint, String generalKey) {
    final isEnglishUi = !di.sl.isRegistered<LocaleService>() ||
        di.sl<LocaleService>().currentLocale.languageCode == 'en';
    if (isEnglishUi) return specificHint;
    return context.tr(generalKey, fallback: specificHint);
  }

  void _onTapBubble(BubbleChoice choice) {
    if (_isTransitioning || _poppedBubbleIds.contains(choice.id)) return;
    if (!_roundWatch.isRunning) {
      _roundWatch.start();
    }
    if (choice.isCorrect) {
      final completesRound =
          _poppedBubbleIds.length + 1 >= _activeEchoRound.requiredCount;
      if (!completesRound) {
        _triggerLightHaptic();
        _triggerSound((s) => s.playEggTapPop());
      }
      setState(() {
        _poppedBubbleIds.add(choice.id);
        _nudgeMessage = null;
      });
      if (completesRound) {
        _completeCurrentRound();
      }
    } else {
      _recordSoftMistake(
        _resolveHintText(
          _activeEchoRound.hintText,
          'egg_challenge.echo_hint_general',
        ),
        wrongBubbleId: choice.id,
      );
    }
  }

  void _onTapSentenceToken(int index, GlitchZapRound round) {
    if (_isTransitioning || _glitchZapped) return;
    if (index == round.glitchIndex) {
      _triggerSuccessHaptic();
      _triggerSound((s) => s.playEggGlitchZap());
      setState(() {
        _glitchZapped = true;
        _nudgeMessage = context.tr(
          'egg_challenge.glitch_snap_prompt',
          fallback: 'Nice! Now tap the word that fits best below.',
        );
      });
    } else {
      _recordSoftMistake(
        _resolveHintText(round.hintText, 'egg_challenge.glitch_hint_general'),
      );
    }
  }

  void _onTapOrb(OrbReplacement orb, GlitchZapRound round) {
    if (_isTransitioning) return;
    if (!_glitchZapped) {
      _triggerLightHaptic();
      setState(() {
        final isGuided = _glitchBranch == 'guided';
        _nudgeMessage = isGuided
            ? context.tr(
                'egg_challenge.zap_first_nudge',
                fallback: 'Tap the highlighted word in the sentence first.',
              )
            : context.tr(
                'egg_challenge.zap_first_nudge_challenge',
                fallback: 'Tap the wrong word in the sentence first.',
              );
      });
      return;
    }
    if (orb.isCorrect) {
      setState(() => _snappedOrbWord = orb.word);
      _completeCurrentRound();
    } else {
      _recordSoftMistake(
        _resolveHintText(round.hintText, 'egg_challenge.glitch_hint_general'),
      );
    }
  }

  void _onTapRune(String chunk, RuneLockRound round) {
    if (_isTransitioning || _lockedRunes.contains(chunk)) return;
    final expected = round.orderedChunks[_lockedRunes.length];
    if (chunk == expected) {
      final completesRound =
          _lockedRunes.length + 1 >= round.orderedChunks.length;
      if (!completesRound) {
        _triggerLightHaptic();
        _triggerSound((s) => s.playEggTapPop());
      }
      setState(() {
        _lockedRunes.add(chunk);
        _nudgeMessage = null;
      });
      if (completesRound) {
        _completeCurrentRound();
      }
    } else {
      _recordSoftMistake(
        _resolveHintText(round.hintText, 'egg_challenge.rune_hint_general'),
      );
    }
  }

  Future<void> _openSkipLevelSheet() async {
    _triggerLightHaptic();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showModalBottomSheet<SkillTier>(
      context: context,
      backgroundColor: isDark ? AppColors.slate900 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate700 : AppColors.slate300,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  context.tr(
                    'egg_challenge.skip_sheet_title',
                    fallback: 'Pick your comfort level',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  context.tr(
                    'egg_challenge.skip_sheet_subtitle',
                    fallback: 'Playing the 30s game unlocks extra starter coins!',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
                SizedBox(height: 14.h),
                for (final tier in SkillTier.values) ...[
                  _SkipTierTile(
                    tier: tier,
                    isDark: isDark,
                    onTap: () => Navigator.of(ctx).pop(tier),
                  ),
                  SizedBox(height: 8.h),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    _transitionTimer?.cancel();
    _isTransitioning = true;
    try {
      if (!_isTransitioning && di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().stopAudio();
      }
      if (di.sl.isRegistered<TtsService>()) {
        di.sl<TtsService>().stop();
      }
    } catch (_) {}
    final result = PlacementEngine.fromManualTier(picked);
    await PreAuthOnboardingCache.savePlacementResult(result);
    if (!mounted) return;
    final encoded = Uri.encodeComponent(widget.userName);
    context.go('${AppRouter.hatchingRoute}?name=$encoded');
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final bg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.white);
    final titleColor = isDark ? Colors.white : AppColors.slate900;
    final subtitleColor = isDark ? AppColors.slate300 : AppColors.slate600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          final encoded = Uri.encodeComponent(widget.userName);
          context.go('${AppRouter.welcomeSetupRoute}?name=$encoded');
        },
        child: Scaffold(
          backgroundColor: bg,
          body: Stack(
            children: [
              const Positioned.fill(child: MeshGradientBackground()),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: PreHomeStepHeader(
                            currentStep: 2,
                            trailing: TextButton(
                              onPressed: _openSkipLevelSheet,
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                context.tr(
                                  'egg_challenge.skip_link',
                                  fallback: 'Skip',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: subtitleColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                                minWidth: constraints.maxWidth,
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 20.w,
                                  vertical: 14.h,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 440,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _buildEggEnergyOrbs(isDark),
                                        SizedBox(height: 16.h),
                                        Center(
                                          child: ProgressiveEggWidget(
                                            crackStage: _crackStage,
                                            width: 112.r,
                                            isShaking: _eggReactionShake,
                                            semanticsLabel: context.tr(
                                              'egg_challenge.egg_semantics',
                                              fallback:
                                                  'Your Vowl egg charging up',
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: 18.h),
                                        if (!_isLoaded)
                                          const Center(
                                            child: CircularProgressIndicator(),
                                          )
                                        else
                                          AnimatedSwitcher(
                                            duration: reduceMotion
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 280,
                                                  ),
                                            child: _buildActiveMiniGame(
                                              isDark: isDark,
                                              isMidnight: isMidnight,
                                              titleColor: titleColor,
                                              subtitleColor: subtitleColor,
                                              reduceMotion: reduceMotion,
                                            ),
                                          ),
                                        SizedBox(height: 14.h),
                                        _buildNudgeFooter(isDark),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
                  numberOfParticles: 16,
                  colors: const [
                    AppColors.indigo500,
                    AppColors.amber400,
                    AppColors.emerald500,
                    AppColors.teal500,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEggEnergyOrbs(bool isDark) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8.w,
      runSpacing: 6.h,
      children: List.generate(3, (index) {
        final isCharged = index < _crackStage;
        final isActive = index == _roundIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: isCharged
                ? AppColors.amber400.withValues(alpha: 0.20)
                : (isActive
                      ? AppColors.indigo500.withValues(alpha: 0.16)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : AppColors.slate100)),
            border: Border.all(
              color: isCharged
                  ? AppColors.amber400
                  : (isActive
                        ? AppColors.indigo500
                        : Colors.transparent),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isCharged
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 14.r,
                color: isCharged
                    ? AppColors.amber500
                    : (isActive
                          ? AppColors.indigo500
                          : (isDark
                                ? AppColors.slate500
                                : AppColors.slate400)),
              ),
              SizedBox(width: 4.w),
              Text(
                context.tr(
                  'egg_challenge.crack_orb',
                  fallback: 'Crack ${index + 1}',
                  args: ['${index + 1}'],
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  color: isCharged
                      ? (isDark ? AppColors.amber400 : AppColors.amber600)
                      : (isActive
                            ? (isDark ? Colors.white : AppColors.indigo600)
                            : (isDark
                                  ? AppColors.slate400
                                  : AppColors.slate500)),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildActiveMiniGame({
    required bool isDark,
    required bool isMidnight,
    required Color titleColor,
    required Color subtitleColor,
    required bool reduceMotion,
  }) {
    if (_roundIndex == 0) {
      return _buildEchoBubblesRound(
        key: const ValueKey('round_echo'),
        isDark: isDark,
        titleColor: titleColor,
        subtitleColor: subtitleColor,
        reduceMotion: reduceMotion,
      );
    }
    if (_roundIndex == 1) {
      return _buildGlitchZapRound(
        key: const ValueKey('round_glitch'),
        isDark: isDark,
        titleColor: titleColor,
        subtitleColor: subtitleColor,
      );
    }
    return _buildRuneLockRound(
      key: const ValueKey('round_rune'),
      isDark: isDark,
      titleColor: titleColor,
      subtitleColor: subtitleColor,
    );
  }

  Widget _buildEchoBubblesRound({
    required Key key,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
    required bool reduceMotion,
  }) {
    final round = _activeEchoRound;
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr(
            'egg_challenge.echo_prompt',
            fallback: round.promptLabel,
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 21.sp,
            fontWeight: FontWeight.w800,
            color: titleColor,
          ),
        ),
        SizedBox(height: 10.h),
        GlassTile(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          borderRadius: BorderRadius.circular(18.r),
          child: Row(
            children: [
              ScaleButton(
                onTap: () => _speakLine(round.audioText),
                child: Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.indigo500, AppColors.indigo600],
                    ),
                  ),
                  child: Icon(
                    _isSpeaking
                        ? Icons.graphic_eq_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 22.r,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _showAudioCaption
                    ? Text(
                        '"${round.captionHint}"',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      )
                    : Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8.w,
                        runSpacing: 2.h,
                        children: [
                          Text(
                            context.tr(
                              'egg_challenge.tap_to_replay',
                              fallback: 'Tap to replay voice',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w600,
                              color: subtitleColor,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              if (!_roundWatch.isRunning) {
                                _roundWatch.start();
                              }
                              setState(() => _showAudioCaption = true);
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              context.tr(
                                'egg_challenge.cant_listen',
                                fallback: "Can't listen?",
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.indigo500,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        SizedBox(height: 18.h),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12.w,
          runSpacing: 12.h,
          children: List.generate(_shuffledBubbles.length, (i) {
            final bubble = _shuffledBubbles[i];
            final isPopped = _poppedBubbleIds.contains(bubble.id);
            final isWrong = _wrongBubbleId == bubble.id;
            Widget chip = ScaleButton(
              key: ValueKey('bubble_${bubble.id}'),
              debounceDuration: const Duration(milliseconds: 120),
              onTap: () => _onTapBubble(bubble),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24.r),
                  gradient: isPopped
                      ? const LinearGradient(
                          colors: [AppColors.emerald500, AppColors.teal500],
                        )
                      : null,
                  color: isPopped
                      ? null
                      : (isWrong
                            ? AppColors.amber500.withValues(alpha: 0.16)
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.white)),
                  border: Border.all(
                    color: isPopped
                        ? AppColors.emerald400
                        : (isWrong
                              ? AppColors.amber400
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.14)
                                    : AppColors.indigo500.withValues(
                                        alpha: 0.22,
                                      ))),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.15 : 0.08,
                      ),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(bubble.emoji, style: TextStyle(fontSize: 20.sp)),
                    SizedBox(width: 8.w),
                    Flexible(
                      child: Text(
                        bubble.label,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: isPopped ? Colors.white : titleColor,
                        ),
                      ),
                    ),
                    if (isPopped) ...[
                      SizedBox(width: 6.w),
                      Icon(
                        Icons.check_rounded,
                        size: 16.r,
                        color: Colors.white,
                      ),
                    ],
                  ],
                ),
              ),
            );
            if (!reduceMotion && !isPopped) {
              chip = chip
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .moveY(
                    begin: i.isEven ? -3 : 3,
                    end: i.isEven ? 3 : -3,
                    duration: Duration(milliseconds: 1600 + (i * 180)),
                    curve: Curves.easeInOut,
                  );
            }
            return chip;
          }),
        ),
      ],
    );
  }

  Widget _buildGlitchZapRound({
    required Key key,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final round = _activeGlitchRound;
    final isGuided = _glitchBranch == 'guided';
    final localizedTag = context.tr(
      isGuided
          ? 'egg_challenge.glitch_tag_guided'
          : 'egg_challenge.glitch_tag_challenge',
      fallback: round.promptTag,
    );
    final localizedInstruction = context.tr(
      isGuided
          ? 'egg_challenge.glitch_instruction_guided'
          : 'egg_challenge.glitch_instruction_challenge',
      fallback: round.instruction,
    );
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: AppColors.indigo500.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${round.speakerEmoji}  $localizedTag',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.indigo400 : AppColors.indigo600,
              ),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          localizedInstruction,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 19.sp,
            fontWeight: FontWeight.w800,
            color: titleColor,
          ),
        ),
        SizedBox(height: 14.h),
        GlassTile(
          padding: EdgeInsets.all(16.r),
          borderRadius: BorderRadius.circular(22.r),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.w,
            runSpacing: 8.h,
            children: List.generate(round.tokens.length, (index) {
              final isGlitch = index == round.glitchIndex;
              final showGuidedPreHighlight = isGlitch && isGuided;
              final word = isGlitch && _snappedOrbWord != null
                  ? _snappedOrbWord!
                  : (isGlitch && _glitchZapped ? '___' : round.tokens[index]);
              return GestureDetector(
                onTap: () => _onTapSentenceToken(index, round),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14.r),
                    color: isGlitch && _snappedOrbWord != null
                        ? AppColors.emerald500.withValues(alpha: 0.22)
                        : (isGlitch && _glitchZapped
                              ? AppColors.amber400.withValues(alpha: 0.22)
                              : (showGuidedPreHighlight
                                    ? AppColors.violet500.withValues(alpha: 0.18)
                                    : (isDark
                                          ? Colors.white.withValues(alpha: 0.08)
                                          : AppColors.slate100))),
                    border: Border.all(
                      color: isGlitch && _snappedOrbWord != null
                          ? AppColors.emerald500
                          : (showGuidedPreHighlight
                                ? AppColors.violet500
                                : Colors.transparent),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    word,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: (showGuidedPreHighlight ||
                              (isGlitch && _glitchZapped))
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        SizedBox(height: 18.h),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: _glitchZapped ? 1.0 : 0.42,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10.w,
            runSpacing: 10.h,
            children: [
              for (final orb in _shuffledOrbs)
                ScaleButton(
                  key: ValueKey('orb_${orb.word}'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => _onTapOrb(orb, round),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 18.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20.r),
                      gradient: _snappedOrbWord == orb.word
                          ? const LinearGradient(
                              colors: [AppColors.emerald500, AppColors.teal500],
                            )
                          : const LinearGradient(
                              colors: [AppColors.indigo500, AppColors.indigo600],
                            ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.indigo500.withValues(alpha: 0.28),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      orb.word,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRuneLockRound({
    required Key key,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final round = _activeRuneRound;
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.amber400.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${round.situationEmoji}  ${context.tr('egg_challenge.situation_${round.id}', fallback: round.situationPrompt)}',
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.amber400 : AppColors.amber600,
              ),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          context.tr(
            'egg_challenge.rune_instruction',
            fallback: 'Tap the stones in order to lock the shell!',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 19.sp,
            fontWeight: FontWeight.w800,
            color: titleColor,
          ),
        ),
        SizedBox(height: 14.h),
        GlassTile(
          padding: EdgeInsets.all(14.r),
          borderRadius: BorderRadius.circular(20.r),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.w,
            runSpacing: 8.h,
            children: List.generate(round.orderedChunks.length, (i) {
              final filled = i < _lockedRunes.length ? _lockedRunes[i] : null;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.r),
                  color: filled != null
                      ? AppColors.emerald500.withValues(alpha: 0.22)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : AppColors.slate100),
                  border: Border.all(
                    color: filled != null
                        ? AppColors.emerald500
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : AppColors.slate300),
                  ),
                ),
                child: Text(
                  filled ?? '${i + 1}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w700,
                    color: filled != null ? titleColor : subtitleColor,
                  ),
                ),
              );
            }),
          ),
        ),
        SizedBox(height: 18.h),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10.w,
          runSpacing: 10.h,
          children: [
            for (final chunk in _scrambledRunes)
              if (!_lockedRunes.contains(chunk))
                ScaleButton(
                  key: ValueKey('rune_$chunk'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => _onTapRune(chunk, round),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18.r),
                      gradient: const LinearGradient(
                        colors: [AppColors.indigo500, AppColors.indigo600],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.indigo500.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      chunk,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ],
    );
  }

  Widget _buildNudgeFooter(bool isDark) {
    final msg = _nudgeMessage;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 36.h),
      child: Center(
        child: msg == null
            ? const SizedBox.shrink()
            : Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.amber400.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Text(
                  msg,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: isDark ? AppColors.amber400 : AppColors.amber600,
                  ),
                ),
              ).animate().fadeIn(duration: 200.ms),
      ),
    );
  }
}

class _SkipTierTile extends StatelessWidget {
  final SkillTier tier;
  final bool isDark;
  final VoidCallback onTap;

  const _SkipTierTile({
    required this.tier,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final desc = switch (tier) {
      SkillTier.beginner => context.tr(
        'egg_challenge.skip_beginner_desc',
        fallback: 'Start fresh with gentle everyday words',
      ),
      SkillTier.intermediate => context.tr(
        'egg_challenge.skip_intermediate_desc',
        fallback: 'Understand basics, sharpen speaking flow',
      ),
      SkillTier.advanced => context.tr(
        'egg_challenge.skip_advanced_desc',
        fallback: 'Ready for nuance, speed, and 1v1 duels',
      ),
    };
    return ScaleButton(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.slate100,
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : AppColors.slate200,
          ),
        ),
        child: Row(
          children: [
            BuddyAvatar(
              buddyKey: tier.matchedMascotId,
              emotion: 'happy',
              size: 36.r,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'tiers.${tier.id}',
                      fallback: tier.displayLabel,
                    ),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                  Text(
                    desc,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.slate400 : AppColors.slate500,
            ),
          ],
        ),
      ),
    );
  }
}
