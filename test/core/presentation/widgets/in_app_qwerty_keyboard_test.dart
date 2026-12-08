import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/game_mechanics/typing/blind_dictation_wrapper.dart';
import 'package:vowl/core/presentation/game_mechanics/typing/smart_typo_controller.dart';
import 'package:vowl/core/presentation/game_mechanics/typing/type_to_confirm_overlay.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/writing/describe_situation_writing/presentation/widgets/describe_situation_writing_area.dart';

class _MockHapticService extends Mock implements HapticService {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

Widget _wrap(Widget child, {TextDirection textDirection = TextDirection.ltr}) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Directionality(
        textDirection: textDirection,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('fullSentence mode auto-capitalizes first letter and resets Shift', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        InAppQwertyKeyboard(
          controller: controller,
          mode: InAppKeyboardMode.fullSentence,
          isDark: false,
          onKeyTap: (ch) => InAppQwertyKeyboard.insertText(controller, ch),
          onBackspace: () => InAppQwertyKeyboard.deleteBackward(controller),
        ),
      ),
    );

    // Initially Shift is auto-armed so tapping H emits 'H', then resets to lowercase.
    await tester.tap(find.byKey(const Key('qwerty_key_h')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('qwerty_key_i')));
    await tester.pump();

    expect(controller.text, 'Hi');
  });

  testWidgets('long-press Shift enables Caps Lock until tapped off', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'a');
    controller.selection = const TextSelection.collapsed(offset: 1);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        InAppQwertyKeyboard(
          controller: controller,
          mode: InAppKeyboardMode.fullSentence,
          isDark: false,
          onKeyTap: (ch) => InAppQwertyKeyboard.insertText(controller, ch),
          onBackspace: () => InAppQwertyKeyboard.deleteBackward(controller),
        ),
      ),
    );

    await tester.longPress(find.byKey(const Key('qwerty_key_shift')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('qwerty_key_b')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('qwerty_key_c')));
    await tester.pump();
    expect(controller.text, 'aBC');

    await tester.tap(find.byKey(const Key('qwerty_key_shift')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('qwerty_key_d')));
    await tester.pump();
    expect(controller.text, 'aBCd');
  });

  testWidgets('123 symbols layer types digits and punctuation', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        InAppQwertyKeyboard(
          controller: controller,
          mode: InAppKeyboardMode.fullSentence,
          isDark: false,
          onKeyTap: (ch) => InAppQwertyKeyboard.insertText(controller, ch),
          onBackspace: () => InAppQwertyKeyboard.deleteBackward(controller),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('qwerty_key_symbols')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('qwerty_key_5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('qwerty_key_sym_question')));
    await tester.pump();

    expect(controller.text, '5?');

    await tester.tap(find.byKey(const Key('qwerty_key_symbols')));
    await tester.pump();
    expect(find.byKey(const Key('qwerty_key_q')), findsOneWidget);
  });

  testWidgets('double-tap space inserts period and arms sentence capitalization', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Hello');
    controller.selection = const TextSelection.collapsed(offset: 5);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        InAppQwertyKeyboard(
          controller: controller,
          mode: InAppKeyboardMode.fullSentence,
          isDark: false,
          onKeyTap: (ch) => InAppQwertyKeyboard.insertText(controller, ch),
          onBackspace: () => InAppQwertyKeyboard.deleteBackward(controller),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('qwerty_key_space')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('qwerty_key_space')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('qwerty_key_w')));
    await tester.pump();

    expect(controller.text, 'Hello. W');
  });

  testWidgets('QWERTY layout stays LTR inside RTL locales', (tester) async {
    await tester.pumpWidget(
      _wrap(
        InAppQwertyKeyboard(
          mode: InAppKeyboardMode.compactLetters,
          isDark: false,
          onKeyTap: (_) {},
          onBackspace: () {},
        ),
        textDirection: TextDirection.rtl,
      ),
    );

    final qDx = tester.getCenter(find.byKey(const Key('qwerty_key_q'))).dx;
    final pDx = tester.getCenter(find.byKey(const Key('qwerty_key_p'))).dx;
    expect(qDx, lessThan(pDx));
  });

  testWidgets('insertText and deleteBackward preserve SmartTypoController diff reset', (
    tester,
  ) async {
    final controller = SmartTypoController(expectedText: 'cat');
    controller.text = 'ca';
    controller.selection = const TextSelection.collapsed(offset: 2);
    controller.showDiff = true;
    addTearDown(controller.dispose);

    String? lastChanged;
    InAppQwertyKeyboard.insertText(
      controller,
      't',
      onChanged: (v) => lastChanged = v,
    );

    expect(controller.text, 'cat');
    expect(controller.showDiff, isFalse);
    expect(lastChanged, 'cat');

    controller.showDiff = true;
    InAppQwertyKeyboard.deleteBackward(
      controller,
      onChanged: (v) => lastChanged = v,
    );
    expect(controller.text, 'ca');
    expect(controller.showDiff, isFalse);
    expect(lastChanged, 'ca');
  });

  testWidgets(
    'TypeToConfirmOverlay uses TextInputType.none and completes via in-app keyboard taps',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      VowlMotion.lowAnimationModeOverride.value = true;
      addTearDown(() => VowlMotion.lowAnimationModeOverride.value = false);

      final authBloc = _MockAuthBloc();
      final economyBloc = _MockEconomyBloc();
      when(() => authBloc.state).thenReturn(const AuthState.unauthenticated());
      when(() => economyBloc.state).thenReturn(const EconomyState());

      final haptics = _MockHapticService();
      when(() => haptics.light()).thenAnswer((_) async {});
      when(() => haptics.selection()).thenAnswer((_) async {});
      when(() => haptics.success()).thenAnswer((_) async {});
      when(() => haptics.error()).thenAnswer((_) async {});
      if (di.sl.isRegistered<HapticService>()) {
        di.sl.unregister<HapticService>();
      }
      di.sl.registerSingleton<HapticService>(haptics);
      addTearDown(() async {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      });

      var confirmed = false;
      await tester.pumpWidget(
        _wrap(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: authBloc),
              BlocProvider<EconomyBloc>.value(value: economyBloc),
            ],
            child: SingleChildScrollView(
              child: TypeToConfirmOverlay(
                expectedText: 'Hi',
                primaryColor: Colors.indigo,
                isPositioned: false,
                onConfirmed: () => confirmed = true,
                onSkipped: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, TextInputType.none);

      await tester.ensureVisible(
        find.byKey(const Key('type_to_confirm_qwerty_submit')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('type_to_confirm_qwerty_h')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('type_to_confirm_qwerty_i')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('type_to_confirm_qwerty_submit')));
      await tester.pump(const Duration(milliseconds: 900));

      expect(confirmed, isTrue);
    },
  );

  testWidgets(
    'BlindDictationWrapper uses TextInputType.none and completes via in-app keyboard taps',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      VowlMotion.lowAnimationModeOverride.value = true;
      addTearDown(() => VowlMotion.lowAnimationModeOverride.value = false);

      final authBloc = _MockAuthBloc();
      final economyBloc = _MockEconomyBloc();
      when(() => authBloc.state).thenReturn(const AuthState.unauthenticated());
      when(() => economyBloc.state).thenReturn(const EconomyState());

      final haptics = _MockHapticService();
      when(() => haptics.light()).thenAnswer((_) async {});
      when(() => haptics.selection()).thenAnswer((_) async {});
      when(() => haptics.success()).thenAnswer((_) async {});
      when(() => haptics.error()).thenAnswer((_) async {});
      if (di.sl.isRegistered<HapticService>()) {
        di.sl.unregister<HapticService>();
      }
      di.sl.registerSingleton<HapticService>(haptics);
      addTearDown(() async {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      });

      var confirmed = false;
      await tester.pumpWidget(
        _wrap(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: authBloc),
              BlocProvider<EconomyBloc>.value(value: economyBloc),
            ],
            child: SingleChildScrollView(
              child: BlindDictationWrapper(
                expectedText: 'go',
                primaryColor: Colors.blue,
                isPositioned: false,
                onConfirmed: () => confirmed = true,
                onSkipped: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, TextInputType.none);

      await tester.ensureVisible(
        find.byKey(const Key('blind_dictation_qwerty_submit')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('blind_dictation_qwerty_g')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('blind_dictation_qwerty_o')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('blind_dictation_qwerty_submit')));
      await tester.pump(const Duration(milliseconds: 700));

      expect(confirmed, isTrue);
    },
  );

  testWidgets(
    'DescribeSituationWritingArea opens inline keyboard on focus, types Shift+punctuation, and hides on Hide tap',
    (tester) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(() {
        controller.dispose();
        focusNode.dispose();
      });

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: DescribeSituationWritingArea(
              textController: controller,
              focusNode: focusNode,
              minWords: 2,
              wordCount: 0,
              usedKeywords: const [],
              color: Colors.indigo,
              isDark: false,
            ),
          ),
        ),
      );

      // Hidden until focused
      expect(
        find.byKey(const Key('describe_situation_qwerty_h')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const Key('describe_situation_input_field')),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('describe_situation_qwerty_h')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('describe_situation_qwerty_h')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('describe_situation_qwerty_i')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('describe_situation_qwerty_period')),
      );
      await tester.pump();

      expect(controller.text, 'Hi.');

      await tester.tap(find.byKey(const Key('describe_situation_qwerty_hide')));
      await tester.pump();

      expect(
        find.byKey(const Key('describe_situation_qwerty_h')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'canSubmitListenable scopes rebuilds so typing characters 2..N causes zero host or key rebuilds',
    (tester) async {
      final controller = TextEditingController();
      final canSubmit = ValueNotifier<bool>(false);
      var hostBuilds = 0;
      var submittedCount = 0;
      void sync() {
        final next = controller.text.trim().isNotEmpty;
        if (canSubmit.value != next) {
          canSubmit.value = next;
        }
      }

      controller.addListener(sync);
      addTearDown(() {
        controller.removeListener(sync);
        controller.dispose();
        canSubmit.dispose();
      });

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              hostBuilds++;
              return InAppQwertyKeyboard(
                controller: controller,
                mode: InAppKeyboardMode.fullSentence,
                actionType: InAppKeyboardAction.submit,
                isDark: false,
                canSubmitListenable: canSubmit,
                onKeyTap: (ch) =>
                    InAppQwertyKeyboard.insertText(controller, ch),
                onBackspace: () =>
                    InAppQwertyKeyboard.deleteBackward(controller),
                onSubmit: () => submittedCount++,
              );
            },
          ),
        ),
      );

      expect(hostBuilds, 1);

      // Submit is gated while empty.
      await tester.tap(find.byKey(const Key('qwerty_key_submit')));
      await tester.pump();
      expect(submittedCount, 0);

      // Char 1 ('h' -> 'H'): flips canSubmit false -> true and auto-unshifts.
      await tester.tap(find.byKey(const Key('qwerty_key_h')));
      await tester.pump();
      expect(controller.text, 'H');
      expect(canSubmit.value, isTrue);
      expect(hostBuilds, 1);

      // Capture widget instances after char 1.
      final qKeyAfterChar1 = tester.widget(find.byKey(const Key('qwerty_key_q')));
      final submitKeyAfterChar1 =
          tester.widget(find.byKey(const Key('qwerty_key_submit')));

      // Typing chars 2..5 must NOT rebuild host, key rows, or submit key.
      for (final ch in ['e', 'l', 'l', 'o']) {
        await tester.tap(find.byKey(Key('qwerty_key_$ch')));
        await tester.pump();
      }

      expect(controller.text, 'Hello');
      expect(hostBuilds, 1);
      expect(
        identical(
          tester.widget(find.byKey(const Key('qwerty_key_q'))),
          qKeyAfterChar1,
        ),
        isTrue,
      );
      expect(
        identical(
          tester.widget(find.byKey(const Key('qwerty_key_submit'))),
          submitKeyAfterChar1,
        ),
        isTrue,
      );

      // Submit now fires when non-empty.
      await tester.tap(find.byKey(const Key('qwerty_key_submit')));
      await tester.pump();
      expect(submittedCount, 1);
    },
  );

  testWidgets(
    'actionType.hide avoids duplicate collapse icon and disabled keys ignore taps',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var hideCalls = 0;

      await tester.pumpWidget(
        _wrap(
          InAppQwertyKeyboard(
            controller: controller,
            mode: InAppKeyboardMode.fullSentence,
            actionType: InAppKeyboardAction.hide,
            showQuickPunctuationBar: true,
            isDark: false,
            onHide: () => hideCalls++,
            onKeyTap: (ch) => InAppQwertyKeyboard.insertText(controller, ch),
            onBackspace: () => InAppQwertyKeyboard.deleteBackward(controller),
          ),
        ),
      );

      expect(find.byKey(const Key('qwerty_key_hide')), findsOneWidget);
      expect(find.byKey(const Key('qwerty_key_collapse')), findsNothing);

      await tester.tap(find.byKey(const Key('qwerty_key_hide')));
      await tester.pump();
      expect(hideCalls, 1);

      // Disabled keyboard ignores character taps.
      await tester.pumpWidget(
        _wrap(
          InAppQwertyKeyboard(
            controller: controller,
            mode: InAppKeyboardMode.fullSentence,
            actionType: InAppKeyboardAction.hide,
            enabled: false,
            isDark: false,
            onKeyTap: (ch) => InAppQwertyKeyboard.insertText(controller, ch),
            onBackspace: () => InAppQwertyKeyboard.deleteBackward(controller),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('qwerty_key_q')));
      await tester.pump();
      expect(controller.text, isEmpty);
    },
  );
}
