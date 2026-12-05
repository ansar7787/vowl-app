import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/utils/mascot_message_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VowlAssets & Multi-Slot Equipping Unit Tests', () {
    test('equipping an accessory replaces only the same slot', () {
      var equipped = <AccessorySlot, String>{
        AccessorySlot.head: 'scholar_cap',
        AccessorySlot.neck: 'red_scarf',
        AccessorySlot.aura: 'frost_aura',
        AccessorySlot.charm: 'magic_wand',
      };

      // Equipping another head item replaces scholar_cap but preserves neck/aura/charm
      equipped = VowlAssets.equipAccessoryInSlot(equipped, 'round_glasses');
      expect(equipped[AccessorySlot.head], 'round_glasses');
      expect(equipped[AccessorySlot.neck], 'red_scarf');
      expect(equipped[AccessorySlot.aura], 'frost_aura');
      expect(equipped[AccessorySlot.charm], 'magic_wand');

      // Equipping bowtie replaces red_scarf in neck slot
      equipped = VowlAssets.equipAccessoryInSlot(equipped, 'bowtie');
      expect(equipped[AccessorySlot.neck], 'bowtie');
      expect(equipped[AccessorySlot.head], 'round_glasses');

      // Unequipping neck clears only neck
      equipped = VowlAssets.unequipSlot(equipped, AccessorySlot.neck);
      expect(equipped.containsKey(AccessorySlot.neck), isFalse);
      expect(equipped[AccessorySlot.head], 'round_glasses');
    });

    test('unknown buddy, emotion, and accessory keys fall back safely', () {
      expect(
        VowlAssets.mascotSvg('unknown_buddy'),
        'assets/images/mascot/buddies/vowl_prime.svg',
      );
      expect(
        VowlAssets.mascotEmotionSvg('unknown_buddy', 'unknown_emotion'),
        'assets/images/mascot/buddies/vowl_prime.svg',
      );
      expect(
        VowlAssets.mascotEmotionSvg('golden_dragon', 'happy'),
        'assets/images/mascot/buddies/emotions/golden_dragon_happy.svg',
      );
      expect(VowlAssets.hasAccessory('non_existent'), isFalse);
      expect(VowlAssets.hasAccessory('round_glasses'), isTrue);
      expect(VowlAssets.hasAccessory('bowtie'), isTrue);

      final unchanged = VowlAssets.equipAccessoryInSlot(
        const {AccessorySlot.head: 'scholar_cap'},
        'non_existent',
      );
      expect(unchanged, const {AccessorySlot.head: 'scholar_cap'});
    });

    test('UserModel migrates legacy vowlEquippedAccessory and roundtrips multi-slot', () {
      final legacyModel = UserModel.fromMap({
        'id': 'u1',
        'email': 'a@b.com',
        'vowlEquippedAccessory': 'scholar_cap',
      }, 'u1');

      expect(
        legacyModel.vowlEquippedAccessories,
        const {AccessorySlot.head: 'scholar_cap'},
      );
      expect(
        legacyModel.effectiveEquippedAccessories,
        const {AccessorySlot.head: 'scholar_cap'},
      );

      final multiModel = UserModel.fromMap({
        'id': 'u2',
        'email': 'b@c.com',
        'vowlEquippedAccessories': {
          'head': 'round_glasses',
          'neck': 'bowtie',
          'aura': 'wind_whistler',
          'charm': 'dragon_gem',
        },
      }, 'u2');

      expect(multiModel.vowlEquippedAccessories, const {
        AccessorySlot.head: 'round_glasses',
        AccessorySlot.neck: 'bowtie',
        AccessorySlot.aura: 'wind_whistler',
        AccessorySlot.charm: 'dragon_gem',
      });

      final roundtrip = UserModel.fromMap(multiModel.toMap(), 'u2');
      expect(roundtrip.vowlEquippedAccessories, multiModel.vowlEquippedAccessories);

      final cleared = multiModel.copyWith(
        vowlEquippedAccessory: null,
        vowlEquippedAccessories: const {},
      );
      final clearedRoundtrip = UserModel.fromMap(cleared.toMap(), 'u2');
      expect(clearedRoundtrip.vowlEquippedAccessories, isEmpty);
      expect(clearedRoundtrip.effectiveEquippedAccessories, isEmpty);
    });

    test('MascotMessageHelper.getMascotState keeps between-question mood encouraging', () {
      // Right answer -> happy; wrong answer -> sad
      expect(
        MascotMessageHelper.getMascotState(
          isComplete: false,
          isGameOver: false,
          isAnswered: true,
          isCorrect: true,
          lives: 3,
        ),
        VowlMascotState.happy,
      );
      expect(
        MascotMessageHelper.getMascotState(
          isComplete: false,
          isGameOver: false,
          isAnswered: true,
          isCorrect: false,
          lives: 2,
        ),
        VowlMascotState.sad,
      );

      // Next question with 2/3 lives stays neutral (never permanently sad/worried)
      expect(
        MascotMessageHelper.getMascotState(
          isComplete: false,
          isGameOver: false,
          isAnswered: false,
          isCorrect: null,
          lives: 2,
          maxLives: 3,
        ),
        VowlMascotState.neutral,
      );

      // Last life (1/3) or hint used -> worried; thinking & idle -> thinking / closed
      expect(
        MascotMessageHelper.getMascotState(
          isComplete: false,
          isGameOver: false,
          isAnswered: false,
          isCorrect: null,
          lives: 1,
          maxLives: 3,
        ),
        VowlMascotState.worried,
      );
      expect(
        MascotMessageHelper.getMascotState(
          isComplete: false,
          isGameOver: false,
          isAnswered: false,
          isCorrect: null,
          lives: 3,
          isThinking: true,
        ),
        VowlMascotState.thinking,
      );
      expect(
        MascotMessageHelper.getMascotState(
          isComplete: false,
          isGameOver: false,
          isAnswered: false,
          isCorrect: null,
          lives: 3,
          isIdle: true,
        ),
        VowlMascotState.closed,
      );
    });
  });

  group('BuddyAvatar Widget Tests', () {
    testWidgets(
      'renders all 10 buddies x 6 emotions x one accessory per slot without exceptions',
      (tester) async {
        const equippedAllSlots = {
          AccessorySlot.aura: 'starlight_aura',
          AccessorySlot.neck: 'bowtie',
          AccessorySlot.head: 'round_glasses',
          AccessorySlot.charm: 'magic_wand',
        };

        for (final buddyKey in VowlAssets.mascotMap.keys) {
          for (final emotion in VowlAssets.supportedEmotions) {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Center(
                    child: BuddyAvatar(
                      buddyKey: buddyKey,
                      emotion: emotion,
                      equipped: equippedAllSlots,
                      size: 96,
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(find.byType(BuddyAvatar), findsOneWidget);
            // 1 aura + 1 buddy + 3 foreground slots = 5 SvgPicture layers
            expect(find.byType(SvgPicture), findsNWidgets(5));
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets('renders safely when given unknown buddy/emotion/accessory keys', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: BuddyAvatar(
                buddyKey: 'unknown_legacy_pet',
                emotion: 'invalid_mood',
                equipped: {AccessorySlot.head: 'unknown_hat'},
                size: 80,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BuddyAvatar), findsOneWidget);
      // Unknown accessory skipped; unknown buddy falls back to vowl_prime
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('VowlAssets buddies and accessories are ordered low-to-high by price', () {
      final mascotPrices = VowlAssets.mascotMap.keys
          .map(VowlAssets.getMascotPrice)
          .toList();
      for (var i = 1; i < mascotPrices.length; i++) {
        expect(mascotPrices[i], greaterThanOrEqualTo(mascotPrices[i - 1]));
      }

      final accessoryPrices = VowlAssets.accessoryMap.keys
          .map(VowlAssets.getAccessoryPrice)
          .toList();
      for (var i = 1; i < accessoryPrices.length; i++) {
        expect(accessoryPrices[i], greaterThanOrEqualTo(accessoryPrices[i - 1]));
      }
    });

    testWidgets('ModernGameDialog exit confirmation displays sad companion buddy', (
      tester,
    ) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: ModernGameDialog(
                title: 'QUIT GAME?',
                description: 'Progress will be lost.',
                buttonText: 'KEEP PLAYING',
                onButtonPressed: () {},
                isSuccess: true,
                isExitConfirmation: true,
                adButtonText: 'EXIT',
                onAdAction: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final avatar = tester.widget<BuddyAvatar>(find.byType(BuddyAvatar));
      expect(avatar.emotion, 'sad');
      expect(tester.takeException(), isNull);
    });
  });
}
