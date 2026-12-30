part of '../../main.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatsData {
  const _StatsData({
    required this.contacts,
    required this.contactEvents,
    required this.leadSessions,
  });

  final List<Contact> contacts;
  final List<ContactEvent> contactEvents;
  final List<Map<String, dynamic>> leadSessions;
}

class _StatsTileData {
  const _StatsTileData({
    required this.id,
    required this.displayTitle,
    required this.value,
  });

  final String id;
  final String displayTitle;
  final String value;
}

class _StatsRange {
  const _StatsRange(this.value, this.label);

  final String value;
  final String label;
}

enum _CalendarDayKind { empty, lead, sales, mixed, off }

const _statsRanges = [
  _StatsRange('all', 'Łącznie'),
  _StatsRange('year', 'Rok'),
  _StatsRange('month', 'Miesiąc'),
  _StatsRange('week', 'Tydzień'),
  _StatsRange('day', 'Dzień'),
];

class _StatisticsPageState extends State<StatisticsPage> {
  late Future<_StatsData> _statsFuture;
  late final VoidCallback _statsRefreshListener;
  String _range = 'all';

  @override
  void initState() {
    super.initState();
    _statsFuture = _fetchStatsData();
    _statsRefreshListener = () {
      if (!mounted) return;
      setState(() => _statsFuture = _fetchStatsData());
    };
    _statsRefreshNotifier.addListener(_statsRefreshListener);
  }

  @override
  void dispose() {
    _statsRefreshNotifier.removeListener(_statsRefreshListener);
    super.dispose();
  }

  Future<_StatsData> _fetchStatsData() async {
    final userId = _supabase.auth.currentUser?.id;
    final contactsQuery = _supabase.from('contacts').select();
    final contactsFuture =
        (userId == null ? contactsQuery : contactsQuery.eq('agent_id', userId))
            .then((rows) => rows);
    final contactEventsFuture = _fetchContactStatisticsEvents(userId: userId);
    final results = await Future.wait<dynamic>([
      contactsFuture,
      contactEventsFuture,
      _fetchLeadSessionsForStats(),
    ]);

    final contacts = results[0]
        .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    final contactEvents = List<ContactEvent>.from(results[1] as List);

    return _StatsData(
      contacts: contacts,
      contactEvents: contactEvents,
      leadSessions: results[2]
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
    );
  }

  Future<List<dynamic>> _fetchLeadSessionsForStats() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      final query = _supabase.from('lead_sessions').select();
      final remoteSessions = userId == null
          ? await query
          : await query.eq('agent_id', userId);
      return [...remoteSessions, ..._localLeadSessions];
    } catch (_) {
      return List<Map<String, dynamic>>.from(_localLeadSessions);
    }
  }

  Future<void> _reload() async {
    try {
      final data = await _fetchStatsData().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _statsFuture = Future.value(data));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<_StatsData>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: DoorkaIcons.error_outline,
              text: 'Nie udało się pobrać statystyk.',
              detail: snapshot.error.toString(),
            );
          }

          final data =
              snapshot.data ??
              const _StatsData(
                contacts: [],
                contactEvents: [],
                leadSessions: [],
              );
          final contacts = data.contacts
              .where(
                (contact) =>
                    !_isContactExcludedFromStatsByEvents(
                      contact,
                      data.contactEvents,
                    ) &&
                    _isContactInRange(contact, _range),
              )
              .toList();
          final signedContracts = _signedContractsInRange(
            data.contacts,
            data.contactEvents,
            _range,
          );
          final scheduledMeetings = _scheduledMeetingsInRange(
            data.contacts,
            data.contactEvents,
          );
          final completedMeetings = _completedMeetingsInRange(
            contacts,
            data.contactEvents,
          );
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _MonthlyGoalCalendar(
                  contacts: data.contacts,
                  contactEvents: data.contactEvents,
                ),
                const SizedBox(height: 14),
                _StatsRangeSelector(
                  currentRange: _range,
                  onChanged: (range) => setState(() => _range = range),
                ),
                const SizedBox(height: 14),
                _StatsGrid(
                  tiles: [
                    _StatsTileData(
                      id: 'contacts',
                      displayTitle: 'Ilość dodanych kontaktów',
                      value: contacts.length.toString(),
                    ),
                    _StatsTileData(
                      id: 'scheduled_meetings',
                      displayTitle: 'Umówione spotkania',
                      value: scheduledMeetings.toString(),
                    ),
                    _StatsTileData(
                      id: 'completed_meetings',
                      displayTitle: 'Odbyte spotkania',
                      value: completedMeetings.toString(),
                    ),
                    _StatsTileData(
                      id: 'signed_contracts',
                      displayTitle: 'Spisane umowy',
                      value: signedContracts.toString(),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _isContactInRange(Contact contact, String range) {
    final date = contact.contactDate ?? contact.contactNotification;
    if (range == 'all' || date == null) return range == 'all';
    return _isDateInRange(date, range);
  }

  int _signedContractsInRange(
    List<Contact> contacts,
    List<ContactEvent> events,
    String range,
  ) {
    final allEventContactIds = events
        .where(
          (event) =>
              event.eventType == 'contract_signed' &&
              event.contactId.isNotEmpty,
        )
        .map((event) => event.contactId)
        .toSet();
    final ids = contacts
        .where(
          (contact) =>
              contact.status == 'signed_contract' &&
              !allEventContactIds.contains(contact.id) &&
              _isContactInRange(contact, range),
        )
        .map((contact) => contact.id)
        .toSet();
    final orphanEvents = <String>{};
    for (final event in events) {
      if (event.eventType != 'contract_signed' ||
          !_contactEventCountsInStats(event)) {
        continue;
      }
      final eventDate = event.createdAt;
      if (eventDate != null && !_isDateInRange(eventDate, range)) continue;
      if (event.contactId.isNotEmpty) {
        ids.add(event.contactId);
      } else if (eventDate != null) {
        orphanEvents.add('${event.id}:${eventDate.toIso8601String()}');
      }
    }
    return ids.length + orphanEvents.length;
  }

  bool _isDateInRange(DateTime date, String range) {
    final now = DateTime.now();
    return switch (range) {
      'day' => _isSameDay(date, now),
      'week' => _weekStart(date).isAtSameMomentAs(_weekStart(now)),
      'month' => date.year == now.year && date.month == now.month,
      'year' => date.year == now.year,
      _ => true,
    };
  }

  DateTime _weekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  int _scheduledMeetingsInRange(
    List<Contact> contacts,
    List<ContactEvent> contactEvents,
  ) {
    final returnedIds = contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_returned_to_contact',
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduledIds = contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              {
                'meeting_scheduled',
                'meeting_rescheduled',
              }.contains(event.eventType) &&
              event.createdAt != null &&
              _isDateInRange(event.createdAt!, _range),
        )
        .map((event) => event.contactId)
        .toSet();

    final fallbackIds = contacts
        .where(
          (contact) =>
              _isStatsScheduledMeetingRecord(contact) &&
              contact.createdAt != null &&
              _isDateInRange(contact.createdAt!, _range) &&
              !scheduledIds.contains(contact.id),
        )
        .map((contact) => contact.id)
        .toSet();

    final scheduled = {...scheduledIds, ...fallbackIds};
    scheduled.removeAll(returnedIds);
    return scheduled.length;
  }

  int _completedMeetingsInRange(
    List<Contact> contacts,
    List<ContactEvent> events,
  ) {
    final completedContacts = contacts
        .where(
          (contact) =>
              (contact.status == 'meeting_done' &&
                  contact.customData['meeting_result_counts_in_stats'] !=
                      false &&
                  !_isStatsMissedMeeting(contact)) ||
              contact.status == 'signed_contract' ||
              _isStatsScheduledMeetingInPast(contact),
        )
        .toList();
    final orphanSignedEvents = events.where((event) {
      if (event.eventType != 'contract_signed' ||
          !_contactEventCountsInStats(event) ||
          event.contactId.isNotEmpty ||
          event.createdAt == null ||
          !_isDateInRange(event.createdAt!, _range)) {
        return false;
      }
      return true;
    }).length;
    return completedContacts.length + orphanSignedEvents;
  }

  bool _isStatsScheduledMeetingInPast(Contact contact) {
    if (!_isStatsScheduledMeetingRecord(contact) ||
        contact.status == 'signed_contract' ||
        _isStatsMissedMeeting(contact)) {
      return false;
    }

    final date = contact.contactDate;
    if (date == null) return false;
    final time = _statsTimePartsFromText(contact.contactTime);
    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.$1,
      time.$2,
    );

    return scheduledAt.isBefore(DateTime.now());
  }

  bool _isStatsMissedMeeting(Contact contact) {
    return contact.meetingResult == 'missed' ||
        _isMissedMeetingReason(contact.notInterestedReason);
  }

  (int, int) _statsTimePartsFromText(String value) {
    final parts = value.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return (hour, minute);
  }
}

class _MonthlyGoalCalendar extends StatefulWidget {
  const _MonthlyGoalCalendar({
    required this.contacts,
    required this.contactEvents,
  });

  final List<Contact> contacts;
  final List<ContactEvent> contactEvents;

  @override
  State<_MonthlyGoalCalendar> createState() => _MonthlyGoalCalendarState();
}

class _MonthlyGoalCalendarState extends State<_MonthlyGoalCalendar> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  final Map<int, _CalendarDayKind> _dayKinds = {};
  int? _selectedDay;
  bool _isEditingCalendar = false;

  @override
  void initState() {
    super.initState();
    _loadMonthPattern();
  }

  int get _daysInMonth {
    return DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
  }

  Map<int, int> get _scheduledDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day: _manualScheduledMeetingsOnDay(day) ?? _scheduledMeetingsOnDay(day),
    };
  }

  Map<int, int> get _completedDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day:
            _manualCompletedMeetingsOnDay(day) ??
            (_eventsOnDay(day, {'meeting_not_sold'}) +
                _rescheduledMeetingsFromOriginalDateOnDay(day) +
                _signedContractsOnDay(day)),
    };
  }

  Map<int, int> get _signedDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day: _usesManualSignedContractsForVisibleMonth
            ? (_manualSignedContractsOnDay(day) ?? 0)
            : (_manualSignedContractsOnDay(day) ?? _signedContractsOnDay(day)),
    };
  }

  Map<int, int> get _contactDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day: _manualContactsCreatedOnDay(day) ?? _contactsCreatedOnDay(day),
    };
  }

  String get _monthLabel {
    const months = [
      'Styczeń',
      'Luty',
      'Marzec',
      'Kwiecień',
      'Maj',
      'Czerwiec',
      'Lipiec',
      'Sierpień',
      'Wrzesień',
      'Październik',
      'Listopad',
      'Grudzień',
    ];
    return '${months[_visibleMonth.month - 1]} ${_visibleMonth.year}';
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _dayKinds.clear();
      _selectedDay = null;
      _applyDefaultMonthPattern();
    });
    _loadSavedMonthPattern(_visibleMonth);
  }

  void _toggleDay(int day) {
    setState(() {
      _selectedDay = day;
      final current = _dayKinds[day] ?? _CalendarDayKind.off;
      _dayKinds[day] = switch (current) {
        _CalendarDayKind.empty => _CalendarDayKind.off,
        _CalendarDayKind.off => _CalendarDayKind.lead,
        _CalendarDayKind.lead => _CalendarDayKind.sales,
        _CalendarDayKind.sales => _CalendarDayKind.mixed,
        _CalendarDayKind.mixed => _CalendarDayKind.off,
      };
    });
  }

  void _selectCalendarDay(int day) {
    if (_selectedDay == day) return;
    setState(() => _selectedDay = day);
  }

  void _resetSelectedCalendarDay() {
    if (_selectedDay == null) return;
    setState(() => _selectedDay = null);
  }

  bool _isHistoricalDay(int day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    return date.isBefore(today);
  }

  void _startCalendarEditing() {
    setState(() => _isEditingCalendar = true);
  }

  void _showCalendarInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Center(child: Text('Kalendarz pracy')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kalendarz jest źródłem prawdy dla organizacji pracy. Agent oznacza w nim dni umawiania spotkań, dni sprzedażowe, dni mieszane albo wolne.',
            ),
            SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  DoorkaIcons.edit,
                  size: appIconSize,
                  color: context.appColors.textSecondary,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text('Kliknij ołówek, aby edytować plan pracy.'),
                ),
              ],
            ),
            SizedBox(height: 14),
            _CalendarLegend(),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmCalendarLayout() async {
    await _saveMonthPattern();
    final hasWorkingDay = _dayKinds.values.any(
      (kind) =>
          kind == _CalendarDayKind.lead ||
          kind == _CalendarDayKind.sales ||
          kind == _CalendarDayKind.mixed,
    );
    if (hasWorkingDay) {
      await _setCalendarMonthConfigured(_visibleMonth);
    } else {
      await _setCalendarMonthUnconfigured(_visibleMonth);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Ustaw przynajmniej jeden dzień pracy w kalendarzu.',
              ),
            ),
          );
      }
    }
    _calendarLayoutRefreshNotifier.value++;
    if (!mounted) return;
    setState(() => _isEditingCalendar = false);
  }

  String _calendarLayoutPreferenceKey(DateTime month) {
    return _calendarLayoutPreferenceKeyFor(month);
  }

  Future<void> _loadMonthPattern() async {
    setState(() {
      _dayKinds.clear();
      _selectedDay = null;
      _applyDefaultMonthPattern();
    });
    await _loadSavedMonthPattern(_visibleMonth);
  }

  Future<void> _loadSavedMonthPattern(DateTime month) async {
    final preferences = await _sharedPreferences();
    final raw = preferences.getString(_calendarLayoutPreferenceKey(month));
    if (raw == null || raw.isEmpty || !mounted) return;

    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw));
      final loadedKinds = <int, _CalendarDayKind>{};
      for (final entry in decoded.entries) {
        final day = int.tryParse(entry.key);
        final kind = _calendarDayKindFromStorage(entry.value?.toString());
        if (day == null || day < 1 || day > _daysInMonth || kind == null) {
          continue;
        }
        loadedKinds[day] = kind;
      }
      if (!mounted ||
          month.year != _visibleMonth.year ||
          month.month != _visibleMonth.month) {
        return;
      }
      setState(() {
        _dayKinds
          ..clear()
          ..addAll(loadedKinds);
        for (var day = 1; day <= _daysInMonth; day++) {
          _dayKinds.putIfAbsent(day, () => _CalendarDayKind.off);
        }
      });
    } catch (_) {
      return;
    }
  }

  Future<void> _saveMonthPattern() async {
    final preferences = await _sharedPreferences();
    final data = {
      for (final entry in _dayKinds.entries)
        entry.key.toString(): entry.value.name,
    };
    await preferences.setString(
      _calendarLayoutPreferenceKey(_visibleMonth),
      jsonEncode(data),
    );
    _calendarLayoutRefreshNotifier.value++;
  }

  _CalendarDayKind? _calendarDayKindFromStorage(String? value) {
    return switch (value) {
      'lead' => _CalendarDayKind.lead,
      'sales' => _CalendarDayKind.sales,
      'mixed' => _CalendarDayKind.mixed,
      'off' => _CalendarDayKind.off,
      'empty' => _CalendarDayKind.off,
      _ => null,
    };
  }

  void _applyDefaultMonthPattern() {
    for (var day = 1; day <= _daysInMonth; day++) {
      _dayKinds[day] = _CalendarDayKind.off;
    }
  }

  int _contactsCreatedOnDay(int day) {
    return widget.contacts
        .where(
          (contact) =>
              !_isStatsScheduledMeetingRecord(contact) &&
              _isDateOnVisibleDay(contact.createdAt, day),
        )
        .length;
  }

  int? _manualContactsCreatedOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month == 7) return null;
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      22 => 2,
      24 => 4,
      26 => 1,
      30 => 0,
      _ => null,
    };
  }

  int? _manualScheduledMeetingsOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      22 => 7,
      24 => 7,
      26 => 1,
      30 => 7,
      _ => null,
    };
  }

  int _monthlyScheduledMeetings(Map<int, int> scheduledDayGoals) {
    final hasManualMonthValues = scheduledDayGoals.keys.any(
      (day) => _manualScheduledMeetingsOnDay(day) != null,
    );
    if (hasManualMonthValues) {
      return scheduledDayGoals.keys.fold<int>(
        0,
        (sum, day) => sum + (_manualScheduledMeetingsOnDay(day) ?? 0),
      );
    }

    final returnedIds = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_returned_to_contact',
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduledContactIds = widget.contacts
        .where((contact) {
          if (_isContactExcludedFromStatsByEvents(
            contact,
            widget.contactEvents,
          )) {
            return false;
          }
          if (!_isStatsScheduledMeetingRecord(contact)) return false;
          return _isDateInVisibleMonth(contact.createdAt) ||
              _isDateInVisibleMonth(contact.contactDate);
        })
        .map((contact) => contact.id)
        .toSet();
    final scheduledEventIds = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              {
                'meeting_scheduled',
                'meeting_rescheduled',
              }.contains(event.eventType) &&
              !scheduledContactIds.contains(event.contactId) &&
              (_isDateInVisibleMonth(event.createdAt) ||
                  _isDateInVisibleMonth(
                    _eventDateForStats(event, preferContactDate: true),
                  )),
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduled = {...scheduledContactIds, ...scheduledEventIds};
    scheduled.removeAll(returnedIds);
    return scheduled.length;
  }

  int? _manualCompletedMeetingsOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      23 => 4,
      25 => 4,
      27 => 1,
      _ => null,
    };
  }

  int? _manualSignedContractsOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      23 => 0,
      25 => 1,
      26 => 0,
      27 => 0,
      _ => null,
    };
  }

  bool _isContactExcludedFromStats(Contact contact) {
    return _isContactExcludedFromStatsByEvents(contact, widget.contactEvents);
  }

  bool get _usesManualSignedContractsForVisibleMonth {
    return _isAdminUser(_supabase.auth.currentUser) &&
        _visibleMonth.year == 2026 &&
        _visibleMonth.month == 6;
  }

  int _eventsOnDay(int day, Set<String> eventTypes) {
    return widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              eventTypes.contains(event.eventType) &&
              _isCompletedMeetingStatsEvent(event) &&
              _isDateOnVisibleDay(
                _eventDateForStats(
                  event,
                  preferContactDate: _isMeetingOutcomeEvent(event.eventType),
                ),
                day,
              ),
        )
        .length;
  }

  int _signedContractsOnDay(int day) {
    final signedContacts = widget.contacts
        .where(
          (contact) =>
              !_isContactExcludedFromStats(contact) &&
              contact.status == 'signed_contract' &&
              _isDateOnVisibleDay(contact.contactDate, day),
        )
        .toList();
    final signedContactIds = signedContacts
        .map((contact) => contact.id)
        .toSet();
    final signedEvents = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'contract_signed' &&
              !signedContactIds.contains(event.contactId) &&
              _isDateOnVisibleDay(
                _eventDateForStats(event, preferContactDate: true),
                day,
              ),
        )
        .length;
    return signedContacts.length + signedEvents;
  }

  int _rescheduledMeetingsFromOriginalDateOnDay(int day) {
    return widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_rescheduled' &&
              _isDateOnVisibleDay(_eventPreviousContactDate(event), day),
        )
        .length;
  }

  bool _isMeetingOutcomeEvent(String eventType) {
    return {
      'contract_signed',
      'meeting_not_sold',
      'meeting_missed',
    }.contains(eventType);
  }

  bool _isCompletedMeetingStatsEvent(ContactEvent event) {
    if (event.eventType != 'meeting_not_sold') return true;
    return !_isMissedMeetingReason(event.metadata['reason']?.toString());
  }

  DateTime? _eventDateForStats(
    ContactEvent event, {
    bool preferContactDate = false,
  }) {
    final rawContactDate = event.metadata['contact_date']?.toString();
    final contactDate = DateTime.tryParse(rawContactDate ?? '');
    if (contactDate != null) return contactDate;
    if (preferContactDate) {
      for (final contact in widget.contacts) {
        if (contact.id == event.contactId && contact.contactDate != null) {
          return contact.contactDate;
        }
      }
    }
    return event.createdAt;
  }

  DateTime? _eventPreviousContactDate(ContactEvent event) {
    final rawContactDate = event.metadata['previous_contact_date']?.toString();
    return DateTime.tryParse(rawContactDate ?? '');
  }

  int _scheduledMeetingsOnDay(int day) {
    final kind = _dayKinds[day] ?? _CalendarDayKind.off;
    final useMeetingDate = kind == _CalendarDayKind.sales;
    final returnedIds = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_returned_to_contact',
        )
        .map((event) => event.contactId)
        .toSet();
    final meetingContacts = widget.contacts
        .where(
          (contact) =>
              !_isContactExcludedFromStats(contact) &&
              _isStatsScheduledMeetingRecord(contact) &&
              _isDateOnVisibleDay(
                useMeetingDate ? contact.contactDate : contact.createdAt,
                day,
              ),
        )
        .map((contact) => contact.id)
        .toSet();
    final scheduledEvents = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              (useMeetingDate
                  ? {
                      'meeting_scheduled',
                      'meeting_rescheduled',
                    }.contains(event.eventType)
                  : event.eventType == 'meeting_scheduled') &&
              !meetingContacts.contains(event.contactId) &&
              _isDateOnVisibleDay(
                useMeetingDate
                    ? _eventDateForStats(event, preferContactDate: true)
                    : event.createdAt,
                day,
              ),
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduled = {...meetingContacts, ...scheduledEvents};
    scheduled.removeAll(returnedIds);
    return scheduled.length;
  }

  bool _isDateInVisibleMonth(DateTime? date) {
    if (date == null) return false;
    final local = date.toLocal();
    return local.year == _visibleMonth.year &&
        local.month == _visibleMonth.month;
  }

  bool _isDateOnVisibleDay(DateTime? date, int day) {
    if (date == null) return false;
    final local = date.toLocal();
    return local.year == _visibleMonth.year &&
        local.month == _visibleMonth.month &&
        local.day == day;
  }

  List<_StatDrilldownItem> _monthlyScheduledMeetingItems() {
    return widget.contacts
        .where((contact) {
          if (!_isStatsScheduledMeetingRecord(contact)) return false;
          return _isDateInVisibleMonth(contact.createdAt) ||
              _isDateInVisibleMonth(contact.contactDate);
        })
        .map(
          (contact) => _StatDrilldownItem(
            title: contact.contactName.isEmpty
                ? 'Bez nazwy'
                : contact.contactName,
            middle: _displayContactAddress(contact),
            detail: contact.contactDate == null
                ? 'Brak daty spotkania'
                : _statDrilldownDate(contact.contactDate!, contact.contactTime),
            sortDate: _dateWithContactTime(
              contact.contactDate ?? contact.createdAt,
              contact.contactTime,
            ),
          ),
        )
        .toList()
      ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
  }

  List<_StatDrilldownItem> _monthlyCompletedMeetingItems() {
    final contactsById = {
      for (final contact in widget.contacts) contact.id: contact,
    };
    final eventContactIds = <String>{};
    final outcomeItems = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              {
                'meeting_not_sold',
                'contract_signed',
              }.contains(event.eventType) &&
              _isCompletedMeetingStatsEvent(event) &&
              _isDateInVisibleMonth(
                _eventDateForStats(event, preferContactDate: true),
              ),
        )
        .map((event) {
          eventContactIds.add(event.contactId);
          final contact = contactsById[event.contactId];
          final date = _eventDateForStats(event, preferContactDate: true);
          return _StatDrilldownItem(
            title: contact?.contactName.isNotEmpty == true
                ? contact!.contactName
                : 'Bez nazwy',
            middle: contact?.address ?? '',
            detail: date == null
                ? 'Brak daty'
                : _statDrilldownDate(date, contact?.contactTime ?? ''),
            sortDate: _dateWithContactTime(date, contact?.contactTime ?? ''),
          );
        })
        .toList();

    // Older outcome events may not contain contact_date in metadata. Use the
    // contact record as a fallback so the drilldown matches the calendar day.
    final contactFallbackItems = widget.contacts
        .where(
          (contact) =>
              contact.status == 'meeting_done' &&
              contact.customData['meeting_result_counts_in_stats'] != false &&
              contact.contactDate != null &&
              !_isStatsMissedMeeting(contact) &&
              !eventContactIds.contains(contact.id) &&
              _isDateInVisibleMonth(contact.contactDate),
        )
        .map(
          (contact) => _StatDrilldownItem(
            title: contact.contactName.isEmpty
                ? 'Bez nazwy'
                : contact.contactName,
            middle: _displayContactAddress(contact),
            detail: _statDrilldownDate(
              contact.contactDate!,
              contact.contactTime,
            ),
            sortDate: _dateWithContactTime(
              contact.contactDate,
              contact.contactTime,
            ),
          ),
        );

    return [...outcomeItems, ...contactFallbackItems]
      ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
  }

  List<_StatDrilldownItem> _monthlySignedContractItems() {
    if (_usesManualSignedContractsForVisibleMonth) {
      return [
        for (var day = 1; day <= _daysInMonth; day++)
          for (
            var index = 0;
            index < (_manualSignedContractsOnDay(day) ?? 0);
            index++
          )
            _StatDrilldownItem(
              title: 'Spisana umowa',
              middle: '',
              detail: _statDrilldownDate(
                DateTime(_visibleMonth.year, _visibleMonth.month, day),
                '',
              ),
              sortDate: DateTime(_visibleMonth.year, _visibleMonth.month, day),
            ),
      ]..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
    }
    final eventContactIds = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'contract_signed' &&
              event.contactId.isNotEmpty,
        )
        .map((event) => event.contactId)
        .toSet();
    final contactItems = widget.contacts
        .where(
          (contact) =>
              contact.status == 'signed_contract' &&
              !eventContactIds.contains(contact.id) &&
              _isDateInVisibleMonth(contact.contactDate),
        )
        .map(
          (contact) => _StatDrilldownItem(
            title: contact.contactName.isEmpty
                ? 'Bez nazwy'
                : contact.contactName,
            middle: _displayContactAddress(contact),
            detail: contact.contactDate == null
                ? 'Brak daty'
                : _statDrilldownDate(contact.contactDate!, contact.contactTime),
            sortDate: _dateWithContactTime(
              contact.contactDate,
              contact.contactTime,
            ),
          ),
        );
    final eventItems = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'contract_signed' &&
              _isDateInVisibleMonth(
                _eventDateForStats(event, preferContactDate: true),
              ),
        )
        .map((event) {
          final date = _eventDateForStats(event, preferContactDate: true);
          return _StatDrilldownItem(
            title:
                event.metadata['contact_name']?.toString().trim().isNotEmpty ==
                    true
                ? event.metadata['contact_name'].toString()
                : 'Bez nazwy',
            middle: event.metadata['address']?.toString() ?? '',
            detail: date == null ? 'Brak daty' : _statDrilldownDate(date, ''),
            sortDate: date,
          );
        });
    return [...contactItems, ...eventItems]
      ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
  }

  List<_StatDrilldownItem> _statItemsForDay({
    required List<_StatDrilldownItem> monthlyItems,
    required int day,
    required int value,
    required String fallbackTitle,
  }) {
    final items =
        monthlyItems
            .where((item) => _isDateOnVisibleDay(item.sortDate, day))
            .toList()
          ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
    if (items.isNotEmpty || value == 0) return items;

    final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    return [
      for (var index = 0; index < value; index++)
        _StatDrilldownItem(
          title: fallbackTitle,
          middle: '',
          detail: _statDrilldownDate(date, ''),
          sortDate: date,
        ),
    ];
  }

  DateTime? _dateWithContactTime(DateTime? date, String time) {
    if (date == null) return null;
    final parts = time.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  bool _isStatsMissedMeeting(Contact contact) {
    return contact.meetingResult == 'missed' ||
        _isMissedMeetingReason(contact.notInterestedReason);
  }

  String _statDrilldownDate(DateTime date, String time) {
    final shortTime = time.length >= 5 ? time.substring(0, 5) : time;
    final dateText = '${_shortDate(date)}, ${_weekdayName(date)}';
    return shortTime.isEmpty ? dateText : '$dateText $shortTime';
  }

  int _compareNullableDates(DateTime? first, DateTime? second) {
    if (first == null && second == null) return 0;
    if (first == null) return 1;
    if (second == null) return -1;
    return first.compareTo(second);
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    ).weekday;
    final leadingEmptyDays = firstWeekday - 1;
    final itemCount = leadingEmptyDays + _daysInMonth;
    final contactDayGoals = _contactDayGoals;
    final scheduledDayGoals = _scheduledDayGoals;
    final completedDayGoals = _completedDayGoals;
    final signedDayGoals = _signedDayGoals;
    final monthlyScheduled = _monthlyScheduledMeetings(scheduledDayGoals);
    final monthlyCompleted = completedDayGoals.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final monthlySigned = signedDayGoals.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final selectedDay = _selectedDay;
    final scheduledItems = _monthlyScheduledMeetingItems();
    final completedItems = _monthlyCompletedMeetingItems();
    final signedItems = _monthlySignedContractItems();
    final summaryScheduled = selectedDay == null
        ? monthlyScheduled
        : (scheduledDayGoals[selectedDay] ?? 0);
    final summaryCompleted = selectedDay == null
        ? monthlyCompleted
        : (completedDayGoals[selectedDay] ?? 0);
    final summarySigned = selectedDay == null
        ? monthlySigned
        : (signedDayGoals[selectedDay] ?? 0);
    final summaryScheduledItems = selectedDay == null
        ? scheduledItems
        : _statItemsForDay(
            monthlyItems: scheduledItems,
            day: selectedDay,
            value: summaryScheduled,
            fallbackTitle: 'Umówione spotkanie',
          );
    final summaryCompletedItems = selectedDay == null
        ? completedItems
        : _statItemsForDay(
            monthlyItems: completedItems,
            day: selectedDay,
            value: summaryCompleted,
            fallbackTitle: 'Odbyte spotkanie',
          );
    final summarySignedItems = selectedDay == null
        ? signedItems
        : _statItemsForDay(
            monthlyItems: signedItems,
            day: selectedDay,
            value: summarySigned,
            fallbackTitle: 'Spisana umowa',
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Poprzedni miesiąc',
                onPressed: () => _changeMonth(-1),
                icon: const Icon(DoorkaIcons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _monthLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Następny miesiąc',
                onPressed: () => _changeMonth(1),
                icon: const Icon(DoorkaIcons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _CalendarWeekdayHeader(editing: _isEditingCalendar),
          const SizedBox(height: 8),
          if (_isEditingCalendar)
            GridView.builder(
              itemCount: itemCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 0.82,
              ),
              itemBuilder: (context, index) {
                if (index < leadingEmptyDays) {
                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _resetSelectedCalendarDay,
                    child: const SizedBox.expand(),
                  );
                }
                final day = index - leadingEmptyDays + 1;
                final kind = _dayKinds[day] ?? _CalendarDayKind.empty;
                return _GoalCalendarDay(
                  day: day,
                  kind: kind,
                  contactGoal: contactDayGoals[day],
                  scheduledGoal: scheduledDayGoals[day],
                  completedGoal: completedDayGoals[day],
                  signedGoal: signedDayGoals[day],
                  selected: _selectedDay == day,
                  anyDaySelected: _selectedDay != null,
                  today: _isToday(day),
                  editing: _isEditingCalendar,
                  historical: _isHistoricalDay(day),
                  editable: true,
                  onTap: () => _toggleDay(day),
                );
              },
            )
          else
            _CycleCalendarGrid(
              visibleMonth: _visibleMonth,
              days: [
                for (var day = 1; day <= _daysInMonth; day++)
                  if ((_dayKinds[day] ?? _CalendarDayKind.off) !=
                          _CalendarDayKind.off &&
                      DateTime(
                            _visibleMonth.year,
                            _visibleMonth.month,
                            day,
                          ).weekday !=
                          DateTime.sunday)
                    day,
              ],
              dayKinds: _dayKinds,
              contactGoals: contactDayGoals,
              scheduledGoals: scheduledDayGoals,
              completedGoals: completedDayGoals,
              signedGoals: signedDayGoals,
              selectedDay: _selectedDay,
              isHistoricalDay: _isHistoricalDay,
              onDayTap: _selectCalendarDay,
              onEmptyTap: _resetSelectedCalendarDay,
            ),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              _resetSelectedCalendarDay();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Informacje o kalendarzu',
                      visualDensity: VisualDensity.compact,
                      onPressed: _showCalendarInfo,
                      icon: const Icon(DoorkaIcons.info_outline),
                      color: context.appColors.textSecondary,
                    ),
                    IconButton(
                      tooltip: _isEditingCalendar
                          ? 'Zapisz układ dni'
                          : 'Edytuj układ dni',
                      visualDensity: VisualDensity.compact,
                      onPressed: _isEditingCalendar
                          ? _confirmCalendarLayout
                          : _startCalendarEditing,
                      icon: Icon(
                        _isEditingCalendar ? DoorkaIcons.check : DoorkaIcons.edit,
                        size: appIconSize,
                        color: _isEditingCalendar
                            ? context.appColors.textPrimary
                            : context.appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Visibility(
                  visible: !_isEditingCalendar,
                  maintainState: true,
                  maintainAnimation: true,
                  maintainSize: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Łącznie',
                        style: TextStyle(
                          color: context.appColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _MonthlyCalendarSummary(
                        scheduled: summaryScheduled,
                        completed: summaryCompleted,
                        signed: summarySigned,
                        scheduledItems: summaryScheduledItems,
                        completedItems: summaryCompletedItems,
                        signedItems: summarySignedItems,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    return now.year == _visibleMonth.year &&
        now.month == _visibleMonth.month &&
        now.day == day;
  }
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CalendarLegendItem(
          color: context.appColors.success,
          label: 'Dzień leadowania',
        ),
        SizedBox(height: 6),
        _CalendarLegendItem(
          color: Color(0xFF2374AB),
          label: 'Dzień sprzedażowy',
        ),
        SizedBox(height: 6),
        _CalendarLegendItem(label: 'Dzień mieszany', mixed: true),
        SizedBox(height: 6),
        _CalendarLegendItem(color: Color(0xFFD4A017), label: 'Spisane umowy'),
      ],
    );
  }
}

class _CalendarLegendItem extends StatelessWidget {
  const _CalendarLegendItem({
    required this.label,
    this.color,
    this.mixed = false,
  });

  final Color? color;
  final String label;
  final bool mixed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mixed
            ? const _MixedWorkDayDot(size: 9)
            : Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MixedWorkDayDot extends StatelessWidget {
  const _MixedWorkDayDot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Column(
          children: [
            Expanded(child: ColoredBox(color: Color(0xFF2374AB))),
            Expanded(child: ColoredBox(color: context.appColors.success)),
          ],
        ),
      ),
    );
  }
}

class _CycleCalendarGrid extends StatelessWidget {
  const _CycleCalendarGrid({
    required this.visibleMonth,
    required this.days,
    required this.dayKinds,
    required this.contactGoals,
    required this.scheduledGoals,
    required this.completedGoals,
    required this.signedGoals,
    required this.selectedDay,
    required this.isHistoricalDay,
    required this.onDayTap,
    required this.onEmptyTap,
  });

  final DateTime visibleMonth;
  final List<int> days;
  final Map<int, _CalendarDayKind> dayKinds;
  final Map<int, int> contactGoals;
  final Map<int, int> scheduledGoals;
  final Map<int, int> completedGoals;
  final Map<int, int> signedGoals;
  final int? selectedDay;
  final bool Function(int day) isHistoricalDay;
  final ValueChanged<int> onDayTap;
  final VoidCallback onEmptyTap;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          color: context.appColors.surfaceSoft,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.appColors.border),
        ),
        child: Text(
          'Aby zobaczyć zawartość, pierw zaznacz, które dni są pracujące.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      );
    }

    final weekRows = _weekRows();
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onEmptyTap,
      child: Column(
        children: [
          for (var rowIndex = 0; rowIndex < weekRows.length; rowIndex++) ...[
            _buildWeekRow(weekRows[rowIndex]),
            if (rowIndex + 1 < weekRows.length) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  List<List<int?>> _weekRows() {
    final rows = <List<int?>>[];
    var currentWeekStart = -1;
    var currentRow = List<int?>.filled(6, null);

    for (final day in days) {
      final date = DateTime(visibleMonth.year, visibleMonth.month, day);
      if (date.weekday == DateTime.sunday) continue;
      final weekStartDay = date.subtract(Duration(days: date.weekday - 1)).day;
      if (currentWeekStart != weekStartDay && currentWeekStart != -1) {
        rows.add(currentRow);
        currentRow = List<int?>.filled(6, null);
      }
      currentWeekStart = weekStartDay;
      currentRow[date.weekday - 1] = day;
    }

    if (currentWeekStart != -1) rows.add(currentRow);
    return rows;
  }

  Widget _buildWeekRow(List<int?> rowDays) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const columnGap = 6.0;
        const fullWeekGapWidth = columnGap * 5;
        final tileWidth = (constraints.maxWidth - fullWeekGapWidth) / 6;

        return Row(
          children: [
            for (var index = 0; index < rowDays.length; index++) ...[
              SizedBox(
                width: tileWidth,
                child: rowDays[index] == null
                    ? GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: onEmptyTap,
                        child: const AspectRatio(
                          aspectRatio: 0.82,
                          child: SizedBox.shrink(),
                        ),
                      )
                    : _buildDay(rowDays[index]!),
              ),
              if (index + 1 < rowDays.length) const SizedBox(width: columnGap),
            ],
          ],
        );
      },
    );
  }

  Widget _buildDay(int day) {
    return AspectRatio(
      aspectRatio: 0.82,
      child: _GoalCalendarDay(
        day: day,
        kind: dayKinds[day] ?? _CalendarDayKind.off,
        contactGoal: contactGoals[day],
        scheduledGoal: scheduledGoals[day],
        completedGoal: completedGoals[day],
        signedGoal: signedGoals[day],
        selected: selectedDay == day,
        anyDaySelected: selectedDay != null,
        today: _isToday(day),
        editing: false,
        historical: isHistoricalDay(day),
        editable: true,
        onTap: () => onDayTap(day),
      ),
    );
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    return now.year == visibleMonth.year &&
        now.month == visibleMonth.month &&
        now.day == day;
  }
}

class _CalendarWeekdayHeader extends StatelessWidget {
  const _CalendarWeekdayHeader({required this.editing});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    if (editing) {
      return Row(
        children: [
          for (final day in ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'Sb', 'Nd'])
            Expanded(child: _CalendarWeekdayLabel(day)),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const columnGap = 6.0;
        const fullWeekGapWidth = columnGap * 5;
        final tileWidth = (constraints.maxWidth - fullWeekGapWidth) / 6;
        final days = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'Sb'];

        return Row(
          children: [
            for (var index = 0; index < days.length; index++) ...[
              SizedBox(
                width: tileWidth,
                child: _CalendarWeekdayLabel(days[index]),
              ),
              if (index + 1 < days.length) const SizedBox(width: columnGap),
            ],
          ],
        );
      },
    );
  }
}

class _CalendarWeekdayLabel extends StatelessWidget {
  const _CalendarWeekdayLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: TextStyle(
          color: context.appColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _GoalCalendarDay extends StatelessWidget {
  const _GoalCalendarDay({
    required this.day,
    required this.kind,
    required this.contactGoal,
    required this.scheduledGoal,
    required this.completedGoal,
    required this.signedGoal,
    required this.selected,
    required this.anyDaySelected,
    required this.today,
    required this.editing,
    required this.historical,
    required this.editable,
    required this.onTap,
  });

  final int day;
  final _CalendarDayKind kind;
  final int? contactGoal;
  final int? scheduledGoal;
  final int? completedGoal;
  final int? signedGoal;
  final bool selected;
  final bool anyDaySelected;
  final bool today;
  final bool editing;
  final bool historical;
  final bool editable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLeadDay = kind == _CalendarDayKind.lead;
    final isSalesDay = kind == _CalendarDayKind.sales;
    final isMixedDay = kind == _CalendarDayKind.mixed;
    final isOffDay = kind == _CalendarDayKind.off;
    final hasSignedContract = (signedGoal ?? 0) > 0;
    final activeColor = isLeadDay
        ? context.appColors.success
        : isSalesDay
        ? const Color(0xFF2374AB)
        : isMixedDay
        ? context.appColors.brand
        : context.appColors.textPrimary;
    final activeWorkDay =
        isLeadDay || isSalesDay || isMixedDay || hasSignedContract;
    final showTodayState = today && !anyDaySelected;
    final backgroundColor = selected && activeWorkDay
        ? activeColor.withValues(alpha: 0.28)
        : showTodayState && activeWorkDay
        ? activeColor.withValues(alpha: 0.24)
        : editing && activeWorkDay
        ? activeColor.withValues(alpha: 0.18)
        : historical
        ? Colors.transparent
        : isLeadDay
        ? context.appColors.success.withValues(alpha: 0.14)
        : isSalesDay
        ? const Color(0xFF2374AB).withValues(alpha: 0.14)
        : isMixedDay
        ? context.appColors.brandSoft.withValues(alpha: 0.78)
        : isOffDay
        ? context.appColors.textPrimary.withValues(alpha: 0.12)
        : context.appColors.surfaceSoft;
    final borderColor = selected && activeWorkDay
        ? activeColor.withValues(alpha: 0.9)
        : showTodayState && activeWorkDay
        ? activeColor.withValues(alpha: 0.92)
        : editing && activeWorkDay && editable
        ? activeColor.withValues(alpha: 0.72)
        : editing && editable
        ? context.appColors.textPrimary.withValues(alpha: 0.38)
        : historical && isLeadDay
        ? context.appColors.success.withValues(alpha: 0.48)
        : historical && isSalesDay
        ? const Color(0xFF2374AB).withValues(alpha: 0.48)
        : historical && isMixedDay
        ? context.appColors.brand.withValues(alpha: 0.5)
        : historical
        ? context.appColors.textPrimary.withValues(alpha: 0.18)
        : isLeadDay
        ? context.appColors.success.withValues(alpha: 0.48)
        : isSalesDay
        ? const Color(0xFF2374AB).withValues(alpha: 0.48)
        : isMixedDay
        ? context.appColors.brand.withValues(alpha: 0.68)
        : isOffDay
        ? context.appColors.textPrimary.withValues(alpha: 0.18)
        : context.appColors.border;
    final visibleValue = isSalesDay ? completedGoal : scheduledGoal;
    final visibleColor = hasSignedContract
        ? const Color(0xFFD4A017)
        : isSalesDay
        ? const Color(0xFF2374AB)
        : context.appColors.brand;
    final showVisibleValue = visibleValue != null;
    return Opacity(
      opacity: editing && !editable ? 0.56 : 1,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: AnimatedScale(
            scale: isOffDay
                ? 0.9
                : selected || showTodayState
                ? 1.03
                : 1,
            duration: const Duration(milliseconds: 160),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: borderColor,
                  width: selected || showTodayState || (editing && editable)
                      ? 2
                      : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (isMixedDay)
                    const Positioned(
                      top: 5,
                      right: 5,
                      child: _MixedWorkDayDot(size: 13),
                    ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        day.toString(),
                        style: TextStyle(
                          color: isOffDay
                              ? context.appColors.textSecondary
                              : context.appColors.textPrimary,
                          fontSize: 13,
                          fontWeight: selected || showTodayState
                              ? FontWeight.w700
                              : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedOpacity(
                        opacity: isOffDay ? 0.18 : 1,
                        duration: const Duration(milliseconds: 160),
                        child: showVisibleValue
                            ? _GoalDayBadge(
                                value: visibleValue,
                                color: visibleColor,
                              )
                            : const SizedBox(height: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalDayBadge extends StatelessWidget {
  const _GoalDayBadge({required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      child: Text(
        value.toString(),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: context.appColors.surface.withValues(alpha: 0.82),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MonthlyCalendarSummary extends StatelessWidget {
  const _MonthlyCalendarSummary({
    required this.scheduled,
    required this.completed,
    required this.signed,
    required this.scheduledItems,
    required this.completedItems,
    required this.signedItems,
  });

  final int scheduled;
  final int completed;
  final int signed;
  final List<_StatDrilldownItem> scheduledItems;
  final List<_StatDrilldownItem> completedItems;
  final List<_StatDrilldownItem> signedItems;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DayStatTile(
            label: 'Umówione spotkania',
            value: scheduled,
            color: context.appColors.brand,
            items: scheduledItems,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _DayStatTile(
            label: 'Odbyte spotkania',
            value: completed,
            color: const Color(0xFF2374AB),
            items: completedItems,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _DayStatTile(
            label: 'Spisane umowy',
            value: signed,
            color: const Color(0xFFD4A017),
            items: signedItems,
          ),
        ),
      ],
    );
  }
}

class _StatDrilldownItem {
  const _StatDrilldownItem({
    required this.title,
    required this.middle,
    required this.detail,
    required this.sortDate,
  });

  final String title;
  final String middle;
  final String detail;
  final DateTime? sortDate;
}

class _DayStatTile extends StatelessWidget {
  const _DayStatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.items,
  });

  final String label;
  final int value;
  final Color color;
  final List<_StatDrilldownItem> items;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appColors.surfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openStatDrilldown(context),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.appColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                value.toString(),
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openStatDrilldown(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _StatDrilldownPage(title: label, items: items),
      ),
    );
  }
}

class _StatDrilldownPage extends StatelessWidget {
  const _StatDrilldownPage({required this.title, required this.items});

  final String title;
  final List<_StatDrilldownItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(DoorkaIcons.arrow_back),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: context.appColors.border,
          ),
        ),
      ),
      body: _PageShell(
        child: items.isEmpty
            ? const _SettingsInlineEmpty(text: 'Brak pozycji do wyświetlenia.')
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 28),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  return _StatDrilldownRow(item: items[index]);
                },
              ),
      ),
    );
  }
}

class _StatDrilldownRow extends StatelessWidget {
  const _StatDrilldownRow({required this.item});

  final _StatDrilldownItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 36,
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.appColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 14, color: context.appColors.border),
          const SizedBox(width: 8),
          Expanded(
            flex: 34,
            child: Text(
              item.middle.trim().isEmpty ? 'Brak adresu' : item.middle.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 30,
            child: Text(
              item.detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsTile extends StatelessWidget {
  const _StatsTile({required this.tile, required this.onTap});

  final _StatsTileData tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.appColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tile.displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tile.value,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsRangeSelector extends StatelessWidget {
  const _StatsRangeSelector({
    required this.currentRange,
    required this.onChanged,
  });

  final String currentRange;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final range in _statsRanges)
          Expanded(
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.appColors.textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => onChanged(range.value),
              child: Text(
                range.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: currentRange == range.value
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.tiles});

  final List<_StatsTileData> tiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final aspectRatio = constraints.maxWidth < 380
            ? 0.78
            : constraints.maxWidth < 520
            ? 0.9
            : 1.05;

        return GridView.count(
          crossAxisCount: 2,
          childAspectRatio: aspectRatio,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final tile in tiles) _StatsTile(tile: tile, onTap: () {}),
          ],
        );
      },
    );
  }
}
