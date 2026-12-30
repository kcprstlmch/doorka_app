import 'package:doorka/main.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('center action opens its section and keeps nav destinations', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    int? selected;
    var openedQuickActions = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNavBar(
            currentIndex: 0,
            onAddContact: () => openedQuickActions = true,
            onDestinationSelected: (value) => selected = value,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final action = find.byKey(const ValueKey('bottom-add-contact'));
    final search = find.byIcon(DoorkaIcons.search);
    final routes = find.byIcon(DoorkaIcons.near_me);
    expect(action, findsOneWidget);
    expect(tester.getSize(action), const Size(41, 41));
    expect(tester.widget<IconButton>(action).iconSize, 30);
    expect(
      tester.getCenter(action).dx,
      tester.getCenter(find.byType(BottomNavBar)).dx,
    );
    expect(
      tester.getCenter(search).dx,
      greaterThan(tester.getCenter(action).dx),
    );
    expect(
      tester.getCenter(routes).dx,
      greaterThan(tester.getCenter(search).dx),
    );
    expect(find.byIcon(DoorkaIcons.menu), findsNothing);
    expect(find.byIcon(DoorkaIcons.settings_outlined), findsNothing);
    await tester.tap(action);
    expect(openedQuickActions, isTrue);
    await tester.tap(find.byIcon(DoorkaIcons.search));
    expect(selected, 2);
    await tester.tap(routes);
    expect(selected, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long press does not move destinations', (tester) async {
    SharedPreferences.setMockInitialValues({});
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNavBar(
            currentIndex: 0,
            onAddContact: () {},
            onDestinationSelected: (value) => selected = value,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final contacts = find.byIcon(DoorkaIcons.groups);
    final map = find.byIcon(DoorkaIcons.near_me);
    final start = tester.getCenter(contacts);
    final target = tester.getCenter(map);
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.moveTo(target);
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(contacts).dx, start.dx);
    await tester.tap(contacts);
    await tester.pump(const Duration(milliseconds: 100));
    expect(selected, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('bottom_navigation_order_v2'), isNull);
    expect(tester.takeException(), isNull);
  });
}
