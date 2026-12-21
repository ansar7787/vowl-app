import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/global_error_boundary.dart';
import 'package:vowl/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'GlobalErrorBoundary displays Clean-White Swiss Bento card on error, copies details, and recovers',
    (tester) async {
      String? copiedClipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedClipboard = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      var shouldInjectError = true;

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
              child: GlobalErrorBoundary(
                child: Builder(
                  builder: (context) {
                    if (shouldInjectError) {
                      return ErrorWidget.builder(
                        FlutterErrorDetails(
                          exception: StateError('Simulated render fault'),
                        ),
                      );
                    }
                    return const Scaffold(
                      body: Center(child: Text('Recovered Child')),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.textContaining('Simulated render fault'), findsOneWidget);
      expect(find.text('Copy Error Details'), findsOneWidget);
      expect(find.text('Return to Base'), findsOneWidget);

      await tester.ensureVisible(find.text('Copy Error Details'));
      await tester.tap(find.text('Copy Error Details'));
      await tester.pumpAndSettle();
      expect(copiedClipboard, contains('Simulated render fault'));
      expect(find.text('Details Copied'), findsOneWidget);

      shouldInjectError = false;
      await tester.ensureVisible(find.text('Return to Base'));
      await tester.tap(find.text('Return to Base'));
      await tester.pumpAndSettle();

      expect(find.text('Recovered Child'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
