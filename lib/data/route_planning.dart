import 'package:latlong2/latlong.dart';

import '../app_models.dart';

bool hasRouteCoordinates(Contact contact) =>
    contact.latitude != null &&
    contact.longitude != null &&
    contact.latitude!.isFinite &&
    contact.longitude!.isFinite &&
    contact.latitude!.abs() <= 90 &&
    contact.longitude!.abs() <= 180;

List<Contact> routeMeetingsForDay(Iterable<Contact> contacts, DateTime day) {
  final meetings = contacts.where((contact) {
    final date = contact.contactDate;
    return contact.status == 'scheduled_meeting' &&
        contact.archivedAt == null &&
        date != null &&
        date.year == day.year &&
        date.month == day.month &&
        date.day == day.day;
  }).toList();
  meetings.sort((a, b) {
    final time = _meetingMinute(
      a.contactTime,
    ).compareTo(_meetingMinute(b.contactTime));
    if (time != 0) return time;
    final name = a.contactName.compareTo(b.contactName);
    return name != 0 ? name : a.id.compareTo(b.id);
  });
  return meetings;
}

int _meetingMinute(String value) {
  final parts = value.split(':');
  final hour = int.tryParse(parts.first);
  final minute = parts.length > 1 ? int.tryParse(parts[1]) : null;
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return 24 * 60;
  }
  return hour * 60 + minute;
}

Uri meetingNavigationUri(LatLng destination) =>
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${destination.latitude},${destination.longitude}',
      'travelmode': 'driving',
      'dir_action': 'navigate',
    });

class DrivingRoute {
  const DrivingRoute({
    required this.points,
    required this.order,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final List<LatLng> points;
  final List<int> order;
  final double distanceMeters;
  final double durationSeconds;
}

DrivingRoute parseRoute(Map data, int count) {
  final order = (data['order'] as List).cast<int>();
  if (order.length != count ||
      order.first != 0 ||
      order.toSet().length != count ||
      order.any((i) => i < 0 || i >= count)) {
    throw const FormatException();
  }
  final points = (data['geometry']['coordinates'] as List)
      .map((p) => LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()))
      .toList();
  if (points.length < 2) throw const FormatException();
  return DrivingRoute(
    points: points,
    order: order,
    distanceMeters: (data['distance'] as num).toDouble(),
    durationSeconds: (data['duration'] as num).toDouble(),
  );
}
