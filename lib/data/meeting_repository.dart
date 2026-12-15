import 'package:supabase_flutter/supabase_flutter.dart';

import '../app_models.dart';

/// Used only after the contact_meetings schema has been deployed.
class MeetingRepository {
  MeetingRepository(this.client);

  final SupabaseClient client;
  static const table = 'contact_meetings';
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _time = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d)?$');
  static const _results = {
    '',
    'signed_contract',
    'interested',
    'not_interested',
    'missed',
    'postponed',
  };

  String _agentId() {
    final id = client.auth.currentUser?.id;
    if (id == null) throw StateError('Sign in before accessing meetings');
    return id;
  }

  void _checkId(String id) {
    if (!_uuid.hasMatch(id)) {
      throw ArgumentError.value(id, 'id', 'Expected UUID');
    }
  }

  void _checkMeeting(Meeting meeting) {
    _checkId(meeting.id);
    _checkId(meeting.contactId);
    if (meeting.details.date == null) {
      throw ArgumentError('A meeting date is required');
    }
    if (meeting.details.time.isNotEmpty &&
        !_time.hasMatch(meeting.details.time)) {
      throw ArgumentError('Invalid meeting time');
    }
    if (!_results.contains(meeting.details.result)) {
      throw ArgumentError('Invalid meeting result');
    }
  }

  Map<String, dynamic> _detailsRow(MeetingDetails details) => {
    'scheduled_date': _date(details.date!),
    'scheduled_time': details.time.isEmpty ? null : details.time,
    'topic': details.topic,
    'note': details.note,
    'awareness': details.awareness,
    'result': details.result,
    'not_sold_reason': details.notSoldReason,
  };

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Meeting _read(Map<String, dynamic> row, String agentId, String contactId) {
    if (client.auth.currentUser?.id != agentId) {
      throw StateError('Account changed while loading meetings');
    }
    if (row['agent_id'] != agentId || row['contact_id'] != contactId) {
      throw const FormatException('Unexpected meeting owner or contact');
    }
    final rawDate = row['scheduled_date']?.toString() ?? '';
    final date = DateTime.tryParse(rawDate);
    if (date == null || _date(date) != rawDate) {
      throw const FormatException('Invalid meeting date');
    }
    final meeting = Meeting(
      id: row['id']?.toString() ?? '',
      contactId: contactId,
      details: MeetingDetails(
        date: date,
        time: row['scheduled_time']?.toString() ?? '',
        topic: row['topic']?.toString() ?? '',
        note: row['note']?.toString() ?? '',
        awareness: row['awareness']?.toString() ?? '',
        result: row['result']?.toString() ?? '',
        notSoldReason: row['not_sold_reason']?.toString() ?? '',
      ),
    );
    _checkMeeting(meeting);
    return meeting;
  }

  Future<List<Meeting>> forContact(String contactId) async {
    final agentId = _agentId();
    _checkId(contactId);
    final rows = await client
        .from(table)
        .select()
        .eq('agent_id', agentId)
        .eq('contact_id', contactId)
        .order('scheduled_date')
        .order('scheduled_time')
        .order('id')
        .timeout(const Duration(seconds: 15));
    if (client.auth.currentUser?.id != agentId) {
      throw StateError('Account changed while loading meetings');
    }
    return List<Meeting>.unmodifiable([
      for (final row in rows) _read(row, agentId, contactId),
    ]);
  }

  Future<Meeting> create(Meeting meeting) async {
    final agentId = _agentId();
    _checkMeeting(meeting);
    // Caller retains the same ID on retry; the primary key prevents duplicates.
    final row = await client
        .from(table)
        .insert({
          'id': meeting.id,
          'contact_id': meeting.contactId,
          'agent_id': agentId,
          ..._detailsRow(meeting.details),
        })
        .select()
        .single()
        .timeout(const Duration(seconds: 15));
    return _read(row, agentId, meeting.contactId);
  }

  Future<Meeting> update(Meeting meeting) async {
    final agentId = _agentId();
    _checkMeeting(meeting);
    final row = await client
        .from(table)
        .update(_detailsRow(meeting.details))
        .eq('id', meeting.id)
        .eq('agent_id', agentId)
        .eq('contact_id', meeting.contactId)
        .select()
        .single()
        .timeout(const Duration(seconds: 15));
    return _read(row, agentId, meeting.contactId);
  }

  Future<bool> delete({
    required String meetingId,
    required String contactId,
  }) async {
    final agentId = _agentId();
    _checkId(meetingId);
    _checkId(contactId);
    final rows = await client
        .from(table)
        .delete()
        .eq('id', meetingId)
        .eq('agent_id', agentId)
        .eq('contact_id', contactId)
        .select('id')
        .timeout(const Duration(seconds: 15));
    if (client.auth.currentUser?.id != agentId) {
      throw StateError('Account changed while deleting meeting');
    }
    return rows.isNotEmpty;
  }
}
