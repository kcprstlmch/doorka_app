import 'package:doorka/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('yellow highlighting preserves text and matches case and Polish letters', () {
    final spans = searchHighlightSpans('Anna Żółć, Anna Nowak', 'anna zolc');
    expect(spans.map((span) => span.text).join(), 'Anna Żółć, Anna Nowak');
    expect(spans.where((span) => span.style?.backgroundColor != null)
      .map((span) => span.text).toList(), ['Anna', 'Żółć', 'Anna']);
  });
  test('highlights formatted phone as one matching range', () {
    final spans = searchHighlightSpans('Telefon: +48 791-664-554', '791664554');
    expect(spans.where((span) => span.style?.backgroundColor != null)
      .map((span) => span.text).toList(), ['791-664-554']);
  });
  test('no highlighting outside matching text', () {
    for (final query in ['', 'xyz']) {
      final spans = searchHighlightSpans('Anna', query);
      expect(spans.map((span) => span.text).join(), 'Anna');
      expect(spans.every((span) => span.style == null), isTrue);
    }
  });
  test('matches Polish text and combined fields without case sensitivity', () {
    expect(globalSearchMatches('zolc ANNA', ['Anna', 'Żółć']), isTrue);
    expect(
      globalSearchMatches('Anna Warszawa', ['Anna Kowalska', 'Warszawa 12']),
      isTrue,
    );
    expect(globalSearchMatches('nieobecny', ['Anna']), isFalse);
    expect(globalSearchMatches(' ', ['Anna']), isFalse);
  });
  test('matches phone digits independently of formatting', () {
    expect(globalSearchMatches('791 664 554', ['+48 791-664-554']), isTrue);
    expect(globalSearchMatches('791664', ['+48 791-664-554']), isTrue);
    expect(globalSearchMatches('---', ['791-664-554']), isFalse);
  });
  test('searches notes, addresses and contract numbers', () {
    expect(
      globalSearchMatches('weekendzie', ['Prosi o kontakt po weekendzie.']),
      isTrue,
    );
    expect(globalSearchMatches('59-517', ['Olszanica 12, 59-517']), isTrue);
    expect(globalSearchMatches('OZE/2026/12', ['Umowa OZE/2026/12']), isTrue);
  });
  test('clicked history is unique, newest first and limited to twenty', () {
    final previous = List.generate(20, (i) => 'contact:$i');
    final moved = updatedSearchHistory(previous, 'contact:10');
    expect(moved.first, 'contact:10');
    expect(moved.length, 20);
    expect(moved.toSet().length, 20);
    final added = updatedSearchHistory(previous, 'client:new');
    expect(added.first, 'client:new');
    expect(added.length, 20);
    expect(added, isNot(contains('contact:19')));
  });
}
