class Contact {
  const Contact({
    required this.id,
    required this.contactName,
    required this.phone,
    required this.address,
    required this.status,
    required this.contactType,
    required this.contactStatus,
    required this.note,
    required this.contactDate,
    required this.contactTime,
    required this.contactQuality,
    required this.meetingResult,
    required this.notInterestedReason,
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
  });

  final String id;
  final String contactName;
  final String phone;
  final String address;
  final String status;
  final String contactType;
  final String? contactStatus;
  final String note;
  final DateTime? contactDate;
  final String contactTime;
  final String contactQuality;
  final String meetingResult;
  final String notInterestedReason;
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

  Contact copyWith({
    String? contactName,
    String? phone,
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
  }) {
    return Contact(
      id: id,
      contactName: contactName ?? this.contactName,
      phone: phone ?? this.phone,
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
    );
  }

  factory Contact.fromMap(Map<String, dynamic> data) {
    return Contact(
      id: data['id']?.toString() ?? '',
      contactName: data['contact_name']?.toString() ?? '',
      phone: data['phone']?.toString() ?? '',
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
    required this.contactId,
    required this.eventType,
    required this.eventNote,
    required this.metadata,
    required this.createdAt,
  });

  final String id;
  final String contactId;
  final String eventType;
  final String eventNote;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;

  factory ContactEvent.fromMap(Map<String, dynamic> data) {
    final rawMetadata = data['metadata'];
    return ContactEvent(
      id: data['id']?.toString() ?? '',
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

class Client {
  const Client({
    required this.id,
    required this.clientName,
    required this.phone,
    required this.correspondenceAddress,
    required this.installationAddress,
    required this.productName,
    required this.executionMethod,
    required this.paymentMethod,
    required this.contractNumber,
    required this.netAmount,
    required this.grossAmount,
    required this.commissionAmount,
    required this.clientProcessNote,
    required this.document1Name,
    required this.document1Path,
    required this.document2Name,
    required this.document2Path,
    required this.status,
    required this.contractSignedAt,
    required this.sourceContactId,
  });

  final String id;
  final String sourceContactId;
  final String clientName;
  final String phone;
  final String correspondenceAddress;
  final String installationAddress;
  final String productName;
  final String executionMethod;
  final String paymentMethod;
  final String contractNumber;
  final String netAmount;
  final String grossAmount;
  final String commissionAmount;
  final String clientProcessNote;
  final String document1Name;
  final String document1Path;
  final String document2Name;
  final String document2Path;
  final String status;
  final DateTime? contractSignedAt;

  Client copyWith({
    String? clientName,
    String? phone,
    String? correspondenceAddress,
    String? installationAddress,
    String? productName,
    String? executionMethod,
    String? paymentMethod,
    String? contractNumber,
    String? netAmount,
    String? grossAmount,
    String? commissionAmount,
    String? clientProcessNote,
    String? document1Name,
    String? document1Path,
    String? document2Name,
    String? document2Path,
    String? status,
    DateTime? contractSignedAt,
  }) {
    return Client(
      id: id,
      sourceContactId: sourceContactId,
      clientName: clientName ?? this.clientName,
      phone: phone ?? this.phone,
      correspondenceAddress:
          correspondenceAddress ?? this.correspondenceAddress,
      installationAddress: installationAddress ?? this.installationAddress,
      productName: productName ?? this.productName,
      executionMethod: executionMethod ?? this.executionMethod,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      contractNumber: contractNumber ?? this.contractNumber,
      netAmount: netAmount ?? this.netAmount,
      grossAmount: grossAmount ?? this.grossAmount,
      commissionAmount: commissionAmount ?? this.commissionAmount,
      clientProcessNote: clientProcessNote ?? this.clientProcessNote,
      document1Name: document1Name ?? this.document1Name,
      document1Path: document1Path ?? this.document1Path,
      document2Name: document2Name ?? this.document2Name,
      document2Path: document2Path ?? this.document2Path,
      status: status ?? this.status,
      contractSignedAt: contractSignedAt ?? this.contractSignedAt,
    );
  }

  factory Client.fromMap(Map<String, dynamic> data) {
    final rawExecutionMethod =
        (data['execution_method'] ?? data['payment_method'])?.toString() ?? '';

    return Client(
      id: data['id']?.toString() ?? '',
      sourceContactId: data['source_contact_id']?.toString() ?? '',
      clientName: data['client_name']?.toString() ?? '',
      phone: data['phone']?.toString() ?? '',
      correspondenceAddress: data['correspondence_address']?.toString() ?? '',
      installationAddress: data['installation_address']?.toString() ?? '',
      productName: data['product_name']?.toString() ?? '',
      executionMethod: normalizeExecutionMethod(rawExecutionMethod),
      paymentMethod: data['payment_method']?.toString() ?? '',
      contractNumber: data['contract_number']?.toString() ?? '',
      netAmount: data['net_amount']?.toString() ?? '',
      grossAmount: data['gross_amount']?.toString() ?? '',
      commissionAmount: data['commission_amount']?.toString() ?? '',
      clientProcessNote: data['client_process_note']?.toString() ?? '',
      document1Name: data['document_1_name']?.toString() ?? '',
      document1Path: data['document_1_path']?.toString() ?? '',
      document2Name: data['document_2_name']?.toString() ?? '',
      document2Path: data['document_2_path']?.toString() ?? '',
      status: data['status']?.toString() ?? 'signed_contract',
      contractSignedAt: DateTime.tryParse(
        data['contract_signed_at']?.toString() ?? '',
      ),
    );
  }
}

String normalizeExecutionMethod(String method) {
  return switch (method) {
    'gotowka' || 'cash' => 'gotowka',
    'finansowanie' || 'credit' || 'kredyt' || 'raty' => 'finansowanie',
    _ => 'finansowanie',
  };
}

String _normalizeContactStatus(String status) {
  return switch (status) {
    'signed_contract' => 'scheduled_meeting',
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
