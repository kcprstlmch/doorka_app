import 'dart:convert';

import 'package:http/http.dart' as http;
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
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
}

// Configure a licensed or self-hosted OSRM service, never a public demo server.
class DrivingRouteService {
  DrivingRouteService({required this.endpoint, required this.client});

  final String endpoint;
  final http.Client client;

  bool get isConfigured => endpoint.trim().isNotEmpty;

  Future<DrivingRoute> calculate(List<LatLng> stops) async {
    if (!isConfigured) throw StateError('Routing service is not configured');
    if (stops.length < 2) {
      throw ArgumentError('At least two points are required');
    }
    final base = Uri.parse(endpoint.trim());
    if (base.scheme != 'https' ||
        base.host.isEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        base.userInfo.isNotEmpty) {
      throw ArgumentError('An HTTPS OSRM base URL is required');
    }
    final coordinates = stops
        .map((p) => '${p.longitude},${p.latitude}')
        .join(';');
    final path = base.path.replaceFirst(RegExp(r'/+$'), '');
    final uri = base.replace(
      path: '$path/route/v1/driving/$coordinates',
      queryParameters: {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'false',
      },
    );
    final response = await client.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw const FormatException('Routing failed');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = data['routes'];
    if (data['code'] != 'Ok' || routes is! List || routes.isEmpty) {
      throw const FormatException('No driving route found');
    }
    final route = routes.first as Map<String, dynamic>;
    final coordinatesData = (route['geometry'] as Map)['coordinates'] as List;
    final points = coordinatesData.map((value) {
      final pair = value as List;
      final point = LatLng(
        (pair[1] as num).toDouble(),
        (pair[0] as num).toDouble(),
      );
      if (!point.latitude.isFinite ||
          !point.longitude.isFinite ||
          point.latitude.abs() > 90 ||
          point.longitude.abs() > 180) {
        throw const FormatException('Invalid route geometry');
      }
      return point;
    }).toList();
    final distance = (route['distance'] as num).toDouble();
    final duration = (route['duration'] as num).toDouble();
    if (points.length < 2 ||
        !distance.isFinite ||
        distance < 0 ||
        !duration.isFinite ||
        duration < 0) {
      throw const FormatException('Invalid route summary');
    }
    return DrivingRoute(
      points: points,
      distanceMeters: distance,
      durationSeconds: duration,
    );
  }
}
