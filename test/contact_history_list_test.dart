import 'package:doorka/features/contacts/contact_history_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> renderHistory(WidgetTester tester, int count) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
    child: SizedBox(width: 300, child: ContactHistoryList(entries: [
      for (var i = 0; i < count; i++)
        SizedBox(height: 20 + (i % 2) * 10, child: Text('Wpis $i')),
    ])),
  ))));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('viewport fits exactly five variable-height entries', (tester) async {
    await renderHistory(tester, 12);
    // Five rows: 20 + 30 + 20 + 30 + 20, plus four 20px gaps.
    expect(tester.getSize(find.byType(ContactHistoryList)).height, 200);
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.controller!.position.maxScrollExtent, greaterThan(0));
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(list.controller!.offset, greaterThan(0));
    expect(tester.getSize(find.byType(ContactHistoryList)).height, 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history is capped at fifty entries', (tester) async {
    await renderHistory(tester, 60);
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.childrenDelegate.estimatedChildCount, 99);
    await tester.scrollUntilVisible(find.text('Wpis 49'), 300,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)));
    expect(find.text('Wpis 49'), findsOneWidget);
    expect(find.text('Wpis 50'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short history uses only the space it needs', (tester) async {
    await renderHistory(tester, 2);
    expect(tester.getSize(find.byType(ContactHistoryList)).height, 70);
    expect(find.byType(ListView), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
