import 'package:doorka/features/contacts/contact_inline_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> renderField(
  WidgetTester tester,
  Future<bool> Function(String) onSave, {
  String value = '123',
}) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(
    width: 300,
    child: ContactInlineField(
      label: 'Nr telefonu',
      value: value,
      placeholder: 'Dodaj telefon',
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      keyboardType: TextInputType.phone,
      onSave: onSave,
    ),
  ))));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('note preview is three lines but editing retains full text', (tester) async {
    const note = 'Pierwsza\nDruga\nTrzecia\nCzwarta\nPiąta';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(
      width: 300,
      child: ContactInlineField(
        label: 'Opis kontaktu',
        value: note,
        placeholder: 'Dodaj opis',
        style: const TextStyle(fontSize: 11),
        multiline: true,
        previewMaxLines: 3,
        onSave: (_) async => true,
      ),
    ))));
    expect(tester.widget<Text>(find.text(note)).maxLines, 3);
    expect(tester.widget<Text>(find.text(note)).overflow, TextOverflow.ellipsis);
    await tester.tap(find.text(note));
    await tester.pumpAndSettle();
    final editor = tester.widget<TextField>(find.byType(TextField));
    expect(editor.controller!.text, note);
    expect(editor.maxLines, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap edits text in place and checkmark saves', (tester) async {
    String? saved;
    await renderField(tester, (value) async { saved = value; return true; });
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('123'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).keyboardType, TextInputType.phone);
    await tester.enterText(find.byType(TextField), ' 456 ');
    expect(saved, isNull);
    await tester.tap(find.byTooltip('Zapisz: Nr telefonu'));
    await tester.pumpAndSettle();
    expect(saved, '456');
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edited value is saved automatically and stays editable', (
    tester,
  ) async {
    String? saved;
    await renderField(tester, (value) async {
      saved = value;
      return true;
    });
    await tester.tap(find.text('123'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '456');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(saved, '456');
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '456');
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty field invites adding a value', (tester) async {
    await renderField(tester, (_) async => true, value: '');
    expect(find.text('Dodaj telefon'), findsOneWidget);
    await tester.tap(find.text('Dodaj telefon'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('failed save preserves inline draft for retry', (tester) async {
    var saves = 0;
    await renderField(tester, (_) async => ++saves > 1);
    await tester.tap(find.text('123'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '456');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(find.text('Nie udało się zapisać. Spróbuj ponownie.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '456');
    await tester.tap(find.byTooltip('Zapisz: Nr telefonu'));
    await tester.pumpAndSettle();
    expect(saves, 2);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unchanged value closes editing without writing', (tester) async {
    var saves = 0;
    await renderField(tester, (_) async { saves++; return true; });
    await tester.tap(find.text('123'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).style!.fontSize, 11);
    await tester.tap(find.byTooltip('Zapisz: Nr telefonu'));
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(find.byType(TextField), findsNothing);
  });
}
