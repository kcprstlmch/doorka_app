import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

Future<void> authenticateGoogleIos({
  required GoogleSignInPlatform signIn,
  required String clientId,
  required String serverClientId,
  required Future<void> Function(String idToken, String rawNonce) exchangeToken,
}) async {
  final random = Random.secure();
  final rawNonce = base64UrlEncode(
    List<int>.generate(32, (_) => random.nextInt(256)),
  );
  // Use a fresh iOS plugin instance per request: google_sign_in 7.2 stores
  // nonce at initialization, whereas its singleton must initialize only once.
  await signIn.init(
    InitParameters(
      clientId: clientId,
      serverClientId: serverClientId,
      nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
    ),
  );
  final result = await signIn.authenticate(const AuthenticateParameters());
  final idToken = result.authenticationTokens.idToken;
  if (idToken == null || idToken.isEmpty) {
    throw const GoogleSignInException(
      code: GoogleSignInExceptionCode.unknownError,
      description: 'Google returned no ID token.',
    );
  }
  await exchangeToken(idToken, rawNonce);
}
