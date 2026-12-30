import 'package:doorka/app_design.dart';
import 'package:doorka/app_models.dart';
import 'package:doorka/main.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('important contacts share one red frame without empty message', (tester) async {
    final contacts = List.generate(4, (i) => Contact.fromMap({
      'id': 'important-$i', 'contact_name': 'Kontakt $i', 'status': 'contact',
      'is_important': true,
    }));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: DashboardImportantContacts(
        contacts: contacts, onContactChanged: (_) {},
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardContactInfoRow), findsNWidgets(4));
    expect(find.byIcon(DoorkaIcons.priority_high), findsNothing);
    expect(find.byType(Divider), findsNWidgets(3));
    final panel = tester.widget<Container>(find.byKey(const ValueKey('important-contacts-group')));
    final decoration = panel.foregroundDecoration! as BoxDecoration;
    expect((decoration.border! as Border).top.width, 2);
    expect(panel.padding, const EdgeInsets.all(1));
    expect((decoration.border! as Border).top.color,
      AppColors.forBrightness(Brightness.light).danger.withValues(alpha: 0.4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty important contacts keeps the standard section style', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: DashboardImportantContacts(
        contacts: const [], onContactChanged: (_) {},
      )),
    ));
    await tester.pumpAndSettle();
    final prompt = find.text('Dodaj kontakt do ulubionych, aby go wyświetlić');
    expect(prompt, findsOneWidget);
    expect(tester.widget<Text>(prompt).style!.fontSize, 12);
    expect(tester.widget<Text>(prompt).style!.fontWeight, FontWeight.w300);
    expect(tester.widget<Icon>(find.byIcon(DoorkaIcons.star)).size, 22);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard contact is one row and info toggles without opening card', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var opened = false;
    final contact = Contact.fromMap({
      'id': 'info', 'contact_name': 'Anna bardzo długie nazwisko',
      'status': 'contact', 'phone': '123456789', 'address': 'Testowa 19',
      'note': 'Ważna notatka', 'contact_time': '12:30',
    });
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: Padding(
        padding: const EdgeInsets.fromLTRB(32, 250, 32, 0),
        child: Align(alignment: Alignment.topLeft, child: InkWell(
          onTap: () => opened = true,
          child: DashboardContactInfoRow(contact: contact),
        )),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.text('123456789'), findsNothing);
    final phone = find.byIcon(DoorkaIcons.phone_outlined);
    expect(tester.widget<Icon>(phone).size, 22);
    expect(tester.widget<Icon>(find.byIcon(DoorkaIcons.location_on_outlined)).size, 22);
    expect(tester.widget<Icon>(find.byIcon(DoorkaIcons.schedule)).size, 22);
    expect(tester.getSize(find.byType(DashboardContactInfoRow)).height, 28);
    expect(find.byKey(const ValueKey('dashboard-contact-actions-divider')), findsOneWidget);
    expect(tester.getCenter(phone).dy, tester.getCenter(find.byIcon(DoorkaIcons.schedule)).dy);
    await tester.tap(phone);
    await tester.pumpAndSettle();
    expect(find.text('123456789'), findsOneWidget);
    expect(opened, isFalse);
    expect(tester.getBottomLeft(find.text('123456789')).dy,
      lessThan(tester.getTopLeft(phone).dy));
    await tester.tap(phone);
    await tester.pumpAndSettle();
    expect(find.text('123456789'), findsNothing);
    await tester.tap(phone);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 600));
    await tester.pumpAndSettle();
    expect(find.text('123456789'), findsNothing);
    expect(find.byIcon(DoorkaIcons.home_outlined), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
