import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

const appleSignInEnabled = bool.fromEnvironment('APPLE_SIGN_IN_ENABLED');

Future<({String idToken, String rawNonce, String? fullName})>
requestAppleTokens({
  Future<AuthorizationCredentialAppleID> Function(String hashedNonce)?
  requestCredential,
}) async {
  final random = Random.secure();
  final rawNonce = base64UrlEncode(
    List<int>.generate(32, (_) => random.nextInt(256)),
  );
  final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
  final credential = await (requestCredential != null
      ? requestCredential(hashedNonce)
      : SignInWithApple.getAppleIDCredential(
          scopes: [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
          nonce: hashedNonce,
        ));
  final token = credential.identityToken;
  if (token == null || token.isEmpty) {
    throw StateError('Apple returned no identity token.');
  }
  final name = [credential.givenName, credential.familyName]
      .whereType<String>()
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .join(' ');
  return (
    idToken: token,
    rawNonce: rawNonce,
    fullName: name.isEmpty ? null : name,
  );
}
