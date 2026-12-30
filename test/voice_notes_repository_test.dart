import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:doorka/data/voice_notes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rows = <String, Map<String, dynamic>>{};
  var failUpload = false;
  var missingContactColumn = false;
  late Directory root;
  late SupabaseVoiceNotesStore store;
  const id = '11111111-1111-4111-8111-111111111111';
  final note = VoiceNote(
    id: id,
    agentId: 'agent',
    createdAt: DateTime.utc(2026, 11, 11),
    durationMs: 100,
    waveform: [0.2, 0.4],
  );

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        if (missingContactColumn && request.url.queryParameters.containsKey('contact_id')) {
          return http.Response(jsonEncode({'code': '42703', 'message': 'column contact_id does not exist'}),
            400, request: request, headers: {'content-type': 'application/json'});
        }
        Object body = [];
        var status = 200;
        if (request.url.path.endsWith('/dashboard_voice_notes')) {
          if (request.method == 'POST') {
            final row = Map<String, dynamic>.from(jsonDecode(request.body));
            rows[row['id'] as String] = row;
          } else if (request.method == 'PATCH') {
            rows[id] = {
              ...rows[id]!,
              ...Map<String, dynamic>.from(jsonDecode(request.body)),
            };
          } else if (request.method == 'DELETE') {
            rows.remove(id);
          } else if (request.url.queryParameters['select'] == 'ready') {
            body = rows.containsKey(id)
                ? [
                    {'ready': rows[id]!['ready']},
                  ]
                : [];
          } else {
            body = rows.values.toList();
          }
        } else if (request.method == 'POST' &&
            request.url.path.contains(
              '/storage/v1/object/dashboard-voice-notes/',
            )) {
          if (failUpload) {
            status = 503;
            body = {'message': 'offline', 'statusCode': '503'};
          } else {
            body = {'Key': note.objectPath};
          }
        }
        return http.Response(
          jsonEncode(body),
          status,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'refresh_token': 'test-refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'agent',
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());
  setUp(() async {
    rows.clear();
    failUpload = false;
    missingContactColumn = false;
    SharedPreferences.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('doorka-voice-test-');
    store = SupabaseVoiceNotesStore(
      Supabase.instance.client,
      'agent',
      directoryProvider: () async => root,
    );
  });
  tearDown(() async {
    await root.delete(recursive: true);
  });

  test('dashboard keeps working before contact audio migration', () async {
    rows[id] = {...note.toMap(), 'ready': true};
    missingContactColumn = true;
    expect((await store.load()).single.id, id);
  });

  test('contact drafts are isolated and capped at three seconds', () async {
    final linked = SupabaseVoiceNotesStore(Supabase.instance.client, 'agent',
      contactId: 'contact-a', directoryProvider: () async => root);
    final other = SupabaseVoiceNotesStore(Supabase.instance.client, 'agent',
      contactId: 'contact-b', directoryProvider: () async => root);
    final short = VoiceNote.fromMap({...note.toMap(), 'duration_ms': 3000});
    await linked.saveDraft(short, Uint8List.fromList([1, 2]));
    expect((await linked.drafts()).single.durationMs, 3000);
    expect(await store.drafts(), isEmpty);
    expect(await other.drafts(), isEmpty);
    final tooLong = VoiceNote.fromMap({...note.toMap(), 'duration_ms': 3001});
    await expectLater(linked.saveDraft(tooLong, Uint8List.fromList([1, 2])), throwsStateError);
  });

  test('draft accepts one minute and rejects longer recordings', () async {
    final minute = VoiceNote.fromMap({...note.toMap(), 'duration_ms': 60000});
    await store.saveDraft(minute, Uint8List.fromList([1, 2]));
    expect((await store.drafts()).single.durationMs, 60000);
    final tooLong = VoiceNote.fromMap({...note.toMap(), 'duration_ms': 60001});
    await expectLater(
      store.saveDraft(tooLong, Uint8List.fromList([1, 2])),
      throwsStateError,
    );
  });

  test(
    'draft survives repository recreation and is isolated by account',
    () async {
      await store.saveDraft(note, Uint8List.fromList([1, 2, 3]));
      final reopened = SupabaseVoiceNotesStore(
        Supabase.instance.client,
        'agent',
        directoryProvider: () async => root,
      );
      expect((await reopened.drafts()).single.id, id);
      final other = SupabaseVoiceNotesStore(
        Supabase.instance.client,
        'other',
        directoryProvider: () async => root,
      );
      expect(await other.drafts(), isEmpty);
      await expectLater(other.load(), throwsStateError);
    },
  );

  test(
    'failed upload keeps the file, retry publishes it and clears only its draft',
    () async {
      await store.saveDraft(note, Uint8List.fromList([1, 2, 3]));
      final file = File('${root.path}/voice-notes/agent/$id.wav.enc');
      expect(await file.readAsBytes(), isNot([1, 2, 3]));
      expect(await store.draftAudio(note), [1, 2, 3]);
      failUpload = true;
      await expectLater(store.upload(note), throwsA(anything));
      expect(await file.exists(), isTrue);
      expect(await store.drafts(), hasLength(1));
      failUpload = false;
      await store.upload(note);
      expect(await file.exists(), isFalse);
      expect(await store.drafts(), isEmpty);
      expect((await store.load()).single.ready, isTrue);
      await store.delete(note);
      expect(rows, isEmpty);
    },
  );

  test(
    'concurrent local saves do not overwrite another pending note',
    () async {
      final second = VoiceNote(
        id: '22222222-2222-4222-8222-222222222222',
        agentId: 'agent',
        createdAt: DateTime.utc(2026, 11, 12),
        durationMs: 100,
        waveform: [0.3],
      );
      await Future.wait([
        store.saveDraft(note, Uint8List.fromList([1])),
        store.saveDraft(second, Uint8List.fromList([2])),
      ]);
      expect((await store.drafts()).map((item) => item.id), [
        second.id,
        note.id,
      ]);
    },
  );
}
