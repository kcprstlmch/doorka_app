import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:doorka/features/auth/apple_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

AuthorizationCredentialAppleID credential({
  String? token = 'apple-token',
  String? name,
}) => AuthorizationCredentialAppleID(
  authorizationCode: 'code',
  userIdentifier: 'user',
  givenName: name,
  familyName: null,
  email: null,
  identityToken: token,
  state: null,
);

void main() {
  test('integration is disabled without an explicit activation flag', () {
    expect(appleSignInEnabled, isFalse);
  });

  test(
    'each request uses a fresh nonce and sends only its hash to Apple',
    () async {
      final nonces = <String>[];
      for (var i = 0; i < 2; i++) {
        String? sentNonce;
        final result = await requestAppleTokens(
          requestCredential: (hash) async {
            sentNonce = hash;
            return credential(name: ' Anna ');
          },
        );
        expect(
          sentNonce,
          sha256.convert(utf8.encode(result.rawNonce)).toString(),
        );
        expect(sentNonce, isNot(result.rawNonce));
        expect(base64Url.decode(result.rawNonce), hasLength(32));
        expect(result.idToken, 'apple-token');
        expect(result.fullName, 'Anna');
        nonces.add(result.rawNonce);
      }
      expect(nonces.toSet(), hasLength(2));
    },
  );

  test('missing name remains null on subsequent sign-in', () async {
    final result = await requestAppleTokens(
      requestCredential: (_) async => credential(),
    );
    expect(result.fullName, isNull);
  });

  test('missing identity token is rejected', () async {
    await expectLater(
      requestAppleTokens(
        requestCredential: (_) async => credential(token: null),
      ),
      throwsStateError,
    );
  });

  test('cancellation is preserved for the UI to handle', () async {
    await expectLater(
      requestAppleTokens(
        requestCredential: (_) async {
          throw const SignInWithAppleAuthorizationException(
            code: AuthorizationErrorCode.canceled,
            message: 'Canceled',
          );
        },
      ),
      throwsA(isA<SignInWithAppleAuthorizationException>()),
    );
  });
}
