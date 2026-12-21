import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/data/services/asset_quest_service.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/connectivity_wrapper.dart';
import 'package:vowl/core/presentation/widgets/global_audio_feedback_listener.dart';
import 'package:vowl/core/presentation/widgets/global_error_boundary.dart';
import 'package:vowl/core/presentation/widgets/insecure_device_screen.dart';
import 'package:vowl/core/presentation/widgets/loading_overlay.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_check_service.dart';
import 'package:vowl/core/utils/consent_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/core/utils/remote_config_service.dart';
import 'package:vowl/core/utils/security_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/production_guard.dart';
import 'package:vowl/core/utils/offline_play_gate_service.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';

import 'firebase_options.dart';

/// Application entry point.
///
/// Orchestrates the boot sequence including:
/// - System UI, status bar, and device orientation constraints.
/// - Parallelized initialization of environment variables, device security checks, and Firebase.
/// - Service locator registration via [di.init].
/// - Global unhandled exception capture with Firebase Crashlytics.
/// - Critical notification routing and locale initialization.
void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Cap decoded raster cache (default is 100 MB) to stay comfortably within Android P90 bitmap/RSS thresholds.
  PaintingBinding.instance.imageCache
    ..maximumSize = 120
    ..maximumSizeBytes = 40 << 20;

  // Edge-to-edge system UI with platform-appropriate brightness (native MainActivity sets transparent bars)
  final brightness = PlatformDispatcher.instance.platformBrightness;
  SystemChrome.setSystemUIOverlayStyle(
    AppTheme.systemUiOverlayStyle(isDark: brightness == Brightness.dark),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // --- Parallelized safe initialization helpers ---

  Future<void> safeLoadDotEnv() async {
    try {
      const env = String.fromEnvironment('ENV', defaultValue: 'development');
      final fileName = env == 'production' ? '.env.production' : '.env';
      try {
        await dotenv.load(fileName: fileName);
      } catch (_) {
        // Fallback to default .env if environment-specific asset is not packaged
        await dotenv.load(fileName: '.env');
      }
      if (kDebugMode) debugPrint('Loaded environment: $fileName');
    } catch (e) {
      if (kDebugMode) debugPrint('Warning: dotenv failed to load: $e');
    }
  }

  Future<bool> safeCheckSecurity() async {
    try {
      return await SecurityService.isDeviceSecure();
    } catch (e) {
      if (kDebugMode) debugPrint('Warning: security check failed: $e');
      // Default to secure to avoid locking out users on check failure.
      return true;
    }
  }

  Future<FirebaseApp?> safeInitializeFirebase() async {
    try {
      return await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Critical: Firebase failed to initialize: $e');
      return null;
    }
  }

  // 1. Parallelize non-dependent core initializations.
  // Kick them off together, then await individually so the results stay
  // strongly typed and reordering the calls can't silently break anything.
  final dotEnvFuture = safeLoadDotEnv();
  final firebaseFuture = safeInitializeFirebase();
  final securityFuture = safeCheckSecurity();
  final onboardingFuture = OnboardingService.loadCached();
  final setupFuture = WelcomeSetupService.loadCached();
  final preAuthPrologueFuture = PreAuthOnboardingCache.loadCached();
  final voiceDiscoveryFuture = VoiceDiscoveryService.loadCached();
  final featureBadgeFuture = FeatureBadgeService.loadCached();
  final voiceStudioFuture = TtsVoiceHelper.loadVoiceStudioSettings();

  await dotEnvFuture;
  final FirebaseApp? firebaseApp = await firebaseFuture;
  final bool isSecure = await securityFuture;
  await onboardingFuture;
  await setupFuture;
  await preAuthPrologueFuture;
  await voiceDiscoveryFuture;
  await featureBadgeFuture;
  await voiceStudioFuture;
  await OfflinePlayGateService.instance.init();

  AppCheckService? appCheckService;

  if (firebaseApp != null) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // SECURITY: Initialize App Check immediately (not deferred) with a 5s
    // timeout and non-blocking background retry so slow/offline boots recover
    // automatically instead of silently dropping App Check for the session.
    appCheckService = AppCheckService();
    await appCheckService.initializeAtBoot();

    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: 50 * 1024 * 1024, // 50 MB
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Warning: Firestore settings failed to apply: $e');
      }
    }
  }

  // 2. Dependency Injection (depends on Firebase)
  try {
    await di.init();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Critical: Dependency Injection failed: $e');
    }
  }

  // 2.5 Security: Verify Production Keys (will throw in release mode if keys are wrong)
  ProductionGuard.checkConfiguration();

  if (!isSecure) {
    runApp(const InsecureDeviceScreen());
    return;
  }

  // 3. Crashlytics — must run after DI so Firestore is ready
  if (firebaseApp != null) {
    try {
      FlutterError.onError = (details) {
        final exception = details.exception;
        if (exception is MissingPluginException) {
          final msg = exception.message;
          if (msg != null && msg.contains('firebase_firestore/transaction')) {
            // Harmless race condition in cloud_firestore stream teardown.
            return;
          }
        }
        // Recoverable visual layout issues should be recorded as non-fatal so
        // they do not artificially tank Crash-Free User metrics in Firebase.
        final isOverflow = details.exceptionAsString().contains('overflowed by');
        if (details.silent || isOverflow) {
          FirebaseCrashlytics.instance.recordFlutterError(details);
        } else {
          FirebaseCrashlytics.instance.recordFlutterFatalError(details);
        }
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        if (error is MissingPluginException) {
          final msg = error.message;
          if (msg != null && msg.contains('firebase_firestore/transaction')) {
            return true;
          }
        }
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Warning: Crashlytics initialization failed: $e');
      }
    }
  }

  // 4. LocaleService
  try {
    final localeService = di.sl<LocaleService>();
    initLocaleServiceReference(localeService);
    await localeService.init();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Warning: LocaleService initialization failed: $e');
    }
  }

  // 5. CRITICAL FIX: NotificationService MUST initialize before the router
  //    evaluates its first redirect. Previously this was deferred by 1.5s in
  //    _initDeferredServices, which meant getInitialMessage() and the
  //    SharedPreferences pending-route check ran AFTER the router had already
  //    consumed pendingDeepLink as null — notification taps from a terminated
  //    state were silently lost.
  try {
    await di.sl<NotificationService>().init();
    await di.sl<NotificationService>().scheduleWeeklyMotivation();
    await di.sl<NotificationService>().scheduleSundayLeagueResetReminder();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Warning: NotificationService initialization failed: $e');
    }
  }

  // Load custom Low Animation Mode override from local preferences
  try {
    final prefs = await SharedPreferences.getInstance();
    VowlMotion.lowAnimationModeOverride.value =
        prefs.getBool('low_animation_mode') ?? false;
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Warning: Failed to load low_animation_mode pref: $e');
    }
  }

  // Eagerly initialize DailyWordsService before first frame so Home screen
  // evaluates completion status with zero frame lag or flicker.
  try {
    if (di.sl.isRegistered<DailyWordsService>()) {
      await di.sl<DailyWordsService>().init();
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Warning: Failed to init DailyWordsService in main: $e');
    }
  }

  runApp(const MyApp());

  // Native splash will be removed dynamically in SplashPage once the image is decoded!

  // 6. Defer heavy SDKs until UI is stable
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future.delayed(const Duration(milliseconds: 1500), () async {
      await _initDeferredServices(
        firebaseApp,
        appCheckService: appCheckService,
      );
    });
  });
}

/// Initializes non-critical services after the first frame is stable.
/// Each service is wrapped individually so a single failure doesn't block others.
Future<void> _initDeferredServices(
  FirebaseApp? firebaseApp, {
  AppCheckService? appCheckService,
}) async {
  Future<void> runSafe(String serviceName, Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e, stack) {
      if (kDebugMode) debugPrint('Error initializing $serviceName: $e');
      if (firebaseApp != null) {
        FirebaseCrashlytics.instance.recordError(
          e,
          stack,
          reason: '$serviceName initialization failed',
        );
      }
    }
  }

  await runSafe('ConsentService', () => ConsentService.requestConsent());
  await Future<void>.delayed(const Duration(milliseconds: 160));
  await runSafe('AdService', () => di.sl<AdService>().init());
  await Future<void>.delayed(const Duration(milliseconds: 160));
  await runSafe(
    'RemoteConfigService',
    () => di.sl<RemoteConfigService>().init(),
  );
  await Future<void>.delayed(const Duration(milliseconds: 160));
  await runSafe('DailyWordsReminder', () async {
    final dailyWordsService = di.sl<DailyWordsService>();
    await dailyWordsService.init();
    final dueWords = dailyWordsService.wordsForReview
        .map((w) => w.word)
        .toList();
    await di.sl<NotificationService>().scheduleDailyWordsReminder(
      dueWords: dueWords,
      streak: dailyWordsService.streak,
    );
  });
  await runSafe('TtsServicePreWarm', () async {
    if (di.sl.isRegistered<TtsService>()) {
      await di.sl<TtsService>().preWarm();
    }
  });
  if (appCheckService != null && !appCheckService.isTokenReady) {
    if (di.sl.isRegistered<NetworkInfo>()) {
      appCheckService.attachConnectivityRecovery(
        di.sl<NetworkInfo>().onStatusChange,
      );
    }
    await runSafe('AppCheckRecovery', () => appCheckService.ensureReady());
  }
  // NotificationService is now initialized in main() before runApp() to
  // ensure pendingDeepLink is set before the router's first redirect.
  // See the CRITICAL FIX comment in main() for details.
}

// ============================================================================
// App widget
// ============================================================================

/// Root application widget that configures global theming, localization,
/// ScreenUtil responsive scaling, and top-level BLoC state providers.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycleListener = AppLifecycleListener(
      onHide: _freeUnusedBitmaps,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Pre-cache downsampled brand badge & starter buddy SVG bytes to avoid jank without inflating bitmap memory.
      precacheImage(
        ResizeImage(
          const AssetImage('assets/images/vowl_logo.webp'),
          width: 192,
          height: 192,
        ),
        context,
      ).catchError((_) {});
      BuddyAvatar.precache('vowl_prime', emotion: 'happy').catchError((_) {});
    });
  }

  void _freeUnusedBitmaps() {
    PaintingBinding.instance.imageCache.clear();
    if (di.sl.isRegistered<TranslationService>()) {
      unawaited(di.sl<TranslationService>().releaseTranslator());
    }
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    PaintingBinding.instance.imageCache.clear();
    svg.cache.clear();
    BuddyAvatar.clearPrecacheCache();
    OpponentBuddy.clearPrecacheCache();
    if (di.sl.isRegistered<AssetQuestService>()) {
      di.sl<AssetQuestService>().clearCache();
    }
    if (di.sl.isRegistered<TranslationService>()) {
      unawaited(di.sl<TranslationService>().releaseTranslator());
    }
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(create: (_) => di.sl<AuthBloc>()),
          BlocProvider<EconomyBloc>(create: (_) => di.sl<EconomyBloc>()),
          BlocProvider<ProgressionBloc>(
            create: (_) => di.sl<ProgressionBloc>(),
          ),
          BlocProvider<ProfileBloc>(create: (_) => di.sl<ProfileBloc>()),
          BlocProvider<ThemeCubit>(create: (_) => di.sl<ThemeCubit>()),
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            final bool isActuallyDark = themeState.themeMode == ThemeMode.system
                ? MediaQuery.platformBrightnessOf(context) == Brightness.dark
                : themeState.isDark;

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemUiOverlayStyle(isDark: isActuallyDark),
              child: ListenableBuilder(
                listenable: di.sl<LocaleService>(),
                builder: (context, _) {
                  final localeService = di.sl<LocaleService>();
                  return MaterialApp.router(
                    title: 'Vowl',
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    darkTheme: themeState.isMidnight
                        ? AppTheme.midnightTheme
                        : AppTheme.darkTheme,
                    themeMode: themeState.themeMode,
                    locale: localeService.currentLocale,
                    supportedLocales: LocaleService.supportedLocales
                        .map((l) => l.locale)
                        .toList(),
                    localizationsDelegates: const [
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    routerConfig: AppRouter.router,
                    builder: (context, child) {
                      // Override MaterialApp._themeBuilder's SystemUiOverlayStyle.light/.dark
                      // synchronously before its queued microtask sends deprecated bar colors.
                      SystemChrome.setSystemUIOverlayStyle(
                        AppTheme.systemUiOverlayStyle(isDark: isActuallyDark),
                      );
                      return ValueListenableBuilder<bool>(
                        valueListenable: VowlMotion.lowAnimationModeOverride,
                        builder: (context, lowAnim, shellChild) {
                          return MediaQuery(
                            data: MediaQuery.of(context).copyWith(
                              disableAnimations:
                                  lowAnim ||
                                  MediaQuery.disableAnimationsOf(context),
                            ),
                            child: _AppShell(
                              isActuallyDark: isActuallyDark,
                              isMidnight: themeState.isMidnight,
                              child: shellChild,
                            ),
                          );
                        },
                        child: child,
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================================
// App shell — wraps every route with the global error boundary, connectivity,
// audio feedback, auth listeners, and the logout loading overlay.
// Extracted from MyApp.build so the widget tree stays flat and testable.
// ============================================================================

class _AppShell extends StatelessWidget {
  const _AppShell({
    required this.isActuallyDark,
    required this.isMidnight,
    required this.child,
  });

  final bool isActuallyDark;
  final bool isMidnight;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return GlobalErrorBoundary(
      child: ConnectivityWrapper(
        child: GlobalAudioFeedbackListener(
          child: MultiBlocListener(
            listeners: [
              // Trigger daily streak check on sign-in
              BlocListener<AuthBloc, AuthState>(
                listenWhen: (prev, curr) =>
                    prev.status != AuthStatus.authenticated &&
                    curr.status == AuthStatus.authenticated,
                listener: (context, _) => context.read<ProgressionBloc>().add(
                  const ProgressionCheckDailyStreakRequested(),
                ),
              ),
              // Global auth message handler (snackbars)
              BlocListener<AuthBloc, AuthState>(
                listenWhen: (prev, curr) =>
                    prev.message != curr.message && curr.message != null,
                listener: (context, authState) {
                  final msg = authState.message!;
                  final isWarning =
                      msg.contains('security') || msg.contains('cancelled');
                  final isSuccessMsg =
                      msg == 'auth.email_verification_sent' ||
                      msg == 'settings_dialogs.account_deleted_success';
                  final isErrorMsg =
                      msg.contains('error') ||
                      msg.contains('failed') ||
                      msg.contains('unreachable') ||
                      msg.contains('invalid');
                  CustomSnackBar.show(
                    context: context,
                    // Localize the message key
                    message: context.tr(msg),
                    type: isSuccessMsg
                        ? CustomSnackBarType.success
                        : (isErrorMsg ||
                              (authState.status == AuthStatus.unauthenticated &&
                                  !isWarning))
                        ? CustomSnackBarType.error
                        : isWarning
                        ? CustomSnackBarType.warning
                        : CustomSnackBarType.info,
                  );
                  context.read<AuthBloc>().add(const AuthClearMessage());
                },
              ),
            ],
            child: BlocBuilder<AuthBloc, AuthState>(
              buildWhen: (prev, curr) => prev.status != curr.status,
              builder: (context, authState) {
                return LoadingOverlay(
                  isLoading: authState.status == AuthStatus.loggingOut,
                  message: context.tr(
                    'loading_overlay.securing_data',
                    fallback: 'Securing your quest data',
                  ),
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: child!,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
