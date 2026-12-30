// just_audio marks its in-memory streaming interface experimental.
// Keep that dependency here so decrypted audio never needs an unprotected file.
// ignore_for_file: experimental_member_use
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart';

class DraftAudio extends StreamAudioSource {
  DraftAudio(this.bytes);
  final Uint8List bytes;
  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final from = start ?? 0;
    final to = math.min(end ?? bytes.length, bytes.length);
    return StreamAudioResponse(
      sourceLength: bytes.length,
      contentLength: to - from,
      offset: from,
      stream: Stream.value(bytes.sublist(from, to)),
      contentType: 'audio/wav',
    );
  }
}
