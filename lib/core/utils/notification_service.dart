import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
  if (kDebugMode) {
    debugPrint("Handling a background message: ${message.messageId}");
  }
}

/// CRITICAL FIX: Top-level handler for local notification taps when the app
/// is TERMINATED (killed). Without this, tapping a streak/weekly reminder
/// after swiping the app away does nothing — the Dart isolate cold-starts
/// but has no callback to process the tap.
///
/// This function runs in a FRESH isolate with NO access to the widget tree,
/// DI container, or AppRouter. The only safe action is to persist the
/// payload so that the main isolate can pick it up on startup.
@pragma('vm:entry-point')
Future<void> onDidReceiveBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  final payload = response.payload;
  if (payload != null && payload.isNotEmpty) {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pending_notification_route', payload);
    } catch (_) {}
  }
}

/// Manages local push notifications, FCM messaging, scheduled streak alerts,
/// and re-engagement campaigns.
class NotificationService {
  NotificationService({LocaleService? localeService})
    : _localeService = localeService;

  // Optional — when wired up via DI, notification copy is localized through
  // LocaleService.tr(). When omitted (existing DI registrations keep
  // compiling unchanged), text falls back to the original English strings.
  final LocaleService? _localeService;

  String _t(
    String key, {
    List<String> args = const [],
    required String fallback,
  }) {
    final service = _localeService;
    if (service == null) return fallback;
    return service.tr(key, args: args, fallback: fallback);
  }

  // Service configuration constraints
  static const String mainChannelId = 'vowl_main_channel';
  static const String streakChannelId = 'vowl_streak_channel';
  static const String weeklyChannelId = 'vowl_weekly_channel';
  static const String highImportanceChannelId = 'high_importance_channel';

  static const int streakReminderNotificationId = 101;
  static const int weeklyMotivationNotificationId = 202;
  static const int sundayLeagueResetNotificationId = 303;
  static const int leaderboardChallengeNotificationId = 304;
  // Removed: leaderboardNotificationId (303) — was a legacy alias that collided
  // with sundayLeagueResetNotificationId. Use leaderboardChallengeNotificationId (304) instead.
  static const int milestoneNotificationId = 606;
  static const int dailyWordsReminderNotificationId = 505;
  static const int maxLocalNotificationModulo = 100000;
  static const String androidNotificationIcon = 'ic_stat_notification';

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final Random _idRandom = Random();
  bool _timezoneInitialized = false;

  // StreamSubscriptions to prevent memory leaks & duplicate notifications
  StreamSubscription<RemoteMessage>? _onMessageSubscription;
  StreamSubscription<String>? _onTokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _onMessageOpenedAppSubscription;
  StreamSubscription<User?>? _authStateSubscription;

  /// Check if notifications are enabled via user preferences
  Future<bool> get _areNotificationsEnabled async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('notifications_enabled') ?? true;
  }

  /// Crash-proof getter resolving current local location or falling back to UTC safely
  tz.Location get _currentLocation {
    if (_timezoneInitialized) {
      try {
        return tz.local;
      } catch (_) {
        // Fallback to UTC if local location is corrupted/null
      }
    }
    return tz.UTC;
  }

  Future<void> _safeShow({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    try {
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('NotificationService _safeShow failed: $e');
    }
  }

  /// Returns whether exact alarm scheduling is permitted on the current
  /// platform without triggering `permission_handler` manifest warnings.
  Future<bool> _canUseExactAlarms() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await androidPlugin?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _safeZonedSchedule({
    required int id,
    String? title,
    String? body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  }) async {
    try {
      await _localNotifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: androidScheduleMode,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('NotificationService _safeZonedSchedule failed: $e');
    }
  }

  Future<void> init() async {
    // 1. Cancel existing active subscriptions to prevent memory leaks during re-init
    await _cancelSubscriptions();

    // 2. Initialize Timezones
    tz.initializeTimeZones();
    String timeZoneName = 'UTC';
    try {
      final dynamic timeZoneResult = await FlutterTimezone.getLocalTimezone();
      timeZoneName = timeZoneResult.toString();

      // Resilient parsing for various OS formats
      if (timeZoneName.contains('/')) {
        final RegExp regex = RegExp(r'([A-Za-z]+/[A-Za-z_]+)');
        final match = regex.firstMatch(timeZoneName);
        if (match != null) {
          timeZoneName = match.group(0)!;
        }
      }

      tz.setLocalLocation(tz.getLocation(timeZoneName));
      _timezoneInitialized = true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Timezone initialization error: $e. Falling back to UTC.');
      }
      try {
        tz.setLocalLocation(tz.getLocation('UTC'));
        _timezoneInitialized = true;
      } catch (inner) {
        if (kDebugMode) debugPrint('Critical timezone failure: $inner');
      }
    }

    // 3. Initialize Local Notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings(androidNotificationIcon);
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (kDebugMode) {
          debugPrint('Local Notification tapped! Payload: ${response.payload}');
        }
        // BUG FIX: previously only the remote (FCM) tap handlers actually
        // navigated anywhere; tapping a locally-scheduled reminder (streak,
        // weekly motivation) was a dead end. Both now carry a `payload`
        // (see scheduleStreakReminder/scheduleWeeklyMotivation) and route
        // through the same validated navigation path.
        _handleNotificationTap(response.payload);
      },
      // CRITICAL FIX: This is the key callback that production apps register.
      // When the app is TERMINATED and the user taps a local notification,
      // flutter_local_notifications cold-starts a background isolate and
      // invokes this top-level function. It persists the route to
      // SharedPreferences so the main isolate can navigate on startup.
      onDidReceiveBackgroundNotificationResponse:
          onDidReceiveBackgroundNotificationResponse,
    );

    // 4. Create Notification Channels (Android 8.0+)
    if (!kIsWeb && Platform.isAndroid) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            mainChannelId,
            'Main Notifications',
            description: 'Used for game updates',
            importance: Importance.max,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            streakChannelId,
            'Streak Reminders',
            description: 'Motivation alerts',
            importance: Importance.max,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            weeklyChannelId,
            'Weekly Goals',
            description: 'Weekly summaries',
            importance: Importance.high,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            highImportanceChannelId,
            'High Importance',
            description: 'Critical updates',
            importance: Importance.max,
          ),
        );
      }
    }

    // 4b. Configure iOS Foreground Notification Presentation Options
    if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) {
      try {
        await _fcm.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            'NotificationService: error setting foreground presentation options: $e',
          );
        }
      }
    }

    // 5. Handle Foreground Messages with memory-safe subscriptions
    _onMessageSubscription = FirebaseMessaging.onMessage.listen((
      RemoteMessage message,
    ) async {
      if (message.notification != null) {
        final enabled = await _areNotificationsEnabled;
        if (!enabled) return;

        // Discard notification if it was targeted to a different user account
        final targetUserId = message.data['targetUserId'] as String?;
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;
        if (targetUserId != null &&
            currentUserId != null &&
            targetUserId != currentUserId) {
          if (kDebugMode) {
            debugPrint(
              'NotificationService: Dropping message intended for user $targetUserId (active: $currentUserId)',
            );
          }
          return;
        }

        final notification = message.notification;
        if (notification != null) {
          // On Android, FCM does not display foreground notifications natively,
          // so we present it locally via flutter_local_notifications.
          // On iOS, setForegroundNotificationPresentationOptions already displays it natively;
          // presenting it locally would cause an annoying duplicate banner.
          if (!kIsWeb && Platform.isAndroid) {
            showNotification(
              notification.title ??
                  _t(
                    'notifications.fcm_default_title',
                    fallback: 'Vowl Update',
                  ),
              notification.body ??
                  _t(
                    'notifications.fcm_default_body',
                    fallback: "Check out what's new!",
                  ),
              payload: message.data['path'] as String?,
            );
          }
        } else if (message.data.containsKey('title') &&
            message.data.containsKey('body')) {
          // Data-only message: Neither platform shows native UI, so present locally on both
          showNotification(
            message.data['title'] as String,
            message.data['body'] as String,
            payload: message.data['path'] as String?,
          );
        }
      }
    });

    // 6. Get FCM Token and SAVE it to Firestore (run asynchronously in background to not block startup offline)
    unawaited(_saveFCMTokenToFirestore());

    // 7. Listen for token refresh events
    _onTokenRefreshSubscription = _fcm.onTokenRefresh.listen((newToken) {
      _updateTokenInFirestore(newToken);
    });

    // 7b. BUG FIX: a token refresh only fires when the *token itself*
    // rotates (rare). It never fires on a fresh login with an unchanged
    // token. Without this, init() running before auth completes (the
    // normal app-startup order) means the FCM token is saved exactly once
    // with no authenticated user, and never retried — that user's push
    // notifications silently never reach Firestore for the rest of the
    // session. Re-saving on every auth-state transition to a real user
    // closes that gap.
    _authStateSubscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) {
      if (user != null) {
        _saveFCMTokenToFirestore();
      }
    });

    // 8. Handle Notification Clicks (When app is in background/terminated)
    _onMessageOpenedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      RemoteMessage message,
    ) {
      if (kDebugMode) {
        debugPrint('Notification clicked! Path: ${message.data['path']}');
      }
      final targetUserId = message.data['targetUserId'] as String?;
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (targetUserId != null &&
          currentUserId != null &&
          targetUserId != currentUserId) {
        if (kDebugMode) {
          debugPrint(
            'NotificationService: Tap ignored — message targeted user $targetUserId but current user is $currentUserId',
          );
        }
        return;
      }
      _handleNotificationTap(message.data['path'] as String?);
    });

    // 9. Check for initial message (if app was terminated and opened by notification)
    RemoteMessage? initialMessage;
    try {
      initialMessage = await FirebaseMessaging.instance
          .getInitialMessage()
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
    } catch (_) {}
    if (initialMessage != null) {
      if (kDebugMode) {
        debugPrint('App opened from terminated state by notification');
      }
      final targetUserId = initialMessage.data['targetUserId'] as String?;
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (targetUserId == null ||
          currentUserId == null ||
          targetUserId == currentUserId) {
        final path = initialMessage.data['path'] as String?;
        if (path != null && path.isNotEmpty && _isSafeInternalPath(path)) {
          AppRouter.pendingDeepLink = path;
        }
      } else if (kDebugMode) {
        debugPrint(
          'NotificationService: Cold start notification ignored — targeted user $targetUserId but current is $currentUserId',
        );
      }
    }

    // 10. CRITICAL FIX: Check for pending route from local notification tap
    //     in terminated state. The background isolate handler wrote the
    //     payload to SharedPreferences; we read it here and clear it.
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingRoute = prefs.getString('pending_notification_route');
      if (pendingRoute != null && pendingRoute.isNotEmpty) {
        await prefs.remove('pending_notification_route');
        if (_isSafeInternalPath(pendingRoute)) {
          // Only set if no FCM deep link already claimed priority
          AppRouter.pendingDeepLink ??= pendingRoute;
          if (kDebugMode) {
            debugPrint(
              'NotificationService: Restored pending route from terminated-state local notification: $pendingRoute',
            );
          }
        }
      }

      // Dual-path verification: Check native plugin launch details if SharedPreferences was empty
      if (AppRouter.pendingDeepLink == null) {
        final launchDetails = await _localNotifications
            .getNotificationAppLaunchDetails();
        if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
          final payload = launchDetails.notificationResponse?.payload;
          if (payload != null && _isSafeInternalPath(payload)) {
            AppRouter.pendingDeepLink = payload;
            if (kDebugMode) {
              debugPrint(
                'NotificationService: Restored pending route from getNotificationAppLaunchDetails: $payload',
              );
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'NotificationService: Error reading pending notification route: $e',
        );
      }
    }
  }

  /// SECURITY: `path` ultimately originates from a push-notification payload
  /// — i.e. untrusted, remotely-supplied input. We only ever forward it to
  /// the in-app router if it looks like a safe, relative in-app route
  /// (starts with `/`, no scheme/host, no parent-directory traversal, and
  /// bounded length). This blocks a malicious or compromised sender from
  /// using the notification payload to redirect the router to an external
  /// URL or an unexpectedly-crafted path.
  bool _isSafeInternalPath(String path) {
    if (path.isEmpty || path.length > 200) return false;
    if (!path.startsWith('/')) return false;
    if (path.contains('..')) return false;
    final lower = path.toLowerCase();
    if (lower.contains('://') || lower.startsWith('//')) return false;
    return true;
  }

  void _handleNotificationTap(String? path) {
    if (path == null || path.isEmpty || !_isSafeInternalPath(path)) {
      if (path != null && kDebugMode) {
        debugPrint(
          'NotificationService: ignored unsafe notification path: $path',
        );
      }
      // Even with no specific deep link, ensure the app comes to foreground.
      // On Android, the tap itself brings the activity to front (via the
      // FLUTTER_NOTIFICATION_CLICK intent-filter); on iOS, the OS does it
      // automatically. No extra code needed here for that.
      return;
    }

    // ROBUST FIX: Navigate through AppRouter.navigateFromNotification so that
    // sub-screens (e.g. /streak, /daily-words, /leaderboard) are always pushed
    // onto /home instead of replacing the stack, ensuring the system back
    // button returns to Home rather than closing the app.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        AppRouter.navigateFromNotification(path);
        if (kDebugMode) {
          debugPrint('NotificationService: navigated to $path');
        }
      } catch (e) {
        // Router not ready — set pending deep link as fallback
        AppRouter.pendingDeepLink = path;
        if (kDebugMode) {
          debugPrint(
            'NotificationService: router not ready, set pendingDeepLink: $path ($e)',
          );
        }
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Saves the current FCM token to the authenticated user's Firestore document.
  /// Uses a resilient retry loop with exponential backoff (up to [maxRetries])
  /// to ensure freshly minted tokens (e.g. after logout) are never silently lost.
  Future<void> _saveFCMTokenToFirestore({int maxRetries = 3}) async {
    int attempts = 0;
    while (attempts < maxRetries) {
      attempts++;
      try {
        final token = await _fcm.getToken().timeout(
          const Duration(seconds: 5),
          onTimeout: () => null,
        );
        if (token != null && token.isNotEmpty) {
          if (kDebugMode) {
            debugPrint(
              'NotificationService: FCM token acquired on attempt $attempts',
            );
          }
          await _updateTokenInFirestore(token);
          return;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            'NotificationService: FCM token fetch error on attempt $attempts: $e',
          );
        }
      }
      if (attempts < maxRetries) {
        await Future.delayed(Duration(seconds: attempts));
      }
    }
    if (kDebugMode) {
      debugPrint(
        'NotificationService: FCM token acquisition exhausted all retries.',
      );
    }
  }

  /// Updates the FCM token in Firestore for the current user.
  Future<void> _updateTokenInFirestore(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (kDebugMode) {
          debugPrint(
            'NotificationService: No authenticated user, FCM token not saved.',
          );
        }
        return;
      }

      final tzOffsetMinutes = DateTime.now().timeZoneOffset.inMinutes;
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fcmToken': token,
        'timeZoneOffsetMinutes': tzOffsetMinutes,
        'reminderUtcHour': UserGameConstants.computeReminderUtcHour(
          tzOffsetMinutes,
        ),
        'platform': Platform.operatingSystem,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (kDebugMode) {
        debugPrint(
          'NotificationService: FCM token saved to Firestore for user ${user.uid}.',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'NotificationService: Error updating FCM token in Firestore: $e',
        );
      }
    }
  }

  /// Called when a user successfully signs in or switches accounts.
  ///
  /// Saves the FCM token with retries and immediately reschedules all
  /// personalized reminders for the active user session.
  Future<void> onUserSignedIn(User user) async {
    if (kDebugMode) {
      debugPrint(
        'NotificationService: User signed in (${user.uid}). Rescheduling reminders...',
      );
    }
    unawaited(_saveFCMTokenToFirestore(maxRetries: 3));

    final enabled = await _areNotificationsEnabled;
    if (!enabled) return;

    try {
      await scheduleWeeklyMotivation();
      await scheduleSundayLeagueResetReminder();
      await scheduleDailyWordsReminder();
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'NotificationService: Error rescheduling reminders on sign-in: $e',
        );
      }
    }
  }

  /// CRASH-PROOF PERMISSIONS
  ///
  /// Requests remote FCM permissions, Android 13+ POST_NOTIFICATIONS, and checks
  /// exact alarm support. Upon grant, saves the FCM token and reschedules all reminders.
  /// Returns `true` if permissions were granted, `false` otherwise.
  Future<bool> requestPermissions() async {
    try {
      bool isGranted = false;
      try {
        final NotificationSettings settings = await _fcm.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
        isGranted =
            settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
        if (isGranted) {
          if (kDebugMode) {
            debugPrint('User granted Firebase notification permission');
          }
          await _saveFCMTokenToFirestore(maxRetries: 3);
        }
      } catch (fcmErr) {
        if (kDebugMode) {
          debugPrint('FCM requestPermission non-fatal error: $fcmErr');
        }
      }

      // Request Local Notification permission for Android 13+
      if (!kIsWeb && Platform.isAndroid) {
        final status = await Permission.notification.request();
        isGranted = status.isGranted;
      }

      if (isGranted) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('notifications_enabled', true);
        await prefs.setBool('notification_permission_granted', true);
        await onNotificationPreferenceChanged(true);
      }

      return isGranted;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error requesting notification permissions: $e');
      }
      return false;
    }
  }

  Future<void> showNotification(
    String title,
    String body, {
    String? payload,
  }) async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          mainChannelId,
          'Main Notifications',
          channelDescription: 'Used for game updates and streak reminders',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _safeShow(
      id: _generateNotificationId(),
      title: title,
      body: body,
      notificationDetails: platformDetails,
      payload: payload,
    );
  }

  /// BUG FIX: the previous ID, `millisecondsSinceEpoch % 100000`, repeats on
  /// an exact 100-second cycle — any two notifications fired ~100s (or any
  /// multiple of it) apart collide on the same ID and the second silently
  /// replaces the first in the tray instead of appearing alongside it.
  /// A random ID within the same bound removes that deterministic collision
  /// pattern.
  int _generateNotificationId() =>
      _idRandom.nextInt(maxLocalNotificationModulo);

  /// SCHEDULES A STREAK REMINDER
  ///
  /// Timing: 8:30 PM local time — optimal for both Indian (IST) and global
  /// users. This is the post-dinner, pre-bedtime window when users are most
  /// likely to be relaxing with their phone. 9 PM+ risks being too late
  /// (sleep disruption), while 7 PM is dinner time in most cultures.
  Future<void> scheduleStreakReminder(int currentStreak) async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) {
      await _localNotifications.cancel(id: streakReminderNotificationId);
      return;
    }

    // Cancel existing reminders to avoid double-messages
    await _localNotifications.cancel(id: streakReminderNotificationId);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          streakChannelId,
          'Streak Reminders',
          channelDescription: 'Keeps you motivated to learn!',
          importance: Importance.max,
          priority: Priority.high,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final bool useExact = await _canUseExactAlarms();

    // Resilient timezone wait mechanism (non-blocking)
    if (!_timezoneInitialized) {
      if (kDebugMode) {
        debugPrint(
          'NotificationService: Waiting for timezone initialization...',
        );
      }
      int retry = 0;
      while (!_timezoneInitialized && retry < 10) {
        await Future.delayed(const Duration(milliseconds: 200));
        retry++;
      }
    }

    final location = _currentLocation;
    final now = tz.TZDateTime.now(location);
    // Anchor to 8:30 PM local time — post-dinner learning window
    var scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      20, // 8 PM
      30, // 30 mins
    );

    // If it's already past 8:30 PM today, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // Streak-aware notification copy — personalised, encouraging, never annoying.
    // Messages adapt based on streak milestones to feel like genuine progress.
    final streakMessages = _getStreakNotificationCopy(currentStreak);
    final String resolvedTitle;
    final String resolvedBody;

    // Use localized strings for non-English locales; for English, use our tailored milestone copy.
    if (_localeService != null &&
        _localeService.currentLocale.languageCode != 'en') {
      resolvedTitle = _t(
        'notifications.streak_reminder_title',
        fallback: streakMessages.title,
      );
      resolvedBody = _t(
        'notifications.streak_reminder_body',
        args: [currentStreak.toString()],
        fallback: streakMessages.body,
      );
    } else {
      resolvedTitle = streakMessages.title;
      resolvedBody = streakMessages.body;
    }

    await _safeZonedSchedule(
      id: streakReminderNotificationId,
      title: resolvedTitle,
      body: resolvedBody,
      scheduledDate: scheduledDate,
      notificationDetails: platformDetails,
      androidScheduleMode: useExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: AppRouter.streakRoute,
    );

    if (kDebugMode) {
      debugPrint(
        'Scheduled streak reminder for $currentStreak days at 8:30 PM local time',
      );
    }
  }

  /// Cancels today's streak reminder after the user has completed their daily
  /// practice. The reminder will be re-scheduled on the next app open via
  /// [ProgressionBloc._onCheckDailyStreak], so this only silences today's
  /// 8:30 PM nudge.
  Future<void> cancelTodayStreakReminder() async {
    await _localNotifications.cancel(id: streakReminderNotificationId);
    if (kDebugMode) {
      debugPrint('Cancelled today\'s streak reminder — user practiced today.');
    }
  }

  /// Returns personalised, clean notification copy based on streak count.
  /// Clear, human, encouraging, and respectful — avoiding hype, anxiety, or buzzwords.
  ({String title, String body}) _getStreakNotificationCopy(int streak) {
    if (streak >= 30) {
      final options = [
        (
          title: '$streak days of consistency \u{1F3C6}',
          body:
              'Over a month of daily learning. Keep your streak active with a quick lesson.',
        ),
        (
          title: '$streak-day milestone reached \u{1F525}',
          body:
              'Your commitment is paying off. Complete today\'s practice in just 2 minutes.',
        ),
        (
          title: '$streak days and counting \u{2728}',
          body:
              'Exceptional consistency. Take a few minutes tonight to keep your streak going.',
        ),
      ];
      return options[_idRandom.nextInt(options.length)];
    } else if (streak >= 14) {
      final options = [
        (
          title: 'Two weeks of steady progress \u{2728}',
          body:
              '$streak days in a row. Take 2 minutes tonight to stay on track.',
        ),
        (
          title: 'Solid habit forming \u{1F4AA}',
          body:
              '$streak consecutive days of practice. Keep the momentum alive tonight.',
        ),
        (
          title: '$streak-day streak active \u{1F525}',
          body: 'Great rhythm. A quick practice completes today\'s goal.',
        ),
      ];
      return options[_idRandom.nextInt(options.length)];
    } else if (streak >= 7) {
      final options = [
        (
          title: 'One full week completed \u{1F3AF}',
          body:
              '$streak days of practice! Take 2 minutes to keep your progress going.',
        ),
        (
          title: 'Week ${streak ~/ 7} complete \u{2728}',
          body:
              'Consistency leads to fluency. Ready for a quick round tonight?',
        ),
        (
          title: 'Building momentum \u{26A1}',
          body: '$streak days in a row. Take a moment for tonight\'s practice.',
        ),
      ];
      return options[_idRandom.nextInt(options.length)];
    } else if (streak >= 3) {
      final options = [
        (
          title: '$streak days in a row \u{1F525}',
          body:
              'You are building a strong habit. A quick round completes today.',
        ),
        (
          title: 'Keep your streak going \u{1F6E1}\u{FE0F}',
          body:
              '$streak days completed. Take 2 minutes to protect your progress.',
        ),
        (
          title: 'Daily progress check \u{1F331}',
          body: 'Just one short lesson keeps your $streak-day streak alive.',
        ),
      ];
      return options[_idRandom.nextInt(options.length)];
    } else {
      final options = [
        (
          title: 'Time for today\'s practice \u{1F319}',
          body:
              'A quick 2-minute session before bed makes a lasting difference.',
        ),
        (
          title: 'Ready for today\'s lesson? \u{1F4D6}',
          body:
              'Small daily steps build real fluency. Let\'s practice tonight.',
        ),
        (
          title: 'Daily English practice \u{2728}',
          body: 'Take 2 minutes to practice speaking and listening today.',
        ),
      ];
      return options[_idRandom.nextInt(options.length)];
    }
  }

  /// SCHEDULES DAILY WORDS REMINDER
  ///
  /// Timing: 9:00 AM local time — morning routine.
  Future<void> scheduleDailyWordsReminder({
    List<String>? dueWords,
    int? streak,
  }) async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) {
      await _localNotifications.cancel(id: dailyWordsReminderNotificationId);
      return;
    }

    await _localNotifications.cancel(id: dailyWordsReminderNotificationId);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          mainChannelId,
          'Main Notifications',
          channelDescription: 'Used for game updates and daily words',
          importance: Importance.max,
          priority: Priority.high,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final bool useExact = await _canUseExactAlarms();

    if (!_timezoneInitialized) {
      int retry = 0;
      while (!_timezoneInitialized && retry < 10) {
        await Future.delayed(const Duration(milliseconds: 200));
        retry++;
      }
    }

    final location = _currentLocation;
    final now = tz.TZDateTime.now(location);
    // Anchor to 9:00 AM local time
    var scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      9, // 9 AM
      0, // 0 mins
    );

    // If it's already past 9:00 AM today, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    final String title;
    final String body;

    final hasSpecificWords = dueWords != null && dueWords.isNotEmpty;

    if (hasSpecificWords) {
      title = _t(
        'notifications.daily_words_review_title',
        fallback: 'Spaced Repetition Review 📚',
      );
      if (dueWords.length == 1) {
        body = _t(
          'notifications.daily_words_single_due',
          args: [dueWords.first],
          fallback:
              '"${dueWords.first}" is ready for spaced review today! Keep your memory sharp.',
        );
      } else {
        final sample = dueWords.take(2).join(', ');
        final remaining = dueWords.length - 2;
        body = remaining > 0
            ? _t(
                'notifications.daily_words_multiple_due',
                args: [sample, remaining.toString()],
                fallback:
                    '$sample, and $remaining more words are ready for spaced review today!',
              )
            : _t(
                'notifications.daily_words_pair_due',
                args: [sample],
                fallback: '$sample are ready for spaced review today!',
              );
      }
    } else if (streak != null && streak > 0) {
      title = _t(
        'notifications.daily_words_streak_title',
        args: [streak.toString()],
        fallback: 'Keep your $streak-day streak going! 🔥',
      );
      body = _t(
        'notifications.daily_words_streak_body',
        fallback: 'Your daily words are waiting. Only takes 2 minutes!',
      );
    } else {
      title = _t(
        'notifications.daily_words_title',
        fallback: 'Your 10 words are ready! 📚',
      );
      body = _t(
        'notifications.daily_words_body',
        fallback: 'Only takes 2 minutes. Tap to unlock today\'s vocabulary.',
      );
    }

    // Dynamic one-shot if specific due words were passed, recurring daily if generic
    await _safeZonedSchedule(
      id: dailyWordsReminderNotificationId,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: platformDetails,
      androidScheduleMode: useExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: hasSpecificWords
          ? null
          : DateTimeComponents.time,
      payload: AppRouter.dailyWordsRoute,
    );

    if (kDebugMode) {
      debugPrint(
        'Scheduled daily words reminder for 9:00 AM local time (due: ${dueWords?.length ?? 0}, streak: $streak, recurring: ${!hasSpecificWords})',
      );
    }
  }

  /// SCHEDULES WEEKLY MOTIVATION
  ///
  /// Timing: Sunday 10:30 AM local time — the ideal "fresh start" moment.
  /// Sunday evening (previous 6:30 PM) competes with family time and
  /// entertainment. Sunday morning gives users a motivational nudge when
  /// they're planning their week ahead.
  Future<void> scheduleWeeklyMotivation() async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) {
      await _localNotifications.cancel(id: weeklyMotivationNotificationId);
      return;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          weeklyChannelId,
          'Weekly Goals',
          channelDescription: 'Sunday motivation!',
          importance: Importance.high,
          priority: Priority.high,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final bool useExact = await _canUseExactAlarms();

    final location = _currentLocation;

    // Rotating weekly messages — keeps the notification feeling fresh
    final weeklyMessages = [
      (
        title: 'New week, new words \u{1F4DA}',
        body: 'Start your week with a quick learning session.',
      ),
      (
        title: 'Sunday Reset \u{2728}',
        body: 'Top learners practice on weekends. A 3-minute round?',
      ),
      (
        title: 'Your weekly head start \u{1F680}',
        body: 'Get ahead this week — one round sets the tone.',
      ),
    ];
    final msg = weeklyMessages[_idRandom.nextInt(weeklyMessages.length)];

    await _safeZonedSchedule(
      id: weeklyMotivationNotificationId,
      title: _t('notifications.weekly_motivation_title', fallback: msg.title),
      body: _t('notifications.weekly_motivation_body', fallback: msg.body),
      scheduledDate: _nextInstanceOfSundayMorning(location),
      notificationDetails: platformDetails,
      androidScheduleMode: useExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: AppRouter.homeRoute,
    );

    if (kDebugMode) {
      debugPrint('Scheduled weekly motivation for Sundays at 10:30 AM');
    }
  }

  /// Returns the next Sunday at 10:30 AM local time.
  tz.TZDateTime _nextInstanceOfSundayMorning(tz.Location location) {
    final tz.TZDateTime now = tz.TZDateTime.now(location);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      10, // 10 AM
      30, // 30 mins
    );
    while (scheduledDate.weekday != DateTime.sunday) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }
    return scheduledDate;
  }

  /// SCHEDULES SUNDAY LEAGUE RESET NOTIFICATION (Sunday 8:00 PM)
  ///
  /// Alerts players 4 hours before weekly leaderboard ranks lock.
  /// Timing: Sundays at 8:00 PM (20:00) local time.
  Future<void> scheduleSundayLeagueResetReminder() async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) {
      await _localNotifications.cancel(id: sundayLeagueResetNotificationId);
      return;
    }

    await _localNotifications.cancel(id: sundayLeagueResetNotificationId);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          weeklyChannelId,
          'Weekly League Alerts',
          channelDescription:
              'Sunday league reset reminders and podium rewards',
          importance: Importance.high,
          priority: Priority.high,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final bool useExact = await _canUseExactAlarms();

    final location = _currentLocation;

    await _safeZonedSchedule(
      id: sundayLeagueResetNotificationId,
      title: _t(
        'notifications.league_reset_title',
        fallback: 'Weekly League Reset: 4 Hours Left! \u{1F3C6}',
      ),
      body: _t(
        'notifications.league_reset_body',
        fallback:
            'Podium spots earn up to 3 Days Free VIP! Secure your rank now.',
      ),
      scheduledDate: _nextInstanceOfSundayEvening(location),
      notificationDetails: platformDetails,
      androidScheduleMode: useExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: AppRouter.leaderboardRoute,
    );

    if (kDebugMode) {
      debugPrint(
        'Scheduled Sunday league reset reminder for Sundays at 8:00 PM',
      );
    }
  }

  /// Returns the next Sunday at 8:00 PM (20:00) local time.
  tz.TZDateTime _nextInstanceOfSundayEvening(tz.Location location) {
    final tz.TZDateTime now = tz.TZDateTime.now(location);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      20, // 8 PM
      0,
    );
    while (scheduledDate.weekday != DateTime.sunday) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }
    return scheduledDate;
  }

  /// SCHEDULES A LEADERBOARD CHALLENGE NOTIFICATION
  ///
  /// Called after a game session completes to encourage competitive play.
  /// Timing: Next day at 12:30 PM (lunch break — high engagement window).
  Future<void> scheduleLeaderboardChallenge() async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) {
      await _localNotifications.cancel(id: leaderboardChallengeNotificationId);
      return;
    }

    // Cancel existing to avoid stacking
    await _localNotifications.cancel(id: leaderboardChallengeNotificationId);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          mainChannelId,
          'Main Notifications',
          channelDescription: 'Game updates and challenges',
          importance: Importance.high,
          priority: Priority.high,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final bool useExact = await _canUseExactAlarms();

    final location = _currentLocation;
    final now = tz.TZDateTime.now(location);
    // Tomorrow at 12:30 PM — lunch break learning window
    var scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day + 1,
      12, // 12 PM
      30, // 30 mins
    );

    final leaderboardMessages = [
      (
        title: 'Climb the leaderboard \u{1F3C6}',
        body: 'Other learners are gaining XP. Defend your rank!',
      ),
      (
        title: 'Lunchtime challenge \u{26A1}',
        body: 'One quick round could push you up the rankings.',
      ),
      (
        title: 'Your rivals are practicing \u{1F440}',
        body: 'Stay competitive — a 2-minute session keeps you in the game.',
      ),
    ];
    final msg =
        leaderboardMessages[_idRandom.nextInt(leaderboardMessages.length)];

    await _safeZonedSchedule(
      id: leaderboardChallengeNotificationId,
      title: _t('notifications.leaderboard_title', fallback: msg.title),
      body: _t('notifications.leaderboard_body', fallback: msg.body),
      scheduledDate: scheduledDate,
      notificationDetails: platformDetails,
      androidScheduleMode: useExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: AppRouter.leaderboardRoute,
    );

    if (kDebugMode) {
      debugPrint('Scheduled leaderboard challenge for tomorrow at 12:30 PM');
    }
  }

  /// Shows an immediate milestone celebration notification.
  ///
  /// Called when the user reaches a significant achievement (level up,
  /// streak milestone, etc.). These are shown immediately, not scheduled.
  Future<void> showMilestoneNotification({
    required String milestoneName,
    required String description,
  }) async {
    final enabled = await _areNotificationsEnabled;
    if (!enabled) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          mainChannelId,
          'Main Notifications',
          channelDescription: 'Achievement celebrations',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          icon: androidNotificationIcon,
          color: Color(0xFF6366F1),
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _safeShow(
      id: milestoneNotificationId,
      title: milestoneName,
      body: description,
      notificationDetails: platformDetails,
      payload: AppRouter.streakRoute,
    );
  }

  /// GETS THE UNIQUE FCM TOKEN FOR THIS DEVICE
  Future<String?> getFCMToken() async {
    try {
      return await _fcm.getToken();
    } catch (e) {
      if (kDebugMode) debugPrint('Error getting FCM token: $e');
      return null;
    }
  }

  /// Disassociates the device from the current user account on logout.
  ///
  /// Clears `fcmToken` from the user's Firestore document while the user is still
  /// authenticated, unregisters the local FCM token on the device so the next user
  /// receives a clean token, and cancels all scheduled local reminders.
  Future<void> unregisterUserOnLogout() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // 1. Remove fcmToken from Firestore while still authenticated (max 5s)
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'fcmToken': FieldValue.delete()})
            .timeout(const Duration(seconds: 5), onTimeout: () {});
        if (kDebugMode) {
          debugPrint(
            'NotificationService: FCM token cleared from Firestore for ${user.uid}',
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'NotificationService: Error removing FCM token from Firestore: $e',
        );
      }
    }

    // 2. Invalidate local device FCM token on Firebase servers and cancel reminders in parallel (max 5s)
    await Future.wait([
      _fcm
          .deleteToken()
          .timeout(const Duration(seconds: 5), onTimeout: () {})
          .then((_) {
            if (kDebugMode) {
              debugPrint(
                'NotificationService: Local FCM token deleted from device.',
              );
            }
          })
          .catchError((e) {
            if (kDebugMode) {
              debugPrint(
                'NotificationService: Error deleting local FCM token: $e',
              );
            }
          }),
      cancelAllReminders().catchError((e) {
        if (kDebugMode) {
          debugPrint('NotificationService: Error cancelling reminders: $e');
        }
      }),
    ]);
  }

  /// CANCELS ALL SCHEDULED NOTIFICATIONS
  Future<void> cancelAllReminders() async {
    await _localNotifications.cancelAll();
    if (kDebugMode) {
      debugPrint('All notifications cancelled.');
    }
  }

  /// Release resources, stream listeners, and active triggers to prevent leaks
  Future<void> _cancelSubscriptions() async {
    await _onMessageSubscription?.cancel();
    await _onTokenRefreshSubscription?.cancel();
    await _onMessageOpenedAppSubscription?.cancel();
    await _authStateSubscription?.cancel();
    _onMessageSubscription = null;
    _onTokenRefreshSubscription = null;
    _onMessageOpenedAppSubscription = null;
    _authStateSubscription = null;
  }

  /// Dispose entry point for clean architectural lifecycle management
  Future<void> dispose() async {
    await _cancelSubscriptions();
  }

  /// Called when user toggles notifications in settings
  Future<void> onNotificationPreferenceChanged(bool enabled) async {
    if (!enabled) {
      await cancelAllReminders();
      if (kDebugMode) {
        debugPrint(
          'NotificationService: Notifications disabled by user. All reminders cancelled.',
        );
      }
    } else {
      await scheduleDailyWordsReminder();
      await scheduleWeeklyMotivation();
      await scheduleSundayLeagueResetReminder();
      if (kDebugMode) {
        debugPrint('NotificationService: Notifications re-enabled by user.');
      }
    }
  }
}
