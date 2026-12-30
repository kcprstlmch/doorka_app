import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:doorka/app_design.dart';
import 'package:doorka/main.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doorka/data/protected_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <http.Request>[];
  var records = <Map<String, dynamic>>[];
  Completer<void>? archiveGate;
  var failActiveRead = false;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final isActiveRead = request.url.queryParameters.containsKey(
          'archived_at',
        );
        if (request.url.path.endsWith('/contacts') &&
            !isActiveRead &&
            archiveGate != null) {
          await archiveGate!.future;
        }
        if (isActiveRead && failActiveRead) {
          return http.Response(
            '{"message":"Test failure"}',
            503,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }
        final body = request.url.path.endsWith('/contacts') ? records : [];
        return http.Response(
          jsonEncode(body),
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
          'id': 'agent-test',
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  });

  tearDownAll(() async => Supabase.instance.dispose());

  setUp(() {
    requests.clear();
    archiveGate = null;
    failActiveRead = false;
  });

  testWidgets('settings shows collapsed overdue date headings and live counts', (
    tester,
  ) async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    records = [
      for (var i = 0; i < 2; i++)
        {
          'id': 'overdue-$i',
          'contact_name': 'Zalegle $i',
          'status': 'scheduled_meeting',
          'contact_date': yesterday.toIso8601String().split('T').first,
          'contact_time': '12:00',
        },
      {
        'id': 'future',
        'status': 'scheduled_meeting',
        'contact_date': tomorrow.toIso8601String().split('T').first,
      },
    ];
    for (final record in records) {
      record['custom_data'] = {
        'contact_icon': {'icon': 'home', 'color': 0xFF2374AB},
      };
    }
    await tester.pumpWidget(const MaterialApp(home: ArchiveSettingsPage()));
    await tester.pumpAndSettle();
    expect(
      find.text('Zaległe spotkania (2)'),
      findsOneWidget,
      reason:
          '${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()} / ${requests.map((r) => r.url).toList()}',
    );
    expect(find.byType(ExpansionTile), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Zalegle 0'), findsNothing);
    expect(requests.every((request) => request.method == 'GET'), isTrue);
    final activeRead = requests.firstWhere(
      (request) => request.url.queryParameters.containsKey('archived_at'),
    );
    expect(activeRead.url.queryParameters['agent_id'], 'eq.agent-test');
    expect(activeRead.url.queryParameters['archived_at'], 'is.null');
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.text('Zalegle 0'), findsOneWidget);
    expect(find.text('Zalegle 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'close icon exits nested settings without forcing the dashboard',
    (tester) async {
      records = [];
      bool? dashboardRequested;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  dashboardRequested = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      settings: const RouteSettings(name: '/settings'),
                      builder: (context) => Scaffold(
                        body: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ArchiveSettingsPage(),
                            ),
                          ),
                          child: const Text('Open meetings'),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Open settings'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open meetings'));
      await tester.pumpAndSettle();
      final closeIcon = tester.widget<Icon>(find.byIcon(DoorkaIcons.close));
      expect(closeIcon.size, 24);
      expect(closeIcon.color, isNull);
      await tester.tap(find.byTooltip('Zamknij ustawienia'));
      await tester.pumpAndSettle();
      expect(dashboardRequested, isNull);
      expect(find.text('Open settings'), findsOneWidget);
      expect(find.byType(ArchiveSettingsPage), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'settings categories have flat centered text and stable tap targets',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AccountPage())),
      );
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('settings-category-Konto'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      final size = tester.getSize(tile);
      final material = tester.widget<Material>(tile);
      expect(material.type, MaterialType.transparency);
      expect(material.elevation, 0);
      expect(material.shape, isNull);
      expect(
        find.descendant(of: tile, matching: find.byType(AnimatedContainer)),
        findsNothing,
      );
      final label = tester.widget<Text>(
        find.descendant(of: tile, matching: find.text('Konto')),
      );
      expect(label.textAlign, TextAlign.center);
      expect(find.descendant(of: tile, matching: find.byType(Divider)), findsNothing);
      expect(find.descendant(of: tile, matching: find.byType(Icon)), findsNothing);
      final position = tester.getTopLeft(tile);
      final gesture = await tester.startGesture(tester.getCenter(tile));
      await tester.pump(const Duration(milliseconds: 180));
      expect(tester.getTopLeft(tile), position);
      expect(tester.getSize(tile), size);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(tile), position);
      expect(tester.getSize(tile), size);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'profile opens account details without an avatar or separate account tile',
    (tester) async {
      records = [];
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AccountPage(profileOnly: true))),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-category-Konto')),
        findsNothing,
      );
      expect(find.byType(CircleAvatar), findsNothing);
      expect(find.byIcon(DoorkaIcons.photo_camera_outlined), findsNothing);
      final profile = find.byKey(const ValueKey('settings-profile'));
      expect(
        find.descendant(of: profile, matching: find.byIcon(DoorkaIcons.person)),
        findsOneWidget,
      );
      await tester.tap(profile);
      await tester.pumpAndSettle();
      for (final label in [
        'Imię i nazwisko',
        'E-mail',
        'Adres startowy',
        'Stanowisko',
        'Forma zatrudnienia',
        'Organizacja',
        'Praca',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'routes lives inside field settings and opens its existing page',
    (tester) async {
      records = [];
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AccountPage())),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-category-Trasy')),
        findsNothing,
      );
      final field = find.byKey(const ValueKey('settings-category-Teren'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('field-settings-routes'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: tile, matching: find.byIcon(DoorkaIcons.route)),
        findsOneWidget,
      );
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.text('Trasy'), findsOneWidget);
      expect(find.text('Brak zapisanych tras.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  Future<void> openPreferences(WidgetTester tester) async {
    records = [];
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AccountPage())),
    );
    await tester.pumpAndSettle();
    final settings = find.byKey(const ValueKey('settings-category-Ustawienia'));
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'field START panel matches search height and START has no outline',
    (tester) async {
      records = [];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: DashboardPage()),
        ),
      );
      await tester.pumpAndSettle();
      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.hintText == 'Kliknij sekcję, aby wyszukać',
      );
      final panel = find.byKey(const ValueKey('field-session-panel'));
      expect(tester.getSize(panel).height, tester.getSize(search).height);
      final start = tester.widget<IconButton>(
        find.descendant(of: panel, matching: find.widgetWithIcon(IconButton, DoorkaIcons.play_circle_fill)),
      );
      expect(start.tooltip, 'Start');
      expect(start.onPressed, isNotNull);
      expect(start.style?.side?.resolve({}) ?? BorderSide.none, BorderSide.none);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'legacy meetings section is removed from dashboard layout settings',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'doorka.dashboard_layout.agent-test',
        jsonEncode({
          'order': ['search', 'stats', 'meetings'],
          'hidden': ['meetings', 'voice_notes'],
          'collapsed': [],
        }),
      );
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AccountPage())),
      );
      await tester.pumpAndSettle();
      final dashboard = find.byKey(
        const ValueKey('settings-category-Ekran główny'),
      );
      await tester.ensureVisible(dashboard);
      await tester.tap(dashboard);
      await tester.pumpAndSettle();
      expect(find.text('Umówione spotkania'), findsNothing);
      for (final name in ['Głosówki']) {
        final row = find.ancestor(
          of: find.text(name),
          matching: find.byType(ListTile),
        );
        expect(
          find.descendant(of: row, matching: find.byType(Switch)),
          findsNothing,
        );
        expect(
          find.descendant(of: row, matching: find.byIcon(DoorkaIcons.lock)),
          findsOneWidget,
        );
      }
      expect(
        tester.getTopLeft(find.text('Głosówki')).dy,
        lessThan(tester.getTopLeft(find.text('Wyszukaj')).dy),
      );
      final stats = find.ancestor(
        of: find.text('Statystyki'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: stats, matching: find.byType(Switch)),
      );
      await tester.pumpAndSettle();
      final saved = jsonDecode(
        prefs.getString('doorka.dashboard_layout.agent-test')!,
      );
      expect(saved['hidden'], contains('stats'));
      expect(saved['hidden'], isNot(contains('voice_notes')));
      expect(saved['hidden'], isNot(contains('meetings')));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'appearance controls save agent preferences using existing edit rows',
    (tester) async {
      await openPreferences(tester);
      for (final title in [
        'Wygląd',
        'Dane i synchronizacja',
        'Powiadomienia',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      await tester.tap(find.text('Wygląd'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Motyw'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ciemny'));
      await tester.pumpAndSettle();
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getString('doorka.appearance.agent-test.theme_mode'),
        'dark',
      );
      expect(find.text('Ciemny'), findsOneWidget);
      await tester.tap(find.text('Wielkość tekstu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Większa'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('doorka.appearance.agent-test.text_scale'), 1.1);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(
        prefs.getBool('doorka.appearance.agent-test.reduce_motion'),
        isTrue,
      );
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wielkość tekstu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Standardowa'));
      await tester.pumpAndSettle();
      expect(
        preferences.getString('doorka.appearance.agent-test.theme_mode'),
        'dark',
      );
      await tester.tap(find.text('Motyw'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jasny'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'sync settings counts only the current agent queue without deleting data',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final queue = [
        jsonEncode({
          'payload': {'agent_id': 'agent-test'},
        }),
        jsonEncode({
          'payload': {'agent_id': 'another-agent'},
        }),
      ];
      await prefs.setStringList('pending_offline_contacts_v1', queue);
      await openPreferences(tester);
      await tester.tap(find.text('Dane i synchronizacja'));
      await tester.pumpAndSettle();
      expect(find.text('Zapisy offline do wysłania'), findsOneWidget);
      expect(
        find.text('1'),
        findsOneWidget,
        reason:
            '${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()}',
      );
      expect(find.text('Oczekuje na wysłanie'), findsOneWidget);
      expect(prefs.containsKey('pending_offline_contacts_v1'), isFalse);
      expect(await ProtectedLocal.list('pending_offline_contacts_v1'), queue);
      expect(tester.takeException(), isNull);
      await ProtectedLocal.remove('pending_offline_contacts_v1');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('empty sync reports no queued changes rather than a false upload', (
    tester,
  ) async {
    await openPreferences(tester);
    await tester.tap(find.text('Dane i synchronizacja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Synchronizuj teraz'));
    await tester.pumpAndSettle();
    expect(
      find.text('Brak zapisów offline do wysłania.'),
      findsOneWidget,
      reason:
          '${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()}',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'settings share the same readable palette at phone widths in both themes',
    (tester) async {
      records = [];
      const captureDir = String.fromEnvironment('DOORKA_THEME_CAPTURE_DIR');
      const fontPath = String.fromEnvironment('DOORKA_THEME_FONT_PATH');
      if (fontPath.isNotEmpty) {
        final loader = FontLoader('ThemePreview');
        loader.addFont(
          Future.value(ByteData.sublistView(File(fontPath).readAsBytesSync())),
        );
        await tester.runAsync(loader.load);
        final fallback = FontLoader('Ahem');
        fallback.addFont(
          Future.value(ByteData.sublistView(File(fontPath).readAsBytesSync())),
        );
        await tester.runAsync(fallback.load);
        final icons = FontLoader('MaterialIcons');
        icons.addFont(
          Future.value(
            ByteData.sublistView(
              File(
                '${File(fontPath).parent.path}/MaterialIcons-Regular.otf',
              ).readAsBytesSync(),
            ),
          ),
        );
        await tester.runAsync(icons.load);
      }
      for (final brightness in Brightness.values) {
        final palette = AppColors.forBrightness(brightness);
        for (final width in [320.0, 390.0]) {
          await tester.binding.setSurfaceSize(Size(width, 1000));
          final boundary = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              theme: buildAppTheme(
                brightness: brightness,
                textTheme: ThemeData(
                  fontFamily: fontPath.isEmpty ? null : 'ThemePreview',
                ).textTheme,
              ),
              home: Scaffold(
                body: RepaintBoundary(
                  key: boundary,
                  child: ColoredBox(
                    color: palette.background,
                    child: const AccountPage(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<Text>(find.text('Teren')).style!.color,
            palette.textPrimary,
          );
          expect(
            find.byKey(const ValueKey('settings-profile-surface')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
          if (captureDir.isNotEmpty && width == 390) {
            final render =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await render.toImage();
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final directory = Directory(captureDir)
                ..createSync(recursive: true);
              File(
                '${directory.path}/settings-${brightness.name}.png',
              ).writeAsBytesSync(data!.buffer.asUint8List());
              image.dispose();
            });
          }
        }
      }
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('empty archive still shows the overdue section', (tester) async {
    records = [];
    await tester.pumpWidget(const MaterialApp(home: ArchiveSettingsPage()));
    await tester.pumpAndSettle();
    expect(
      find.text('Zaległe spotkania (0)'),
      findsOneWidget,
      reason:
          '${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()} / ${requests.map((r) => r.url).toList()}',
    );
    expect(find.text('Brak zaległych spotkań.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('overdue headings do not wait for the archive', (tester) async {
    records = [];
    archiveGate = Completer<void>();
    await tester.pumpWidget(const MaterialApp(home: ArchiveSettingsPage()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Zaległe spotkania (0)'), findsOneWidget);
    expect(archiveGate!.isCompleted, isFalse);
    archiveGate!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed overdue read keeps its heading and can be retried', (
    tester,
  ) async {
    records = [];
    failActiveRead = true;
    await tester.pumpWidget(const MaterialApp(home: ArchiveSettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Zaległe spotkania'), findsOneWidget);
    expect(find.text('Spróbuj ponownie'), findsOneWidget);
    failActiveRead = false;
    await tester.tap(find.text('Spróbuj ponownie'));
    await tester.pumpAndSettle();
    expect(find.text('Zaległe spotkania (0)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
