import 'dart:convert';

import 'package:doorka/app_models.dart';
import 'package:doorka/data/meeting_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const agentId = '10000000-0000-0000-0000-000000000001';
const otherAgentId = '10000000-0000-0000-0000-000000000002';
const contactId = '20000000-0000-0000-0000-000000000001';
const firstId = '30000000-0000-0000-0000-000000000001';
const secondId = '30000000-0000-0000-0000-000000000002';

Future<void> signIn(SupabaseClient client, String userId) =>
    client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'refresh_token': 'test-refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': userId,
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );

void main() {
  late SupabaseClient client;
  late MeetingRepository repository;
  late List<Map<String, dynamic>> rows;
  late List<http.Request> requests;
  var failRead = false;
  var returnForeignOwner = false;

  Meeting meeting(String id, int day) => Meeting(
    id: id,
    contactId: contactId,
    details: MeetingDetails(
      date: DateTime(2026, 11, day),
      time: '18:00',
      topic: 'Dofinansowania',
      note: 'Notatka spotkania $day',
    ),
  );

  setUp(() async {
    rows = [];
    requests = [];
    failRead = false;
    returnForeignOwner = false;
    client = SupabaseClient(
      'https://test.supabase.co',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        expect(request.url.path, '/rest/v1/contact_meetings');
        http.Response response(Object body, {int status = 200}) =>
            http.Response(
              jsonEncode(body),
              status,
              request: request,
              headers: {'content-type': 'application/json'},
            );
        if (request.method == 'GET' && failRead) {
          return response({'code': 'TEST', 'message': 'Offline'}, status: 503);
        }
        bool matches(Map<String, dynamic> row) {
          for (final field in ['id', 'agent_id', 'contact_id']) {
            final filter = request.url.queryParameters[field];
            if (filter != null && filter != 'eq.${row[field]}') return false;
          }
          return true;
        }

        final selected = rows.where(matches).toList();
        var result = selected;
        if (request.method == 'POST') {
          final body = Map<String, dynamic>.from(
            jsonDecode(request.body) as Map,
          );
          if (rows.any((row) => row['id'] == body['id'])) {
            return response({
              'code': '23505',
              'message': 'Duplicate ID',
            }, status: 409);
          }
          rows.add(body);
          result = [body];
        } else if (request.method == 'PATCH') {
          final body = Map<String, dynamic>.from(
            jsonDecode(request.body) as Map,
          );
          for (final row in selected) {
            row.addAll(body);
          }
        } else if (request.method == 'DELETE') {
          rows.removeWhere(matches);
        }
        final returned = result
            .map(
              (row) => {
                ...row,
                if (returnForeignOwner) 'agent_id': otherAgentId,
              },
            )
            .toList();
        if (request.headers['Accept']?.contains('object+json') == true) {
          if (returned.length != 1) {
            return response({
              'code': 'PGRST116',
              'message': 'Expected one row',
            }, status: 406);
          }
          return response(returned.single);
        }
        return response(returned);
      }),
    );
    await signIn(client, agentId);
    repository = MeetingRepository(client);
  });

  tearDown(() async => client.dispose());

  test(
    'two meetings persist, reload and stay independent through edit and delete',
    () async {
      final contact = Contact.fromMap({'id': contactId, 'phone': '111222333'});
      await repository.create(meeting(firstId, 12));
      await repository.create(meeting(secondId, 13));
      var loaded = await MeetingRepository(client).forContact(contact.id);
      expect(loaded.map((m) => m.id), [firstId, secondId]);
      expect(loaded.first.details.note, 'Notatka spotkania 12');
      final edited = loaded.first.withDetails(
        loaded.first.details.copyWith(
          date: DateTime(2026, 11, 14),
          time: '19:00',
          result: 'not_interested',
        ),
      );
      await repository.update(edited);
      loaded = await repository.forContact(contactId);
      expect(loaded.first.details.date, DateTime(2026, 11, 14));
      expect(loaded.last.details.date, DateTime(2026, 11, 13));
      expect(loaded.last.details.result, isEmpty);
      expect(
        await repository.delete(meetingId: firstId, contactId: contactId),
        isTrue,
      );
      expect((await repository.forContact(contactId)).single.id, secondId);
      expect(contact.phone, '111222333');
      expect(
        requests.every((r) => r.url.path.endsWith('/contact_meetings')),
        isTrue,
      );
      final update = requests.firstWhere((r) => r.method == 'PATCH');
      expect(jsonDecode(update.body), isNot(contains('contact_id')));
      expect(update.url.queryParameters['agent_id'], 'eq.$agentId');
    },
  );

  test(
    'another agent cannot read, update or delete the first agent meeting',
    () async {
      final saved = await repository.create(meeting(firstId, 12));
      await signIn(client, otherAgentId);
      expect(await repository.forContact(contactId), isEmpty);
      await expectLater(
        repository.update(saved),
        throwsA(isA<PostgrestException>()),
      );
      expect(
        await repository.delete(meetingId: firstId, contactId: contactId),
        isFalse,
      );
      expect(rows.length, 1);
      expect(rows.single['agent_id'], agentId);
    },
  );

  test('retry with the same meeting ID does not create a duplicate', () async {
    final item = meeting(firstId, 12);
    await repository.create(item);
    await expectLater(
      repository.create(item),
      throwsA(isA<PostgrestException>()),
    );
    expect(rows.length, 1);
  });

  test('wrong contact cannot update or delete an existing meeting', () async {
    final saved = await repository.create(meeting(firstId, 12));
    final moved = Meeting(
      id: saved.id,
      contactId: '20000000-0000-0000-0000-000000000002',
      details: saved.details,
    );
    await expectLater(
      repository.update(moved),
      throwsA(isA<PostgrestException>()),
    );
    expect(
      await repository.delete(meetingId: firstId, contactId: moved.contactId),
      isFalse,
    );
    expect(rows.single['contact_id'], contactId);
  });

  test(
    'empty time is stored as null and round trips without inventing an hour',
    () async {
      final saved = await repository.create(
        meeting(
          firstId,
          12,
        ).withDetails(MeetingDetails(date: DateTime(2026, 11, 12))),
      );
      expect(rows.single['scheduled_time'], isNull);
      expect(saved.details.time, isEmpty);
    },
  );

  test(
    'missing date and invalid time fail before sending any request',
    () async {
      await expectLater(
        repository.create(
          meeting(firstId, 12).withDetails(const MeetingDetails()),
        ),
        throwsArgumentError,
      );
      await expectLater(
        repository.create(
          meeting(firstId, 12).withDetails(
            MeetingDetails(date: DateTime(2026, 11, 12), time: '99:00'),
          ),
        ),
        throwsArgumentError,
      );
      expect(requests, isEmpty);
    },
  );

  test('read failure is not silently presented as an empty history', () async {
    failRead = true;
    await expectLater(
      repository.forContact(contactId),
      throwsA(isA<PostgrestException>()),
    );
  });

  test('unexpected foreign row is rejected rather than displayed', () async {
    await repository.create(meeting(firstId, 12));
    returnForeignOwner = true;
    await expectLater(repository.forContact(contactId), throwsFormatException);
  });

  test('signed out calls never send requests', () async {
    final signedOut = SupabaseClient(
      'https://test.supabase.co',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await expectLater(
      MeetingRepository(signedOut).forContact(contactId),
      throwsStateError,
    );
    await signedOut.dispose();
    expect(requests, isEmpty);
  });
}
