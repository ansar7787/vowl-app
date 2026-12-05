import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/app_check_service.dart';

void main() {
  group('AppCheckService', () {
    test('uses 5-second default boot timeout and exponential retry schedule', () {
      expect(AppCheckService.defaultBootTimeout, const Duration(seconds: 5));
      expect(AppCheckService.defaultRetryDelays, const <Duration>[
        Duration(seconds: 5),
        Duration(seconds: 15),
        Duration(seconds: 45),
      ]);
    });

    test('activates immediately and warms token non-blocking without delaying boot', () async {
      int activateCalls = 0;
      bool? autoRefreshValue;
      int tokenCalls = 0;
      final tokenGate = Completer<String>();

      final service = AppCheckService(
        activate: () async {
          activateCalls++;
        },
        setAutoRefreshEnabled: (enabled) async {
          autoRefreshValue = enabled;
        },
        getToken: (forceRefresh) {
          tokenCalls++;
          return tokenGate.future;
        },
        onError: (e, s, {reason}) => fail('Unexpected error: $e ($reason)'),
      );

      final result = await service.initializeAtBoot();

      expect(result, isTrue);
      expect(service.isActivated, isTrue);
      expect(service.isTokenReady, isFalse);
      expect(activateCalls, 1);
      expect(autoRefreshValue, isTrue);

      tokenGate.complete('valid-app-check-token');
      await pumpEventQueue();

      expect(tokenCalls, 1);
      expect(service.isTokenReady, isTrue);

      await service.dispose();
    });

    test('recovers in background after boot timeout without blocking boot', () async {
      int activateCalls = 0;
      int tokenCalls = 0;
      final recordedDelays = <Duration>[];
      final recordedReasons = <String?>[];
      final retryDone = Completer<void>();

      final service = AppCheckService(
        bootTimeout: const Duration(milliseconds: 20),
        tokenTimeout: const Duration(milliseconds: 80),
        retryDelays: const <Duration>[
          Duration(milliseconds: 5),
          Duration(milliseconds: 10),
        ],
        delay: (duration) async {
          recordedDelays.add(duration);
        },
        activate: () async {
          activateCalls++;
          if (activateCalls == 1) {
            await Future<void>.delayed(const Duration(milliseconds: 60));
          }
        },
        setAutoRefreshEnabled: (_) async {},
        getToken: (_) async {
          tokenCalls++;
          if (!retryDone.isCompleted) retryDone.complete();
          return 'recovered-token';
        },
        onError: (_, _, {reason}) {
          recordedReasons.add(reason);
        },
      );

      final bootOk = await service.initializeAtBoot();
      expect(bootOk, isFalse);
      expect(recordedReasons, isNotEmpty);

      await retryDone.future.timeout(const Duration(seconds: 1));
      await pumpEventQueue();

      expect(service.isActivated, isTrue);
      expect(service.isTokenReady, isTrue);
      expect(activateCalls, 2);
      expect(tokenCalls, 1);
      expect(recordedDelays, const <Duration>[Duration(milliseconds: 5)]);

      await service.dispose();
    });

    test('retries only getToken when activation succeeded but token fetch failed', () async {
      int activateCalls = 0;
      int tokenCalls = 0;
      final tokenReadyCompleter = Completer<void>();

      final service = AppCheckService(
        retryDelays: const <Duration>[
          Duration(milliseconds: 5),
          Duration(milliseconds: 10),
        ],
        delay: (_) async {},
        activate: () async {
          activateCalls++;
        },
        setAutoRefreshEnabled: (_) async {},
        getToken: (_) async {
          tokenCalls++;
          if (tokenCalls == 1) return '';
          if (tokenCalls == 2) throw StateError('offline');
          if (!tokenReadyCompleter.isCompleted) tokenReadyCompleter.complete();
          return 'token-on-third-try';
        },
        onError: (_, _, {reason}) {},
      );

      final bootOk = await service.initializeAtBoot();
      expect(bootOk, isTrue);
      expect(service.isActivated, isTrue);
      expect(service.isTokenReady, isFalse);

      await tokenReadyCompleter.future.timeout(const Duration(seconds: 1));
      await pumpEventQueue();

      expect(activateCalls, 1);
      expect(tokenCalls, 3);
      expect(service.isTokenReady, isTrue);

      await service.dispose();
    });

    test('recovers automatically when connectivity transitions online', () async {
      final controller = StreamController<AppNetworkStatus>.broadcast();
      bool allowSuccess = false;
      int getTokenCalls = 0;

      final service = AppCheckService(
        retryDelays: const <Duration>[Duration(milliseconds: 5)],
        delay: (_) async {},
        activate: () async {},
        setAutoRefreshEnabled: (_) async {},
        getToken: (_) async {
          getTokenCalls++;
          if (!allowSuccess) throw StateError('network unavailable');
          return 'online-recovered-token';
        },
        onError: (_, _, {reason}) {},
      );

      final bootOk = await service.initializeAtBoot();
      expect(bootOk, isTrue);
      await pumpEventQueue();
      expect(service.isTokenReady, isFalse);

      service.attachConnectivityRecovery(controller.stream);

      // Offline events should not retry or mark ready.
      final callsBeforeOffline = getTokenCalls;
      controller.add(AppNetworkStatus.offline);
      await pumpEventQueue();
      expect(getTokenCalls, callsBeforeOffline);

      // Going online triggers recovery and stops watching once ready.
      allowSuccess = true;
      controller.add(AppNetworkStatus.online);
      await pumpEventQueue();

      expect(service.isTokenReady, isTrue);
      final callsAfterRecovery = getTokenCalls;
      controller.add(AppNetworkStatus.online);
      await pumpEventQueue();
      expect(getTokenCalls, callsAfterRecovery);

      await service.dispose();
      await controller.close();
    });

    test('deduplicates concurrent ensureReady calls', () async {
      int activateCalls = 0;
      final gate = Completer<void>();

      final service = AppCheckService(
        activate: () async {
          activateCalls++;
          await gate.future;
        },
        setAutoRefreshEnabled: (_) async {},
        getToken: (_) async => 'token',
        onError: (_, _, {reason}) {},
      );

      final first = service.ensureReady();
      final second = service.ensureReady();
      gate.complete();

      expect(await first, isTrue);
      expect(await second, isTrue);
      expect(activateCalls, 1);

      await service.dispose();
    });
  });
}
