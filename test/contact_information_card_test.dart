import 'package:doorka/main.dart';
import 'package:doorka/app_models.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('contact cards keep two equal columns in both orientations', (
    tester,
  ) async {
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    tester.view.devicePixelRatio = 1;
    final contacts = List.generate(
      3,
      (index) => Contact.fromMap({
        'id': 'responsive-$index',
        'contact_name': 'Kontakt $index',
        'address': 'Lubin ${index + 1}',
        'note': index == 1 ? List.filled(15, 'Notatka.').join(' ') : '',
      }),
    );
    Future<void> show(Size size) async {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ContactCardsList(contacts: contacts)),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(const Size(844, 390));
    final cards = find.byType(ContactInformationCard);
    expect(cards, findsNWidgets(3));
    expect(
      tester.getTopLeft(cards.at(0)).dy,
      tester.getTopLeft(cards.at(1)).dy,
    );
    expect(tester.getSize(cards.at(0)).width, 418);
    expect(tester.getSize(cards.at(1)).width, 418);
    expect(
      tester.getTopLeft(cards.at(2)).dy,
      greaterThan(tester.getTopLeft(cards.at(0)).dy),
    );
    expect(tester.getSize(cards.at(2)).width, 418);
    expect(tester.takeException(), isNull);
    await show(const Size(390, 844));
    expect(tester.getSize(cards.at(0)).width, 191);
    expect(tester.getSize(cards.at(1)).width, 191);
    expect(
      tester.getTopLeft(cards.at(1)).dy,
      tester.getTopLeft(cards.at(0)).dy,
    );
    expect(tester.getSize(cards.at(2)).width, 191);
    expect(tester.takeException(), isNull);
    await show(const Size(320, 700));
    expect(tester.getSize(cards.at(0)).width, 156);
    expect(tester.getSize(cards.at(1)).width, 156);
    expect(tester.takeException(), isNull);
  });

  testWidgets('contact card shows full note at phone width', (tester) async {
    final note = List.filled(12, 'Dłuższa notatka klienta.').join(' ');
    final contact = Contact.fromMap({
      'id': 'card-test',
      'contact_name': 'Anna Kowalska',
      'phone': '123456789',
      'address': 'Warszawa 12',
      'note': note,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: SingleChildScrollView(
                child: ContactInformationCard(contact: contact),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Anna Kowalska'), findsOneWidget);
    expect(find.text('123456789'), findsOneWidget);
    expect(find.text(note), findsOneWidget);
    expect(tester.widget<Text>(find.text(note)).maxLines, isNull);
    for (final label in ['Telefon:', 'Produkt:', 'Adres:', 'Notatka:']) {
      expect(find.textContaining(label), findsNothing);
    }
    expect(find.byIcon(DoorkaIcons.phone_outlined), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.location_on_outlined), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.inventory_2_outlined), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.sticky_note_2_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a contact card invokes its open action', (tester) async {
    var opened = false;
    final contact = Contact.fromMap({
      'id': 'tap-test',
      'contact_name': 'Anna Kowalska',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContactInformationCard(
            contact: contact,
            onTap: () => opened = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Anna Kowalska'));
    expect(opened, isTrue);
  });
}
