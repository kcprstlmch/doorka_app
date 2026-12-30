import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'protected_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:synchronized/synchronized.dart';
import 'package:wav/wav.dart';

const maxVoiceNotes = 5;
const voiceSampleRate = 16000;
const maxVoiceSeconds = 60;

/// Bounds the actual PCM audio, not just the displayed recording timer.
class VoicePcmBuffer {
  VoicePcmBuffer({this.maxSeconds = maxVoiceSeconds});
  final int maxSeconds;
  final _bytes = BytesBuilder(copy: false);
  final waveform = <double>[];
  int? _lowByte;
  int _sampleCount = 0;
  int get length => _bytes.length;
  bool get full => length >= voiceSampleRate * 2 * maxSeconds;
  int get durationMs => (length ~/ 2) * 1000 ~/ voiceSampleRate;

  void add(Uint8List bytes) {
    final remaining = voiceSampleRate * 2 * maxSeconds - length;
    if (remaining <= 0) return;
    final chunk = Uint8List.sublistView(
      bytes,
      0,
      math.min(remaining, bytes.length),
    );
    _bytes.add(Uint8List.fromList(chunk));
    // Fixed 100 ms bins keep waveform positions aligned with seeking.
    for (final byte in chunk) {
      if (_lowByte == null) {
        _lowByte = byte;
        continue;
      }
      var sample = _lowByte! | (byte << 8);
      if (sample >= 32768) sample -= 65536;
      _lowByte = null;
      final bin = _sampleCount ~/ (voiceSampleRate ~/ 10);
      if (waveform.length <= bin) waveform.add(0.04);
      waveform[bin] = math.max(waveform[bin], math.sqrt(sample.abs() / 32768));
      _sampleCount++;
    }
  }

  Uint8List toWav() {
    final bytes = _bytes.toBytes();
    final data = ByteData.sublistView(bytes);
    final samples = Float64List(bytes.length ~/ 2);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = data.getInt16(i * 2, Endian.little) / 32768;
    }
    return Wav([samples], voiceSampleRate).write();
  }
}

class VoiceNote {
  const VoiceNote({
    required this.id,
    required this.agentId,
    required this.createdAt,
    required this.durationMs,
    required this.waveform,
    this.ready = false,
  });
  final String id;
  final String agentId;
  final DateTime createdAt;
  final int durationMs;
  final List<double> waveform;
  final bool ready;
  String get objectPath => '$agentId/$id.wav';

  factory VoiceNote.fromMap(Map<String, dynamic> data) => VoiceNote(
    id: data['id'] as String,
    agentId: data['agent_id'] as String,
    createdAt: DateTime.parse(data['created_at'] as String),
    durationMs: (data['duration_ms'] as num).toInt(),
    waveform: (data['waveform'] as List)
        .map((value) => (value as num).toDouble().clamp(0.04, 1.0))
        .toList(),
    ready: data['ready'] == true,
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'agent_id': agentId,
    'object_path': objectPath,
    'created_at': createdAt.toUtc().toIso8601String(),
    'duration_ms': durationMs,
    'waveform': waveform,
    'ready': ready,
  };
}

List<VoiceNote> sortVoiceNotes(Iterable<VoiceNote> notes) {
  final result = notes.toList()
    ..sort((a, b) {
      final date = b.createdAt.compareTo(a.createdAt);
      return date == 0 ? b.id.compareTo(a.id) : date;
    });
  return result;
}

abstract interface class VoiceNotesStore {
  String get agentId;
  Future<List<VoiceNote>> load();
  Future<List<VoiceNote>> drafts();
  Future<void> saveDraft(VoiceNote note, Uint8List bytes);
  Future<void> upload(VoiceNote note);
  Future<void> delete(VoiceNote note);
  Future<String> playbackUrl(VoiceNote note);
}

class SupabaseVoiceNotesStore implements VoiceNotesStore {
  SupabaseVoiceNotesStore(
    this.client,
    this.agentId, {
    this.contactId,
    Future<Directory> Function()? directoryProvider,
  }) : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;
  final SupabaseClient client;
  @override
  final String agentId;
  final String? contactId;
  final Future<Directory> Function() _directoryProvider;
  static final _draftLocks = <String, Lock>{};
  Lock get _draftLock => _draftLocks.putIfAbsent(_draftKey, Lock.new);
  String get _draftKey => 'doorka.voice_notes.drafts.$agentId${contactId == null ? '' : '.$contactId'}';
  void _checkUser() {
    if (client.auth.currentUser?.id != agentId) {
      throw StateError('Zaloguj się ponownie.');
    }
  }

  Future<File> _file(VoiceNote note) async {
    if (note.agentId != agentId ||
        !RegExp(r'^[a-f0-9-]{36}$').hasMatch(note.id)) {
      throw StateError('Nieprawidłowe nagranie.');
    }
    final root = await _directoryProvider();
    final directory = Directory('${root.path}/voice-notes/$agentId');
    await directory.create(recursive: true);
    final plain = File('${directory.path}/${note.id}.wav');
    final sealed = File('${plain.path}.enc');
    if (await plain.exists()) {
      if (!await sealed.exists()) {
        await _saveAudio(note, sealed, await plain.readAsBytes());
      }
      final bytes = await _readAudio(note, sealed);
      if (base64Encode(bytes) != base64Encode(await plain.readAsBytes())) {
        throw StateError('Nie potwierdzono zapisu nagrania.');
      }
      await plain.delete();
    }
    return sealed;
  }

  Future<void> _saveAudio(VoiceNote note, File file, Uint8List bytes) async {
    final encrypted = await ProtectedLocal.seal('voice/${note.objectPath}', bytes);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(encrypted,flush:true);
    await tmp.rename(file.path);
  }

  Future<Uint8List> _readAudio(VoiceNote note, File file) async {
    return ProtectedLocal.open('voice/${note.objectPath}',await file.readAsBytes());
  }

  Future<Uint8List?> draftAudio(VoiceNote note) async {
    _checkUser();
    final file = await _file(note);
    if (!await file.exists()) return null;
    return _readAudio(note, file);
  }

  @override
  Future<List<VoiceNote>> drafts() async {
    final result = <VoiceNote>[];
    for (final raw in await ProtectedLocal.list(_draftKey)) {
      late final VoiceNote note;
      try {
        note = VoiceNote.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw)),
        );
      } catch (_) {
        continue;
      }
      // A file or device-key error must never silently discard pending audio.
      if (note.agentId == agentId && await (await _file(note)).exists()) {
        result.add(note);
      }
    }
    return sortVoiceNotes(result);
  }

  @override
  Future<void> saveDraft(VoiceNote note, Uint8List bytes) =>
      _draftLock.synchronized(() async {
        if (note.durationMs <= 0 || note.durationMs > (contactId == null ? maxVoiceSeconds : 3) * 1000) {
          throw StateError('Nieprawidłowa długość nagrania.');
        }
        final pending = await drafts();
        await _saveAudio(note, await _file(note), bytes);
        await ProtectedLocal.write(_draftKey, jsonEncode([
          jsonEncode(note.toMap()),
          ...pending
              .where((item) => item.id != note.id)
              .map((item) => jsonEncode(item.toMap())),
        ]));
      });

  @override
  Future<List<VoiceNote>> load() async {
    _checkUser();
    var query = client
        .from('dashboard_voice_notes')
        .select()
        .eq('agent_id', agentId);
    query = contactId == null ? query.isFilter('contact_id', null)
        : query.eq('contact_id', contactId!);
    List<Map<String, dynamic>> data;
    try {
      data = await query.order('created_at', ascending: false);
    } on PostgrestException catch (error) {
      if (contactId != null || error.code != '42703') rethrow;
      data = await client.from('dashboard_voice_notes').select()
          .eq('agent_id', agentId).order('created_at', ascending: false);
    }
    final notes = {
      for (final item in data) item['id'] as String: VoiceNote.fromMap(item),
    };
    for (final local in await drafts()) {
      if (notes[local.id]?.ready != true) notes[local.id] = local;
    }
    return sortVoiceNotes(notes.values);
  }

  @override
  Future<void> upload(VoiceNote note) async {
    _checkUser();
    final existing = await client
        .from('dashboard_voice_notes')
        .select('ready')
        .eq('id', note.id)
        .eq('agent_id', agentId)
        .maybeSingle();
    if (existing?['ready'] == true) {
      await _removeDraft(note);
      return;
    }
    await client
        .from('dashboard_voice_notes')
        .upsert({...note.toMap(), if (contactId != null) 'contact_id': contactId}, onConflict: 'id');
    await client.storage
        .from('dashboard-voice-notes')
        .uploadBinary(
          note.objectPath,
          await _readAudio(note,await _file(note)),
          fileOptions: const FileOptions(
            contentType: 'audio/wav',
            upsert: true,
          ),
        );
    await client
        .from('dashboard_voice_notes')
        .update({'ready': true})
        .eq('id', note.id)
        .eq('agent_id', agentId);
    await _removeDraft(note);
  }

  Future<void> _removeDraft(VoiceNote note) =>
      _draftLock.synchronized(() async {
        final remaining = (await drafts()).where((item) => item.id != note.id);
        await ProtectedLocal.write(_draftKey,
          jsonEncode(remaining.map((item) => jsonEncode(item.toMap())).toList()),
        );
        final file = await _file(note);
        if (await file.exists()) await file.delete();
      });

  @override
  Future<void> delete(VoiceNote note) async {
    _checkUser();
    await client.storage.from('dashboard-voice-notes').remove([
      note.objectPath,
    ]);
    await client
        .from('dashboard_voice_notes')
        .delete()
        .eq('id', note.id)
        .eq('agent_id', agentId);
    await _removeDraft(note);
  }

  @override
  Future<String> playbackUrl(VoiceNote note) async {
    _checkUser();
    return client.storage
        .from('dashboard-voice-notes')
        .createSignedUrl(note.objectPath, 300);
  }
}
