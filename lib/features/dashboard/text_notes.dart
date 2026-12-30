import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:doorka/data/protected_local.dart';
import 'dart:convert';

import '../../app_design.dart';

class DashboardTextNotes extends StatefulWidget {
  const DashboardTextNotes({super.key, required this.agentId});

  final String agentId;

  @override
  State<DashboardTextNotes> createState() => _DashboardTextNotesState();
}

class _DashboardTextNotesState extends State<DashboardTextNotes> {
  List<String> _notes = List.filled(4, '');
  bool _loaded = false;
  String get _key => 'dashboard_text_notes_v1_${widget.agentId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DashboardTextNotes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agentId != widget.agentId) {
      _notes = List.filled(4, '');
      _loaded = false;
      _load();
    }
  }

  Future<void> _load() async {
    final key = _key;
    List<String> saved;
    try {
      saved = await ProtectedLocal.list(key);
    } catch (_) {
      if (mounted && key == _key) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Nie udało się odczytać notatek.')),
        );
      }
      return;
    }
    if (!mounted || key != _key) return;
    setState(() {
      _notes = List.generate(4, (i) => i < saved.length ? saved[i] : '');
      _loaded = widget.agentId.isNotEmpty;
    });
  }

  Future<void> _edit(int index) async {
    final key = _key;
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TextNoteEditor(
        initialText: _notes[index],
        onSave: (text) async {
          if (key != _key) throw StateError('Zmieniono konto.');
          final next = List<String>.of(_notes)..[index] = text.trim();
          await ProtectedLocal.write(key, jsonEncode(next));
        },
      ),
    );
    if (!mounted || key != _key || result == null) return;
    setState(() => _notes[index] = result.trim());
  }

  @override
  Widget build(BuildContext context) => Material(
    color: context.appColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: DashboardFlatSection.of(context) ? BorderSide.none : BorderSide(color: context.appColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: const ValueKey('dashboard-text-note-0'),
      onTap: _loaded ? () => _edit(0) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kliknij sekcję, aby napisać notatkę',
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
              Icon(
                DoorkaIcons.sticky_note_2_outlined,
                size: 22,
                color: context.appColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TextNoteEditor extends StatefulWidget {
  const _TextNoteEditor({required this.initialText, required this.onSave});
  final String initialText;
  final Future<void> Function(String) onSave;

  @override
  State<_TextNoteEditor> createState() => _TextNoteEditorState();
}

class _TextNoteEditorState extends State<_TextNoteEditor> {
  late final _controller = TextEditingController(text: widget.initialText);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_controller.text);
      if (mounted) Navigator.pop(context, _controller.text);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Nie udało się zapisać notatki. Spróbuj ponownie.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      contentPadding: const EdgeInsets.all(12),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: _controller,
          autofocus: true,
          readOnly: _saving,
          minLines: 8,
          maxLines: 12,
          maxLength: 250,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: context.appColors.textPrimary,
          ),
          decoration: InputDecoration(errorText: _error),
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Zapisz notatkę',
          onPressed: _saving ? null : _save,
          icon: Icon(DoorkaIcons.check, color: context.appColors.brand),
        ),
      ],
    ),
  );
}
