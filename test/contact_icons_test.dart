import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doorka/main.dart';
import 'package:doorka/app_models.dart';

void main() {
  Contact record({
    String id = 'contact-123',
    String? legacy,
    dynamic appearance,
  }) => Contact.fromMap({
    'id': id,
    'agent_intuition': legacy,
    'custom_data': {'another_field': 'preserved', 'contact_icon': appearance},
  });

  test('catalog has 100 unique valid choices and 60 opaque shades', () {
    expect(contactIconOptions.length, 100);
    expect(contactIconOptions.map((o) => o.id).toSet().length, 100);
    expect(
      contactIconOptions.every(
        (o) => o.name.isNotEmpty && o.icon.fontFamily == 'DoorkaTabler',
      ),
      isTrue,
    );
    expect(contactIconOptions.map((o) => o.icon).toSet().length, 100);
    final shades = contactIconColors.expand(contactIconShades).toList();
    expect(shades.map((c) => c.toARGB32()).toSet().length, 60);
    expect(shades.every((c) => c.a == 1), isTrue);
  });

  test('appearance survives JSON and always overrides a legacy label', () {
    final manual = ContactAppearance(
      'home',
      contactIconShades(contactIconColors[3])[4],
    );
    final restored = ContactAppearance.forContact(
      record(legacy: 'label_suspicious', appearance: manual.toJson()),
    );
    expect(restored.iconId, 'home');
    expect(restored.color, const Color(0xFF6F695C));
    expect(ContactAppearance.fromJson(manual.toJson())!.color, manual.color);
    expect(restored.source, 'manual');
  });

  test('all old label variants preserve their symbols and colors', () {
    const variants = {
      'label_decision_maker': 'gavel',
      'decision_maker': 'gavel',
      'label_relationship': 'favorite_border',
      'relationship': 'favorite_border',
      'likely_will_sell': 'favorite_border',
      'label_offer_hunter': 'request_quote',
      'offer_hunter': 'request_quote',
      'label_suspicious': 'visibility',
      'suspicious': 'visibility',
      'label_specific': 'task_alt',
      'specific': 'task_alt',
      'will_sell': 'task_alt',
    };
    for (final entry in variants.entries) {
      final appearance = ContactAppearance.forContact(
        record(legacy: entry.key),
      );
      expect(appearance.option.id, entry.value);
      expect(appearance.source, 'legacy');
    }
    expect(
      ContactAppearance.forContact(
        record(legacy: 'label_suspicious'),
      ).color.toARGB32(),
      0xFF6F695C,
    );
  });

  test('missing and malformed data give a stable valid fallback', () {
    final one = ContactAppearance.forContact(record());
    final two = ContactAppearance.forContact(record());
    expect(one.toJson(), two.toJson());
    expect(one.source, 'random');
    for (final invalid in [
      null,
      'wrong',
      {'icon': 'missing', 'color': 0xFF2374AB},
      {'icon': 'home', 'color': -1},
    ]) {
      expect(ContactAppearance.fromJson(invalid), isNull);
      expect(
        ContactAppearance.forContact(record(appearance: invalid)).toJson(),
        one.toJson(),
      );
    }
    expect(
      List.generate(
        100,
        (i) => ContactAppearance.forContact(record(id: '$i')).iconId,
      ).toSet().length,
      greaterThan(30),
    );
  });

  test('random defaults can be serialized without changing source', () {
    final appearance = ContactAppearance.random();
    expect(
      ContactAppearance.fromJson(appearance.toJson())!.toJson(),
      appearance.toJson(),
    );
    expect(appearance.source, 'random');
  });

  test(
    'category determines color without changing saved symbol or product',
    () {
      const cases = {
        'product_photovoltaics': 0xFF4F7D34,
        'product_energy_storage': 0xFF4F7D34,
        'product_transmission_easement': 0xFF344563,
        'product_supporting_benefits': 0xFF168B8A,
        'contact_type_oze': 0xFF4F7D34,
        '': 0xFF6F695C,
        'unknown': 0xFF6F695C,
      };
      for (final entry in cases.entries) {
        final contact = Contact.fromMap({
          'id': 'color-test',
          'contact_type': entry.key,
          'custom_data': {
            'contact_icon': const ContactAppearance(
              'home',
              Colors.red,
            ).toJson(),
          },
        });
        final appearance = ContactAppearance.forContact(contact);
        expect(appearance.color.toARGB32(), entry.value);
        expect(appearance.iconId, 'home');
        expect(contact.contactType, entry.key);
        expect(
          contact.customData['contact_icon']['color'],
          Colors.red.toARGB32(),
        );
      }
    },
  );

  testWidgets('picker saves chosen symbol and shade on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ContactAppearance? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<ContactAppearance>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ContactIconPicker(
                    initial: ContactAppearance('home', contactIconColors.first),
                  ),
                );
              },
              child: const Text('Otwórz'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Otwórz'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Serce'));
    await tester.tap(find.byTooltip('Kolor 8'));
    await tester.tap(find.text('Pokaż odcienie'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odcień 4'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Serce'), findsOneWidget);
    await tester.tap(find.text('Zapisz ikonę'));
    await tester.pumpAndSettle();
    expect(result!.iconId, 'favorite_border');
    expect(result!.color, contactIconShades(contactIconColors[7])[3]);
    expect(result!.source, 'manual');
  });

  testWidgets('cancel discards changes', (tester) async {
    ContactAppearance? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<ContactAppearance>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ContactIconPicker(
                    initial: ContactAppearance('home', contactIconColors.first),
                  ),
                );
              },
              child: const Text('Otwórz'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Otwórz'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Serce'));
    await tester.tap(find.byTooltip('Anuluj'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('Otwórz'), findsOneWidget);
  });
}
