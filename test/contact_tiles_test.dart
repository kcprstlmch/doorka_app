import 'dart:convert';

import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doorka/main.dart';
import 'package:doorka/app_models.dart';
import 'package:doorka/app_design.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(
        (request) async => http.Response(
          '[]',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'refresh_token': 'test-refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'agent-contact-tiles',
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  });

  tearDownAll(() async => Supabase.instance.dispose());

  testWidgets('vertical meeting tiles stay equal with long and empty data', (
    tester,
  ) async {
    for (final width in [320.0, 390.0]) {
      await tester.binding.setSurfaceSize(Size(width, 1000));
      final records = [
        Contact.fromMap({
          'id': 'long',
          'contact_name': 'Bardzo długie imię i nazwisko klienta',
          'status': 'scheduled_meeting',
          'contact_date': '2030-01-02',
          'contact_time': '14:30',
          'phone': '+48 791 000 000',
          'address': 'Bardzo długa ulica i miejscowość numer 123',
          'note': List.filled(30, 'Długa notatka').join(' '),
        }),
        Contact.fromMap({'id': 'empty', 'status': 'scheduled_meeting'}),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Table(
                    columnWidths: const {1: FixedColumnWidth(8)},
                    defaultVerticalAlignment:
                        TableCellVerticalAlignment.intrinsicHeight,
                    children: [
                      TableRow(
                        children: [
                          for (var i = 0; i < 2; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            ContactTile(
                              key: ValueKey(records[i].id),
                              contact: records[i],
                              showMeetingHeader: true,
                              showContactTypePill: false,
                              onContactChanged: (_) {},
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const ValueKey('long'))).height,
        tester.getSize(find.byKey(const ValueKey('empty'))).height,
      );
    }
    await tester.binding.setSurfaceSize(null);
  });

  final contact = Contact.fromMap({
    'id': 'contact-test',
    'contact_name': 'Zbigniew Głąb',
    'status': 'contact',
    'note': 'Notatka kontaktu',
    'custom_data': {
      'contact_icon': ContactAppearance(
        'home',
        contactIconColors.first,
      ).toJson(),
    },
  });
  Future<void> render(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ContactTile(
              contact: contact,
              showContactTypePill: false,
              onContactChanged: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('flat history style does not change the default tile', (
    tester,
  ) async {
    for (final flat in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContactTile(
              key: ValueKey(flat),
              contact: contact,
              showContactTypePill: false,
              flatHistoryStyle: flat,
              onContactChanged: (_) {},
            ),
          ),
        ),
      );
      final tile = find.byType(ContactTile);
      final material = tester.widget<Material>(
        find.descendant(of: tile, matching: find.byType(Material)).first,
      );
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.side.style, flat ? BorderStyle.none : BorderStyle.solid);
      expect(shape.borderRadius, BorderRadius.circular(flat ? 0 : 8));
      final padding = tester.widget<Padding>(
        find.descendant(of: tile, matching: find.byType(Padding)).first,
      );
      expect(padding.padding, EdgeInsets.only(bottom: flat ? 0 : 10));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'long press and horizontal drags do not select or move contacts',
    (tester) async {
      await render(tester);
      final name = find.text('Zbigniew Głąb');
      final before = tester.getTopLeft(name);
      await tester.longPress(name);
      await tester.pumpAndSettle();
      expect(find.byType(ContactDetailsSheet), findsNothing);
      expect(find.byIcon(DoorkaIcons.radio_button_unchecked), findsNothing);
      expect(find.byIcon(DoorkaIcons.check_circle), findsNothing);
      await tester.drag(name, const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(name), before);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.drag(name, const Offset(250, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(name), before);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets('tap opens the standard contact details', (tester) async {
    await render(tester);
    await tester.tap(find.text('Zbigniew Głąb'));
    await tester.pumpAndSettle();
    expect(find.byType(ContactDetailsSheet), findsOneWidget);
    expect(find.text('Załączniki'), findsOneWidget);
    expect(find.text('Dodaj zdjęcie'), findsOneWidget);
    expect(find.text('Dodaj PDF'), findsOneWidget);
    final taskAddButton = find.descendant(
      of: find.byTooltip('Dodaj zadanie'),
      matching: find.byType(OutlinedButton),
    );
    expect(taskAddButton, findsOneWidget);
    final taskButtonStyle = tester.widget<OutlinedButton>(taskAddButton).style!;
    expect(taskButtonStyle.backgroundColor!.resolve({}), Colors.white);
    expect(taskButtonStyle.foregroundColor!.resolve({}), appTextPrimary);
    expect(taskButtonStyle.side!.resolve({})!.color, appBorderStrong);
    final photoButton = find.widgetWithText(OutlinedButton, 'Dodaj zdjęcie');
    final pdfButton = find.widgetWithText(OutlinedButton, 'Dodaj PDF');
    final photoButtonTopLeft = tester.getTopLeft(photoButton);
    final pdfButtonTopLeft = tester.getTopLeft(pdfButton);
    expect(photoButtonTopLeft.dy, closeTo(pdfButtonTopLeft.dy, 0.1));
    expect(photoButtonTopLeft.dx, lessThan(pdfButtonTopLeft.dx));
    expect(find.text('Zadania'), findsOneWidget);
    expect(find.text('Nowe zadanie'), findsOneWidget);
    final reminder = find.byKey(const ValueKey('contact-reminder-button'));
    final history = find.text('Historia zdarzeń kontaktu');
    expect(reminder, findsOneWidget);
    expect(
      tester.getTopLeft(reminder).dy,
      lessThan(tester.getTopLeft(history).dy),
    );
  });

  testWidgets('meeting details expose the completion action', (tester) async {
    final meeting = contact.copyWith(
      status: 'scheduled_meeting',
      contactDate: DateTime(2030, 1, 2),
      contactTime: '14:30',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContactTile(
            contact: meeting,
            showContactTypePill: false,
            showMeetingHeader: true,
            showMeetingActions: true,
            meetingDetailsMode: true,
            onContactChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Zbigniew Głąb'));
    await tester.pumpAndSettle();

    expect(find.byType(MeetingDetailsSheet), findsOneWidget);
    expect(find.byType(ContactDetailsSheet), findsNothing);
    expect(find.text('Szczegóły umówionego spotkania'), findsOneWidget);
    expect(find.text('Spisana umowa'), findsOneWidget);
    expect(find.text('Podsumuj spotkanie'), findsOneWidget);
    expect(find.textContaining('14:30'), findsWidgets);

    await tester.tap(find.text('Podsumuj spotkanie'));
    await tester.pumpAndSettle();
    for (final question in [
      'Czy spotkanie się odbyło?',
      'Czy to było spotkanie sprzedażowe?',
      'Czy na spotkaniu był komplet osób decyzyjnych?',
    ]) {
      expect(find.text(question), findsOneWidget);
      await tester.tap(find.text('Tak'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Miałeś wpływ na wynik spotkania?'), findsOneWidget);
    await tester.tap(find.text('Nie'));
    await tester.pumpAndSettle();
    expect(find.text('Nie miałem wpływu'), findsOneWidget);
    expect(find.text('BZK (brak zdolności kredytowej)'), findsOneWidget);
    await tester.tap(find.text('Nie teraz'));
    await tester.pumpAndSettle();
    expect(find.text('Sytuacja finansowa u klienta'), findsOneWidget);
    await tester.tap(find.byTooltip('Wróć'));
    await tester.pumpAndSettle();
  });

  testWidgets('three-column size does not overflow the contact name', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 100,
              child: ContactTile(
                contact: contact,
                showContactTypePill: false,
                onContactChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(PopupMenuButton<String>), findsNothing);
  });

  testWidgets('text fits a narrow contact card', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await render(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Zbigniew Głąb'), findsOneWidget);
  });
}
