import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/app_update_dialog.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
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
  }) async {
    return const AppUpdateInfo(
      type: AppUpdateType.flexible,
      currentVersion: '1.0.0',
      latestVersion: '1.0.1',
      minVersion: '1.0.0',
      releaseNotes: '• Polish',
      storeUrl: '',
    );
  }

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
  setUp(() {
    AppUpdateDialog.isShowing = false;
    VowlMotion.lowAnimationModeOverride.value = true;
  });

  tearDown(() {
    AppUpdateDialog.isShowing = false;
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget createTestWidget({
    required AppUpdateInfo info,
    required AppUpdateService service,
    ThemeData? theme,
    double textScale = 1.0,
  }) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(
        theme: theme,
        home: Builder(
          builder: (innerContext) => MediaQuery(
            data: MediaQuery.of(
              innerContext,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: AppUpdateDialog(updateInfo: info, updateService: service),
            ),
          ),
        ),
      ),
    );
  }

  void setPhoneViewport(WidgetTester tester, [Size size = const Size(390, 844)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
  }

  group('AppUpdateDialog Widget Tests', () {
    testWidgets(
      'renders flexible update with Update Now and Maybe Later buttons',
      (tester) async {
        setPhoneViewport(tester);
        final mockService = MockAppUpdateService();
        const info = AppUpdateInfo(
          type: AppUpdateType.flexible,
          currentVersion: '1.0.0',
          latestVersion: '1.0.5',
          minVersion: '1.0.0',
          releaseNotes: '• Better animations\n• Rank stability',
          storeUrl: '',
        );

        await tester.pumpWidget(
          createTestWidget(info: info, service: mockService),
        );
        await tester.pumpAndSettle();

        expect(find.text('New Version Available!'), findsOneWidget);
        expect(find.text('v1.0.0  →  v1.0.5'), findsOneWidget);
        expect(
          find.text('• Better animations\n• Rank stability'),
          findsOneWidget,
        );
        expect(find.text('Update Now'), findsOneWidget);
        expect(find.text('Maybe Later'), findsOneWidget);
        expect(find.text('REQUIRED'), findsNothing);

        // Tap Maybe Later
        await tester.tap(find.text('Maybe Later'));
        await tester.pumpAndSettle();
        expect(mockService.recordedDismissalVersion, '1.0.5');
      },
    );

    testWidgets('renders forced update with REQUIRED badge and no Maybe Later', (
      tester,
    ) async {
      setPhoneViewport(tester);
      final mockService = MockAppUpdateService();
      const info = AppUpdateInfo(
        type: AppUpdateType.force,
        currentVersion: '1.0.0',
        latestVersion: '2.0.0',
        minVersion: '2.0.0',
        releaseNotes: 'Critical security update',
        storeUrl: '',
      );

      await tester.pumpWidget(
        createTestWidget(info: info, service: mockService),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update Required'), findsOneWidget);
      expect(find.text('v1.0.0  →  v2.0.0'), findsOneWidget);
      expect(find.text('REQUIRED'), findsOneWidget);
      expect(find.text('Critical security update'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.text('Maybe Later'), findsNothing);

      // Tap Update Now
      await tester.tap(find.text('Update Now'));
      await tester.pumpAndSettle();
      expect(mockService.launchStoreCalled, isTrue);
    });

    testWidgets('renders default release notes when releaseNotes is empty', (
      tester,
    ) async {
      setPhoneViewport(tester);
      final mockService = MockAppUpdateService();
      const info = AppUpdateInfo(
        type: AppUpdateType.flexible,
        currentVersion: '1.0.0',
        latestVersion: '1.0.2',
        minVersion: '1.0.0',
        releaseNotes: '',
        storeUrl: '',
      );

      await tester.pumpWidget(
        createTestWidget(info: info, service: mockService),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Performance enhancements'), findsOneWidget);
    });

    testWidgets(
      'shows error feedback when store launch fails',
      (tester) async {
        setPhoneViewport(tester);
        final mockService = MockAppUpdateService(launchStoreResult: false);
        const info = AppUpdateInfo(
          type: AppUpdateType.flexible,
          currentVersion: '1.0.6',
          latestVersion: '1.0.8',
          minVersion: '1.0.0',
          releaseNotes: '• Bug fixes',
          storeUrl: '',
        );

        await tester.pumpWidget(
          createTestWidget(info: info, service: mockService),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Update Now'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(mockService.launchStoreCalled, isTrue);
        expect(
          find.textContaining('Could not open the store automatically'),
          findsOneWidget,
        );
        // Pump past CustomSnackBar auto-dismiss timer so test ends cleanly
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'records dismissal when flexible dialog is popped via back/barrier',
      (tester) async {
        setPhoneViewport(tester);
        final mockService = MockAppUpdateService();
        const info = AppUpdateInfo(
          type: AppUpdateType.flexible,
          currentVersion: '1.0.6',
          latestVersion: '1.0.9',
          minVersion: '1.0.0',
          releaseNotes: '• Polish',
          storeUrl: '',
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(375, 812),
            builder: (context, _) => MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => AppUpdateDialog.show(
                        ctx,
                        updateInfo: info,
                        updateService: mockService,
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(AppUpdateDialog.isShowing, isTrue);

        // Simulate Android back button / barrier tap pop
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(AppUpdateDialog.isShowing, isFalse);
        expect(mockService.recordedDismissalVersion, '1.0.9');
      },
    );

    testWidgets(
      'renders without overflow on small viewport (320x568) with 1.3x text scale in dark mode',
      (tester) async {
        setPhoneViewport(tester, const Size(320, 568));
        final mockService = MockAppUpdateService();
        const info = AppUpdateInfo(
          type: AppUpdateType.flexible,
          currentVersion: '1.0.6',
          latestVersion: '1.0.8',
          minVersion: '1.0.0',
          releaseNotes:
              '• Item 1\n• Item 2\n• Item 3\n• Item 4\n• Item 5\n• Item 6\n• Item 7\n• Item 8',
          storeUrl: '',
        );

        await tester.pumpWidget(
          createTestWidget(
            info: info,
            service: mockService,
            theme: ThemeData.dark(),
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Update Now'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
