import 'package:vowl/core/theme/app_colors.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:confetti/confetti.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color93c5fd = Color(0xFF93C5FD);
  static const Color color1d4ed8 = Color(0xFF1D4ED8);
  static const Color color1e3a8a = Color(0xFF1E3A8A);
  static const Color color60a5fa = Color(0xFF60A5FA);
}

/// Introductory onboarding screen that guides the user through hatching
/// their Vowl companion using a stylized animated egg.
class HatchingPage extends StatefulWidget {
  /// The display name of the user being onboarded.
  final String userName;
  const HatchingPage({super.key, required this.userName});

  @override
  State<HatchingPage> createState() => _HatchingPageState();
}

class _HatchingPageState extends State<HatchingPage> {
  /// 0: Egg shown | 1: Cracking | 2: Hatched | 3: Introduction
  final ValueNotifier<int> _stage = ValueNotifier(0);
  final ValueNotifier<bool> _typewriterStarted = ValueNotifier(false);
  final ValueNotifier<bool> _showFullText = ValueNotifier(false);
  final ConfettiController _confettiController = ConfettiController(
    duration: const Duration(seconds: 3),
  );
  Timer? _hatchTimer;
  Timer? _ttsStartFallbackTimer;
  void Function()? _ttsSpeakingListener;

  @override
  void initState() {
    super.initState();
    _preWarmTtsEngine();
    BuddyAvatar.precache('vowl_prime', emotion: 'happy').catchError((_) {});
  }

  @override
  void dispose() {
    _hatchTimer?.cancel();
    _ttsStartFallbackTimer?.cancel();
    try {
      if (sl.isRegistered<TtsService>() && _ttsSpeakingListener != null) {
        sl<TtsService>().isSpeakingNotifier.removeListener(
          _ttsSpeakingListener!,
        );
      }
      if (sl.isRegistered<TtsService>()) {
        sl<TtsService>().stop();
      }
    } catch (_) {}
    _confettiController.dispose();
    _typewriterStarted.dispose();
    _showFullText.dispose();
    _stage.dispose();
    super.dispose();
  }

  /// Pre-warms the native TTS engine, voice list, and preferences in the background
  /// while the user is viewing and tapping the egg, removing the 1-2s delay.
  Future<void> _preWarmTtsEngine() async {
    try {
      if (!sl.isRegistered<TtsService>()) return;
      final locale = sl.isRegistered<LocaleService>()
          ? sl<LocaleService>().currentLocale
          : const Locale('en');
      final nonEnglishTag = _mapNonEnglishTtsLanguage(locale.languageCode);
      if (nonEnglishTag != null) {
        await sl<TtsService>().preWarm(locale: nonEnglishTag);
      } else {
        final preset = await TtsVoiceHelper.getSavedPreset();
        await sl<TtsService>().preWarm(
          locale: TtsVoiceHelper.resolveLocaleForPreset(preset),
          preset: preset,
        );
      }
    } catch (_) {}
  }

  /// Maps non-English UI locales to their matching TTS language tags.
  /// Returns `null` for English or unknown codes so the user's selected
  /// pronunciation preset (e.g. `en-IN`, `en-GB`, `en-AU`, `en-US`) applies.
  String? _mapNonEnglishTtsLanguage(String languageCode) {
    const map = {
      'hi': 'hi-IN',
      'es': 'es-ES',
      'pt': 'pt-BR',
      'ar': 'ar-SA',
      'fr': 'fr-FR',
      'ru': 'ru-RU',
      'zh': 'zh-CN',
      'ko': 'ko-KR',
      'ja': 'ja-JP',
      'de': 'de-DE',
      'ml': 'ml-IN',
      'kn': 'kn-IN',
      'ta': 'ta-IN',
      'te': 'te-IN',
      'mr': 'mr-IN',
      'bn': 'bn-IN',
      'gu': 'gu-IN',
    };
    return map[languageCode];
  }

  void _onTapEgg() {
    if (_stage.value == 0) {
      sl<HapticService>().selection();
      _stage.value = 1;
      _preWarmTtsEngine();

      _hatchTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) {
          sl<HapticService>().success();
          _stage.value = 2;
          _confettiController.play();
          _speakIntroduction();
        }
      });
    } else if (_stage.value == 2) {
      _stage.value = 3;
    }
  }

  /// Localized intro message using the user's name and active starter buddy name.
  String _getIntroMessage(BuildContext context) {
    final trimmed = widget.userName.trim();
    final safeUserName = trimmed.isNotEmpty
        ? trimmed
        : context.tr('routes.default_traveler_name', fallback: 'friend');
    final buddyName = VowlAssets.getMascotName('vowl_prime');
    return context.tr(
      'hatching.intro_message',
      fallback:
          "Hoot! I'm $buddyName, your learning buddy. Welcome to Vowl, {0}! We're not just here to beat levels, we're here to master English together. Let's start your journey!",
      args: [safeUserName],
    );
  }

  void _startTypewriter() {
    _ttsStartFallbackTimer?.cancel();
    if (mounted && !_typewriterStarted.value) {
      _typewriterStarted.value = true;
    }
  }

  Future<void> _speakIntroduction() async {
    if (!mounted) return;

    // Check if the user has globally muted sound / TTS
    final prefs = sl.isRegistered<SharedPreferences>()
        ? sl<SharedPreferences>()
        : null;
    final bool isMuted = !(prefs?.getBool('sound_enabled') ?? true);

    if (isMuted) {
      // Sound is muted: begin typewriter animation immediately without waiting
      _startTypewriter();
      return;
    }

    // Safety fallback: if hardware audio playback takes longer than 1500ms
    // or native TTS engine fails to fire start handler, start typewriter automatically
    // so dialogue text is never stuck.
    _ttsStartFallbackTimer?.cancel();
    _ttsStartFallbackTimer = Timer(
      const Duration(milliseconds: 1500),
      _startTypewriter,
    );

    try {
      if (sl.isRegistered<TtsService>()) {
        final tts = sl<TtsService>();

        _ttsSpeakingListener = () {
          try {
            if (tts.isSpeaking) {
              if (_ttsSpeakingListener != null) {
                tts.isSpeakingNotifier.removeListener(_ttsSpeakingListener!);
                _ttsSpeakingListener = null;
              }
              _startTypewriter();
            }
          } catch (_) {
            _startTypewriter();
          }
        };

        if (tts.isSpeaking) {
          _startTypewriter();
        } else {
          try {
            tts.isSpeakingNotifier.addListener(_ttsSpeakingListener!);
          } catch (_) {
            _startTypewriter();
          }
        }

        final introMessage = _getIntroMessage(context);
        final locale = sl.isRegistered<LocaleService>()
            ? sl<LocaleService>().currentLocale
            : const Locale('en');
        final nonEnglishTag = _mapNonEnglishTtsLanguage(locale.languageCode);
        final String ttsLang;
        if (nonEnglishTag != null) {
          ttsLang = nonEnglishTag;
        } else {
          final preset = await TtsVoiceHelper.getSavedPreset();
          ttsLang = TtsVoiceHelper.resolveLocaleForPreset(preset);
        }
        if (!mounted) return;

        await tts.speak(
          introMessage.replaceAll('—', ', '),
          locale: ttsLang,
          rate: TtsVoiceHelper.scaleExplicitRate(0.5),
        );
      } else {
        _startTypewriter();
      }
    } catch (e) {
      _startTypewriter();
      if (kDebugMode) debugPrint('HatchingPage: TTS speak failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // FIX (H1): System UI adapts to theme instead of forcing light.
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isMidnight
            ? Colors.black
            : (isDark ? AppColors.slate900 : AppColors.white),
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: isMidnight
            ? Colors.black
            : (isDark ? AppColors.slate900 : AppColors.white),
        body: ValueListenableBuilder<int>(
          valueListenable: _stage,
          builder: (context, currentStage, child) {
            return Stack(
              children: [
                const MeshGradientBackground(),
                SafeArea(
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
                              vertical: 24.h,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const SizedBox.shrink(),
                                // Main focus: egg / mascot + status text
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildMascotStage(context, currentStage),
                                    SizedBox(height: 48.h),
                                    _buildStatusText(context, currentStage),
                                  ],
                                ),
                                // Bottom CTA â€” pre-allocated height prevents CLS
                                Padding(
                                  padding: EdgeInsets.only(bottom: 16.h),
                                  child: AnimatedSize(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    child: currentStage >= 2
                                        ? _buildGetStartedButton(context)
                                        : SizedBox(height: 60.h),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Align(
                  alignment: Alignment.center,
                  child: ConfettiWidget(
                    confettiController: _confettiController,
                    blastDirectionality: BlastDirectionality.explosive,
                    shouldLoop: false,
                    colors: const [
                      Colors.green,
                      Colors.blue,
                      Colors.pink,
                      Colors.orange,
                      Colors.purple,
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMascotStage(BuildContext context, int currentStage) {
    return GestureDetector(
      onTap: _onTapEgg,
      child: Semantics(
        // FIX (HIGH-2): Semantics label now goes through the l10n system.
        label: currentStage < 2
            ? context.tr(
                'hatching.egg_semantics',
                fallback: 'An egg is hatching',
              )
            : context.tr(
                'hatching.mascot_semantics',
                fallback: 'Mascot hatched',
              ),
        button: currentStage < 2,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (currentStage < 2)
              _buildEgg(currentStage)
            else ...[
              Container(
                width: 154.r.clamp(112, 196).toDouble(),
                height: 154.r.clamp(112, 196).toDouble(),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.indigo500.withValues(alpha: 0.24),
                      Colors.transparent,
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 450.ms).scale(
                begin: const Offset(0.6, 0.6),
                end: const Offset(1.0, 1.0),
                duration: 600.ms,
                curve: Curves.easeOutBack,
              ),
              VowlMascot(
                state: VowlMascotState.happy,
                useFloatingAnimation: true,
                size: 132.r.clamp(96, 172).toDouble(),
              )
                  .animate()
                  .scale(duration: 600.ms, curve: Curves.elasticOut)
                  .then()
                  .shimmer(
                    duration: 900.ms,
                    color: Colors.white.withValues(alpha: 0.28),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEgg(int currentStage) {
    // FIX (RESPONSIVENESS): Use LayoutBuilder-aware sizing instead of pure
    // .r values. On a 320px-wide phone, 180.r is fine, but capping at
    // 200px wide and 270px tall prevents overflow on unusual aspect ratios.
    final eggW = (180.r).clamp(0.0, MediaQuery.of(context).size.width * 0.50);
    final eggH = eggW * (240 / 180);

    return Container(
          width: eggW,
          height: eggH,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              topLeft: Radius.elliptical(eggW / 2, eggH * 0.583),
              topRight: Radius.elliptical(eggW / 2, eggH * 0.583),
              bottomLeft: Radius.elliptical(eggW / 2, eggH * 0.417),
              bottomRight: Radius.elliptical(eggW / 2, eggH * 0.417),
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.4),
              width: 1.5,
            ),
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.35),
              radius: 0.85,
              colors: [
                Colors.white.withValues(alpha: 0.7),
                _LocalPalette.color93c5fd.withValues(alpha: 0.4),
                _LocalPalette.color1d4ed8.withValues(alpha: 0.5),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: _LocalPalette.color1e3a8a.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: _LocalPalette.color60a5fa.withValues(alpha: 0.15),
                blurRadius: 10,
                spreadRadius: -2,
              ),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  Icons.auto_awesome,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 44.r,
                ),
              ),
              if (currentStage == 1)
                Positioned.fill(child: CustomPaint(painter: EggCrackPainter())),
            ],
          ),
        )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: -10, end: 10, duration: 2000.ms, curve: Curves.easeInOut)
        // FIX (H8): Pulsing glow as tap affordance when egg is untapped (stage 0)
        .shimmer(
          color: currentStage == 0
              ? Colors.white.withValues(alpha: 0.25)
              : Colors.transparent,
          duration: 2500.ms,
        )
        .shake(hz: currentStage == 1 ? 10 : 0, duration: 1500.ms);
  }

  Widget _buildStatusText(BuildContext context, int currentStage) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // FIX (H4): Text color adapts to theme
    final textColor = isDark
        ? Colors.white.withValues(alpha: 0.85)
        : AppColors.slate700;
    final subtleColor = isDark ? Colors.white60 : Colors.blueGrey;

    if (currentStage >= 2) {
      final introMessage = _getIntroMessage(context);
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: GestureDetector(
          onTap: () {
            // Tapping dialogue card reveals full text immediately for fast readers
            _showFullText.value = true;
          },
          child: ValueListenableBuilder<bool>(
            valueListenable: _showFullText,
            builder: (context, showFull, _) {
              return ValueListenableBuilder<bool>(
                valueListenable: _typewriterStarted,
                builder: (context, started, _) {
                  final int targetLength = (!started && !showFull)
                      ? 0
                      : introMessage.length;
                  // Paced at 75ms per character to match 0.5 TTS cadence (~12-13 chars/sec)
                  final int durationMs = showFull
                      ? 0
                      : (introMessage.length * 75);

                  return TweenAnimationBuilder<int>(
                    key: ValueKey(
                      'hatching_status_${currentStage}_${showFull}_$started',
                    ),
                    tween: IntTween(
                      begin: showFull ? introMessage.length : 0,
                      end: targetLength,
                    ),
                    duration: Duration(milliseconds: durationMs),
                    builder: (context, value, child) {
                      return GlassTile(
                        padding: EdgeInsets.all(20.r),
                        borderRadius: BorderRadius.circular(24.r),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.format_quote_rounded,
                                  color: AppColors.indigo500.withValues(
                                    alpha: 0.5,
                                  ),
                                  size: 24.r,
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  VowlAssets.getMascotName('vowl_prime'),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.indigo500,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            ConstrainedBox(
                              constraints: BoxConstraints(minHeight: 50.h),
                              child: Text(
                                introMessage.substring(
                                  0,
                                  value.clamp(0, introMessage.length),
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 16.sp,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      );
    }

    final String text = currentStage == 0
        ? context.tr('hatching.tap_to_begin', fallback: 'Tap to begin')
        : context.tr(
            'hatching.something_happening',
            fallback: 'Something is happening...',
          );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40.w),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 18.sp,
          fontWeight: FontWeight.w600,
          color: subtleColor,
        ),
      ),
    ).animate(key: ValueKey('hatching_status_$currentStage')).fadeIn();
  }

  Widget _buildGetStartedButton(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40.w),
      child: ScaleButton(
        onTap: () {
          try {
            if (sl.isRegistered<TtsService>()) {
              sl<TtsService>().stop();
            }
          } catch (_) {}
          context.go('/home');
        },
        child: Container(
          height: 60.h,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.indigo500,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.indigo500.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            // FIX (HIGH-2): Localised CTA button text.
            context.tr('hatching.enter_world', fallback: 'Start Learning!'),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      // FIX (H6): Reduced delay from 2s to 600ms â€” less user impatience.
    ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2, end: 0);
  }
}

/// Draws the glowing crack lines when the egg is in the cracking stage.
class EggCrackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.amber400
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = AppColors.amber400.withValues(alpha: 0.4)
      ..strokeWidth = 6.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.5, size.height * 0.3)
      ..lineTo(size.width * 0.45, size.height * 0.45)
      ..lineTo(size.width * 0.55, size.height * 0.58)
      ..lineTo(size.width * 0.48, size.height * 0.72);

    final path2 = Path()
      ..moveTo(size.width * 0.45, size.height * 0.45)
      ..lineTo(size.width * 0.3, size.height * 0.48)
      ..lineTo(size.width * 0.22, size.height * 0.52);

    final path3 = Path()
      ..moveTo(size.width * 0.55, size.height * 0.58)
      ..lineTo(size.width * 0.72, size.height * 0.56)
      ..lineTo(size.width * 0.8, size.height * 0.62);

    for (final p in [path, path2, path3]) {
      canvas.drawPath(p, glowPaint);
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
