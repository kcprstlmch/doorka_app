part 'models/contact_meetings.dart';

class Contact {
  Contact({
    required this.id,
    required this.contactName,
    required this.phone,
    required this.address,
    required this.status,
    required this.contactType,
    required this.contactStatus,
    required this.note,
    required DateTime? contactDate,
    required String contactTime,
    required this.contactQuality,
    required String meetingResult,
    required String notInterestedReason,
    required this.contactNotification,
    required this.contactFollowUpType,
    required this.contactFollowUpAllDay,
    required this.agentIntuition,
    required this.latitude,
    required this.longitude,
    required this.mapAddress,
    required this.archivedAt,
    required this.createdAt,
    this.isImportant = false,
    this.customData = const {},
    this.email = '',
  }) : meetingDetails = MeetingDetails(
         date: contactDate,
         time: contactTime,
         result: meetingResult,
         notSoldReason: notInterestedReason,
       );

  final String id;
  final String contactName;
  final String phone;
  final String email;
  final String address;
  final String status;
  final String contactType;
  final String? contactStatus;
  final String note;
  final MeetingDetails meetingDetails;

  // Legacy screen/database names remain available until their migration.
  DateTime? get contactDate => meetingDetails.date;
  String get contactTime => meetingDetails.time;
  final String contactQuality;
  String get meetingResult => meetingDetails.result;
  String get notInterestedReason => meetingDetails.notSoldReason;
  final DateTime? contactNotification;
  final String? contactFollowUpType;
  final bool contactFollowUpAllDay;
  final String? agentIntuition;
  final double? latitude;
  final double? longitude;
  final String? mapAddress;
  final DateTime? archivedAt;
  final DateTime? createdAt;
  final bool isImportant;
  final Map<String, dynamic> customData;

  Contact copyWith({
    String? contactName,
    String? phone,
    String? email,
    String? address,
    String? status,
    String? contactType,
    String? contactStatus,
    String? note,
    DateTime? contactDate,
    String? contactTime,
    String? contactQuality,
    String? meetingResult,
    String? notInterestedReason,
    DateTime? contactNotification,
    String? contactFollowUpType,
    bool? contactFollowUpAllDay,
    String? agentIntuition,
    double? latitude,
    double? longitude,
    String? mapAddress,
    DateTime? archivedAt,
    DateTime? createdAt,
    bool? isImportant,
    Map<String, dynamic>? customData,
  }) {
    return Contact(
      id: id,
      contactName: contactName ?? this.contactName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      status: status ?? this.status,
      contactType: contactType ?? this.contactType,
      contactStatus: contactStatus ?? this.contactStatus,
      note: note ?? this.note,
      contactDate: contactDate ?? this.contactDate,
      contactTime: contactTime ?? this.contactTime,
      contactQuality: contactQuality ?? this.contactQuality,
      meetingResult: meetingResult ?? this.meetingResult,
      notInterestedReason: notInterestedReason ?? this.notInterestedReason,
      contactNotification: contactNotification ?? this.contactNotification,
      contactFollowUpType: contactFollowUpType ?? this.contactFollowUpType,
      contactFollowUpAllDay:
          contactFollowUpAllDay ?? this.contactFollowUpAllDay,
      agentIntuition: agentIntuition ?? this.agentIntuition,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      mapAddress: mapAddress ?? this.mapAddress,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
      isImportant: isImportant ?? this.isImportant,
      customData: customData ?? this.customData,
    );
  }

  factory Contact.fromMap(Map<String, dynamic> data) {
    return Contact(
      id: data['id']?.toString() ?? '',
      contactName: data['contact_name']?.toString() ?? '',
      phone: data['phone']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      address: data['address']?.toString() ?? '',
      status: _normalizeContactStatus(data['status']?.toString() ?? ''),
      contactType: data['contact_type']?.toString() ?? '',
      contactStatus: data['contact_status']?.toString(),
      note: data['note']?.toString() ?? '',
      contactDate: DateTime.tryParse(data['contact_date']?.toString() ?? ''),
      contactTime: data['contact_time']?.toString() ?? '',
      contactQuality: data['contact_quality']?.toString() ?? '',
      meetingResult: data['meeting_result']?.toString() ?? '',
      notInterestedReason: data['not_interested_reason']?.toString() ?? '',
      contactNotification: DateTime.tryParse(
        data['contact_notification']?.toString() ?? '',
      ),
      contactFollowUpType: data['contact_follow_up_type']?.toString(),
      contactFollowUpAllDay:
          data['contact_follow_up_all_day'] == true ||
          data['contact_follow_up_all_day']?.toString() == 'true',
      agentIntuition: data['agent_intuition']?.toString(),
      latitude: _doubleFromMapValue(data['latitude']),
      longitude: _doubleFromMapValue(data['longitude']),
      mapAddress: data['map_address']?.toString(),
      archivedAt: DateTime.tryParse(data['archived_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(data['created_at']?.toString() ?? ''),
      isImportant:
          data['is_important'] == true ||
          data['is_important']?.toString() == 'true',
      customData: data['custom_data'] is Map
          ? Map<String, dynamic>.from(data['custom_data'] as Map)
          : const {},
    );
  }
}

double? _doubleFromMapValue(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

class ContactEvent {
  const ContactEvent({
    required this.id,
    this.agentId = '',
    required this.contactId,
    required this.eventType,
    required this.eventNote,
    required this.metadata,
    required this.createdAt,
  });

  final String id;
  final String agentId;
  final String contactId;
  final String eventType;
  final String eventNote;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;

  factory ContactEvent.fromMap(Map<String, dynamic> data) {
    final rawMetadata = data['metadata'];
    return ContactEvent(
      id: data['id']?.toString() ?? '',
      agentId: data['agent_id']?.toString() ?? '',
      contactId: data['contact_id']?.toString() ?? '',
      eventType: data['event_type']?.toString() ?? '',
      eventNote: data['event_note']?.toString() ?? '',
      metadata: rawMetadata is Map<String, dynamic>
          ? rawMetadata
          : rawMetadata is Map
          ? Map<String, dynamic>.from(rawMetadata)
          : const {},
      createdAt: DateTime.tryParse(data['created_at']?.toString() ?? ''),
    );
  }
}

String _normalizeContactStatus(String status) {
  return switch (status) {
    'signed_contract' => 'signed_contract',
    'visit_required' || 'quick_contact' || 'to_visit' || 'to_call' => 'contact',
    'lead' => 'scheduled_meeting',
    'client' => 'scheduled_meeting',
    'lost' => 'not_interested',
    'scheduled_meeting' ||
    'interested' ||
    'contact' ||
    'postponed' ||
    'meeting_active' ||
    'meeting_done' ||
    'signed_contract' ||
    'not_interested' ||
    'no_contact' => status,
    _ => 'scheduled_meeting',
  };
}
