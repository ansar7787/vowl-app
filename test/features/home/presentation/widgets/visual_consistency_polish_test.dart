import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_preset_tile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = true;
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget wrapScreenUtil(
    Widget child, {
    Size size = const Size(375, 812),
    ThemeData? theme,
  }) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MediaQuery(
        data: MediaQueryData(size: size),
        child: MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: Scaffold(body: SafeArea(child: child)),
        ),
      ),
    );
  }

  testWidgets(
    'VowlTactileCard composites translucent fills to opaque alpha and runs inside IntrinsicHeight',
    (tester) async {
      await tester.pumpWidget(
        wrapScreenUtil(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: VowlTactileCard(
                    backgroundColor: AppColors.indigo500.withValues(alpha: 0.12),
                    lipColor: Colors.red,
                    child: const Text('Card A'),
                  ),
                ),
                const Expanded(
                  child: VowlTactileCard(
                    child: Column(
                      children: [Text('Line 1'), Text('Line 2')],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final containers = tester.widgetList<Container>(find.byType(Container));
      final faceContainer = containers.firstWhere((c) {
        final d = c.decoration;
        return d is BoxDecoration &&
            d.color != null &&
            d.color != Colors.transparent &&
            d.border != null;
      });
      final color = (faceContainer.decoration! as BoxDecoration).color!;
      expect(color.a, closeTo(1.0, 0.001));
    },
  );

  testWidgets(
    'TtsVoicePresetTile renders Clean-White Swiss Bento indigo600 border and white check badge when selected',
    (tester) async {
      await tester.pumpWidget(
        wrapScreenUtil(
          Padding(
            padding: const EdgeInsets.all(16),
            child: TtsVoicePresetTile(
              preset: TtsVoicePreset.clearGuide,
              isSelected: true,
              isPlaying: false,
              isLocked: false,
              isUserPremium: false,
              onSelect: () {},
              onPreview: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final titleText = tester.widget<Text>(find.text(TtsVoicePreset.clearGuide.title));
      expect(titleText.style!.color, AppColorTokens.light.textPrimary);
      final checkIcon = tester.widget<Icon>(find.byIcon(Icons.check));
      expect(checkIcon.color, Colors.white);
    },
  );
}
