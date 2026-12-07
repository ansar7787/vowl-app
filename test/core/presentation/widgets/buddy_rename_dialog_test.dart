import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';

void main() {
  Widget wrapWithTrigger({String? currentNickname}) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      builder: (context, _) => MaterialApp(
        theme: ThemeData.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => BuddyRenameDialog.show(
                  context,
                  mascotId: 'vowl_prime',
                  currentNickname: currentNickname,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'enforces 9-char cap, name keyboard, minimum length guard, and tap-outside unfocus',
    (tester) async {
      await tester.pumpWidget(wrapWithTrigger());
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(BuddyRenameDialog), findsOneWidget);

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.maxLength, BuddyRenameDialog.maxNameLength);
      expect(BuddyRenameDialog.maxNameLength, 9);
      expect(textField.keyboardType, TextInputType.name);
      expect(textField.autocorrect, isFalse);

      // Entering long gibberish is clamped at 9 characters
      await tester.enterText(
        find.byType(TextField),
        'jfjjksgskkhfkhjdkdhkhdshj',
      );
      await tester.pump();

      expect(textField.controller!.text.length, 9);
      expect(find.text('9/9'), findsOneWidget);

      // Tapping outside the field inside the dialog unfocuses the keyboard
      await tester.tap(find.text('Name your buddy'));
      await tester.pump();
      expect(textField.focusNode!.hasFocus, isFalse);

      // Refocus, enter a single character, and press Save -> inline error stays open
      await tester.enterText(find.byType(TextField), 'J');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(find.byType(BuddyRenameDialog), findsOneWidget);
      expect(find.text('Name is too short'), findsOneWidget);

      // Valid short companion name saves and pops cleanly
      await tester.enterText(find.byType(TextField), 'Midnight');
      await tester.pump();
      expect(find.text('8/9'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(BuddyRenameDialog), findsNothing);
    },
  );
}
