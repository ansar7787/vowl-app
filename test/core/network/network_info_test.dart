import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/network/network_info.dart';

class _MockInternetConnection extends Mock implements InternetConnection {}

void main() {
  late _MockInternetConnection mockConnection;
  late StreamController<InternetStatus> rawStatusController;

  setUp(() {
    mockConnection = _MockInternetConnection();
    rawStatusController = StreamController<InternetStatus>.broadcast();
    when(
      () => mockConnection.onStatusChange,
    ).thenAnswer((_) => rawStatusController.stream);
  });

  tearDown(() async {
    await rawStatusController.close();
  });

  test(
    'ignores transient startup disconnected blip when online recovers inside grace period',
    () async {
      when(
        () => mockConnection.internetStatus,
      ).thenAnswer((_) async => InternetStatus.disconnected);
      when(() => mockConnection.hasInternetAccess).thenAnswer((_) async => true);

      final info = NetworkInfoImpl(
        mockConnection,
        offlineGracePeriod: const Duration(milliseconds: 60),
      );
      addTearDown(info.dispose);

      final emitted = <AppNetworkStatus>[];
      final sub = info.onStatusChange.listen(emitted.add);
      addTearDown(sub.cancel);

      rawStatusController.add(InternetStatus.disconnected);
      await Future<void>.delayed(const Duration(milliseconds: 15));
      rawStatusController.add(InternetStatus.connected);
      await Future<void>.delayed(const Duration(milliseconds: 90));

      expect(info.isCurrentlyOffline, isFalse);
      expect(emitted, isNot(contains(AppNetworkStatus.offline)));
    },
  );

  test(
    'ignores initial disconnected signal when active probe confirms device has internet',
    () async {
      when(
        () => mockConnection.internetStatus,
      ).thenAnswer((_) async => InternetStatus.disconnected);
      when(() => mockConnection.hasInternetAccess).thenAnswer((_) async => true);

      final info = NetworkInfoImpl(
        mockConnection,
        offlineGracePeriod: const Duration(milliseconds: 30),
      );
      addTearDown(info.dispose);

      final emitted = <AppNetworkStatus>[];
      final sub = info.onStatusChange.listen(emitted.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(info.isCurrentlyOffline, isFalse);
      expect(emitted, isNot(contains(AppNetworkStatus.offline)));
    },
  );

  test(
    'confirms and emits offline only after sustained unreachable state',
    () async {
      when(
        () => mockConnection.internetStatus,
      ).thenAnswer((_) async => InternetStatus.disconnected);
      when(() => mockConnection.hasInternetAccess).thenAnswer((_) async => false);

      final info = NetworkInfoImpl(
        mockConnection,
        offlineGracePeriod: const Duration(milliseconds: 30),
      );
      addTearDown(info.dispose);

      final emitted = <AppNetworkStatus>[];
      final sub = info.onStatusChange.listen(emitted.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(info.isCurrentlyOffline, isTrue);
      expect(emitted, contains(AppNetworkStatus.offline));

      // Reconnecting flips online immediately without delay
      rawStatusController.add(InternetStatus.connected);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(info.isCurrentlyOffline, isFalse);
      expect(emitted.last, AppNetworkStatus.online);
    },
  );
}
