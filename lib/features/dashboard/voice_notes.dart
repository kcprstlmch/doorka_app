import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../app_design.dart';
import '../../data/voice_notes.dart';
import '../../data/draft_audio.dart';

abstract interface class VoiceRecorder {
  Future<bool> hasPermission();
  Future<Stream<Uint8List>> start();
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> dispose();
}

class DeviceVoiceRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();
  @override
  Future<bool> hasPermission() => _recorder.hasPermission();
  @override
  Future<Stream<Uint8List>> start() => _recorder.startStream(
    const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: voiceSampleRate,
      numChannels: 1,
      streamBufferSize: 3200,
    ),
  );
  @override
  Future<void> pause() => _recorder.pause();
  @override
  Future<void> resume() => _recorder.resume();
  @override
  Future<void> stop() async {
    await _recorder.stop();
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}

class DashboardVoiceNotes extends StatefulWidget {
  const DashboardVoiceNotes({
    super.key,
    this.store,
    this.recorderFactory,
    this.autoStart = false,
    this.contactId,
    this.compact = false,
    this.contactDetail = false,
  });
  final bool compact;
  final bool contactDetail;
  final bool autoStart;
  final String? contactId;
  int get maxSeconds => contactId == null ? maxVoiceSeconds : 3;
  int get noteLimit => contactId == null ? maxVoiceNotes : 1;
  final VoiceNotesStore? store;
  final VoiceRecorder Function()? recorderFactory;
  @override
  State<DashboardVoiceNotes> createState() => _DashboardVoiceNotesState();
}

class _DashboardVoiceNotesState extends State<DashboardVoiceNotes>
    with WidgetsBindingObserver {
  late final VoiceNotesStore _store;
  VoiceRecorder? _recorder;
  AudioPlayer? _player;
  StreamSubscription<Uint8List>? _audio;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<PlayerState>? _playerSubscription;
  VoicePcmBuffer _buffer = VoicePcmBuffer();
  List<VoiceNote> _notes = [];
  String? _playingId;
  String? _error;
  DateTime? _createdAt;
  Duration _position = Duration.zero;
  bool _recording = false;
  bool _paused = false;
  bool _busy = false;
  bool _loaded = false;
  bool _autoStarted = false;
  bool _background = false;
  Future<void>? _starting;
  Future<void>? _stopping;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store =
        widget.store ??
        SupabaseVoiceNotesStore(
          Supabase.instance.client,
          Supabase.instance.client.auth.currentUser?.id ?? '',
          contactId: widget.contactId,
        );
    unawaited(_load());
  }

  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  Future<void> _load() async {
    try {
      final drafts = await _store.drafts();
      _update(() => _notes = drafts);
      for (final note in drafts) {
        try {
          await _store.upload(note);
        } catch (_) {
          /* Keep the durable draft for retry. */
        }
      }
      final notes = await _store.load();
      _update(() {
        _notes = sortVoiceNotes(notes);
        _loaded = true;
        _error = notes.any((note) => !note.ready)
            ? 'Nagranie czeka na wysłanie. Spróbuj ponownie.'
            : null;
      });
      if (mounted && widget.autoStart && !_autoStarted) {
        _autoStarted = true;
        unawaited(_start());
      }
    } catch (_) {
      _update(() {
        if (widget.contactId != null) {
          // Keep contact recording available if remote loading is unavailable.
          _loaded = true;
          _error = null;
        } else {
          _loaded = false;
          _error = 'Nie udało się wczytać głosówek.';
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _background =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (_background) {
      unawaited(_finishAfterStart());
      unawaited(_player?.pause());
    } else if (state == AppLifecycleState.resumed && !_recording && !_busy) {
      unawaited(_load());
    }
  }

  Future<void> _finishAfterStart() async {
    await _starting;
    await _stop();
  }

  Future<void> _start() =>
      _starting ??= _performStart().whenComplete(() => _starting = null);

  Future<void> _performStart() async {
    if (_busy || _recording || !_loaded || _notes.length >= widget.noteLimit) {
      return;
    }
    _update(() {
      _busy = true;
      _error = null;
    });
    try {
      await _player?.pause();
      final recorder = _recorder ??=
          widget.recorderFactory?.call() ?? DeviceVoiceRecorder();
      if (!await recorder.hasPermission()) {
        _update(
          () =>
              _error = 'Zezwól na dostęp do mikrofonu w ustawieniach telefonu.',
        );
        return;
      }
      if (!mounted || _background) return;
      _buffer = VoicePcmBuffer(maxSeconds: widget.maxSeconds);
      final stream = await recorder.start();
      _createdAt = DateTime.now().toUtc();
      _recording = true;
      _paused = false;
      _audio = stream.listen(
        (bytes) {
          if (!_recording || _paused) return;
          _buffer.add(bytes);
          _update(() {});
          if (_buffer.full) unawaited(_stop());
        },
        onError: (Object error) {
          _update(() => _error = 'Nagrywanie zostało przerwane.');
          unawaited(_stop());
        },
        onDone: () {
          if (_recording) unawaited(_stop());
        },
      );
      _update(() {});
      if (_background || !mounted) unawaited(_stop());
    } catch (_) {
      _update(() => _error = 'Nie udało się uruchomić mikrofonu.');
    } finally {
      _update(() => _busy = false);
    }
  }

  Future<void> _pauseOrResume() async {
    if (_busy || !_recording) return;
    _update(() => _busy = true);
    try {
      if (_paused) {
        await _recorder!.resume();
      } else {
        await _recorder!.pause();
      }
      _update(() => _paused = !_paused);
    } catch (_) {
      _update(() => _error = 'Nie udało się zmienić nagrywania.');
    } finally {
      _update(() => _busy = false);
    }
  }

  Future<void> _stop() =>
      _stopping ??= _performStop().whenComplete(() => _stopping = null);

  Future<void> _performStop() async {
    if (!_recording) return;
    _recording = false;
    _update(() {
      _busy = true;
      _paused = false;
    });
    try {
      await _recorder?.stop();
      // Capture has stopped; stream cleanup must not delay durable saving.
      unawaited(_audio?.cancel().catchError((Object _) {}));
      _audio = null;
      if (_buffer.durationMs < 1) return;
      final userId = _store.agentId;
      if (userId.isEmpty) throw StateError('Brak użytkownika.');
      final note = VoiceNote(
        id: const Uuid().v4(),
        agentId: userId,
        createdAt: _createdAt ?? DateTime.now().toUtc(),
        durationMs: _buffer.durationMs,
        waveform: List.of(_buffer.waveform),
      );
      await _store.saveDraft(note, _buffer.toWav());
      _update(() => _notes = sortVoiceNotes([note, ..._notes]));
      try {
        await _store.upload(note);
        final notes = await _store.load();
        _update(() {
          _notes = sortVoiceNotes(notes);
          _error = null;
        });
      } catch (_) {
        _update(() => _error = 'Nagranie czeka na wysłanie. Spróbuj ponownie.');
      }
    } catch (_) {
      _update(() => _error = 'Nie udało się zapisać nagrania.');
    } finally {
      _update(() => _busy = false);
    }
  }

  Future<void> _play(VoiceNote note) async {
    if (_recording || _busy) return;
    _update(() => _busy = true);
    try {
      final player = _player ??= AudioPlayer();
      _positionSubscription ??= player.positionStream.listen(
        (position) => _update(() => _position = position),
      );
      _playerSubscription ??= player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          unawaited(player.pause());
          unawaited(player.seek(Duration.zero));
        }
        _update(() {});
      });
      if (_playingId == note.id && player.playing) {
        await player.pause();
        return;
      }
      if (_playingId != note.id) {
        await player.pause();
        final store = _store;
        final local = store is SupabaseVoiceNotesStore ? await store.draftAudio(note) : null;
        if (local != null) {
          await player.setAudioSource(DraftAudio(local));
        } else {
          await player.setUrl(await store.playbackUrl(note));
        }
        _update(() {
          _playingId = note.id;
          _position = Duration.zero;
        });
      }
      unawaited(
        player.play().catchError((Object _) {
          _update(() => _error = 'Nie udało się odtworzyć nagrania.');
        }),
      );
    } catch (_) {
      _update(() => _error = 'Nie udało się odtworzyć nagrania.');
    } finally {
      _update(() => _busy = false);
    }
  }

  Future<bool> _delete(VoiceNote note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć głosówkę?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: context.appColors.danger,
            ),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;
    try {
      if (_playingId == note.id) {
        await _player?.stop();
        _playingId = null;
      }
      await _store.delete(note);
      return true;
    } catch (_) {
      _update(() => _error = 'Nie udało się usunąć nagrania.');
      return false;
    }
  }

  String _recordedTime(VoiceNote note) {
    final local = note.createdAt.toLocal();
    return [
      local.hour,
      local.minute,
    ].map((value) => value.toString().padLeft(2, '0')).join(':');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_release());
    super.dispose();
  }

  Future<void> _release() async {
    await _finishAfterStart();
    await _audio?.cancel();
    await _positionSubscription?.cancel();
    await _playerSubscription?.cancel();
    await _recorder?.dispose();
    await _player?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      final hasRecording = _notes.isNotEmpty;
      return IconButton(
        tooltip: hasRecording ? 'Głosówka kontaktu' : 'Dodaj głosówkę',
        icon: Icon(
          hasRecording ? DoorkaIcons.volume_up : DoorkaIcons.mic,
          size: appIconSize,
          color: context.appColors.textSecondary,
        ),
        onPressed: () async {
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (context) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DashboardVoiceNotes(
                  contactId: widget.contactId,
                  store: _store,
                  recorderFactory: widget.recorderFactory,
                ),
              ),
            ),
          );
          if (mounted) await _load();
        },
      );
    }
    if (widget.contactDetail) {
      return _buildContactDetailVoiceNote(context);
    }
    final compactControls = Theme.of(context).platform == TargetPlatform.iOS;
    final recordedTimeStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w400,
      color: context.appColors.textPrimary,
    );
    final timeMeasure = TextPainter(
      text: TextSpan(text: '00:00', style: recordedTimeStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final recordedTimeWidth = timeMeasure.width;
    timeMeasure.dispose();
    final compactControlStyle = compactControls
        ? IconButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(appIconSize, appIconSize),
            maximumSize: const Size(appIconSize, appIconSize),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          )
        : null;
    return Container(
      key: const ValueKey('voice-notes-panel'),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      foregroundDecoration: DashboardFlatSection.of(context)
          ? null
          : BoxDecoration(
              border: Border.all(color: context.appColors.border),
              borderRadius: BorderRadius.circular(6),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((_busy && !_recording) || (!_loaded && _error == null))
            const LinearProgressIndicator(),
          if (_error != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: context.appColors.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ponów',
                  onPressed: _busy || _recording ? null : _load,
                  icon: const Icon(DoorkaIcons.refresh),
                ),
              ],
            ),
          for (final note in _notes)
            Dismissible(
              key: ValueKey('voice-note-${note.id}'),
              direction: _recording || _busy
                  ? DismissDirection.none
                  : DismissDirection.endToStart,
              confirmDismiss: (_) => _delete(note),
              onDismissed: (_) => _update(
                () => _notes.removeWhere((item) => item.id == note.id),
              ),
              background: ColoredBox(
                color: context.appColors.danger,
                child: const Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Icon(DoorkaIcons.close, color: Colors.white),
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip:
                        _playingId == note.id && (_player?.playing ?? false)
                        ? 'Pauza'
                        : 'Odtwórz',
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.zero,
                    style: compactControlStyle,
                    onPressed: _recording || _busy ? null : () => _play(note),
                    icon: Transform.translate(
                      offset: Offset(
                        widget.contactId != null ||
                                (_playingId == note.id &&
                                    (_player?.playing ?? false))
                            ? 0
                            : -8,
                        0,
                      ),
                      child: Icon(
                        _playingId == note.id && (_player?.playing ?? false)
                            ? DoorkaIcons.pause
                            : widget.contactId == null
                            ? DoorkaIcons.play_arrow
                            : DoorkaIcons.volume_up,
                      ),
                    ),
                  ),
                  if (compactControls) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      label: 'Przewiń nagranie',
                      slider: true,
                      child: LayoutBuilder(
                        builder: (context, constraints) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: _playingId == note.id
                              ? (details) => _player?.seek(
                                  Duration(
                                    milliseconds:
                                        (note.durationMs *
                                                (details.localPosition.dx /
                                                        constraints.maxWidth)
                                                    .clamp(0, 1))
                                            .round(),
                                  ),
                                )
                              : null,
                          onHorizontalDragUpdate: _playingId == note.id
                              ? (details) => _player?.seek(
                                  Duration(
                                    milliseconds:
                                        (note.durationMs *
                                                (details.localPosition.dx /
                                                        constraints.maxWidth)
                                                    .clamp(0, 1))
                                            .round(),
                                  ),
                                )
                              : null,
                          child: SizedBox(
                            height: 56,
                            child: CustomPaint(
                              painter: VoiceWavePainter(
                                note.waveform,
                                context.appColors.brand,
                                progress: _playingId == note.id
                                    ? (_position.inMilliseconds /
                                              note.durationMs)
                                          .clamp(0, 1)
                                    : 0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!note.ready) ...[
                    Icon(
                      DoorkaIcons.cloud_upload,
                      size: 14,
                      color: context.appColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                  ],
                  SizedBox(
                    width: recordedTimeWidth,
                    child: Text(
                      _recordedTime(note),
                      maxLines: 1,
                      style: recordedTimeStyle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Usuń głosówkę',
                    style: compactControlStyle,
                    onPressed: _recording || _busy
                        ? null
                        : () async {
                            if (await _delete(note)) {
                              _update(
                                () => _notes.removeWhere(
                                  (item) => item.id == note.id,
                                ),
                              );
                            }
                          },
                    icon: const Icon(DoorkaIcons.close, size: appIconSize),
                  ),
                ],
              ),
            ),
          if (_notes.isNotEmpty &&
              (_recording || _notes.length < widget.noteLimit))
            Divider(
              key: const ValueKey('voice-note-recording-divider'),
              height: 1,
              thickness: 1,
              color: context.appColors.borderStrong,
            ),
          if (_recording || _notes.length < widget.noteLimit)
            SizedBox(
              key: const ValueKey('voice-note-recording-row'),
              height: _recording ? 60 : 48,
              child: Row(
                children: [
                  if (_recording) ...[
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${(_buffer.durationMs ~/ 60000).toString().padLeft(2, '0')}:${((_buffer.durationMs ~/ 1000) % 60).toString().padLeft(2, '0')}',
                        key: const ValueKey('voice-recording-elapsed'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: context.appColors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: _recording
                        ? SizedBox(
                            height: 56,
                            child: CustomPaint(
                              painter: VoiceWavePainter(
                                _buffer.waveform,
                                context.appColors.brand,
                              ),
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Kliknij mikrofon, aby nagrać głosówkę',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w300,
                                color: context.appColors.textSecondary,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  if (_recording && widget.contactId == null) ...[
                    IconButton(
                      tooltip: _paused ? 'Wznów' : 'Pauza',
                      style: compactControlStyle,
                      onPressed: _busy ? null : _pauseOrResume,
                      iconSize: appIconSize,
                      icon: Icon(
                        _paused ? DoorkaIcons.mic : DoorkaIcons.pause,
                        size: _paused ? 22 : appIconSize,
                        color: _paused ? context.appColors.textSecondary : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Zatrzymaj i zapisz',
                      style: compactControlStyle,
                      onPressed: _stop,
                      iconSize: appIconSize,
                      icon: Icon(DoorkaIcons.check, color: context.appColors.brand),
                    ),
                  ] else if (!_recording)
                    IconButton(
                      tooltip: _notes.length >= widget.noteLimit
                          ? 'Limit ${widget.noteLimit} głosówek'
                          : 'Dodaj głosówkę',
                      style: compactControlStyle,
                      alignment: compactControls
                          ? Alignment.centerRight
                          : Alignment.center,
                      onPressed:
                          _loaded && !_busy && _notes.length < widget.noteLimit
                          ? _start
                          : null,
                      icon: Icon(
                        DoorkaIcons.mic,
                        size: 22,
                        color: context.appColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContactDetailVoiceNote(BuildContext context) {
    final note = _notes.isEmpty ? null : _notes.first;
    final playing =
        note != null && _playingId == note.id && (_player?.playing ?? false);
    return SizedBox(
      key: const ValueKey('contact-voice-note-row'),
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: note == null
                ? Text(
                    _recording ? 'Nagrywanie…' : 'Notatka głosowa',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: context.appColors.textPrimary,
                    ),
                  )
                : SizedBox(
                    height: 32,
                    child: CustomPaint(
                      painter: VoiceWavePainter(
                        note.waveform,
                        context.appColors.brand,
                        progress: _playingId == note.id && note.durationMs > 0
                            ? (_position.inMilliseconds / note.durationMs)
                                  .clamp(0, 1)
                            : 0,
                      ),
                    ),
                  ),
          ),
          if (note == null)
            IconButton(
              tooltip: _recording ? 'Nagrywanie głosówki' : 'Nagraj głosówkę',
              visualDensity: VisualDensity.compact,
              onPressed: _recording || _busy || !_loaded ? null : _start,
              icon: Icon(
                DoorkaIcons.mic,
                size: appIconSize,
                color: context.appColors.textSecondary,
              ),
            )
          else ...[
            IconButton(
              tooltip: playing ? 'Pauza' : 'Odtwórz głosówkę',
              visualDensity: VisualDensity.compact,
              onPressed: _recording || _busy ? null : () => _play(note),
              icon: Icon(
                playing ? DoorkaIcons.pause : DoorkaIcons.play_arrow,
                size: appIconSize,
                color: context.appColors.textSecondary,
              ),
            ),
            IconButton(
              tooltip: 'Usuń głosówkę',
              visualDensity: VisualDensity.compact,
              onPressed: _recording || _busy
                  ? null
                  : () async {
                      if (await _delete(note)) {
                        _update(
                          () =>
                              _notes.removeWhere((item) => item.id == note.id),
                        );
                      }
                    },
              icon: Icon(
                DoorkaIcons.close,
                size: appIconSize,
                color: context.appColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class VoiceWavePainter extends CustomPainter {
  const VoiceWavePainter(this.samples, this.color, {this.progress = 0});
  final List<double> samples;
  final Color color;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max(1, (size.width / 5).floor());
    final paint = Paint()
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final index = samples.isEmpty ? 0 : (i * samples.length / count).floor();
      final amplitude = samples.isEmpty
          ? 0.04
          : samples[index.clamp(0, samples.length - 1)];
      final emphasized = (math.pow(amplitude.clamp(0.0, 1.0), 2) * 1.5)
          .clamp(0.0, 1.0)
          .toDouble();
      final height = math.max(3.0, emphasized * (size.height - 4));
      paint.color = color.withValues(
        alpha: progress > 0 && i / count > progress ? 0.30 : 1,
      );
      final x = (i + 0.5) * size.width / count;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(VoiceWavePainter oldDelegate) => true;
}
