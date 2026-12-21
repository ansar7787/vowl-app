import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockLocaleService mockLocaleService;

  setUp(() {
    CustomSnackBar.resetDebounce();
    mockLocaleService = MockLocaleService();
    when(
      () => mockLocaleService.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((inv) {
      final key = inv.positionalArguments[0] as String;
      final fallback = inv.namedArguments[#fallback] as String?;
      return fallback ?? key;
    });
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    initLocaleServiceReference(mockLocaleService);
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
  });

  tearDown(() {
    CustomSnackBar.resetDebounce();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
  });

  testWidgets(
    'CustomSnackBar renders native-dp Swiss Bento card across Midnight/2.0x/RTL and supports action + dismiss',
    (tester) async {
      var actionPressed = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
          ),
          child: MaterialApp(
            theme: AppTheme.midnightTheme,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Builder(
                  builder: (ctx) => Center(
                    child: ElevatedButton(
                      onPressed: () => CustomSnackBar.show(
                        context: ctx,
                        message: 'Saved offline progress safely',
                        type: CustomSnackBarType.success,
                        actionLabel: 'Undo',
                        onAction: () => actionPressed = true,
                      ),
                      child: const Text('Show'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Success'), findsOneWidget);
      expect(find.text('Saved offline progress safely'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(actionPressed, isTrue);
      expect(find.text('Saved offline progress safely'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CustomSnackBar deduplicates rapid repeats and clears debounce on manual close',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    CustomSnackBar.show(
                      context: ctx,
                      message: 'Duplicate check',
                      type: CustomSnackBarType.error,
                    );
                    CustomSnackBar.show(
                      context: ctx,
                      message: 'Duplicate check',
                      type: CustomSnackBarType.error,
                    );
                  },
                  child: const Text('Trigger'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Duplicate check'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate check'), findsNothing);

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Duplicate check'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Long multiline error message scrolls cleanly at 320x568@2.0x RTL without IntrinsicHeight errors.
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(2.0)),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => CustomSnackBar.show(
                      context: ctx,
                      message:
                          'Unable to sync your weekly league reward right now. Check your network connection and try again.',
                      type: CustomSnackBarType.error,
                    ),
                    child: const Text('LongError'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('LongError'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Unable to sync'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
