import 'dart:typed_data';
import 'package:doorka/data/draft_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'offline playback delivers only the requested range in memory',
    () async {
      final draft = DraftAudio(Uint8List.fromList([0, 1, 2, 3]));
      final part = await draft.request(1, 3);
      expect(part.contentType, 'audio/wav');
      expect(part.offset, 1);
      expect(part.sourceLength, 4);
      expect(part.contentLength, 2);
      expect(await part.stream.single, [1, 2]);
    },
  );
}
