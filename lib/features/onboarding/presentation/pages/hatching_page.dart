import 'dart:async';

import 'package:confetti/confetti.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/progressive_egg_widget.dart';

/// Introductory onboarding screen that guides the user through hatching
/// their level-matched Vowl companion from the cracked egg.
class HatchingPage extends StatefulWidget {
  /// The display name of the user being onboarded.
  final String userName;

  const HatchingPage({super.key, required this.userName});

  @override
  State<HatchingPage> createState() => _HatchingPageState();
}

class _HatchingPageState extends State<HatchingPage> {
  /// 0: Cracked Egg shown | 1: Bursting | 2: Hatched | 3: Introduction
  final ValueNotifier<int> _stage = ValueNotifier(0);
  final ValueNotifier<bool> _typewriterStarted = ValueNotifier(false);
  final ValueNotifier<bool> _showFullText = ValueNotifier(false);
  final ConfettiController _confettiController = ConfettiController(
    duration: const Duration(seconds: 3),
  );
  Timer? _hatchTimer;
  Timer? _hatchPulseMidTimer;
  Timer? _hatchPulsePeakTimer;
  Timer? _ttsStartFallbackTimer;
  void Function()? _ttsSpeakingListener;

  late final SkillTier _skillTier;
  late final String _matchedMascotId;
  late final int _starterCoins;
  String? _buddyNickname;

  String get _effectiveUserName {
    final cachedNick = PreAuthOnboardingCache.userNicknameCached;
    if (cachedNick != null && cachedNick.isNotEmpty) {
      return cachedNick;
    }
    final trimmed = widget.userName.trim();
    if (trimmed.isNotEmpty &&
        trimmed.toLowerCase() != 'traveler' &&
        trimmed.toLowerCase() != 'learner') {
      return trimmed;
    }
    return context.tr('routes.default_traveler_name', fallback: 'friend');
  }

  String get _effectiveBuddyName {
    final custom = _buddyNickname?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return VowlAssets.getMascotName(_matchedMascotId, context: context);
  }

  bool _checkAuthenticated(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.status ==
          AuthStatus.authenticated;
    } catch (_) {
      try {
        return sl.isRegistered<AuthBloc>() &&
            sl<AuthBloc>().state.status == AuthStatus.authenticated;
      } catch (_) {
        return false;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _skillTier = PreAuthOnboardingCache.skillTierCached ?? SkillTier.beginner;
    _matchedMascotId = VowlAssets.resolveMascotKey(
      PreAuthOnboardingCache.matchedMascotIdCached ??
          _skillTier.matchedMascotId,
    );
    _starterCoins = PreAuthOnboardingCache.starterCoinsCached > 0
        ? PreAuthOnboardingCache.starterCoinsCached
        : _skillTier.starterCoins;
    _buddyNickname = PreAuthOnboardingCache.buddyNicknameCached;

    _preWarmTtsEngine();
    _triggerSound((s) => s.precacheEggSounds());
    BuddyAvatar.precache(_matchedMascotId, emotion: 'happy').catchError((_) {});
  }

  @override
  void dispose() {
    _hatchTimer?.cancel();
    _hatchPulseMidTimer?.cancel();
    _hatchPulsePeakTimer?.cancel();
    _ttsStartFallbackTimer?.cancel();
    try {
      if (_stage.value == 1 && sl.isRegistered<SoundService>()) {
        unawaited(sl<SoundService>().stopAudio());
      }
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
      final nonEnglishTag =
          TtsVoiceHelper.canonicalNonEnglishLocale(locale.languageCode);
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

  void _triggerSound(Future<void> Function(SoundService sound) action) {
    try {
      final prefs = sl.isRegistered<SharedPreferences>()
          ? sl<SharedPreferences>()
          : null;
      final isMuted = !(prefs?.getBool('sound_enabled') ?? true);
      if (isMuted) return;
      if (sl.isRegistered<SoundService>()) {
        unawaited(action(sl<SoundService>()));
      }
    } catch (_) {}
  }

  void _onTapEgg() {
    if (_stage.value == 0) {
      try {
        sl<HapticService>().selection();
      } catch (_) {}
      _triggerSound((s) => s.playEggHatchBuildup());
      _stage.value = 1;
      _preWarmTtsEngine();

      // Progressive haptic ticks synced to the shell fracture snaps at 520ms and 960ms.
      _hatchPulseMidTimer?.cancel();
      _hatchPulseMidTimer = Timer(const Duration(milliseconds: 520), () {
        if (!mounted || _stage.value != 1) return;
        try {
          sl<HapticService>().rhythmicTick();
        } catch (_) {}
      });
      _hatchPulsePeakTimer?.cancel();
      _hatchPulsePeakTimer = Timer(const Duration(milliseconds: 960), () {
        if (!mounted || _stage.value != 1) return;
        try {
          sl<HapticService>().heavy();
        } catch (_) {}
      });

      _hatchTimer = Timer(const Duration(milliseconds: 1400), () {
        if (!mounted) return;
        try {
          sl<HapticService>().success();
        } catch (_) {}
        _triggerSound((s) => s.playEggHatchBurst());
        _stage.value = 2;
        _confettiController.play();
        PreAuthOnboardingCache.markHatchingCompleted();
        _speakIntroduction();
      });
    } else if (_stage.value == 2) {
      _stage.value = 3;
    }
  }

  /// Localized level-matched motivational intro using user's name and buddy name.
  String _getIntroMessage(BuildContext context) {
    final safeUserName = _effectiveUserName;
    final buddyName = _effectiveBuddyName;
    final fallback = switch (_skillTier) {
      SkillTier.beginner =>
        "Hoot! I'm $buddyName, welcome $safeUserName. Every fluent speaker starts somewhere—let's build your English step by step.",
      SkillTier.intermediate =>
        "Great start, $safeUserName! I'm $buddyName. You already know the basics—let's practice natural conversation together.",
      SkillTier.advanced =>
        "Sharp ear, $safeUserName! I'm $buddyName. Let's push your fluency further with fast rounds and 1v1 duels.",
    };

    return context.tr(
      _skillTier.motivationL10nKey,
      fallback: fallback,
      args: [buddyName, safeUserName],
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

    final prefs = sl.isRegistered<SharedPreferences>()
        ? sl<SharedPreferences>()
        : null;
    final bool isMuted = !(prefs?.getBool('sound_enabled') ?? true);

    if (isMuted) {
      _startTypewriter();
      return;
    }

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
        final nonEnglishTag =
            TtsVoiceHelper.canonicalNonEnglishLocale(locale.languageCode);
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

  Future<void> _openRenameBuddyDialog() async {
    final result = await BuddyRenameDialog.show(
      context,
      mascotId: _matchedMascotId,
      currentNickname: _buddyNickname,
    );
    if (result == null || !mounted) return;

    final customToSave = result.customNickname;
    await PreAuthOnboardingCache.saveBuddyNickname(customToSave);
    if (mounted && _checkAuthenticated(context)) {
      UserPreferencesSync.syncBuddyNickname(
        customToSave,
        mascotId: _matchedMascotId,
      );
    }
    if (!mounted) return;
    setState(() {
      _buddyNickname = customToSave;
    });
  }

  Future<void> _onTapContinue() async {
    try {
      if (sl.isRegistered<TtsService>()) {
        sl<TtsService>().stop();
      }
    } catch (_) {}

    final isAuthed = _checkAuthenticated(context);

    await PreAuthOnboardingCache.markHatchingCompleted();
    await WelcomeSetupService.completeSetup();

    if (!mounted) return;

    if (!isAuthed) {
      context.go(AppRouter.signupRoute);
      return;
    }

    // Authenticated path: sync preferences & matched buddy, then go Home.
    try {
      final localeService = sl.isRegistered<LocaleService>()
          ? sl<LocaleService>()
          : null;
      final translationService = sl.isRegistered<TranslationService>()
          ? sl<TranslationService>()
          : TranslationService();
      final configuredLang = await translationService
          .getConfiguredLanguageName();
      final targetBcp = TranslationService.bcpCodeForLanguageName(
        configuredLang,
      );
      final preset = await TtsVoiceHelper.getSavedPreset();

      UserPreferencesSync.syncCompletedSetup(
        appLocale: localeService?.currentLocale.languageCode,
        translationTargetLang: targetBcp,
        ttsVoicePreset: preset.id,
        skillTier: _skillTier.id,
        placementScore: PreAuthOnboardingCache.placementScoreCached,
        buddyNickname: _buddyNickname,
        vowlMascot: _matchedMascotId,
        starterCoins: _starterCoins,
      );
      await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
    } catch (_) {}

    if (mounted) {
      context.go(AppRouter.homeRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    return AnnotatedRegion<SystemUiOverlayStyle>(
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
      child: PopScope(
        canPop: false,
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
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: const PreHomeStepHeader(currentStep: 3),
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
                                          children: [
                                            _buildTierAndGiftRow(
                                              context,
                                              currentStage,
                                              isDark,
                                            ),
                                            SizedBox(height: 20.h),
                                            _buildMascotStage(
                                              context,
                                              currentStage,
                                            ),
                                            SizedBox(height: 26.h),
                                            _buildStatusText(
                                              context,
                                              currentStage,
                                            ),
                                            Padding(
                                              padding: EdgeInsets.only(
                                                top: 20.h,
                                                bottom: 12.h,
                                              ),
                                              child: AnimatedSize(
                                                duration: const Duration(
                                                  milliseconds: 300,
                                                ),
                                                curve: Curves.easeInOut,
                                                child: currentStage >= 2
                                                    ? _buildGetStartedButton(
                                                        context,
                                                      )
                                                    : SizedBox(height: 60.h),
                                              ),
                                            ),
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
      ),
    );
  }

  Widget _buildTierAndGiftRow(
    BuildContext context,
    int currentStage,
    bool isDark,
  ) {
    if (currentStage < 2) {
      return Container(
        key: const ValueKey('mystery_egg_badge'),
        padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 6.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: AppColors.indigo500.withValues(alpha: 0.14),
          border: Border.all(
            color: AppColors.indigo500.withValues(alpha: 0.32),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 14.r,
              color: currentStage == 1
                  ? AppColors.amber400
                  : (isDark ? AppColors.indigo400 : AppColors.indigo600),
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                context.tr(
                  'hatching.mystery_egg_badge',
                  fallback: 'Mystery Buddy Inside',
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8.w,
      runSpacing: 6.h,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: AppColors.indigo500.withValues(alpha: 0.16),
            border: Border.all(
              color: AppColors.indigo500.withValues(alpha: 0.35),
            ),
          ),
          child: Text(
            context.tr(
              'hatching.tier_badge',
              fallback:
                  '${context.tr('tiers.${_skillTier.id}', fallback: _skillTier.displayLabel)} Level',
              args: [
                context.tr(
                  'tiers.${_skillTier.id}',
                  fallback: _skillTier.displayLabel,
                ),
              ],
            ),
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.indigo400 : AppColors.indigo600,
            ),
          ),
        )
            .animate()
            .fadeIn(duration: 320.ms)
            .scale(begin: const Offset(0.85, 0.85)),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: AppColors.amber400.withValues(alpha: 0.18),
            border: Border.all(
              color: AppColors.amber400.withValues(alpha: 0.45),
            ),
          ),
          child: Semantics(
            label: '$_starterCoins Starter Coins',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    context.tr(
                      'hatching.starter_gift_badge',
                      fallback: 'Starter $_starterCoins',
                      args: ['$_starterCoins'],
                    ),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.amber400 : AppColors.amber600,
                    ),
                  ),
                ),
                SizedBox(width: 4.w),
                Icon(
                  LucideIcons.coins,
                  size: 14.r,
                  color: isDark ? AppColors.gold : AppColors.amber600,
                ),
              ],
            ),
          ),
        )
            .animate()
            .fadeIn(delay: 90.ms, duration: 350.ms)
            .scale(begin: const Offset(0.85, 0.85)),
      ],
    );
  }

  Widget _buildMascotStage(BuildContext context, int currentStage) {
    if (currentStage < 2) {
      return ProgressiveEggWidget(
        crackStage: currentStage == 0 ? 2 : 3,
        width: 170.r,
        isShaking: currentStage == 1,
        dramaticHatch: true,
        showCuriousEyes: true,
        onTap: _onTapEgg,
        semanticsLabel: context.tr(
          'hatching.egg_semantics',
          fallback: 'An egg is hatching',
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTapEgg,
      child: Semantics(
        label: context.tr(
          'hatching.mascot_semantics',
          fallback: 'Mascot hatched',
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 164.r.clamp(116, 204).toDouble(),
              height: 164.r.clamp(116, 204).toDouble(),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    VowlAssets.getItemColor(
                      _matchedMascotId,
                    ).withValues(alpha: 0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            )
                .animate()
                .fadeIn(duration: 450.ms)
                .scale(
                  begin: const Offset(0.6, 0.6),
                  end: const Offset(1.0, 1.0),
                  duration: 600.ms,
                  curve: Curves.easeOutBack,
                ),
            EggShellBurstOverlay(
              size: 196.r.clamp(140, 240).toDouble(),
            ),
            BuddyAvatar(
              buddyKey: _matchedMascotId,
              emotion: 'happy',
              size: 138.r.clamp(98, 176).toDouble(),
            )
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .then()
                .shimmer(
                  duration: 900.ms,
                  color: Colors.white.withValues(alpha: 0.28),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusText(BuildContext context, int currentStage) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? Colors.white.withValues(alpha: 0.85)
        : AppColors.slate700;
    final subtleColor = isDark ? Colors.white60 : Colors.blueGrey;

    if (currentStage >= 2) {
      final introMessage = _getIntroMessage(context);
      return Column(
        children: [
          GestureDetector(
            onTap: () {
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
                                    size: 22.r,
                                  ),
                                  SizedBox(width: 6.w),
                                  Flexible(
                                    child: Text(
                                      _effectiveBuddyName,
                                      textAlign: TextAlign.center,
                                      softWrap: true,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.indigo500,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  BuddyEditChip(onTap: _openRenameBuddyDialog),
                                ],
                              ),
                              SizedBox(height: 10.h),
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
                                    fontSize: 15.5.sp,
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
          SizedBox(height: 10.h),
          Text(
            context.tr(
              'hatching.switch_buddies_note',
              fallback:
                  'All 4 starter buddies are yours to switch anytime in Buddy Room.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              color: subtleColor,
            ),
          ),
        ],
      );
    }

    final String text = currentStage == 0
        ? context.tr(
            'hatching.tap_to_hatch_ready',
            fallback: 'Egg cracked! Tap to hatch your buddy!',
          )
        : context.tr(
            'hatching.something_happening',
            fallback: 'Something is happening...',
          );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 18.sp,
          fontWeight: FontWeight.w700,
          color: subtleColor,
        ),
      ),
    ).animate(key: ValueKey('hatching_status_$currentStage')).fadeIn();
  }

  Widget _buildGetStartedButton(BuildContext context) {
    final ctaLabel = _checkAuthenticated(context)
        ? context.tr('hatching.enter_world', fallback: 'Start Learning!')
        : context.tr(
            'hatching.save_buddy_cta',
            fallback: 'Save $_effectiveBuddyName & Start',
            args: [_effectiveBuddyName],
          );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: ScaleButton(
        onTap: _onTapContinue,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: 56.h),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.indigo600, AppColors.indigo500],
              ),
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.indigo500.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              ctaLabel,
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0);
  }
}
