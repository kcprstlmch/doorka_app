import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:doorka/features/auth/google_ios_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

class _Google extends GoogleSignInPlatform {
  InitParameters? parameters;
  String? token = 'google-token';
  bool cancel = false;

  @override
  Future<void> init(InitParameters params) async => parameters = params;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    if (cancel) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    }
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'test@example.com', id: 'test'),
      authenticationTokens: AuthenticationTokenData(idToken: token),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'each iOS attempt hashes a fresh nonce for Google and exchanges the raw value',
    () async {
      final nonces = <String>[];
      for (var attempt = 0; attempt < 2; attempt++) {
        final google = _Google();
        await authenticateGoogleIos(
          signIn: google,
          clientId: 'ios-client',
          serverClientId: 'web-client',
          exchangeToken: (token, nonce) async {
            expect(token, 'google-token');
            expect(
              google.parameters!.nonce,
              sha256.convert(utf8.encode(nonce)).toString(),
            );
            expect(google.parameters!.nonce, isNot(nonce));
            expect(base64Url.decode(nonce), hasLength(32));
            nonces.add(nonce);
          },
        );
        expect(google.parameters!.clientId, 'ios-client');
        expect(google.parameters!.serverClientId, 'web-client');
      }
      expect(nonces.toSet(), hasLength(2));
    },
  );

  for (final canceled in [false, true]) {
    test(
      canceled
          ? 'cancel does not exchange tokens'
          : 'missing token does not exchange nonce',
      () async {
        final google = _Google()..cancel = canceled;
        google.token = null;
        var exchanged = false;
        await expectLater(
          authenticateGoogleIos(
            signIn: google,
            clientId: 'ios-client',
            serverClientId: 'web-client',
            exchangeToken: (_, _) async => exchanged = true,
          ),
          throwsA(isA<GoogleSignInException>()),
        );
        expect(exchanged, isFalse);
      },
    );
  }
}
