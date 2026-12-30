import 'dart:async';

import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';

class ContactInlineField extends StatefulWidget {
  const ContactInlineField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.style,
    required this.onSave,
    this.displayValue,
    this.keyboardType,
    this.multiline = false,
    this.enabled = true,
    this.previewMaxLines,
  });

  final String label;
  final String value;
  final String? displayValue;
  final String placeholder;
  final TextStyle style;
  final Future<bool> Function(String) onSave;
  final TextInputType? keyboardType;
  final bool multiline;
  final bool enabled;
  final int? previewMaxLines;

  @override
  State<ContactInlineField> createState() => _ContactInlineFieldState();
}

class _ContactInlineFieldState extends State<ContactInlineField> {
  late final _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();
  late String _lastSavedValue = widget.value;
  Timer? _autosaveTimer;
  bool _editing = false;
  bool _saving = false;
  String? _error;

  @override
  void didUpdateWidget(covariant ContactInlineField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && oldWidget.value != widget.value) {
      _controller.text = widget.value;
      _lastSavedValue = widget.value;
    }
  }

  void _edit() {
    if (!widget.enabled || _saving) return;
    setState(() {
      _editing = true;
      _error = null;
      _controller.text = widget.value;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing) _focus.requestFocus();
    });
  }

  void _queueAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted && _editing && _controller.text.trim() != _lastSavedValue) {
        _save(keepEditing: true);
      }
    });
  }

  Future<void> _save({bool keepEditing = false}) async {
    if (_saving || !widget.enabled) return;
    _autosaveTimer?.cancel();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final value = _controller.text.trim();
      final saved = value == _lastSavedValue.trim() || await widget.onSave(value);
      if (!mounted) return;
      if (saved) {
        _lastSavedValue = value;
        if (!keepEditing) {
          _focus.unfocus();
          setState(() => _editing = false);
        }
      } else {
        setState(() => _error = 'Nie udało się zapisać. Spróbuj ponownie.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Nie udało się zapisać. Spróbuj ponownie.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final display = widget.displayValue ?? widget.value;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: _editing
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    enabled: !_saving,
                    keyboardType: widget.keyboardType ??
                        (widget.multiline ? TextInputType.multiline : null),
                    maxLines: widget.multiline ? null : 1,
                    style: widget.style,
                    decoration: InputDecoration.collapsed(
                      hintText: widget.placeholder,
                      hintStyle: widget.style,
                    ).copyWith(errorText: _error),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                      _queueAutosave();
                    },
                    onTapOutside: (_) {
                      _focus.unfocus();
                      if (_controller.text.trim() != _lastSavedValue) {
                        _save();
                      }
                    },
                    onSubmitted: widget.multiline ? null : (_) => _save(),
                  ),
                ),
                IconButton(
                  tooltip: 'Zapisz: ${widget.label}',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                  onPressed: _saving || !widget.enabled ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(DoorkaIcons.check, size: 18),
                ),
              ],
            )
          : InkWell(
              onTap: widget.enabled ? _edit : null,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  display.trim().isEmpty ? widget.placeholder : display.trim(),
                  style: widget.style,
                  maxLines: widget.previewMaxLines,
                  overflow: widget.previewMaxLines == null
                      ? null : TextOverflow.ellipsis,
                ),
              ),
            ),
    );
  }
}
