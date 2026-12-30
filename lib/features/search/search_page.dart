part of '../../main.dart';

class _SearchHighlightScope extends InheritedWidget {
  const _SearchHighlightScope({required this.query, required super.child});
  final String query;
  @override
  bool updateShouldNotify(_SearchHighlightScope oldWidget) =>
      oldWidget.query != query;
}

List<TextSpan> searchHighlightSpans(String text, String query) {
  final normalized = _normalizeContactSearch(text);
  final needle = _normalizeContactSearch(query.trim());
  final ranges = <(int, int)>[];
  for (final term
      in needle.split(RegExp(r'\s+')).where((term) => term.isNotEmpty)) {
    var from = 0;
    while (from < normalized.length) {
      final index = normalized.indexOf(term, from);
      if (index < 0) break;
      ranges.add((index, index + term.length));
      from = index + term.length;
    }
  }
  if (needle.isNotEmpty && RegExp(r'^[\d\s()+.\-]+$').hasMatch(needle)) {
    final digits = needle.replaceAll(RegExp(r'\D'), '');
    final positions = RegExp(
      r'\d',
    ).allMatches(text).map((match) => match.start).toList();
    final compact = positions.map((index) => text[index]).join();
    if (digits.isNotEmpty) {
      var from = 0;
      while (from < compact.length) {
        final index = compact.indexOf(digits, from);
        if (index < 0) break;
        ranges.add((
          positions[index],
          positions[index + digits.length - 1] + 1,
        ));
        from = index + digits.length;
      }
    }
  }
  ranges.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  for (final range in ranges) {
    if (merged.isNotEmpty && range.$1 <= merged.last.$2) {
      final last = merged.removeLast();
      merged.add((last.$1, math.max(last.$2, range.$2)));
    } else {
      merged.add(range);
    }
  }
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final range in merged) {
    if (range.$1 > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, range.$1)));
    }
    spans.add(
      TextSpan(
        text: text.substring(range.$1, range.$2),
        style: TextStyle(
          backgroundColor: appWarning.withValues(alpha: 0.65),
          color: Colors.black,
        ),
      ),
    );
    cursor = range.$2;
  }
  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
  return spans;
}

class SearchResultText extends StatelessWidget {
  const SearchResultText(
    this.data, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });
  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final query =
        context
            .dependOnInheritedWidgetOfExactType<_SearchHighlightScope>()
            ?.query ??
        '';
    if (query.isEmpty) {
      return Text(data, style: style, maxLines: maxLines, overflow: overflow);
    }
    return Text.rich(
      TextSpan(children: searchHighlightSpans(data, query)),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

bool globalSearchMatches(String query, Iterable<String> fields) {
  final normalized = _normalizeContactSearch(query.trim());
  if (normalized.isEmpty) return false;
  final values = fields.toList();
  final text = _normalizeContactSearch(values.join(' '));
  final digits = normalized.replaceAll(RegExp(r'\D'), '');
  if (digits.isNotEmpty && RegExp(r'^[\d\s()+.\-]+$').hasMatch(normalized)) {
    return values.any(
      (value) => value.replaceAll(RegExp(r'\D'), '').contains(digits),
    );
  }
  return normalized.split(RegExp(r'\s+')).every(text.contains);
}

List<String> updatedSearchHistory(List<String> previous, String selected) =>
    [selected, ...previous.where((id) => id != selected)].take(20).toList();

String? _searchNotePreview(String note, String query) {
  if (query.trim().isEmpty) return null;
  final normalized = _normalizeContactSearch(note);
  final words = _normalizeContactSearch(query.trim()).split(RegExp(r'\s+'));
  final positions = words.map(normalized.indexOf).where((index) => index >= 0);
  if (positions.isEmpty) return null;
  final position = positions.reduce(math.min);
  final start = math.max(0, position - 35);
  final end = math.min(note.length, position + 115);
  return '${start > 0 ? '…' : ''}${note.substring(start, end)}${end < note.length ? '…' : ''}';
}

class _SearchEntry {
  const _SearchEntry({
    required this.key,
    required this.group,
    required this.fields,
    this.contact,
    this.archived = false,
  });
  final String key;
  final String group;
  final List<String> fields;
  final Contact? contact;
  final bool archived;
  String get name => contact!.contactName;
  String get note => contact!.note;
}

class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});
  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  List<_SearchEntry> _entries = [];
  List<String> _history = [];
  String _query = '';
  String? _userId;
  bool _loading = true;
  bool _failed = false;
  int _generation = 0;
  Future<void> _historyWrite = Future.value();

  String _historyKey(String userId) => 'global_search_history_v1_$userId';

  @override
  void initState() {
    super.initState();
    _load();
    _authRefreshNotifier.addListener(_accountChanged);
    _contactsRefreshNotifier.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _accountChanged() {
    if (_userId != _supabase.auth.currentUser?.id) {
      _controller.clear();
      _query = '';
      _load();
    }
  }

  void _refresh() => unawaited(_load());

  @override
  void dispose() {
    _generation++;
    _authRefreshNotifier.removeListener(_accountChanged);
    _contactsRefreshNotifier.removeListener(_refresh);
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _rows(String table, String userId) async {
    final rows = <Map<String, dynamic>>[];
    const pageSize = 500;
    for (var start = 0; ; start += pageSize) {
      final page = await _supabase
          .from(table)
          .select()
          .eq('agent_id', userId)
          .order('id')
          .range(start, start + pageSize - 1)
          .timeout(const Duration(seconds: 20));
      rows.addAll(page.map((row) => Map<String, dynamic>.from(row)));
      if (page.length < pageSize) break;
    }
    return rows;
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final userId = _supabase.auth.currentUser?.id;
    final changedAccount = userId != _userId;
    _userId = userId;
    setState(() {
      _loading = true;
      _failed = false;
      if (changedAccount) {
        _entries = [];
        _history = [];
      }
    });
    if (userId == null) {
      setState(() {
        _loading = false;
        _entries = [];
        _history = [];
      });
      return;
    }
    try {
      final prefs = await _sharedPreferences();
      final history = prefs.getStringList(_historyKey(userId)) ?? [];
      final contacts = await _rows('contacts', userId);
      final entries = <_SearchEntry>[];
      final seen = <String>{};
      for (final row in contacts) {
        final contact = Contact.fromMap(row);
        final meeting =
            _isMeetingStatus(contact.status) ||
            contact.status == 'meeting_done';
        final key = 'contact:${contact.id}';
        if (!seen.add(key)) continue;
        entries.add(
          _SearchEntry(
            key: key,
            group: meeting ? 'Spotkania' : 'Kontakty',
            contact: contact,
            archived:
                contact.archivedAt != null || contact.status == 'meeting_done',
            fields: [
              contact.contactName,
              contact.phone,
              contact.address,
              contact.mapAddress ?? '',
              contact.note,
              ..._contactTypeStatusesFor(contact).map((type) => type.label),
              if (contact.contactDate != null)
                _displayDateTime(contact.contactDate!, contact.contactTime),
              contact.contactTime,
            ],
          ),
        );
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries = entries;
        _history = history.take(20).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _changeQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  void _saveHistory(List<String> history) {
    final userId = _userId;
    if (userId == null) return;
    setState(() => _history = history);
    _historyWrite = _historyWrite
        .then((_) async {
          final prefs = await _sharedPreferences();
          await prefs.setStringList(_historyKey(userId), history);
        })
        .catchError((Object _) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Nie udało się zapisać historii.')),
            );
          }
        });
  }

  void _selected(_SearchEntry entry) {
    _focus.unfocus();
    _saveHistory(updatedSearchHistory(_history, entry.key));
  }

  Widget _card(_SearchEntry entry) {
    final preview = _searchNotePreview(entry.note, _query);
    Widget card;
    if (entry.group == 'Spotkania') {
      card = ContactTile(
        key: ValueKey(entry.key),
        contact: entry.contact!,
        showMeetingHeader: true,
        showMeetingActions: !entry.archived,
        onOpened: () => _selected(entry),
        notePreview: preview,
        onContactChanged: (_) => _refresh(),
      );
    } else {
      card = GestureDetector(
        onTap: () async {
          _selected(entry);
          final updated = await showContactDetailsSheet(
            context,
            entry.contact!,
          );
          if (updated != null) _refresh();
        },
        child: ContactInformationCard(
          contact: entry.contact!,
          notePreview: preview,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entry.archived)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Archiwum / usunięte',
              style: TextStyle(
                fontSize: 11,
                color: context.appColors.textSecondary,
              ),
            ),
          ),
        _SearchHighlightScope(query: _query, child: card),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final matches = _entries
        .where((entry) => globalSearchMatches(_query, entry.fields))
        .toList();
    final byId = {for (final entry in _entries) entry.key: entry};
    final recent = _history.where(byId.containsKey).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        children: [
          TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: _changeQuery,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _focus.unfocus(),
            onTapOutside: (_) => _focus.unfocus(),
            decoration: InputDecoration(
              hintText: 'Wyszukaj',
              prefixIcon: const Icon(DoorkaIcons.search),
              suffixIcon: IconButton(
                tooltip: 'Wyczyść',
                icon: const Icon(DoorkaIcons.close),
                onPressed: () {
                  _debounce?.cancel();
                  _controller.clear();
                  setState(() => _query = '');
                  _focus.requestFocus();
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _failed
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Nie udało się pobrać wyników.'),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Spróbuj ponownie'),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: 96),
                    children: _query.isEmpty
                        ? [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Ostatnio przeglądane',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (_history.isNotEmpty)
                                  TextButton(
                                    onPressed: () => _saveHistory([]),
                                    child: const Text('Wyczyść'),
                                  ),
                              ],
                            ),
                            if (recent.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Text('Brak historii wyszukiwania.'),
                              ),
                            for (final key in recent) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      byId[key]!.group,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.appColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Usuń z historii',
                                    icon: const Icon(DoorkaIcons.close),
                                    onPressed: () => _saveHistory(
                                      _history
                                          .where((id) => id != key)
                                          .toList(),
                                    ),
                                  ),
                                ],
                              ),
                              _card(byId[key]!),
                            ],
                          ]
                        : [
                            if (matches.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Text('Brak wyników'),
                              ),
                            for (final group in ['Kontakty', 'Spotkania'])
                              if (matches.any(
                                (entry) => entry.group == group,
                              )) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    '$group (${matches.where((entry) => entry.group == group).length})',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                for (final entry in matches.where(
                                  (entry) => entry.group == group,
                                ))
                                  _card(entry),
                              ],
                          ],
                  ),
          ),
        ],
      ),
    );
  }
}
