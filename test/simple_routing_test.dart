import 'package:doorka/data/route_planning.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GeoJSON uses longitude first and preserves optimized order', () {
    final data = {
      'order': [0, 2, 1],
      'distance': 300,
      'duration': 60,
      'geometry': {
        'coordinates': [
          [19, 52],
          [20, 53],
        ],
      },
    };
    final route = parseRoute(data, 3);
    expect(route.points.first.latitude, 52);
    expect(route.order, [0, 2, 1]);
    expect(
      () => parseRoute({
        ...data,
        'order': [0, 1, 1],
      }, 3),
      throwsFormatException,
    );
  });
}
