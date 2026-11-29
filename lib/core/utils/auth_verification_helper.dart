import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

/// Shared helper determining whether a Firebase Auth session already has
/// verified email status (directly or via trusted OAuth identity providers).
class AuthVerificationHelper {
  AuthVerificationHelper._();

  static const Set<String> _trustedOAuthProviders = {'google.com', 'apple.com'};

  /// Returns `true` when [user] has `emailVerified == true` or is authenticated
  /// via a trusted OAuth identity provider that pre-verifies email ownership.
  static bool isVerifiedUser(firebase_auth.User? user) {
    if (user == null) return false;
    if (user.emailVerified) return true;
    return user.providerData.any(
      (info) => _trustedOAuthProviders.contains(info.providerId),
    );
  }
}
