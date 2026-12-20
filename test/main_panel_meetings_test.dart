import 'package:flutter_test/flutter_test.dart';
import 'package:doorka/main.dart';
import 'package:doorka/app_models.dart';

void main() {
  test(
    'main panel keeps only its selected day, not every upcoming meeting',
    () {
      Contact meeting(String id, String date) => Contact.fromMap({
        'id': id,
        'contact_name': id,
        'status': 'scheduled_meeting',
        'contact_date': date,
        'contact_time': '12:00',
      });
      final records = [
        meeting('history', '2020-01-01'),
        for (var i = 0; i < 3; i++) meeting('visible-$i', '2030-01-02'),
        meeting('later', '2030-01-03'),
      ];
      expect(
        mainPanelMeetings(records, now: DateTime(2030, 1, 1)).map((c) => c.id),
        ['visible-0', 'visible-1', 'visible-2'],
      );
      expect(
        mainPanelMeetings(
          records,
          selectedDay: DateTime(2030, 1, 3),
        ).map((c) => c.id),
        ['later'],
      );
    },
  );
}
