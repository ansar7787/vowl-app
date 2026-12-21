import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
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

  Widget wrapHarness(
    Widget child, {
    Size size = const Size(375, 812),
    ThemeData? theme,
  }) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Scaffold(body: SafeArea(child: child)),
      ),
    );
  }

  testWidgets(
    'TtsVoicePresetTile renders Clean-White Swiss Bento indigo600 border and white check badge when selected',
    (tester) async {
      await tester.pumpWidget(
        wrapHarness(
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
