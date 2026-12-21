import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/contact_phone_bottom_sheet.dart';
import 'package:vowl/core/theme/app_theme.dart';

void main() {
  testWidgets(
    'ContactPhoneBottomSheet validates 10-digit Indian phone number cleanly across 320x568 Midnight 2.0x',
    (tester) async {
      String? poppedResult;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
          ),
          child: MaterialApp(
            theme: AppTheme.midnightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      poppedResult = await ContactPhoneBottomSheet.show(ctx);
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('UPI & Payment Mobile Number'), findsOneWidget);
      expect(find.text('0/10'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '+919876543210');
      await tester.pumpAndSettle();

      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('10/10'), findsOneWidget);

      await tester.tap(find.text('Proceed to Payment Options'));
      await tester.pumpAndSettle();

      expect(poppedResult, '9876543210');
      expect(tester.takeException(), isNull);
    },
  );
}
