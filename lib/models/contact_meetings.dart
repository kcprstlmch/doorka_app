part of '../app_models.dart';

const _unchangedMeetingDate = Object();

class MeetingDetails {
  const MeetingDetails({
    this.date,
    this.time = '',
    this.topic = '',
    this.note = '',
    this.awareness = '',
    this.result = '',
    this.notSoldReason = '',
  });

  final DateTime? date;
  final String time;
  final String topic;
  final String note;
  final String awareness;
  final String result;
  final String notSoldReason;

  MeetingDetails copyWith({
    Object? date = _unchangedMeetingDate,
    String? time,
    String? topic,
    String? note,
    String? awareness,
    String? result,
    String? notSoldReason,
  }) => MeetingDetails(
    date: identical(date, _unchangedMeetingDate)
        ? this.date
        : date as DateTime?,
    time: time ?? this.time,
    topic: topic ?? this.topic,
    note: note ?? this.note,
    awareness: awareness ?? this.awareness,
    result: result ?? this.result,
    notSoldReason: notSoldReason ?? this.notSoldReason,
  );
}

// Personal data is resolved through contactId, never copied into a meeting.
class Meeting {
  const Meeting({
    required this.id,
    required this.contactId,
    required this.details,
  });

  final String id;
  final String contactId;
  final MeetingDetails details;

  Meeting withDetails(MeetingDetails value) =>
      Meeting(id: id, contactId: contactId, details: value);
}

class ContactMeetings {
  ContactMeetings({
    required this.contact,
    Iterable<Meeting> meetings = const [],
  }) : meetings = List<Meeting>.unmodifiable(meetings) {
    final ids = <String>{};
    for (final meeting in this.meetings) {
      if (meeting.id.trim().isEmpty || meeting.contactId != contact.id) {
        throw ArgumentError(
          'Meeting must have an ID and belong to this contact',
        );
      }
      if (!ids.add(meeting.id)) {
        throw ArgumentError('Duplicate meeting ID: ${meeting.id}');
      }
    }
  }

  final Contact contact;
  final List<Meeting> meetings;

  ContactMeetings withContact(Contact updated) {
    if (updated.id != contact.id) {
      throw ArgumentError('Cannot replace the contact with another person');
    }
    return ContactMeetings(contact: updated, meetings: meetings);
  }

  ContactMeetings addMeeting(Meeting meeting) {
    return ContactMeetings(contact: contact, meetings: [...meetings, meeting]);
  }

  ContactMeetings updateMeeting(Meeting updated) {
    if (!meetings.any((meeting) => meeting.id == updated.id)) {
      throw ArgumentError('Meeting does not exist: ${updated.id}');
    }
    return ContactMeetings(
      contact: contact,
      meetings: [
        for (final meeting in meetings)
          meeting.id == updated.id ? updated : meeting,
      ],
    );
  }

  ContactMeetings removeMeeting(String meetingId) => ContactMeetings(
    contact: contact,
    meetings: meetings.where((meeting) => meeting.id != meetingId),
  );
}
