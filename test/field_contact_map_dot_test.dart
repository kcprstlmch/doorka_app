import 'package:doorka/main.dart';
import 'package:doorka/app_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final meeting in [false, true]) {
    testWidgets('map dot is eight pixels and uses the correct color: $meeting', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: SizedBox(width: 34, height: 34,
          child: FieldContactMapDot(isMeeting: meeting))),
      ));
      final dot = find.byKey(const ValueKey('field-contact-map-dot'));
      expect(tester.getSize(dot), const Size(8, 8));
      final decoration = tester.widget<DecoratedBox>(find.descendant(
        of: dot, matching: find.byType(DecoratedBox))).decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, meeting ? appBrand : appWarning);
      expect(tester.takeException(), isNull);
    });
  }
}
