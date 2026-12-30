import 'package:doorka/app_design.dart';
import 'package:doorka/features/dashboard/text_notes.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doorka/data/protected_local.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> showNotes(WidgetTester tester, {String agent = 'agent'}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: DashboardTextNotes(agentId: agent),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('single note row matches calendar typography', (tester) async {
    SharedPreferences.setMockInitialValues({
      'dashboard_text_notes_v1_agent': ['Notatka', '', '', ''],
    });
    await showNotes(tester);
    final first = find.byKey(const ValueKey('dashboard-text-note-0'));
    expect(tester.getSize(first).height, 48);
    expect(find.byType(GridView), findsNothing);
    expect(find.byIcon(DoorkaIcons.sticky_note_2_outlined), findsOneWidget);
    final prompt = tester.widget<Text>(
      find.text('Kliknij sekcję, aby napisać notatkę'),
    );
    expect(prompt.style!.fontSize, 12);
    expect(prompt.style!.fontWeight, FontWeight.w300);
    expect(tester.takeException(), isNull);
  });

  testWidgets('check saves, reload restores and clearing empties note', (
    tester,
  ) async {
    await showNotes(tester);
    await tester.tap(find.byKey(const ValueKey('dashboard-text-note-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 250);
    await tester.enterText(find.byType(TextField), 'Moja notatka');
    await tester.tap(find.byTooltip('Zapisz notatkę'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Moja notatka'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await showNotes(tester);
    await tester.tap(find.byKey(const ValueKey('dashboard-text-note-0')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Moja notatka',
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.byTooltip('Zapisz notatkę'));
    await tester.pumpAndSettle();
    expect(
      (await ProtectedLocal.list('dashboard_text_notes_v1_agent')).first,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('notes remain isolated when account changes', (tester) async {
    SharedPreferences.setMockInitialValues({
      'dashboard_text_notes_v1_agent': ['Prywatne', '', '', ''],
    });
    await showNotes(tester);
    await tester.tap(find.byKey(const ValueKey('dashboard-text-note-0')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Prywatne',
    );
    await tester.tap(find.byTooltip('Zapisz notatkę'));
    await tester.pumpAndSettle();
    await showNotes(tester, agent: 'other');
    expect(find.text('Prywatne'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('dashboard-text-note-0')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('input rejects characters beyond 250', (tester) async {
    await showNotes(tester);
    await tester.tap(find.byKey(const ValueKey('dashboard-text-note-0')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      List.filled(260, 'a').join(),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text.length,
      250,
    );
    await tester.tap(find.byTooltip('Zapisz notatkę'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
