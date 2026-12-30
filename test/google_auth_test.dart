import 'package:doorka/app_design.dart';
import 'package:doorka/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final google = _CanceledGoogleSignIn();
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    GoogleSignInPlatform.instance = google;
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
    );
  });

  tearDownAll(() async => Supabase.instance.dispose());

  testWidgets(
    'Apple button on iOS is safely gated before membership activation',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(textTheme: ThemeData().textTheme),
            home: const AuthScreen(),
          ),
        );
        await tester.pumpAndSettle();
        final apple = find.byTooltip('Kontynuuj przez Apple');
        final google = find.byTooltip('Kontynuuj z Google');
        expect(apple, findsOneWidget);
        expect(tester.getSize(apple), const Size(48, 48));
        expect(tester.getSize(google), const Size(48, 48));
        expect(tester.getCenter(apple).dy, tester.getCenter(google).dy);
        expect(tester.getTopLeft(apple).dx - tester.getTopRight(google).dx, 16);
        final center =
            (tester.getCenter(apple).dx + tester.getCenter(google).dx) / 2;
        expect(center, tester.getCenter(find.byType(AuthScreen)).dx);
        expect(find.text('Kontynuuj przez Apple'), findsNothing);
        await tester.ensureVisible(apple);
        await tester.tap(apple);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Logowanie Apple nie jest jeszcze aktywowane. Użyj Google lub e-maila.',
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Utwórz konto'));
        await tester.tap(find.text('Utwórz konto'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Kontynuuj przez Apple'), findsOneWidget);
        expect(find.byTooltip('Kontynuuj z Google'), findsOneWidget);
        expect(find.text('Zarejestruj się'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('Google is available on login and registration alongside email', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(textTheme: ThemeData().textTheme),
        home: const AuthScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kontynuuj z Google'), findsOneWidget);
    expect(find.byTooltip('Kontynuuj przez Apple'), findsNothing);
    expect(find.text('Zaloguj'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.ensureVisible(find.text('Utwórz konto'));
    await tester.tap(find.text('Utwórz konto'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kontynuuj z Google'), findsOneWidget);
    expect(find.text('Zarejestruj się'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.ensureVisible(find.byTooltip('Kontynuuj z Google'));
    await tester.tap(find.byTooltip('Kontynuuj z Google'));
    await tester.pumpAndSettle();
    expect(find.text('Logowanie Google zostało anulowane.'), findsOneWidget);
    expect(google.initializations, 1);
    expect(
      google.parameters?.serverClientId,
      '232279485110-74qdrfdg43pagamc1528k75m0v8f2dsv.apps.googleusercontent.com',
    );
    final googleButton = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == 'Kontynuuj z Google',
      ),
    );
    expect(googleButton.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}

class _CanceledGoogleSignIn extends GoogleSignInPlatform {
  int initializations = 0;
  InitParameters? parameters;

  @override
  Future<void> init(InitParameters params) async {
    initializations++;
    parameters = params;
  }

  @override
  Stream<AuthenticationEvent>? get authenticationEvents => null;

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    throw const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
