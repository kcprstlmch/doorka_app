import 'package:doorka/main.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('center plus delegates to the quick actions section', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    QuickAction? selected;
    var addedContact = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNavBar(
            currentIndex: 0,
            onDestinationSelected: (_) {},
            onAddContact: () => addedContact = true,
            onQuickAction: (action) => selected = action,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final action = find.byKey(const ValueKey('bottom-add-contact'));
    await tester.longPress(action);
    await tester.pump(const Duration(milliseconds: 100));
    expect(selected, isNull);
    expect(find.byIcon(DoorkaIcons.add), findsOneWidget);
    for (final action in QuickAction.values) {
      expect(find.byKey(ValueKey('quick-action-${action.name}')), findsNothing);
    }
    await tester.tap(find.byKey(const ValueKey('bottom-add-contact')));
    expect(addedContact, isTrue);
    expect(tester.takeException(), isNull);
  });
}
