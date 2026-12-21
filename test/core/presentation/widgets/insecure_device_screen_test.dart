import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/insecure_device_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('InsecureDeviceScreen', () {
    testWidgets('renders Clean Swiss Bento security alert cleanly on small screens and 2.0x scale', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
          ),
          child: InsecureDeviceScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Device Security Check Failed'), findsOneWidget);
      expect(find.byIcon(Icons.security_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
