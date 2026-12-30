import 'package:doorka/app_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final contact = Contact.fromMap({
    'id': 'maria',
    'contact_name': 'Maria',
    'phone': '111222333',
    'email': 'maria@example.com',
    'address': 'Olszanica 122/5, 59-517',
    'note': 'Notatka o kliencie',
    'contact_quality': 'hot',
    'is_important': true,
    'custom_data': {'preserved': true},
    'contact_date': '2026-02-20',
    'contact_time': '18:00:00',
    'meeting_result': 'not_interested',
    'not_interested_reason': 'Cena',
  });
  final first = Meeting(
    id: 'february',
    contactId: contact.id,
    details: MeetingDetails(
      date: DateTime(2026, 2, 20),
      time: '18:00',
      topic: 'Dofinansowania',
      result: 'not_interested',
      note: 'Notatka ze spotkania',
    ),
  );
  final second = Meeting(
    id: 'june',
    contactId: contact.id,
    details: MeetingDetails(
      date: DateTime(2026, 6, 20),
      time: '12:00',
      topic: 'Dofinansowania',
      result: 'signed_contract',
    ),
  );

  test(
    'legacy contact fields read the separated meeting details unchanged',
    () {
      expect(contact.meetingDetails.date, DateTime(2026, 2, 20));
      expect(contact.contactDate, contact.meetingDetails.date);
      expect(contact.contactTime, '18:00:00');
      expect(contact.meetingResult, 'not_interested');
      expect(contact.notInterestedReason, 'Cena');
      expect(contact.meetingDetails.note, isEmpty);
      expect(contact.note, 'Notatka o kliencie');
      expect(contact.contactQuality, 'hot');
      expect(contact.customData, {'preserved': true});
    },
  );

  test('two meetings retain independent dates, notes and outcomes', () {
    final book = ContactMeetings(
      contact: contact,
    ).addMeeting(first).addMeeting(second);
    expect(book.meetings, [first, second]);
    expect(book.meetings.first.details.result, 'not_interested');
    expect(book.meetings.last.details.result, 'signed_contract');
    expect(book.meetings.last.details.note, isEmpty);
    expect(identical(book.contact, contact), isTrue);
  });

  test(
    'rescheduling one meeting leaves the contact and other meeting alone',
    () {
      final book = ContactMeetings(contact: contact, meetings: [first, second]);
      final changed = book.updateMeeting(
        first.withDetails(
          first.details.copyWith(date: DateTime(2026, 2, 21), time: '19:00'),
        ),
      );
      expect(changed.meetings.first.details.date, DateTime(2026, 2, 21));
      expect(changed.meetings.first.details.note, first.details.note);
      expect(identical(changed.meetings.last, second), isTrue);
      expect(identical(changed.contact, contact), isTrue);
      expect(book.meetings.first.details.date, DateTime(2026, 2, 20));
    },
  );

  test('editing personal data does not alter either meeting', () {
    final book = ContactMeetings(contact: contact, meetings: [first, second]);
    final changed = book.withContact(
      contact.copyWith(
        phone: '999888777',
        email: 'nowy@example.com',
        address: 'Nowy adres',
      ),
    );
    expect(changed.contact.phone, '999888777');
    expect(changed.contact.email, 'nowy@example.com');
    expect(changed.contact.address, 'Nowy adres');
    expect(changed.meetings, [first, second]);
    expect(contact.phone, '111222333');
  });

  test('removing a meeting preserves the contact and other meeting', () {
    final book = ContactMeetings(contact: contact, meetings: [first, second]);
    final changed = book.removeMeeting(first.id);
    expect(changed.meetings, [second]);
    expect(identical(changed.contact, contact), isTrue);
    expect(book.meetings.length, 2);
  });

  test('meeting date can be cleared without silently keeping the old date', () {
    expect(first.details.copyWith(date: null).date, isNull);
    expect(first.details.copyWith().date, first.details.date);
  });

  test('invalid relationships and duplicate identities are rejected', () {
    final book = ContactMeetings(contact: contact, meetings: [first]);
    expect(() => book.addMeeting(first), throwsArgumentError);
    const foreign = Meeting(
      id: 'foreign',
      contactId: 'other',
      details: MeetingDetails(),
    );
    expect(() => book.addMeeting(foreign), throwsArgumentError);
    expect(() => book.updateMeeting(second), throwsArgumentError);
    expect(
      () => book.updateMeeting(
        Meeting(id: first.id, contactId: 'other', details: first.details),
      ),
      throwsArgumentError,
    );
    expect(
      () => book.withContact(Contact.fromMap({'id': 'other'})),
      throwsArgumentError,
    );
    expect(() => book.meetings.clear(), throwsUnsupportedError);
  });

  test('existing contact edits preserve legacy meeting values', () {
    final changed = contact.copyWith(contactName: 'Maria Nowak');
    expect(changed.contactDate, contact.contactDate);
    expect(changed.contactTime, contact.contactTime);
    expect(changed.meetingResult, contact.meetingResult);
    expect(changed.notInterestedReason, contact.notInterestedReason);
    expect(changed.customData, contact.customData);
    final rescheduled = changed.copyWith(contactDate: DateTime(2026, 3, 1));
    expect(rescheduled.meetingDetails.date, DateTime(2026, 3, 1));
    expect(rescheduled.phone, contact.phone);
    expect(rescheduled.note, contact.note);
  });
}
