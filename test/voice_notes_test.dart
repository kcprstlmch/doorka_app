import 'dart:async';
import 'dart:typed_data';

import 'package:doorka/data/voice_notes.dart';
import 'package:doorka/app_design.dart';
import 'package:doorka/features/dashboard/voice_notes.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wav/wav.dart';

class FakeVoiceStore implements VoiceNotesStore {
  @override
  String get agentId => 'agent';
  final notes = <VoiceNote>[];
  final pending = <VoiceNote>[];
  bool failUpload = false;
  int deletes = 0;
  @override
  Future<List<VoiceNote>> drafts() async => List.of(pending);
  @override
  Future<List<VoiceNote>> load() async =>
      sortVoiceNotes([...notes, ...pending]);
  @override
  Future<void> saveDraft(VoiceNote note, Uint8List bytes) async =>
      pending.add(note);
  @override
  Future<void> upload(VoiceNote note) async {
    if (failUpload) throw StateError('offline');
    pending.removeWhere((item) => item.id == note.id);
    notes.add(VoiceNote.fromMap({...note.toMap(), 'ready': true}));
  }

  @override
  Future<void> delete(VoiceNote note) async {
    deletes++;
    notes.removeWhere((item) => item.id == note.id);
    pending.removeWhere((item) => item.id == note.id);
  }

  @override
  Future<String> playbackUrl(VoiceNote note) async => 'file:///test.wav';
}

class FakeVoiceRecorder implements VoiceRecorder {
  final audio = StreamController<Uint8List>();
  int stops = 0;
  bool paused = false;
  bool permission = true;
  @override
  Future<bool> hasPermission() async => permission;
  @override
  Future<Stream<Uint8List>> start() async => audio.stream;
  @override
  Future<void> pause() async {
    paused = true;
  }

  @override
  Future<void> resume() async {
    paused = false;
  }

  @override
  Future<void> stop() async {
    stops++;
    await audio.close();
  }

  @override
  Future<void> dispose() async {
    await audio.close();
  }
}

void main() {
  testWidgets('contact audio auto saves at three seconds without stop or pause', (tester) async {
    final store = FakeVoiceStore();
    final recorder = FakeVoiceRecorder();
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: DashboardVoiceNotes(
        contactId: 'contact-one', store: store, recorderFactory: () => recorder,
      )),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dodaj głosówkę'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pauza'), findsNothing);
    expect(find.byTooltip('Zatrzymaj i zapisz'), findsNothing);
    recorder.audio.add(Uint8List(voiceSampleRate * 2 * 4));
    await tester.pumpAndSettle();
    expect(store.notes.single.durationMs, 3000);
    expect(recorder.stops, 1);
    expect(find.byIcon(DoorkaIcons.volume_up), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.play_arrow), findsNothing);
    expect(find.byTooltip('Dodaj głosówkę'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  VoiceNote note(String id, int day) => VoiceNote(
    id: id,
    agentId: 'agent',
    createdAt: DateTime(2026, 11, day, 18, 30),
    durationMs: 1000,
    waveform: [0.2, 0.5, 0.8],
    ready: true,
  );

  testWidgets('compact contact audio refreshes microphone after closing controls', (tester) async {
    final store = FakeVoiceStore();
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: DashboardVoiceNotes(
        compact: true, contactId: 'contact-one', store: store,
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.byIcon(DoorkaIcons.mic), findsOneWidget);
    await tester.tap(find.byTooltip('Dodaj głosówkę'));
    await tester.pumpAndSettle();
    store.notes.add(note('recorded', 14));
    Navigator.of(tester.element(find.byKey(const ValueKey('voice-notes-panel')))).pop();
    await tester.pumpAndSettle();
    expect(find.byIcon(DoorkaIcons.volume_up), findsOneWidget);
    expect(find.byIcon(DoorkaIcons.mic), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('PCM is capped to exactly 60 seconds of actual audio', () {
    final buffer = VoicePcmBuffer();
    buffer.add(Uint8List(voiceSampleRate * 2 * 61));
    expect(buffer.full, isTrue);
    expect(buffer.durationMs, 60000);
    buffer.add(Uint8List(3200));
    expect(buffer.durationMs, 60000);
    final wav = Wav.read(buffer.toWav());
    expect(wav.samplesPerSecond, voiceSampleRate);
    expect(wav.channels.single.length, voiceSampleRate * maxVoiceSeconds);
    expect(buffer.toWav().length, lessThan(1930000));
  });

  test('PCM handles odd chunk boundaries and preserves the signed samples', () {
    final buffer = VoicePcmBuffer();
    buffer.add(Uint8List.fromList([0xff]));
    buffer.add(Uint8List.fromList([0x7f, 0, 0x80]));
    final samples = Wav.read(buffer.toWav()).channels.single;
    expect(samples.first, closeTo(1, 0.001));
    expect(samples.last, -1);
  });

  test('newest recordings appear first without mutating source order', () {
    final source = [note('old', 1), note('new', 2)];
    expect(sortVoiceNotes(source).first.id, 'new');
    expect(source.first.id, 'old');
    expect(VoiceNote.fromMap(source.first.toMap()).durationMs, 1000);
  });

  Future<void> show(
    WidgetTester tester,
    FakeVoiceStore store,
    FakeVoiceRecorder recorder,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: DashboardVoiceNotes(
              store: store,
              recorderFactory: () => recorder,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'limit five hides adding row and deleting restores it',
    (tester) async {
      final store = FakeVoiceStore()
        ..notes.addAll(List.generate(5, (i) => note('note-$i', i + 1)));
      await show(tester, store, FakeVoiceRecorder());
      expect(find.byIcon(DoorkaIcons.mic), findsNothing);
      expect(find.text('Kliknij mikrofon, aby nagrać głosówkę'), findsNothing);
      expect(find.byKey(const ValueKey('voice-note-recording-row')), findsNothing);
      expect(find.text('05.11.2026\n18:30'), findsNothing);
      expect(find.text('1s'), findsNothing);
      expect(find.text('18:30'), findsNWidgets(5));
      expect(find.text('00:01'), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('voice-note-note-4'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('voice-note-note-0'))).dy,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Usuń głosówkę').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usuń'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Dodaj głosówkę'), findsOneWidget);
      expect(find.text('Kliknij mikrofon, aby nagrać głosówkę'), findsOneWidget);
    },
  );

  testWidgets('pause, resume and repeated STOP save one note', (tester) async {
    final store = FakeVoiceStore();
    final recorder = FakeVoiceRecorder();
    await show(tester, store, recorder);
    final placeholder = find.text('Kliknij mikrofon, aby nagrać głosówkę');
    expect(placeholder, findsOneWidget);
    expect(find.text('Głosówki'), findsNothing);
    final panel = tester.widget<Container>(
      find.byKey(const ValueKey('voice-notes-panel')),
    );
    expect((panel.foregroundDecoration! as BoxDecoration).border, isNotNull);
    expect(
      tester.getCenter(placeholder).dy,
      closeTo(tester.getCenter(find.byIcon(DoorkaIcons.mic)).dy, 1),
    );
    expect(tester.widget<Text>(placeholder).style!.fontSize, 12);
    expect(tester.widget<Text>(placeholder).style!.fontWeight, FontWeight.w300);
    await tester.tap(find.byTooltip('Dodaj głosówkę'));
    await tester.pumpAndSettle();
    expect(placeholder, findsNothing);
    recorder.audio.add(Uint8List(3200));
    await tester.pump();
    expect(find.byKey(const ValueKey('voice-recording-elapsed')), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    await tester.tap(find.byTooltip('Pauza'));
    await tester.pumpAndSettle();
    expect(recorder.paused, isTrue);
    expect(find.widgetWithIcon(IconButton, DoorkaIcons.mic), findsOneWidget);
    expect(find.widgetWithIcon(IconButton, DoorkaIcons.play_arrow), findsNothing);
    recorder.audio.add(Uint8List(3200));
    await tester.pump();
    await tester.tap(find.byTooltip('Wznów'));
    await tester.pumpAndSettle();
    expect(recorder.paused, isFalse);
    await tester.tap(find.byTooltip('Zatrzymaj i zapisz'));
    await tester.pumpAndSettle();
    expect(store.notes.single.durationMs, 100);
    expect(placeholder, findsOneWidget);
    expect(
      tester.getBottomLeft(find.byType(Dismissible)).dy,
      lessThanOrEqualTo(tester.getTopLeft(
        find.byKey(const ValueKey('voice-note-recording-row')),
      ).dy),
    );
    expect(recorder.stops, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS microphone aligns with delete below saved recordings', (tester) async {
    final store = FakeVoiceStore()..notes.add(note('layout', 1));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme().copyWith(platform: TargetPlatform.iOS),
      home: Scaffold(body: DashboardVoiceNotes(store: store)),
    ));
    await tester.pumpAndSettle();
    expect(
      tester.getTopRight(find.byIcon(DoorkaIcons.mic)).dx,
      tester.getTopRight(find.byIcon(DoorkaIcons.close).last).dx,
    );
    expect(
      tester.getCenter(find.byIcon(DoorkaIcons.mic)).dy,
      greaterThan(tester.getCenter(find.byIcon(DoorkaIcons.close).last).dy),
    );
    expect(find.text('Kliknij mikrofon, aby nagrać głosówkę'), findsOneWidget);
    expect(
      tester.getTopRight(find.text('18:30')).dx,
      lessThan(tester.getTopLeft(find.byIcon(DoorkaIcons.close).last).dx),
    );
    expect(find.byKey(const ValueKey('voice-note-time-divider-layout')), findsNothing);
    expect(find.byKey(const ValueKey('voice-note-recording-divider')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty voice panel matches the dashboard search field height', (
    tester,
  ) async {
    final store = FakeVoiceStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TextField(
                key: ValueKey('search-height-check'),
                decoration: InputDecoration(
                  hintText: 'Wyszukaj',
                  isDense: true,
                  prefixIcon: Icon(DoorkaIcons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                ),
              ),
              DashboardVoiceNotes(store: store),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const ValueKey('voice-notes-panel'))).height,
      tester.getSize(find.byKey(const ValueKey('search-height-check'))).height,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quick action starts recording after loading without another tap',
    (tester) async {
      final store = FakeVoiceStore();
      final recorder = FakeVoiceRecorder();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardVoiceNotes(
              store: store,
              recorderFactory: () => recorder,
              autoStart: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Zatrzymaj i zapisz'), findsOneWidget);
      expect(find.byTooltip('Dodaj głosówkę'), findsNothing);
      recorder.audio.add(Uint8List(3200));
      await tester.pump();
      await tester.tap(find.byTooltip('Zatrzymaj i zapisz'));
      await tester.pumpAndSettle();
      expect(store.notes.length, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('sixty seconds automatically stops and saves', (tester) async {
    final store = FakeVoiceStore();
    final recorder = FakeVoiceRecorder();
    await show(tester, store, recorder);
    await tester.tap(find.byTooltip('Dodaj głosówkę'));
    await tester.pumpAndSettle();
    recorder.audio.add(Uint8List(voiceSampleRate * 2 * 61));
    await tester.pumpAndSettle();
    expect(store.notes.single.durationMs, 60000);
    expect(recorder.stops, 1);
    expect(find.byTooltip('Zatrzymaj i zapisz'), findsNothing);
  });

  testWidgets('leaving app saves audio and upload failure retains a draft', (
    tester,
  ) async {
    final store = FakeVoiceStore()..failUpload = true;
    final recorder = FakeVoiceRecorder();
    await show(tester, store, recorder);
    await tester.tap(find.byTooltip('Dodaj głosówkę'));
    await tester.pumpAndSettle();
    recorder.audio.add(Uint8List(3200));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect(store.pending, hasLength(1));
    expect(recorder.stops, 1);
    store.failUpload = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(store.pending, isEmpty);
    expect(store.notes, hasLength(1));
  });

  testWidgets('deleting requires confirmation and removes the note', (
    tester,
  ) async {
    final store = FakeVoiceStore()..notes.add(note('delete', 1));
    await show(tester, store, FakeVoiceRecorder());
    await tester.tap(find.byTooltip('Usuń głosówkę'));
    await tester.pumpAndSettle();
    expect(find.text('Usunąć głosówkę?'), findsOneWidget);
    await tester.tap(find.text('Anuluj'));
    await tester.pumpAndSettle();
    expect(store.deletes, 0);
    await tester.drag(find.byKey(const ValueKey('voice-note-delete')), const Offset(-350, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usuń'));
    await tester.pumpAndSettle();
    expect(store.deletes, 1);
    expect(find.byType(Dismissible), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('permission denied does not start or save recording', (
    tester,
  ) async {
    final store = FakeVoiceStore();
    await show(tester, store, FakeVoiceRecorder()..permission = false);
    await tester.tap(find.byTooltip('Dodaj głosówkę'));
    await tester.pumpAndSettle();
    expect(store.notes, isEmpty);
    expect(find.textContaining('Zezwól na dostęp'), findsOneWidget);
    expect(find.byTooltip('Zatrzymaj i zapisz'), findsNothing);
  });
}
