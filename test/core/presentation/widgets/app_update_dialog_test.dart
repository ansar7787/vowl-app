import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/app_update_dialog.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_update_service.dart';

class MockAppUpdateService implements AppUpdateService {
  bool launchStoreCalled = false;
  bool launchStoreResult;
  String? recordedDismissalVersion;

  MockAppUpdateService({this.launchStoreResult = true});

  @override
  Future<AppUpdateInfo> checkForUpdate({
    bool ignoreFrequencyCap = false,
    bool forceRemoteRefresh = false,
  }) async => const AppUpdateInfo(
    type: AppUpdateType.flexible,
    currentVersion: '1.0.0',
    latestVersion: '1.0.1',
    minVersion: '1.0.0',
    releaseNotes: '• Polish',
    storeUrl: '',
  );

  @override
  Future<bool> launchStore({String? customUrl}) async {
    launchStoreCalled = true;
    return launchStoreResult;
  }

  @override
  Future<void> recordDismissal(String version) async {
    recordedDismissalVersion = version;
  }
}

void main() {
  setUp(() => AppUpdateDialog.isShowing = false);
  tearDown(() => AppUpdateDialog.isShowing = false);

  Widget wrap(
    Widget child, {
    ThemeData? theme,
    Size viewport = const Size(390, 844),
    double textScale = 1.0,
    TextDirection dir = TextDirection.ltr,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: viewport,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Directionality(
          textDirection: dir,
          child: Scaffold(body: child),
        ),
      ),
    );
  }

  testWidgets('flexible update launches store or records dismissal cleanly', (
    tester,
  ) async {
    final service = MockAppUpdateService();
    const info = AppUpdateInfo(
      type: AppUpdateType.flexible,
      currentVersion: '1.0.0',
      latestVersion: '1.0.5',
      minVersion: '1.0.0',
      releaseNotes: '• Cleaner bento cards',
      storeUrl: '',
    );

    await tester.pumpWidget(
      wrap(AppUpdateDialog(updateInfo: info, updateService: service)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('New Version Available!'), findsOneWidget);
    expect(find.text('v1.0.0  →  v1.0.5'), findsOneWidget);
    expect(find.text('REQUIRED'), findsNothing);

    await tester.tap(find.text('Maybe Later'));
    await tester.pumpAndSettle();
    expect(service.recordedDismissalVersion, '1.0.5');
  });

  testWidgets(
    'forced update shows REQUIRED, hides Maybe Later, and handles 320x568 Midnight 2.0x RTL',
    (tester) async {
      final service = MockAppUpdateService();
      const info = AppUpdateInfo(
        type: AppUpdateType.force,
        currentVersion: '1.0.0',
        latestVersion: '2.0.0',
        minVersion: '2.0.0',
        releaseNotes: '• Critical security upgrade\n• Sync reliability',
        storeUrl: '',
      );

      await tester.pumpWidget(
        wrap(
          AppUpdateDialog(updateInfo: info, updateService: service),
          theme: AppTheme.midnightTheme,
          viewport: const Size(320, 568),
          textScale: 2.0,
          dir: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update Required'), findsOneWidget);
      expect(find.text('REQUIRED'), findsOneWidget);
      expect(find.text('Maybe Later'), findsNothing);

      await tester.ensureVisible(find.text('Update Now'));
      await tester.tap(find.text('Update Now'));
      await tester.pumpAndSettle();
      expect(service.launchStoreCalled, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
