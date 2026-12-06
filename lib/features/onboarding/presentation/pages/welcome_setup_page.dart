import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_brand_badge.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_decoration.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/settings/presentation/widgets/language_picker_sheet.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

/// Single-screen first-time welcome setup shown once after registration
/// (or once for legacy returning accounts that have not yet configured these
/// account preferences), pre-filled with detected or restored settings.
class WelcomeSetupPage extends StatefulWidget {
  final String userName;
  final bool isReturningUser;

  const WelcomeSetupPage({
    super.key,
    this.userName = 'Traveler',
    this.isReturningUser = false,
  });

  @override
  State<WelcomeSetupPage> createState() => _WelcomeSetupPageState();
}

class _WelcomeSetupPageState extends State<WelcomeSetupPage> {
  String? _translationLangName;
  TtsVoicePreset _voicePreset = TtsVoicePreset.clearGuide;
  bool _isPlayingVoice = false;
  int _voiceTestToken = 0;
  bool _isContinuing = false;
  final TextEditingController _nicknameController = TextEditingController();
  final FocusNode _nicknameFocus = FocusNode();

  LocaleService? get _localeService =>
      di.sl.isRegistered<LocaleService>() ? di.sl<LocaleService>() : null;

  @override
  void initState() {
    super.initState();
    WelcomeSetupService.markPending();
    final existingNick = PreAuthOnboardingCache.userNicknameCached;
    if (existingNick != null && existingNick.isNotEmpty) {
      _nicknameController.text = existingNick;
    } else if (widget.userName.trim().isNotEmpty &&
        widget.userName.trim().toLowerCase() != 'traveler' &&
        widget.userName.trim().toLowerCase() != 'learner') {
      _nicknameController.text = widget.userName.trim();
    }
    _initPreferences();
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _nicknameFocus.dispose();
    _voiceTestToken++;
    _stopActiveVoice();
    super.dispose();
  }

  Future<void> _initPreferences() async {
    await _autoDetectAppLocaleIfUnset();
    await Future.wait([
      _loadTranslationLanguage(),
      _loadVoicePreset(),
    ]);
  }

  Future<void> _loadVoicePreset() async {
    try {
      final preset = await TtsVoiceHelper.getSavedPreset();
      if (!mounted) return;
      setState(() {
        _voicePreset = preset;
      });
      if (di.sl.isRegistered<TtsService>()) {
        unawaited(di.sl<TtsService>().preWarm(preset: preset));
      }
    } catch (_) {}
  }

  Future<void> _stopActiveVoice() async {
    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().stop();
      }
    } catch (_) {}
  }

  Future<void> _autoDetectAppLocaleIfUnset() async {
    final localeService = _localeService;
    if (localeService == null) return;
    final hasExplicit = await WelcomeSetupService.hasSavedAppLocale();
    if (hasExplicit) return;

    final systemLocale = PlatformDispatcher.instance.locale;
    final detected = WelcomeSetupService.detectSupportedLocale(systemLocale);
    if (detected.locale.languageCode !=
        localeService.currentLocale.languageCode) {
      await localeService.setLocale(detected.locale, syncRemote: false);
    }
  }

  Future<void> _loadTranslationLanguage() async {
    try {
      final service = di.sl.isRegistered<TranslationService>()
          ? di.sl<TranslationService>()
          : TranslationService();
      final configured = await service.getConfiguredLanguageName();
      if (!mounted) return;
      setState(() {
        _translationLangName = configured;
      });
    } catch (_) {}
  }

  Future<void> _openAppLanguagePicker() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    await LanguagePickerSheet.show(context);
  }

  Future<void> _openTranslationLanguagePicker() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    final picked = await LanguageSelectionBottomSheet.show(
      context,
      currentLanguage: _translationLangName,
    );
    if (picked != null && picked.isNotEmpty) {
      await FeatureBadgeService.markSeen(
        FeatureBadgeService.translationLanguage,
      );
    }
    if (!mounted) return;
    await _loadTranslationLanguage();
  }

  Future<void> _openPronunciationVoicePicker() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    if (_isPlayingVoice) {
      _voiceTestToken++;
      await _stopActiveVoice();
      if (mounted) {
        setState(() => _isPlayingVoice = false);
      }
    }
    if (!mounted) return;
    final picked = await TtsVoiceSelectionBottomSheet.show(
      context,
      currentPreset: _voicePreset,
      showUpgradePaywall: false,
    );
    await FeatureBadgeService.markSeen(FeatureBadgeService.voicePreset);
    await VoiceDiscoveryService.markSeen();
    if (!mounted) return;
    final resolved = picked ?? await TtsVoiceHelper.getSavedPreset();
    if (!mounted) return;
    setState(() {
      _voicePreset = resolved;
    });
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(preset: resolved));
    }
  }

  Future<void> _testPronunciationVoice() async {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    if (_isPlayingVoice) {
      _voiceTestToken++;
      await _stopActiveVoice();
      if (mounted) {
        setState(() => _isPlayingVoice = false);
      }
      return;
    }

    final token = ++_voiceTestToken;
    setState(() => _isPlayingVoice = true);
    try {
      final tts = di.sl.isRegistered<TtsService>()
          ? di.sl<TtsService>()
          : TtsService();
      await tts.previewPreset(
        _voicePreset,
        onDone: () {
          if (mounted && _voiceTestToken == token) {
            setState(() => _isPlayingVoice = false);
          }
        },
        onError: (_) {
          if (mounted && _voiceTestToken == token) {
            setState(() => _isPlayingVoice = false);
          }
        },
      );
    } catch (_) {
      if (mounted && _voiceTestToken == token) {
        setState(() => _isPlayingVoice = false);
      }
    }
  }

  bool _isAuthenticated(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.status ==
          AuthStatus.authenticated;
    } catch (_) {
      try {
        return di.sl.isRegistered<AuthBloc>() &&
            di.sl<AuthBloc>().state.status == AuthStatus.authenticated;
      } catch (_) {
        return false;
      }
    }
  }

  Future<void> _finishSetup() async {
    if (_isContinuing) return;
    _isContinuing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    _voiceTestToken++;
    if (_isPlayingVoice) {
      await _stopActiveVoice();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().success();
    } else {
      HapticFeedback.lightImpact();
    }
    await WelcomeSetupService.completeSetup();
    final enteredNick = _nicknameController.text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    await PreAuthOnboardingCache.saveUserNickname(
      enteredNick.isNotEmpty ? enteredNick : null,
    );

    final targetBcp = TranslationService.bcpCodeForLanguageName(
      _translationLangName,
    );
    UserPreferencesSync.syncCompletedSetup(
      appLocale: _localeService?.currentLocale.languageCode,
      translationTargetLang: targetBcp,
      ttsVoicePreset: _voicePreset.id,
    );

    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(preset: _voicePreset));
    }
    if (di.sl.isRegistered<TranslationService>()) {
      unawaited(
        di.sl<TranslationService>().preDownloadConfiguredModelIfNeeded(),
      );
    }

    if (!mounted) return;
    if (_shouldSkipHatchingForReturningUser()) {
      context.go(AppRouter.homeRoute);
      return;
    }
    final resolvedName = enteredNick.isNotEmpty ? enteredNick : widget.userName;
    final encoded = Uri.encodeComponent(resolvedName);
    context.go('${AppRouter.eggChallengeRoute}?name=$encoded');
  }

  bool _shouldSkipHatchingForReturningUser() {
    if (widget.isReturningUser) return true;
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        final user = di.sl<AuthBloc>().state.user;
        if (user != null &&
            (user.totalLevelsCompleted > 0 || user.totalExp > 0)) {
          return true;
        }
      }
      if (di.sl.isRegistered<FirebaseAuth>()) {
        final fbUser = di.sl<FirebaseAuth>().currentUser;
        if (WelcomeSetupService.isReturningAccountTimestamps(
          creationTime: fbUser?.metadata.creationTime,
          lastSignInTime: fbUser?.metadata.lastSignInTime,
        )) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final localeService = _localeService;
    if (localeService != null) {
      return ListenableBuilder(
        listenable: localeService,
        builder: (context, _) => _buildScaffold(context, localeService),
      );
    }
    return _buildScaffold(context, null);
  }

  Widget _buildScaffold(BuildContext context, LocaleService? localeService) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final bg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.white);
    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final titleColor = isDark ? Colors.white : AppColors.slate900;
    final subtitleColor = isDark
        ? Colors.white.withValues(alpha: 0.70)
        : AppColors.slate600;
    final noteColor = isDark ? AppColors.slate400 : AppColors.slate500;

    final systemLocale = PlatformDispatcher.instance.locale;
    final fallbackInfo = WelcomeSetupService.detectSupportedLocale(
      systemLocale,
    );
    final currentFlag = localeService?.currentLocaleFlag ?? fallbackInfo.flag;
    final currentLangName =
        localeService?.currentLocaleName ?? fallbackInfo.nativeName;

    final String translationDisplay = _translationLangName != null
        ? '${TranslationService.getFlag(_translationLangName!)} $_translationLangName'
        : context.tr(
            'welcome_setup.translation_prompt',
            fallback: 'Tap to choose',
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: bg,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (!_isAuthenticated(context) &&
              !_shouldSkipHatchingForReturningUser()) {
            context.go(AppRouter.onboardingRoute);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Scaffold(
            backgroundColor: bg,
            resizeToAvoidBottomInset: false,
            body: Stack(
              children: [
                const Positioned.fill(child: MeshGradientBackground()),
                SafeArea(
                  child: Column(
                    children: [
                      if (!_shouldSkipHatchingForReturningUser())
                        Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: const PreHomeStepHeader(currentStep: 1),
                            ),
                          ),
                        ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isCompact = constraints.maxWidth <= 360;
                            final horizontalPadding = isCompact ? 16.w : 20.w;
                            return SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.only(
                                bottom:
                                    MediaQuery.viewInsetsOf(context).bottom +
                                    16.h,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                  minWidth: constraints.maxWidth,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: horizontalPadding,
                                    vertical: 14.h,
                                  ),
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 420,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          const Center(
                                            child: VowlBrandBadge(),
                                          ),
                                          SizedBox(height: 14.h),
                                          Text.rich(
                                            buildVowlBrandTitleSpan(
                                              title: context.tr(
                                                'welcome_setup.title',
                                                fallback:
                                                    "Let's set up your Vowl",
                                              ),
                                              titleColor: titleColor,
                                              brandColor: brandColor,
                                            ),
                                            textAlign: TextAlign.center,
                                            softWrap: true,
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 25.sp,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.5,
                                              height: 1.15,
                                              color: titleColor,
                                            ),
                                          ),
                                          SizedBox(height: 6.h),
                                          Center(
                                            child: ConstrainedBox(
                                              constraints: BoxConstraints(
                                                maxWidth: 285.w.clamp(
                                                  235.0,
                                                  310.0,
                                                ),
                                              ),
                                              child: Text(
                                                context.tr(
                                                  'welcome_setup.subtitle',
                                                  fallback:
                                                      'Choose your languages and learning voice.',
                                                ),
                                                textAlign: TextAlign.center,
                                                softWrap: true,
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 13.5.sp,
                                                  height: 1.4,
                                                  color: subtitleColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (!_shouldSkipHatchingForReturningUser()) ...[
                                            SizedBox(height: 16.h),
                                            Semantics(
                                              label: context.tr(
                                                'welcome_setup.nickname_hint',
                                                fallback:
                                                    'Your nickname (optional)',
                                              ),
                                              textField: true,
                                              child: TextField(
                                                controller:
                                                    _nicknameController,
                                                focusNode: _nicknameFocus,
                                                textInputAction:
                                                    TextInputAction.done,
                                                textCapitalization:
                                                    TextCapitalization.words,
                                                keyboardType:
                                                    TextInputType.name,
                                                autofillHints: const [
                                                  AutofillHints.givenName,
                                                ],
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .allow(
                                                    RegExp(
                                                      r"[\p{L}\s\-']",
                                                      unicode: true,
                                                    ),
                                                  ),
                                                ],
                                                maxLength: 30,
                                                buildCounter: (
                                                  context, {
                                                  required currentLength,
                                                  required isFocused,
                                                  maxLength,
                                                }) => null,
                                                scrollPadding: EdgeInsets.only(
                                                  bottom: 20.h,
                                                ),
                                                onTapOutside: (_) =>
                                                    FocusManager
                                                        .instance
                                                        .primaryFocus
                                                        ?.unfocus(),
                                                onSubmitted: (_) =>
                                                    _nicknameFocus.unfocus(),
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 15.sp,
                                                  fontWeight: FontWeight.w500,
                                                  color: titleColor,
                                                ),
                                                decoration: buildAuthDecoration(
                                                  context: context,
                                                  contrastColor: titleColor,
                                                  hint: context.tr(
                                                    'welcome_setup.nickname_hint',
                                                    fallback:
                                                        'Your nickname (optional)',
                                                  ),
                                                  prefixIcon: Icons
                                                      .person_outline_rounded,
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                    vertical: 15.h,
                                                    horizontal: 18.w,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                  SizedBox(height: 18.h),

                                  // Card 1: App Interface Language (18 languages)
                                  _PreferenceCard(
                                    icon: Icons.language_rounded,
                                    iconColor: AppColors.teal500,
                                    label: context.tr(
                                      'welcome_setup.app_language_label',
                                      fallback: 'App Language',
                                    ),
                                    valueText: '$currentFlag $currentLangName',
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                    isCompact: isCompact,
                                    onTap: _openAppLanguagePicker,
                                  ),
                                  SizedBox(height: 10.h),

                                  // Card 2: Game Text, Hint & Voice Translation (58 languages)
                                  _PreferenceCard(
                                    icon: Icons.g_translate_rounded,
                                    iconColor: AppColors.amber500,
                                    label: context.tr(
                                      'welcome_setup.translation_label',
                                      fallback: 'Text & Voice Translation',
                                    ),
                                    badgeText: context.tr(
                                      'welcome_setup.translation_count_tag',
                                      fallback: '58 Languages',
                                    ),
                                    badgeColor: AppColors.goldSolid,
                                    badgeDarkTextColor: AppColors.goldLight,
                                    badgeLightTextColor: AppColors.goldInk,
                                    valueText: translationDisplay,
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                    isCompact: isCompact,
                                    onTap: _openTranslationLanguagePicker,
                                  ),
                                  SizedBox(height: 10.h),

                                  // Card 3: Pronunciation Voice (all 6 free accents + live test)
                                  _PreferenceCard(
                                    icon: Icons.record_voice_over_rounded,
                                    iconColor: AppColors.indigo500,
                                    label: context.tr(
                                      'welcome_setup.voice_label',
                                      fallback: 'Pronunciation Voice',
                                    ),
                                    badgeText: context.tr(
                                      'welcome_setup.voice_free_tag',
                                      fallback: 'All Free',
                                    ),
                                    badgeColor: AppColors.emerald500,
                                    badgeDarkTextColor: AppColors.emerald400,
                                    badgeLightTextColor: AppColors.emerald600,
                                    valueText: _voicePreset.title,
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                    isCompact: isCompact,
                                    onTap: _openPronunciationVoicePicker,
                                    valueTrailing: _VoiceTestButton(
                                      isPlaying: _isPlayingVoice,
                                      testLabel: context.tr(
                                        'welcome_setup.voice_test',
                                        fallback: 'Test',
                                      ),
                                      playingLabel: context.tr(
                                        'welcome_setup.voice_playing',
                                        fallback: 'Playing',
                                      ),
                                      isDark: isDark,
                                      onTap: _testPronunciationVoice,
                                    ),
                                  ),
                                  SizedBox(height: 24.h),

                                  // Primary Start Learning CTA
                                  ScaleButton(
                                    onTap: _finishSetup,
                                    scaleDown: 0.97,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: 52.h,
                                      ),
                                      child: Container(
                                        alignment: Alignment.center,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 20.w,
                                          vertical: 14.h,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              AppColors.indigo600,
                                              AppColors.indigo500,
                                            ],
                                            begin: Alignment.centerLeft,
                                            end: Alignment.centerRight,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            18.r,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.indigo500
                                                  .withValues(alpha: 0.32),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          _shouldSkipHatchingForReturningUser()
                                              ? context.tr(
                                                  'welcome_setup.start_learning',
                                                  fallback: 'Start Learning!',
                                                )
                                              : context.tr(
                                                  'onboarding.continue',
                                                  fallback: 'Continue',
                                                ),
                                          textAlign: TextAlign.center,
                                          softWrap: true,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 16.sp,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 14.h),
                                  Text(
                                    context.tr(
                                      'welcome_setup.settings_note',
                                      fallback:
                                          'You can change any of these in Settings anytime',
                                    ),
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      height: 1.35,
                                      color: noteColor,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? badgeText;
  final Color? badgeColor;
  final Color? badgeDarkTextColor;
  final Color? badgeLightTextColor;
  final String valueText;
  final bool isDark;
  final bool isMidnight;
  final bool isCompact;
  final VoidCallback onTap;
  final Widget? valueTrailing;

  const _PreferenceCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.badgeText,
    this.badgeColor,
    this.badgeDarkTextColor,
    this.badgeLightTextColor,
    required this.valueText,
    required this.isDark,
    required this.isMidnight,
    required this.isCompact,
    required this.onTap,
    this.valueTrailing,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    final iconBoxSize = isCompact ? 38.r : 42.r;
    final chevronSize = isCompact ? 26.r : 28.r;
    final pillBaseColor = badgeColor ?? AppColors.emerald500;
    final pillTextColor = isDark
        ? (badgeDarkTextColor ?? AppColors.emerald400)
        : (badgeLightTextColor ?? AppColors.emerald600);

    final chevronBadge = Container(
      width: chevronSize,
      height: chevronSize,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.slate100,
        borderRadius: BorderRadius.circular(10.r),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.chevron_right_rounded,
        size: 18.r,
        color: isDark ? Colors.white70 : AppColors.slate600,
      ),
    );

    final isExtremeScale =
        isCompact && MediaQuery.textScalerOf(context).scale(12.0) > 16.5 ||
        MediaQuery.textScalerOf(context).scale(12.0) > 20.0;

    final labelWidget = Text(
      label,
      softWrap: true,
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 11.5.sp,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: isDark ? Colors.white54 : AppColors.slate500,
      ),
    );

    final badgeWidget = badgeText == null
        ? null
        : Container(
            padding: EdgeInsets.symmetric(horizontal: 5.5.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: pillBaseColor.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                color: pillBaseColor.withValues(alpha: 0.24),
                width: 0.8,
              ),
            ),
            child: Text(
              badgeText!,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w600,
                height: 1.15,
                color: pillTextColor,
              ),
            ),
          );

    final valueTextWidget = Text(
      valueText,
      softWrap: true,
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: isCompact ? 14.5.sp : 15.sp,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );

    final cardContent = ConstrainedBox(
      constraints: BoxConstraints(minHeight: isCompact ? 44.h : 46.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: iconBoxSize,
            height: iconBoxSize,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: isDark ? 0.16 : 0.12),
              borderRadius: BorderRadius.circular(13.r),
              border: Border.all(
                color: iconColor.withValues(alpha: isDark ? 0.24 : 0.16),
              ),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: isCompact ? 20.r : 21.r,
            ),
          ),
          SizedBox(width: isCompact ? 10.w : 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                badgeWidget == null
                    ? labelWidget
                    : (isExtremeScale
                          ? Wrap(
                              spacing: 6.w,
                              runSpacing: 4.h,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [labelWidget, badgeWidget],
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.max,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(child: labelWidget),
                                SizedBox(width: 6.w),
                                badgeWidget,
                              ],
                            )),
                SizedBox(height: 3.h),
                valueTrailing == null
                    ? valueTextWidget
                    : (isExtremeScale
                          ? Wrap(
                              spacing: 8.w,
                              runSpacing: 6.h,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [valueTextWidget, valueTrailing!],
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.max,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(child: valueTextWidget),
                                SizedBox(width: 8.w),
                                valueTrailing!,
                              ],
                            )),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          chevronBadge,
        ],
      ),
    );

    final glassTile = GlassTile(
      blur: 0,
      borderRadius: BorderRadius.circular(20.r),
      borderColor: borderColor,
      borderWidth: 1.0,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12.w : 14.w,
        vertical: 13.h,
      ),
      child: cardContent,
    );

    if (valueTrailing == null) {
      return ScaleButton(
        onTap: onTap,
        scaleDown: 0.98,
        child: glassTile,
      );
    }

    return Semantics(
      button: true,
      label: '$label: $valueText',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: glassTile,
      ),
    );
  }
}

class _VoiceTestButton extends StatelessWidget {
  final bool isPlaying;
  final String testLabel;
  final String playingLabel;
  final bool isDark;
  final VoidCallback onTap;

  const _VoiceTestButton({
    required this.isPlaying,
    required this.testLabel,
    required this.playingLabel,
    required this.isDark,
    required this.onTap,
  });

  double _measureTextWidth(
    String text,
    TextStyle style,
    TextDirection textDirection,
    TextScaler textScaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    return painter.width;
  }

  double _measureTextHeight(
    String text,
    TextStyle style,
    TextDirection textDirection,
    TextScaler textScaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    return painter.height;
  }

  @override
  Widget build(BuildContext context) {
    final fgColor = isPlaying
        ? Colors.white
        : (isDark ? AppColors.indigo400 : AppColors.indigo600);
    final activeLabel = isPlaying ? playingLabel : testLabel;
    final textStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 10.5.sp,
      fontWeight: FontWeight.w700,
      height: 1.15,
      color: fgColor,
    );
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final maxLabelWidth = math
        .max(
          _measureTextWidth(testLabel, textStyle, textDirection, textScaler),
          _measureTextWidth(playingLabel, textStyle, textDirection, textScaler),
        )
        .ceilToDouble();
    final maxLabelHeight = math
        .max(
          _measureTextHeight(testLabel, textStyle, textDirection, textScaler),
          _measureTextHeight(
            playingLabel,
            textStyle,
            textDirection,
            textScaler,
          ),
        )
        .ceilToDouble();
    final iconSize = 13.r;
    final iconGap = 3.w;
    final hPad = 7.w;
    final vPad = 2.5.h;
    const borderWidth = 0.9;
    final fixedWidth =
        hPad * 2 + borderWidth * 2 + iconSize + iconGap + maxLabelWidth + 4.0;
    final fixedHeight = math.max(
      22.h,
      vPad * 2 + borderWidth * 2 + math.max(iconSize, maxLabelHeight) + 2.0,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final fitsFixedWidth = fixedWidth <= constraints.maxWidth;
        final width = fitsFixedWidth ? fixedWidth : constraints.maxWidth;
        return ScaleButton(
          onTap: onTap,
          scaleDown: 0.94,
          debounceDuration: const Duration(milliseconds: 150),
          child: Container(
            width: width,
            constraints: BoxConstraints(minHeight: fixedHeight),
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
            decoration: BoxDecoration(
              color: isPlaying
                  ? AppColors.indigo500
                  : AppColors.indigo500.withValues(alpha: isDark ? 0.18 : 0.09),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: AppColors.indigo500.withValues(
                  alpha: isPlaying ? 0.65 : 0.25,
                ),
                width: borderWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: iconSize,
                  color: fgColor,
                ),
                SizedBox(width: iconGap),
                Flexible(
                  child: Text(
                    activeLabel,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: textStyle,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
