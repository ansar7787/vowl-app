import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/app_update_service.dart';
import 'package:vowl/core/utils/remote_config_service.dart';

class MockRemoteConfigService implements RemoteConfigService {
  String mockMinVersion;
  String mockLatestVersion;
  String mockReleaseNotes;
  String mockStoreUrl;
  bool mockIsRemoteDataFresh;
  int ensureInitializedCalls = 0;
  int refreshCalls = 0;
  Future<void> Function()? onEnsureInitialized;
  Future<bool> Function()? onRefresh;

  MockRemoteConfigService({
    this.mockMinVersion = '1.0.0',
    this.mockLatestVersion = '1.0.0',
    this.mockReleaseNotes = '',
    this.mockStoreUrl = '',
    this.mockIsRemoteDataFresh = true,
    this.onEnsureInitialized,
    this.onRefresh,
  });

  @override
  String get minAppVersion => mockMinVersion;

  @override
  String get latestAppVersion => mockLatestVersion;

  @override
  String get updateReleaseNotes => mockReleaseNotes;

  @override
  String get updateStoreUrl => mockStoreUrl;

  @override
  double get adFrequencyMultiplier => 1.0;

  @override
  int get coinsPerVictory => 10;

  @override
  int get dailyRewardLimit => 5;

  @override
  int get hintCoinCost => 15;

  @override
  Future<void> init() async {}

  @override
  Future<void> ensureInitialized() async {
    ensureInitializedCalls++;
    if (onEnsureInitialized != null) {
      await onEnsureInitialized!();
    }
  }

  @override
  Future<bool> refresh() async {
    refreshCalls++;
    if (onRefresh != null) {
      return await onRefresh!();
    }
    mockIsRemoteDataFresh = true;
    return true;
  }

  @override
  int get interstitialCooldownMinutes => 3;

  @override
  bool get isRemoteDataFresh => mockIsRemoteDataFresh;

  @override
  double get levelDifficultyModifier => 1.0;

  @override
  bool get tripleRewardsEnabled => true;
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Vowl',
      packageName: 'com.vowl.app',
      version: '1.0.0',
      buildNumber: '3',
      buildSignature: '',
    );
    SharedPreferences.setMockInitialValues({});
  });

  group('AppUpdateServiceImpl', () {
    test('returns AppUpdateType.none when app version equals latest', () async {
      final mockConfig = MockRemoteConfigService(
        mockMinVersion: '1.0.0',
        mockLatestVersion: '1.0.0',
      );
      final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

      final result = await service.checkForUpdate();
      expect(result.type, AppUpdateType.none);
      expect(result.hasUpdate, isFalse);
    });

    test(
      'returns AppUpdateType.force when current version < minAppVersion',
      () async {
        final mockConfig = MockRemoteConfigService(
          mockMinVersion: '1.1.0',
          mockLatestVersion: '1.2.0',
          mockReleaseNotes: 'Security patch',
        );
        final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

        final result = await service.checkForUpdate();
        expect(result.type, AppUpdateType.force);
        expect(result.isForced, isTrue);
        expect(result.hasUpdate, isTrue);
        expect(result.releaseNotes, 'Security patch');
      },
    );

    test(
      'returns AppUpdateType.flexible when latest > current and current >= min',
      () async {
        final mockConfig = MockRemoteConfigService(
          mockMinVersion: '1.0.0',
          mockLatestVersion: '1.0.5',
          mockReleaseNotes: 'Bug fixes',
        );
        final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

        final result = await service.checkForUpdate();
        expect(result.type, AppUpdateType.flexible);
        expect(result.isFlexible, isTrue);
        expect(result.hasUpdate, isTrue);
        expect(result.releaseNotes, 'Bug fixes');
      },
    );

    test(
      'respects 24-hour frequency cap for flexible update when dismissed',
      () async {
        final mockConfig = MockRemoteConfigService(
          mockMinVersion: '1.0.0',
          mockLatestVersion: '1.0.5',
        );
        final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

        // Record dismissal for 1.0.5
        await service.recordDismissal('1.0.5');

        // Subsequent check within 24h should return none
        final result = await service.checkForUpdate();
        expect(result.type, AppUpdateType.none);

        // But if ignoreFrequencyCap is true, returns flexible
        final forcedCheck = await service.checkForUpdate(
          ignoreFrequencyCap: true,
        );
        expect(forcedCheck.type, AppUpdateType.flexible);
      },
    );

    test('normalizes v-prefix when checking dismissed version', () async {
      final mockConfig = MockRemoteConfigService(
        mockMinVersion: '1.0.0',
        mockLatestVersion: 'v1.0.5',
      );
      final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

      await service.recordDismissal('1.0.5');
      final result = await service.checkForUpdate();
      expect(result.type, AppUpdateType.none);
    });

    test('re-prompts after 24-hour cooldown expires', () async {
      var now = DateTime(2026, 12, 1, 10, 0);
      final mockConfig = MockRemoteConfigService(
        mockMinVersion: '1.0.0',
        mockLatestVersion: '1.0.5',
      );
      final service = AppUpdateServiceImpl(
        remoteConfig: mockConfig,
        nowProvider: () => now,
      );

      await service.recordDismissal('1.0.5');
      expect((await service.checkForUpdate()).type, AppUpdateType.none);

      now = now.add(const Duration(hours: 25));
      expect((await service.checkForUpdate()).type, AppUpdateType.flexible);
    });

    test('force update bypasses frequency capping', () async {
      final mockConfig = MockRemoteConfigService(
        mockMinVersion: '2.0.0',
        mockLatestVersion: '2.0.0',
      );
      final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

      // Record dismissal for 2.0.0
      await service.recordDismissal('2.0.0');

      // Forced update must still trigger!
      final result = await service.checkForUpdate();
      expect(result.type, AppUpdateType.force);
      expect(result.isForced, isTrue);
    });

    test(
      'awaits RemoteConfigService.ensureInitialized when remote data is not yet fresh',
      () async {
        late MockRemoteConfigService mockConfig;
        mockConfig = MockRemoteConfigService(
          mockMinVersion: '1.0.0',
          mockLatestVersion: '1.0.0',
          mockIsRemoteDataFresh: false,
          onEnsureInitialized: () async {
            mockConfig.mockLatestVersion = '1.2.0';
            mockConfig.mockIsRemoteDataFresh = true;
          },
        );
        final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

        final result = await service.checkForUpdate();
        expect(mockConfig.ensureInitializedCalls, 1);
        expect(result.type, AppUpdateType.flexible);
        expect(result.latestVersion, '1.2.0');
        expect(result.isRemoteDataFresh, isTrue);
      },
    );

    test(
      'calls RemoteConfigService.refresh when forceRemoteRefresh is true',
      () async {
        final mockConfig = MockRemoteConfigService(
          mockMinVersion: '1.0.0',
          mockLatestVersion: '1.0.0',
        );
        final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

        await service.checkForUpdate(forceRemoteRefresh: true);
        expect(mockConfig.refreshCalls, 1);
      },
    );

    test(
      'clamps latestVersion up to minVersion if minVersion > latestVersion',
      () async {
        final mockConfig = MockRemoteConfigService(
          mockMinVersion: '1.5.0',
          mockLatestVersion: '1.0.0',
        );
        final service = AppUpdateServiceImpl(remoteConfig: mockConfig);

        final result = await service.checkForUpdate();
        expect(result.type, AppUpdateType.force);
        expect(result.latestVersion, '1.5.0');
      },
    );

    test('launchStore falls back to web Play Store URL if market fails', () async {
      final mockConfig = MockRemoteConfigService();
      final attemptedUris = <Uri>[];
      final service = AppUpdateServiceImpl(
        remoteConfig: mockConfig,
        urlLauncher: (uri) async {
          attemptedUris.add(uri);
          return uri.scheme == 'https';
        },
      );

      final launched = await service.launchStore();
      expect(launched, isTrue);
      expect(attemptedUris.length, 2);
      expect(attemptedUris.first.scheme, 'market');
      expect(attemptedUris.last.scheme, 'https');
    });
  });
}
