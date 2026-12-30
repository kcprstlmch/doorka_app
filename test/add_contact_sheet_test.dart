import 'dart:convert';

import 'package:doorka/main.dart';
import 'package:doorka/app_models.dart';
import 'package:doorka/app_design.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doorka/data/protected_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final events = <Map<String, dynamic>>[];
  final contacts = <Map<String, dynamic>>[];
  var offline = false;
  final requestLog = <String>[];

  Future<void> session([Map<String, dynamic> metadata = const {}]) async {
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'refresh_token': 'test-refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'agent-form',
          'app_metadata': {},
          'user_metadata': metadata,
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requestLog.add('${request.method} ${request.url.path} ${request.body}');
        if (request.method == 'POST' &&
            request.url.path.endsWith('/contacts')) {
          if (offline) throw http.ClientException('offline');
          final payload = Map<String, dynamic>.from(jsonDecode(request.body));
          contacts.add(payload);
          return http.Response(
            jsonEncode({'id': 'new-contact', ...payload}),
            201,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/contact_events')) {
          events.add(Map<String, dynamic>.from(jsonDecode(request.body)));
        }
        return http.Response(
          '[]',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());

  setUp(() async {
    events.clear();
    contacts.clear();
    requestLog.clear();
    offline = false;
    SharedPreferences.setMockInitialValues({});
    await session();
  });

  Future<void> open(
    WidgetTester tester, {
    bool knownAddress = false,
    bool meeting = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAddContactSheet(
                context,
                initialStatus: meeting ? 'scheduled_meeting' : 'contact',
                addToMeetingDefault: meeting,
                initialAddress: knownAddress ? 'Lubin 1' : null,
                initialLatitude: knownAddress ? 51.4 : null,
                initialLongitude: knownAddress ? 16.2 : null,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder field(String hint) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.hintText == hint,
  );

  Future<void> plainContact(WidgetTester tester) async {
    await tester.enterText(field('Dane kontaktu'), 'Anna');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('close-input-name')));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, 'Dodaj kontakt');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('contact form offers product and direction selectors', (
    tester,
  ) async {
    await open(tester);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('add-contact-form-title')))
          .data,
      'Dodaj kontakt',
    );
    final titleRow = tester.widget<Row>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('add-contact-form-title')),
            matching: find.byType(Row),
          )
          .first,
    );
    expect(titleRow.mainAxisAlignment, MainAxisAlignment.center);
    expect(find.text('Posiadany produkt'), findsOneWidget);
    expect(find.text('Kierunek rozmowy'), findsOneWidget);
    expect(find.byKey(const ValueKey('owned-product-toggle')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('conversation-direction-toggle')),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('owned-product-toggle'))).height,
      tester.getSize(field('Adres')).height,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('conversation-direction-toggle')))
          .height,
      tester.getSize(field('Adres')).height,
    );
    for (final hint in ['Dane kontaktu', 'Nr telefonu', 'Adres']) {
      expect(tester.getSize(field(hint)).height, 56);
    }
    for (final pair in [
      ('Dane kontaktu', 'Nr telefonu'),
      ('Nr telefonu', 'Adres'),
    ]) {
      final upper = tester.getTopLeft(field(pair.$1));
      final upperHeight = tester.getSize(field(pair.$1)).height;
      final lower = tester.getTopLeft(field(pair.$2));
      expect(lower.dy - upper.dy - upperHeight, 12);
    }
    expect(find.text('OZE'), findsNothing);
    expect(find.text('Fotowoltaika'), findsNothing);
    expect(find.textContaining('18:00'), findsNothing);
    expect(find.text('Umówione spotkanie'), findsNothing);
    expect(find.text('Umów spotkanie'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('add-contact-form-title')))
          .data,
      'Dodaj kontakt',
    );
    expect(find.text('Dolicz do statystyk'), findsNothing);
    expect(find.text('Ikona kontaktu'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('schedule meeting checkbox reveals date and time fields', (
    tester,
  ) async {
    await open(tester, knownAddress: true);
    expect(find.byKey(const ValueKey('toggle-contact-reminder')), findsNothing);
    expect(
      find.byKey(const ValueKey('schedule-meeting-toggle')),
      findsOneWidget,
    );
    expect(find.text('Przypomnienie'), findsNothing);
    expect(find.text('18:00'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('schedule-meeting-toggle')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('add-contact-form-title')))
          .data,
      'Dodaj kontakt',
    );
    expect(find.text('Umów spotkanie'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.calendar_today), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.schedule), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('contact product and direction choices are saved', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('owned-product-toggle')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edytuj nazwę'), findsNothing);
    expect(find.byIcon(DoorkaIcons.edit), findsNothing);
    await tester.tap(find.text('Fotowoltaika').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('conversation-direction-toggle')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('conversation-direction-options')),
      findsOneWidget,
    );
    await tester.tap(find.text('Podwyżki'));
    await tester.pumpAndSettle();

    await plainContact(tester);
    await save(tester);

    expect(contacts, hasLength(1));
    expect(contacts.single['contact_type'], 'product_photovoltaics');
    expect((contacts.single['custom_data'] as Map)['contact_interests'], [
      'price_increases',
    ]);
  });

  testWidgets('compensation products appear in product picker', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('owned-product-toggle')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sankcje kredytowe'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Sankcje kredytowe'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Szkody górnicze'),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Szkody górnicze'), findsOneWidget);
  });

  testWidgets('product category header collapses and expands its products', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('owned-product-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Fotowoltaika'), findsOneWidget);
    expect(
      tester
          .getSize(
            find.byKey(
              const ValueKey('product-category-chip-contact_type_oze'),
            ),
          )
          .height,
      43,
    );

    final ozeToggle = find.byKey(
      const ValueKey('toggle-product-category-contact_type_oze'),
    );
    await tester.tap(ozeToggle);
    await tester.pumpAndSettle();
    expect(find.text('Fotowoltaika'), findsNothing);
    expect(find.byTooltip('Rozwiń produkty'), findsOneWidget);

    await tester.tap(ozeToggle);
    await tester.pumpAndSettle();
    expect(find.text('Fotowoltaika'), findsOneWidget);
  });

  testWidgets('meeting entry retains contact product controls', (tester) async {
    await session({'doorka_default_meeting_time': '16:30'});
    await open(tester, meeting: true);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('add-contact-form-title')))
          .data,
      'Dodaj spotkanie',
    );
    final titleRow = tester.widget<Row>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('add-contact-form-title')),
            matching: find.byType(Row),
          )
          .first,
    );
    expect(titleRow.mainAxisAlignment, MainAxisAlignment.center);
    expect(find.byType(Divider), findsNothing);
    expect(find.text('Umówione spotkanie'), findsNothing);
    expect(find.textContaining('16:30'), findsOneWidget);
    expect(find.text('Posiadany produkt'), findsOneWidget);
    expect(find.text('Kierunek rozmowy'), findsOneWidget);
    expect(find.text('OZE'), findsNothing);
    expect(find.text('Przypomnienie'), findsNothing);
    expect(find.byKey(const ValueKey('meeting-reminder-info')), findsNothing);
    expect(find.text('09:00'), findsNothing);
    final brand = tester.element(field('Dane kontaktu')).appColors.brand;
    for (final hint in [
      'Dane kontaktu',
      'Nr telefonu',
      'Adres',
      'Uwagi / notatki',
    ]) {
      final border =
          tester.widget<TextField>(field(hint)).decoration!.enabledBorder
              as OutlineInputBorder;
      expect(border.borderSide.color, brand);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('account meeting time preference is used when meeting selected', (
    tester,
  ) async {
    await session({'doorka_default_meeting_time': '16:30'});
    await open(tester, meeting: true);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('add-contact-form-title')))
          .data,
      'Dodaj spotkanie',
    );
    expect(find.textContaining('16:30'), findsOneWidget);
  });

  testWidgets('X ends input without clearing text and allows tapping again', (
    tester,
  ) async {
    await open(tester);
    for (final entry in {
      'name': 'Dane kontaktu',
      'phone': 'Nr telefonu',
      'address': 'Adres',
      'note': 'Uwagi / notatki',
    }.entries) {
      final input = field(entry.value);
      await tester.ensureVisible(input);
      await tester.tap(input);
      await tester.enterText(input, '12');
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.byKey(ValueKey('close-input-${entry.key}')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(input).focusNode!.hasFocus, isFalse);
      expect(tester.widget<TextField>(input).controller!.text, '12');
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(input);
      await tester.pump();
      expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
      await tester.tap(find.byKey(ValueKey('close-input-${entry.key}')));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('schedule meeting choice is saved with the contact', (
    tester,
  ) async {
    await open(tester, knownAddress: true);
    await tester.enterText(field('Dane kontaktu'), 'Anna');
    await tester.tap(find.byKey(const ValueKey('schedule-meeting-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Dodaj i umów spotkanie'),
    );
    await tester.pumpAndSettle();
    expect(contacts.single['status'], 'scheduled_meeting');
    expect(
      contacts.single['custom_data'].containsKey('meeting_reminder_enabled'),
      isFalse,
    );
    expect(contacts.single['contact_date'], isNotNull);
    expect(contacts.single['contact_notification'], isNull);
    expect(
      () => Contact.fromMap({'id': 'new-contact', ...contacts.single}),
      returnsNormally,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('pending_offline_contacts_v1') ?? [], isEmpty);
    expect(
      events.map((event) => event['event_type']),
      contains('meeting_scheduled'),
      reason: requestLog.toString(),
    );
    final created = events.singleWhere(
      (event) => event['event_type'] == 'meeting_scheduled',
    );
    expect(created['metadata']['count_in_stats'], isTrue);
    expect(
      events.where(
        (event) => event['event_type'] == 'contact_follow_up_scheduled',
      ),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline contact retains automatic statistics counting', (
    tester,
  ) async {
    await open(tester);
    await plainContact(tester);
    offline = true;
    await save(tester);
    final prefs = await SharedPreferences.getInstance();
    final queued = jsonDecode(
      (await ProtectedLocal.list('pending_offline_contacts_v1')).single,
    );
    expect(queued['count_in_stats'], isTrue);
    expect(queued['payload']['contact_type'], isNull);
    offline = false;
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(prefs.containsKey('pending_offline_contacts_v1'), isFalse);
    expect(await ProtectedLocal.list('pending_offline_contacts_v1'), isEmpty);
    expect(events.single['metadata']['count_in_stats'], isTrue);
    expect(events.single['metadata']['synced_from_offline_queue'], isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'separate date and time fields preserve cancellation and meetings count automatically',
    (tester) async {
      await open(tester, knownAddress: true, meeting: true);
      final timeButton = find.text('18:00');
      await tester.ensureVisible(timeButton);
      await tester.tap(timeButton);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('18:00'), findsOneWidget);
      await tester.ensureVisible(field('Dane kontaktu'));
      await tester.enterText(field('Dane kontaktu'), 'Anna');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('close-input-name')));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(
        FilledButton,
        'Dodaj i umów spotkanie',
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(contacts.single['contact_time'], '18:00');
      expect(contacts.single['status'], 'scheduled_meeting');
      expect(events.single['event_type'], 'meeting_scheduled');
      expect(events.single['metadata']['count_in_stats'], isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
