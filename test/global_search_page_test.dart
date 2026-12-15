import 'dart:convert';
import 'package:doorka/main.dart';
import 'package:doorka/app_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  Widget app() => MaterialApp(
    theme: buildAppTheme(textTheme: ThemeData().textTheme),
    home: const Scaffold(body: GlobalSearchPage()),
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <http.Request>[];
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final rows = request.url.path.endsWith('/contacts')
            ? [
                {
                  'id': 'anna',
                  'contact_name': 'Anna Kowalska',
                  'phone': '123456789',
                  'status': 'contact',
                  'note': 'Prosi o kontakt po weekendzie.',
                },
                {
                  'id': 'meeting',
                  'contact_name': 'Anna Nowak',
                  'status': 'scheduled_meeting',
                  'contact_date': '2026-11-12',
                  'contact_time': '12:00',
                  'archived_at': '2026-11-01T12:00:00Z',
                },
              ]
            : [];
        return http.Response(
          jsonEncode(rows),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'refresh_token': 'test-refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'agent-search',
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  });
  tearDownAll(() async => Supabase.instance.dispose());
  setUp(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('global_search_history_v1_agent-search');
    requests.clear();
  });

  testWidgets(
    'history can remove one result and clear all without deleting records',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('global_search_history_v1_agent-search', [
        'contact:anna',
        'contact:meeting',
      ]);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Usuń z historii').first);
      await tester.pumpAndSettle();
      expect(prefs.getStringList('global_search_history_v1_agent-search'), [
        'contact:meeting',
      ]);
      await tester.tap(find.widgetWithText(TextButton, 'Wyczyść'));
      await tester.pumpAndSettle();
      expect(
        prefs.getStringList('global_search_history_v1_agent-search'),
        isEmpty,
      );
      expect(find.text('Brak historii wyszukiwania.'), findsOneWidget);
      expect(requests.any((request) => request.method == 'DELETE'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'autofocus, grouped results and archive without saving typed queries',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      await tester.enterText(find.byType(TextField), 'Anna');
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.text('Kontakty (1)'), findsOneWidget);
      expect(find.text('Spotkania (1)'), findsOneWidget);
      expect(find.textContaining('Realizacje'), findsNothing);
      expect(find.text('Archiwum / usunięte'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('global_search_history_v1_agent-search'),
        isNull,
      );
      for (final request in requests.where(
        (r) => r.url.path.startsWith('/rest/'),
      )) {
        expect(request.url.queryParameters['agent_id'], 'eq.agent-search');
        expect(request.url.queryParameters.containsKey('archived_at'), isFalse);
      }
      expect(
        requests.any((request) => request.url.path.endsWith('/clients')),
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'note search displays its contact and clicking stores only its ID',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'weekendzie');
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.text('Anna Kowalska'), findsOneWidget);
      await tester.tap(find.text('Anna Kowalska'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('global_search_history_v1_agent-search'), [
        'contact:anna',
      ]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
