import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_loader.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/helpers/egg_challenge_helpers.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_body.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_skip_sheet.dart';

/// Clean-White Swiss Bento `/egg-challenge` 3-round adaptive placement check.
class EggChallengePage extends StatefulWidget {
  final String userName;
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

  int _roundIndex = 0;
  int _crackStage = 0;
  String _glitchBranch = 'guided';
  String _runeBranch = 'beginner';

  late EchoBubblesRound _activeEchoRound;
  late List<BubbleChoice> _shuffledBubbles;
  late GlitchZapRound _activeGlitchRound;
  late List<OrbReplacement> _shuffledOrbs;
  late RuneLockRound _activeRuneRound;

  final Stopwatch _roundWatch = Stopwatch();
  int _roundMistakes = 0;
  bool _roundHintUsed = false;
  final List<RoundPerformance> _performances = [];

  String? _nudgeMessage;
  bool _eggReactionShake = false;
  bool _isTransitioning = false;
  bool _isMutedMode = false;
  bool _showAudioCaption = false;
  bool _isSpeaking = false;

  final Set<String> _poppedBubbleIds = {};
  String? _wrongBubbleId;
  bool _glitchZapped = false;
  String? _snappedOrbWord;
  List<String> _scrambledRunes = [];
  final List<String> _lockedRunes = [];
  Timer? _transitionTimer;

  @override
  void initState() {
    super.initState();
    _bundle = widget.initialBundle ?? EggChallengeLoader.fallbackBundle;
    _isLoaded = widget.initialBundle != null;
    _prepareRounds(_bundle.entryEcho, _bundle.glitchForBranch(_glitchBranch), _bundle.runeForBranch(_runeBranch));
    _initStage();
  }

  void _prepareRounds(EchoBubblesRound echo, GlitchZapRound glitch, RuneLockRound rune) {
    _activeEchoRound = echo;
    _shuffledBubbles = EggChallengeHelpers.shuffledDifferentOrder(echo.bubbles, _rng);
    _activeGlitchRound = glitch;
    _shuffledOrbs = EggChallengeHelpers.shuffledDifferentOrder(glitch.replacementOrbs, _rng);
    _activeRuneRound = rune;
    _scrambledRunes = EggChallengeHelpers.shuffledDifferentOrder(rune.orderedChunks, _rng);
    _lockedRunes.clear();
  }

  Future<void> _initStage() async {
    final (bundle, prefs, muted) = await EggChallengeHelpers.loadStage(
      fallback: _bundle,
      initialBundle: widget.initialBundle,
    );
    _bundle = bundle;
    _prefs = prefs;
    _isMutedMode = muted;
    if (!mounted) return;

    final selectedEcho = EggChallengeHelpers.pickFromPool(
      pool: _bundle.echoPool,
      prefKey: 'egg_challenge_last_echo_id',
      idOf: (r) => r.id,
      prefs: _prefs,
      rng: _rng,
    );
    setState(() {
      if (selectedEcho.id != _activeEchoRound.id) {
        _activeEchoRound = selectedEcho;
        _shuffledBubbles = EggChallengeHelpers.shuffledDifferentOrder(selectedEcho.bubbles, _rng);
      }
      _isLoaded = true;
      _showAudioCaption = _isMutedMode;
    });
    _roundWatch.reset();
    await _speakEchoLine(_activeEchoRound.audioText);
    if (mounted && !_roundWatch.isRunning && _roundIndex == 0 && !_isTransitioning) {
      _roundWatch.start();
    }
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _roundWatch.stop();
    EggChallengeHelpers.stopAudio(includeSoundService: !_isTransitioning);
    super.dispose();
  }

  Future<void> _speakEchoLine(String text) => EggChallengeHelpers.speakLine(
    text: text,
    isMuted: _isMutedMode,
    onStart: () => mounted ? setState(() => _isSpeaking = true) : null,
    onEnd: () => mounted ? setState(() => _isSpeaking = false) : null,
  );

  void _recordSoftMistake(String hintKey, String specificHint, {String? wrongBubbleId}) {
    EggChallengeHelpers.triggerLightHaptic();
    EggChallengeHelpers.triggerSound(_isMutedMode, (s) => s.playSoftWrong());
    setState(() {
      _roundMistakes++;
      _wrongBubbleId = wrongBubbleId;
      _roundHintUsed = _roundMistakes >= 2 || _roundHintUsed;
      _nudgeMessage = _roundMistakes >= 2
          ? EggChallengeHelpers.resolveHint(context, specificHint, hintKey)
          : EggChallengeHelpers.resolveHint(context, 'Almost there! Try another one.', 'egg_challenge.soft_nudge');
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted && _wrongBubbleId == wrongBubbleId) setState(() => _wrongBubbleId = null);
    });
  }

  void _completeCurrentRound() {
    if (_isTransitioning) return;
    _isTransitioning = true;
    _roundWatch.stop();
    final perf = RoundPerformance(roundIndex: _roundIndex, mistakes: _roundMistakes, hintUsed: _roundHintUsed, elapsedMs: _roundWatch.elapsedMilliseconds);
    _performances.add(perf);
    final crackStage = _roundIndex + 1;
    EggChallengeHelpers.stopAudio(includeSoundService: false);
    EggChallengeHelpers.triggerCrackHaptic(crackStage);
    EggChallengeHelpers.triggerSound(_isMutedMode, (s) => s.playEggCrack(crackStage));
    setState(() { _crackStage = crackStage; _eggReactionShake = true; _nudgeMessage = null; });

    final waitMs = VowlMotion.shouldReduceMotion(context) ? 120 : 420;
    _transitionTimer?.cancel();
    _transitionTimer = Timer(Duration(milliseconds: waitMs), () async {
      if (!mounted) return;
      if (_roundIndex == 0) {
        _glitchBranch = PlacementEngine.nextGlitchBranch(perf);
        final round = EggChallengeHelpers.pickFromPool(pool: _bundle.glitchPoolForBranch(_glitchBranch), prefKey: 'egg_challenge_last_glitch_${_glitchBranch}_id', idOf: (r) => r.id, prefs: _prefs, rng: _rng);
        _activeGlitchRound = round;
        _shuffledOrbs = EggChallengeHelpers.shuffledDifferentOrder(round.replacementOrbs, _rng);
        _advanceToRound(1);
      } else if (_roundIndex == 1) {
        _runeBranch = PlacementEngine.nextRuneBranch(_performances[0], perf);
        final round = EggChallengeHelpers.pickFromPool(pool: _bundle.runePoolForBranch(_runeBranch), prefKey: 'egg_challenge_last_rune_${_runeBranch}_id', idOf: (r) => r.id, prefs: _prefs, rng: _rng);
        _activeRuneRound = round;
        _scrambledRunes = EggChallengeHelpers.shuffledDifferentOrder(round.orderedChunks, _rng);
        _lockedRunes.clear();
        _advanceToRound(2);
      } else {
        await EggChallengeHelpers.persistEvaluatedResult(performances: _performances, glitchBranch: _glitchBranch, runeBranch: _runeBranch);
        if (mounted) context.go('${AppRouter.hatchingRoute}?name=${Uri.encodeComponent(widget.userName)}');
      }
    });
  }

  void _advanceToRound(int nextIndex) {
    _roundWatch..reset()..start();
    setState(() { _roundIndex = nextIndex; _roundMistakes = 0; _roundHintUsed = false; _eggReactionShake = false; _isTransitioning = false; _nudgeMessage = null; });
  }

  void _onTapBubble(BubbleChoice choice) {
    if (_isTransitioning || _poppedBubbleIds.contains(choice.id)) return;
    if (!_roundWatch.isRunning) _roundWatch.start();
    if (choice.isCorrect) {
      final completes = _poppedBubbleIds.length + 1 >= _activeEchoRound.requiredCount;
      if (!completes) { EggChallengeHelpers.triggerLightHaptic(); EggChallengeHelpers.triggerSound(_isMutedMode, (s) => s.playEggTapPop()); }
      setState(() { _poppedBubbleIds.add(choice.id); _nudgeMessage = null; });
      if (completes) _completeCurrentRound();
    } else {
      _recordSoftMistake('egg_challenge.echo_hint_general', _activeEchoRound.hintText, wrongBubbleId: choice.id);
    }
  }

  void _onTapSentenceToken(int index) {
    if (_isTransitioning || _glitchZapped) return;
    if (index == _activeGlitchRound.glitchIndex) {
      EggChallengeHelpers.triggerLightHaptic();
      EggChallengeHelpers.triggerSound(_isMutedMode, (s) => s.playEggGlitchZap());
      setState(() { _glitchZapped = true; _nudgeMessage = EggChallengeHelpers.resolveHint(context, 'Nice! Now tap the word that fits best below.', 'egg_challenge.glitch_snap_prompt'); });
    } else {
      _recordSoftMistake('egg_challenge.glitch_hint_general', _activeGlitchRound.hintText);
    }
  }

  void _onTapReplacement(OrbReplacement orb) {
    if (_isTransitioning) return;
    if (!_glitchZapped) {
      EggChallengeHelpers.triggerLightHaptic();
      setState(() {
        _nudgeMessage = _glitchBranch == 'guided'
            ? EggChallengeHelpers.resolveHint(context, 'Tap the highlighted word in the sentence first.', 'egg_challenge.zap_first_nudge')
            : EggChallengeHelpers.resolveHint(context, 'Tap the wrong word in the sentence first.', 'egg_challenge.zap_first_nudge_challenge');
      });
      return;
    }
    if (orb.isCorrect) { setState(() => _snappedOrbWord = orb.word); _completeCurrentRound(); }
    else { _recordSoftMistake('egg_challenge.glitch_hint_general', _activeGlitchRound.hintText); }
  }

  void _onTapRune(String chunk) {
    if (_isTransitioning || _lockedRunes.contains(chunk)) return;
    if (chunk == _activeRuneRound.orderedChunks[_lockedRunes.length]) {
      final completes = _lockedRunes.length + 1 >= _activeRuneRound.orderedChunks.length;
      if (!completes) { EggChallengeHelpers.triggerLightHaptic(); EggChallengeHelpers.triggerSound(_isMutedMode, (s) => s.playEggTapPop()); }
      setState(() { _lockedRunes.add(chunk); _nudgeMessage = null; });
      if (completes) _completeCurrentRound();
    } else {
      _recordSoftMistake('egg_challenge.rune_hint_general', _activeRuneRound.hintText);
    }
  }

  Future<void> _openSkipLevelSheet() async {
    EggChallengeHelpers.triggerLightHaptic();
    final picked = await EggChallengeSkipSheet.show(context);
    if (picked == null || !mounted) return;
    _transitionTimer?.cancel();
    _isTransitioning = true;
    EggChallengeHelpers.stopAudio();
    await PreAuthOnboardingCache.savePlacementResult(PlacementEngine.fromManualTier(picked));
    if (mounted) context.go('${AppRouter.hatchingRoute}?name=${Uri.encodeComponent(widget.userName)}');
  }

  @override
  Widget build(BuildContext context) {
    return EggChallengeBody(
      roundIndex: _roundIndex,
      crackStage: _crackStage,
      eggReactionShake: _eggReactionShake,
      isLoaded: _isLoaded,
      nudgeMessage: _nudgeMessage,
      echoRound: _activeEchoRound,
      shuffledBubbles: _shuffledBubbles,
      poppedBubbleIds: _poppedBubbleIds,
      wrongBubbleId: _wrongBubbleId,
      isSpeaking: _isSpeaking,
      showAudioCaption: _showAudioCaption,
      glitchRound: _activeGlitchRound,
      shuffledOrbs: _shuffledOrbs,
      glitchBranch: _glitchBranch,
      glitchZapped: _glitchZapped,
      snappedOrbWord: _snappedOrbWord,
      runeRound: _activeRuneRound,
      scrambledRunes: _scrambledRunes,
      lockedRunes: _lockedRunes,
      onOpenSkipSheet: _openSkipLevelSheet,
      onReplayEchoAudio: () => _speakEchoLine(_activeEchoRound.audioText),
      onShowEchoClue: () { if (!_roundWatch.isRunning) _roundWatch.start(); setState(() => _showAudioCaption = true); },
      onTapBubble: _onTapBubble,
      onTapSentenceToken: _onTapSentenceToken,
      onTapReplacement: _onTapReplacement,
      onTapRune: _onTapRune,
      onBack: () => context.go('${AppRouter.welcomeSetupRoute}?name=${Uri.encodeComponent(widget.userName)}'),
    );
  }
}
