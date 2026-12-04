import 'dart:async';
import 'package:flutter/foundation.dart'
    show TargetPlatform, ValueListenable, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/text_similarity_helper.dart';

/// Interactive speech validation pill for Vocabulary Flashcards.
///
/// Prompts learners to articulate the target word aloud, validating phonology
/// with speech recognition to bridge the motor-memory gap competitors neglect.
class FlashcardEchoPronunciation extends StatefulWidget {
  final String targetWord;
  final List<String> syllables;
  final int stressedIndex;
  final bool isDark;
  final VoidCallback? onVerified;
  final ValueListenable<int>? interruptSignal;

  const FlashcardEchoPronunciation({
    super.key,
    required this.targetWord,
    required this.syllables,
    required this.stressedIndex,
    required this.isDark,
    this.onVerified,
    this.interruptSignal,
  });

  @override
  State<FlashcardEchoPronunciation> createState() =>
      _FlashcardEchoPronunciationState();
}

class _FlashcardEchoPronunciationState
    extends State<FlashcardEchoPronunciation> {
  bool _isListening = false;
  bool _isFinalizing = false;
  bool? _isVerified;
  String? _heardWord;
  String? _errorMessage;
  List<String> _latestCandidates = const [];
  int _sessionId = 0;
  Timer? _watchdogTimer;
  Timer? _finalizeTimer;
  Timer? _postSpeechTimer;
  final ValueNotifier<double> _soundLevel = ValueNotifier<double>(-50.0);

  SpeechService? get _speechService =>
      di.sl.isRegistered<SpeechService>() ? di.sl<SpeechService>() : null;

  HapticService? get _hapticService =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;

  @override
  void initState() {
    super.initState();
    widget.interruptSignal?.addListener(_handleInterrupt);
  }

  void _handleInterrupt() {
    if (!mounted) return;
    if (_isListening || _isFinalizing) {
      _cancelActiveSession();
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant FlashcardEchoPronunciation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interruptSignal != widget.interruptSignal) {
      oldWidget.interruptSignal?.removeListener(_handleInterrupt);
      widget.interruptSignal?.addListener(_handleInterrupt);
    }
    if (oldWidget.targetWord != widget.targetWord) {
      _cancelActiveSession();
      _isVerified = null;
      _heardWord = null;
      _errorMessage = null;
      _latestCandidates = const [];
      _soundLevel.value = -50.0;
    }
  }

  @override
  void dispose() {
    widget.interruptSignal?.removeListener(_handleInterrupt);
    _cancelActiveSession();
    _soundLevel.dispose();
    super.dispose();
  }

  void _cancelActiveSession() {
    _sessionId++;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _finalizeTimer?.cancel();
    _finalizeTimer = null;
    _postSpeechTimer?.cancel();
    _postSpeechTimer = null;
    if (_isListening || _isFinalizing) {
      _isListening = false;
      _isFinalizing = false;
      _speechService?.cancel();
    }
  }

  bool _checkSpeechMatch(List<String> candidates, String target) {
    for (final candidate in candidates) {
      if (TextSimilarityHelper.isSpokenWordMatch(candidate, target)) {
        return true;
      }
    }
    return false;
  }

  String? _friendlyErrorMessage(SpeechService? service) {
    if (service is! SpeechServiceImpl) return null;
    switch (service.lastErrorCode) {
      case 'permission_permanently_denied':
        return 'Allow mic in Settings • Tap to retry';
      case 'permission_denied':
      case 'error_permission':
        return 'Mic permission needed • Tap to retry';
      case 'recognizer_unavailable':
      case 'error_language_unavailable':
      case 'error_language_not_supported':
        return 'Speech engine unavailable • Tap to retry';
      case 'error_network':
      case 'error_network_timeout':
        return 'Network error • Tap to retry';
      case 'error_audio_error':
        return 'Mic audio issue • Tap to retry';
      default:
        return null;
    }
  }

  void _markVerified(int sessionId, SpeechService? service) {
    if (!mounted || sessionId != _sessionId) return;
    _sessionId++;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _finalizeTimer?.cancel();
    _finalizeTimer = null;
    _postSpeechTimer?.cancel();
    _postSpeechTimer = null;
    service?.stop();
    setState(() {
      _isListening = false;
      _isFinalizing = false;
      _isVerified = true;
      _errorMessage = null;
    });
    HapticFeedback.heavyImpact();
    _hapticService?.success();
    widget.onVerified?.call();
  }

  void _markFailed(
    int sessionId,
    SpeechService? service, {
    bool stopEngine = true,
    String? customError,
  }) {
    if (!mounted || sessionId != _sessionId) return;
    _sessionId++;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _finalizeTimer?.cancel();
    _finalizeTimer = null;
    _postSpeechTimer?.cancel();
    _postSpeechTimer = null;
    if (stopEngine) {
      service?.stop();
    }
    setState(() {
      _isListening = false;
      _isFinalizing = false;
      _isVerified = false;
      _errorMessage = customError ?? _friendlyErrorMessage(service);
      if (_errorMessage == null) {
        _heardWord ??= 'No speech detected';
      }
    });
    HapticFeedback.mediumImpact();
    _hapticService?.error();
  }

  Future<void> _stopListeningAndEvaluate() async {
    final service = _speechService;
    final sessionId = _sessionId;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _postSpeechTimer?.cancel();
    _postSpeechTimer = null;

    if (!_isListening) return;

    // If a partial candidate already matches, verify immediately without waiting.
    if (_latestCandidates.isNotEmpty &&
        _checkSpeechMatch(_latestCandidates, widget.targetWord)) {
      _markVerified(sessionId, service);
      return;
    }

    setState(() {
      _isListening = false;
      _isFinalizing = true;
    });

    // Wait slightly longer than speech_to_text's 2000ms defaultFinalTimeout so
    // pending native or timeout-promoted final results are never dropped.
    _finalizeTimer?.cancel();
    _finalizeTimer = Timer(const Duration(milliseconds: 2300), () {
      if (!mounted || sessionId != _sessionId) return;
      if (_latestCandidates.isNotEmpty &&
          _checkSpeechMatch(_latestCandidates, widget.targetWord)) {
        _markVerified(sessionId, service);
      } else {
        _markFailed(sessionId, service, stopEngine: false);
      }
    });

    await service?.stop();
  }

  Future<void> _toggleListening() async {
    final service = _speechService;
    if (service == null) {
      // In test harness or unconfigured environments, mark verified directly.
      setState(() {
        _isVerified = true;
      });
      _hapticService?.success();
      widget.onVerified?.call();
      return;
    }

    if (_isListening) {
      _hapticService?.light();
      await _stopListeningAndEvaluate();
      return;
    }

    if (_isFinalizing) {
      return;
    }

    HapticFeedback.selectionClick();
    _hapticService?.selection();

    final sessionId = ++_sessionId;
    _watchdogTimer?.cancel();
    _finalizeTimer?.cancel();
    _postSpeechTimer?.cancel();

    setState(() {
      _isListening = true;
      _isFinalizing = false;
      _heardWord = null;
      _errorMessage = null;
      _latestCandidates = const [];
      _isVerified = null;
      _soundLevel.value = -50.0;
    });

    final ok = await service.initializeStt();
    if (!mounted || sessionId != _sessionId) return;
    if (!ok) {
      _markFailed(
        sessionId,
        service,
        stopEngine: false,
        customError:
            _friendlyErrorMessage(service) ??
            'Mic permission needed • Tap to retry',
      );
      return;
    }

    // Comfortable 10s watchdog giving non-native learners plenty of time to process & vocalize.
    _watchdogTimer = Timer(const Duration(seconds: 10), () {
      if (mounted && sessionId == _sessionId && _isListening) {
        _stopListeningAndEvaluate();
      }
    });

    try {
      await service.listen(
        localeId: 'en-US',
        listenMode: ListenMode.confirmation,
        pauseFor: const Duration(seconds: 4),
        onSoundLevelChange: (level) {
          if (mounted && sessionId == _sessionId && _isListening) {
            _soundLevel.value = level;
          }
        },
        onResult: (candidates, isFinal) {
          if (!mounted || sessionId != _sessionId) return;

          if (candidates.isNotEmpty) {
            _latestCandidates = candidates;
            _heardWord = candidates.first;

            if (_checkSpeechMatch(candidates, widget.targetWord)) {
              _markVerified(sessionId, service);
              return;
            }

            if (isFinal) {
              _markFailed(sessionId, service);
            } else {
              // Intermediate partial recognition: show live heard feedback and
              // finalize 1.8s after the last speech update so learners don't wait 4-10s.
              _postSpeechTimer?.cancel();
              _postSpeechTimer = Timer(const Duration(milliseconds: 1800), () {
                if (mounted && sessionId == _sessionId && _isListening) {
                  _stopListeningAndEvaluate();
                }
              });
              setState(() {});
            }
          }
        },
        onDone: () {
          if (!mounted || sessionId != _sessionId) return;
          if (_latestCandidates.isNotEmpty &&
              _checkSpeechMatch(_latestCandidates, widget.targetWord)) {
            _markVerified(sessionId, service);
          } else {
            _markFailed(sessionId, service, stopEngine: false);
          }
        },
      );
    } catch (_) {
      if (mounted && sessionId == _sessionId) {
        _markFailed(sessionId, service, stopEngine: false);
      }
    }
  }

  Widget _buildMiniSoundBars() {
    return ValueListenableBuilder<double>(
      valueListenable: _soundLevel,
      builder: (context, level, _) {
        double normalized;
        if (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS) {
          normalized = (level + 50) / 50.0;
        } else {
          normalized = (level + 2) / 12.0;
        }
        normalized = normalized.clamp(0.15, 1.0);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final factor = const [0.6, 1.0, 0.7][i];
            return AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              margin: EdgeInsets.symmetric(horizontal: 1.w),
              width: 2.5.w,
              height: 5.h + (10.h * normalized * factor),
              decoration: BoxDecoration(
                color: AppColors.rose500,
                borderRadius: BorderRadius.circular(2.r),
              ),
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isVerified == true) {
      return GestureDetector(
        onTap: () {},
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: AppColors.emerald500.withValues(
              alpha: widget.isDark ? 0.2 : 0.12,
            ),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: AppColors.emerald500.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 16.r,
                color: AppColors.emerald500,
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  'Pronunciation Verified ✓',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: widget.isDark
                        ? AppColors.emerald400
                        : AppColors.emerald600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isListening) {
      final hasLiveWords =
          _heardWord != null && _heardWord!.trim().isNotEmpty;
      final label = hasLiveWords
          ? 'Heard "$_heardWord"...'
          : 'Listening... Say "${widget.targetWord.toUpperCase()}"';

      return ScaleButton(
        debounceDuration: const Duration(milliseconds: 180),
        onTap: _toggleListening,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: AppColors.rose500.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.rose500),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMiniSoundBars(),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.rose500,
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              Icon(
                Icons.stop_circle_outlined,
                size: 16.r,
                color: AppColors.rose500,
              ),
            ],
          ),
        ),
      );
    }

    if (_isFinalizing) {
      return GestureDetector(
        onTap: () {},
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: widget.isDark
                ? AppColors.indigo500.withValues(alpha: 0.18)
                : AppColors.indigo500.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: AppColors.indigo500.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14.r,
                height: 14.r,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: widget.isDark
                      ? AppColors.indigo400
                      : AppColors.indigo600,
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  'Checking pronunciation...',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: widget.isDark
                        ? AppColors.indigo400
                        : AppColors.indigo600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isVerified == false) {
      final hasRealWord =
          _heardWord != null &&
          _heardWord != 'No speech detected' &&
          _heardWord!.trim().isNotEmpty;
      final retryText = _errorMessage ??
          (hasRealWord
              ? 'Heard "$_heardWord" • Tap to retry'
              : 'No speech detected • Tap to retry');

      return ScaleButton(
        debounceDuration: const Duration(milliseconds: 180),
        onTap: _toggleListening,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: AppColors.rose500.withValues(
              alpha: widget.isDark ? 0.2 : 0.12,
            ),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: AppColors.rose500.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.replay_rounded, size: 16.r, color: AppColors.rose500),
              SizedBox(width: 6.w),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    retryText,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.rose500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 180),
      onTap: _toggleListening,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: widget.isDark
              ? AppColors.indigo500.withValues(alpha: 0.15)
              : AppColors.indigo500.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: widget.isDark
                ? AppColors.indigo500.withValues(alpha: 0.35)
                : AppColors.indigo500.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mic_none_rounded,
              size: 16.r,
              color: widget.isDark ? AppColors.indigo400 : AppColors.indigo600,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                'Practice Speaking',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: widget.isDark
                      ? AppColors.indigo400
                      : AppColors.indigo600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
