import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/utils/auth_verification_helper.dart';

class _MockFirebaseUser extends Mock implements firebase_auth.User {}

class _MockUserInfo extends Mock implements firebase_auth.UserInfo {}

void main() {
  group('AuthVerificationHelper.isVerifiedUser', () {
    test('returns false when user is null', () {
      expect(AuthVerificationHelper.isVerifiedUser(null), isFalse);
    });

    test('returns true when Firebase emailVerified is true', () {
      final user = _MockFirebaseUser();
      when(() => user.emailVerified).thenReturn(true);
      when(() => user.providerData).thenReturn(const []);

      expect(AuthVerificationHelper.isVerifiedUser(user), isTrue);
    });

    test(
      'returns true for Google OAuth user even if emailVerified flag lags',
      () {
        final user = _MockFirebaseUser();
        final googleInfo = _MockUserInfo();
        when(() => googleInfo.providerId).thenReturn('google.com');
        when(() => user.emailVerified).thenReturn(false);
        when(() => user.providerData).thenReturn([googleInfo]);

        expect(AuthVerificationHelper.isVerifiedUser(user), isTrue);
      },
    );

    test(
      'returns true for Apple OAuth user even if emailVerified flag lags',
      () {
        final user = _MockFirebaseUser();
        final appleInfo = _MockUserInfo();
        when(() => appleInfo.providerId).thenReturn('apple.com');
        when(() => user.emailVerified).thenReturn(false);
        when(() => user.providerData).thenReturn([appleInfo]);

        expect(AuthVerificationHelper.isVerifiedUser(user), isTrue);
      },
    );

    test('returns false for unverified email/password signup user', () {
      final user = _MockFirebaseUser();
      final passwordInfo = _MockUserInfo();
      when(() => passwordInfo.providerId).thenReturn('password');
      when(() => user.emailVerified).thenReturn(false);
      when(() => user.providerData).thenReturn([passwordInfo]);

      expect(AuthVerificationHelper.isVerifiedUser(user), isFalse);
    });
  });
}
