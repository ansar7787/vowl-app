import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_coach_pad.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_compare_panel.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_pacing_strip.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_quiet_rhythm_quiz.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Practice Phase screen for Accent Shadowing: "Fading-Cue Coaching Lab".
class AccentShadowingPracticeScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onCompleteOverride;
  final AccentShadowingVoiceController? voiceController;

  const AccentShadowingPracticeScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onCompleteOverride,
    this.voiceController,
  });

  @override
  State<AccentShadowingPracticeScreen> createState() =>
      _AccentShadowingPracticeScreenState();
}

class _AccentShadowingPracticeScreenState
    extends State<AccentShadowingPracticeScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AccentShadowingVoiceController _voice;
  late final bool _ownsVoiceController;
  late final AnimationController _sweepController;

  final ValueNotifier<bool> _isLoading = ValueNotifier(true);
  final ValueNotifier<String?> _loadError = ValueNotifier(null);
  final ValueNotifier<List<Map<String, dynamic>>> _quests = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> _exerciseIndex = ValueNotifier(0);
  final ValueNotifier<int> _passNumber = ValueNotifier(1);
  final ValueNotifier<bool> _isPassCleared = ValueNotifier(false);
  final ValueNotifier<bool> _isSlowSpeed = ValueNotifier(false);
  final ValueNotifier<bool> _isPeekActive = ValueNotifier(false);
  final ValueNotifier<bool> _showHint = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _ownsVoiceController = widget.voiceController == null;
    _voice = widget.voiceController ?? AccentShadowingVoiceController();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    _loadCurriculum();
  }

  @override
  void dispose() {
    _sweepController.dispose();
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    if (_ownsVoiceController) _voice.dispose();
    _scrollController.dispose();
    _isLoading.dispose();
    _loadError.dispose();
    _quests.dispose();
    _exerciseIndex.dispose();
    _passNumber.dispose();
    _isPassCleared.dispose();
    _isSlowSpeed.dispose();
    _isPeekActive.dispose();
    _showHint.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    _isLoading.value = true;
    _loadError.value = null;
    try {
      final levelQuests = await ElitePhaseHelper.loadQuests(
        gameType: 'accentShadowing',
        phase: 'practice',
        level: widget.level,
        assetLoader: widget.assetLoader,
      );
      if (!mounted) return;
      if (levelQuests.isEmpty) {
        _loadError.value = 'No practice drills found for this level.';
      } else {
        _quests.value = levelQuests;
      }
    } catch (_) {
      if (mounted) {
        _loadError.value =
            'Could not load Accent Shadowing practice. Please try again.';
      }
    } finally {
      if (mounted) _isLoading.value = false;
    }
  }

  void _startSweepForSpeech(Map<String, dynamic> quest) {
    final baseMs = (quest['paceDurationMs'] as num? ?? 2200).toInt();
    _sweepController.duration = Duration(
      milliseconds: _isSlowSpeed.value ? (baseMs * 1.28).round() : baseMs,
    );
    _sweepController.forward(from: 0.0);
  }

  void _playAndSweep(Map<String, dynamic> quest) {
    final phrase = quest['targetPhrase'] as String? ?? '';
    final baseSpeed = (quest['speedLevel'] as num? ?? 0.90).toDouble();
    final speed = _isSlowSpeed.value ? 0.75 : baseSpeed;
    _startSweepForSpeech(quest);
    _voice.playTts(text: phrase, speedMultiplier: speed, label: 'practice');
  }

  void _onPassCleared() {
    _sweepController.stop();
    _isPassCleared.value = true;
    _voice.successHaptic();
  }

  void _onActionPressed() {
    final quests = _quests.value;
    if (quests.isEmpty || !_isPassCleared.value) return;
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    _sweepController.reset();

    if (_passNumber.value == 1) {
      _passNumber.value = 2;
      _isPassCleared.value = false;
      _isPeekActive.value = false;
      _voice.resetForNewPrompt();
      ElitePhaseHelper.resetScroll(context, _scrollController);
      return;
    }

    if (_exerciseIndex.value < quests.length - 1) {
      _exerciseIndex.value++;
      _passNumber.value = 1;
      _isPassCleared.value = false;
      _isPeekActive.value = false;
      _showHint.value = false;
      _voice.resetForNewPrompt();
      ElitePhaseHelper.resetScroll(context, _scrollController);
    } else {
      ElitePhaseHelper.completePhase(
        context,
        gameType: 'accentShadowing',
        level: widget.level,
        phase: 'practice',
        onOverrideComplete: widget.onCompleteOverride,
      );
    }
  }

  String _resolveActionLabel(int total, int index, int pass, bool cleared) {
    if (!cleared) {
      return pass == 1
          ? 'Say the phrase to continue'
          : 'Say from memory to continue';
    }
    if (pass == 1) return 'Next: From Memory';
    return index < total - 1 ? 'Next Phrase' : 'Start Mastery';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _isLoading,
        _loadError,
        _quests,
        _exerciseIndex,
        _passNumber,
        _isPassCleared,
      ]),
      builder: (context, _) {
        final loading = _isLoading.value;
        final error = _loadError.value;
        final quests = _quests.value;
        final index = _exerciseIndex.value;
        final pass = _passNumber.value;
        final cleared = _isPassCleared.value;
        final current = quests.isNotEmpty && index < quests.length
            ? quests[index]
            : null;
        final hint = current?['hint'] as String? ?? '';

        return PracticePhaseScaffold(
          title: 'Accent Shadowing Practice',
          gameType: 'accentShadowing',
          level: widget.level,
          currentExerciseIndex: index,
          totalExercises: quests.isEmpty ? 1 : quests.length,
          isLoading: loading,
          isHintAvailable:
              !loading && error == null && hint.isNotEmpty && !cleared,
          onHint: (!loading && error == null && hint.isNotEmpty && !cleared)
              ? () => _showHint.value = !_showHint.value
              : null,
          isActionEnabled: !loading && error == null && cleared,
          actionLabel: _resolveActionLabel(quests.length, index, pass, cleared),
          onComplete: _onActionPressed,
          child: _buildBody(context, loading, error, current),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool loading,
    String? error,
    Map<String, dynamic>? current,
  ) {
    if (loading) {
      return const GameShimmerLoading(
        includeHeader: false,
        includeFooter: false,
      );
    }
    if (error != null || current == null) {
      return GameErrorView(
        message: error ?? 'Unable to load practice exercises.',
        primaryColor: CategoryColors.eliteMastery,
        onRetry: _loadCurriculum,
      );
    }

    final targetPhrase = current['targetPhrase'] as String? ?? '';
    final words =
        (current['words'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        targetPhrase.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final anchorIndices =
        (current['anchorIndices'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toSet() ??
        const <int>{0};
    final variants =
        (current['acceptedVariants'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final spokenCues = current['spokenCues'] as String? ?? targetPhrase;
    final ipa = current['ipa'] as String? ?? '';
    final scenario = current['scenario'] as String? ?? '';
    final cefr = (current['cefr'] as String? ?? '').trim();
    final intonationTone = current['intonationTone'] as String? ?? 'fall';
    final targetWpm = (current['targetWpm'] as num?)?.toInt();
    final hint = current['hint'] as String? ?? '';
    final explanation = current['explanation'] as String? ?? '';
    final instruction = current['instruction'] as String? ?? '';

    return PhaseScrollbar(
      controller: _scrollController,
      category: 'elite_mastery',
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (instruction.isNotEmpty) ...[
              Text(
                instruction,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: ElitePhaseHelper.secondaryInk(context),
                ),
              ),
              SizedBox(height: 10.h),
            ],
            ValueListenableBuilder<bool>(
              valueListenable: _showHint,
              builder: (context, showHint, _) => showHint
                  ? PracticeHintCard(hint: hint)
                  : const SizedBox.shrink(),
            ),
            AnimatedBuilder(
              animation: Listenable.merge([
                _sweepController,
                _voice.matchedWordIndices,
                _voice.spokenText,
                _passNumber,
                _isPeekActive,
              ]),
              builder: (context, _) => AccentShadowingPacingStrip(
                words: words,
                anchorIndices: anchorIndices,
                matchedWordIndices: _voice.matchedWordIndices.value,
                passNumber: _passNumber.value,
                sweepProgress: _sweepController.value,
                isSweepActive: _sweepController.isAnimating,
                isPeekActive: _isPeekActive.value,
                spokenCues: spokenCues,
                ipa: ipa,
                scenario: scenario,
                cefr: cefr,
                intonationTone: intonationTone,
                hasSpokenAttempt: _voice.spokenText.value.trim().isNotEmpty,
                onWordTap: (word) => _voice.playTts(
                  text: word,
                  speedMultiplier: _isSlowSpeed.value ? 0.75 : 0.90,
                  label: 'word',
                ),
                onTogglePeek: () {
                  _voice.selectionHaptic();
                  _isPeekActive.value = !_isPeekActive.value;
                },
              ),
            ),
            SizedBox(height: 12.h),
            ListenableBuilder(
              listenable: Listenable.merge([_isSlowSpeed, _isPassCleared]),
              builder: (context, _) => AccentShadowingCoachPad(
                controller: _voice,
                targetWords: words,
                anchorIndices: anchorIndices,
                acceptedVariants: variants,
                isSlowSpeed: _isSlowSpeed.value,
                isCurrentPassCleared: _isPassCleared.value,
                targetWpm: targetWpm,
                onToggleSpeed: () {
                  _voice.selectionHaptic();
                  _isSlowSpeed.value = !_isSlowSpeed.value;
                },
                onPlayTempo: () => _playAndSweep(current),
                onSpeechStarted: () => _startSweepForSpeech(current),
                onHearAndShadow: () {
                  final baseSpeed = (current['speedLevel'] as num? ?? 0.90)
                      .toDouble();
                  final spd = _isSlowSpeed.value ? 0.75 : baseSpeed;
                  _startSweepForSpeech(current);
                  _voice.playThenShadow(
                    text: targetPhrase,
                    speedMultiplier: spd,
                    targetWords: words,
                    acceptedVariants: variants,
                    anchorIndices: anchorIndices,
                    passThreshold: 0.70,
                    targetWpm: targetWpm,
                    onPassed: _onPassCleared,
                  );
                },
                onPassCleared: _onPassCleared,
              ),
            ),
            ListenableBuilder(
              listenable: Listenable.merge([_passNumber, _isPassCleared]),
              builder: (context, _) {
                if (_passNumber.value < 2 || !_isPassCleared.value) {
                  return const SizedBox.shrink();
                }
                return PracticeRhythmSummaryCard(
                  targetPhrase: targetPhrase,
                  explanation: explanation,
                );
              },
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }
}
