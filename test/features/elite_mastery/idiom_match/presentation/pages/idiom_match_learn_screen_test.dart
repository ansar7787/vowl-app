import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/pages/idiom_match_learn_screen.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_misuse_buster_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_xray_quote_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_xray_token_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sampleLearnJson = '''
  {
    "gameType": "idiomMatch",
    "phase": "learn",
    "batchIndex": 1,
    "levels": "1-10",
    "cefr": "A2",
    "quests": [
      {
        "id": "ELT_IDIOMMATCH_L1_LEARN_Q1",
        "level": 1,
        "cefr": "A2",
        "phase": "learn",
        "idiom": "under the weather",
        "registerTag": "Casual & Workplace",
        "naturalQuote": "I'm feeling a bit under the weather today.",
        "wordBreakdown": [
          {"word": "under", "role": "Grammar Lock", "note": "Always under."},
          {"word": "the", "role": "Linking Beat", "note": "Quick article."},
          {"word": "weather", "role": "Figurative Shift", "note": "Means unwell."}
        ],
        "realMeaning": "Slightly sick or low on energy.",
        "literalTrap": "Standing outdoors in rain.",
        "wrongVariant": "below the weather",
        "whyWrong": "Prepositions are fixed — always say under.",
        "sayItTip": "Stress WEA-.",
        "naturalReply": "Hope you rest up and feel better soon!",
        "avoidWhen": "Avoid in formal HR or legal documents."
      }
    ]
  }
  ''';

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  void setPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('shows GameShimmerLoading while loading', (tester) async {
    await tester.pumpWidget(
      wrap(
        IdiomMatchLearnScreen(
          level: 1,
          assetLoader: (_) => Future<String>.delayed(
            const Duration(milliseconds: 50),
            () => sampleLearnJson,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
  });

  testWidgets('shows GameErrorView and retries cleanly', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      wrap(
        IdiomMatchLearnScreen(
          level: 1,
          assetLoader: (_) async {
            attempts++;
            if (attempts == 1) throw Exception('load error');
            return sampleLearnJson;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.byType(IdiomXrayQuoteCard), findsOneWidget);
  });

  testWidgets(
    'X-Ray tokens, speed toggle, Misuse Buster, and completion work',
    (tester) async {
      setPhoneViewport(tester);
      var completed = false;
      await tester.pumpWidget(
        wrap(
          IdiomMatchLearnScreen(
            level: 1,
            assetLoader: (_) async => sampleLearnJson,
            onOverrideComplete: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IdiomXrayQuoteCard), findsOneWidget);
      expect(find.byType(IdiomXrayTokenPanel), findsOneWidget);
      expect(find.byType(IdiomMisuseBusterCard), findsOneWidget);
      expect(
        find.byKey(const Key('learn_quote_translate_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('learn_token_translate_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('learn_meaning_translate_button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('learn_reply_audio_button')), findsOneWidget);
      expect(find.text('When to skip it'), findsOneWidget);

      // Toggle speed Normal -> Slow
      expect(find.text('Normal'), findsOneWidget);
      await tester.tap(find.byKey(const Key('learn_speed_toggle')));
      await tester.pump();
      expect(find.text('Slow'), findsOneWidget);

      // Tap word token 2
      await tester.ensureVisible(find.byKey(const Key('learn_xray_token_2')));
      await tester.tap(find.byKey(const Key('learn_xray_token_2')));
      await tester.pump();
      expect(find.text('Means unwell.'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);

      // Real Meaning sits behind active recall shutter until tapped
      expect(find.byKey(const Key('learn_meaning_shutter')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('learn_meaning_shutter')),
      );
      await tester.tap(find.byKey(const Key('learn_meaning_shutter')));
      await tester.pump();
      expect(find.text('Slightly sick or low on energy.'), findsOneWidget);

      // Tapping disabled Start Practice triggers nudge without completing
      await tester.tap(find.text('Start Practice'));
      await tester.pump();
      expect(completed, isFalse);
      expect(find.byKey(const Key('learn_buster_feedback')), findsOneWidget);

      // Bust broken phrasing -> unlocks CTA -> completes
      await tester.ensureVisible(find.byKey(const Key('learn_buster_broken')));
      await tester.tap(find.byKey(const Key('learn_buster_broken')));
      await tester.pump();
      expect(find.text('Good catch!'), findsOneWidget);

      await tester.tap(find.text('Start Practice'));
      await tester.pump();
      expect(completed, isTrue);
    },
  );
}
