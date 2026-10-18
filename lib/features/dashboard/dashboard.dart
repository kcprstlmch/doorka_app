part of '../../main.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardData {
  const _DashboardData({
    required this.contacts,
    required this.statsContacts,
    required this.clients,
    required this.contactEvents,
    required this.leadSessions,
  });

  final List<Contact> contacts;
  final List<Contact> statsContacts;
  final List<Client> clients;
  final List<ContactEvent> contactEvents;
  final List<Map<String, dynamic>> leadSessions;
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<_DashboardData> _dashboardFuture;
  _CalendarDayKind _todayCalendarKind = _CalendarDayKind.off;
  bool _isCalendarConfigured = false;
  final Map<int, _CalendarDayKind> _currentMonthDayKinds = {};
  List<String> _dashboardMeetingOrderIds = [];
  List<String> _dashboardContactOrderIds = [];

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboardData();
    _loadCalendarState();
    _loadDashboardOrderIds();
    _calendarLayoutRefreshNotifier.addListener(_loadCalendarState);
    _contactsRefreshNotifier.addListener(_reload);
    _statsRefreshNotifier.addListener(_reload);
    _clientsRefreshNotifier.addListener(_reload);
  }

  @override
  void dispose() {
    _calendarLayoutRefreshNotifier.removeListener(_loadCalendarState);
    _contactsRefreshNotifier.removeListener(_reload);
    _statsRefreshNotifier.removeListener(_reload);
    _clientsRefreshNotifier.removeListener(_reload);
    super.dispose();
  }

  Future<void> _loadCalendarState() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final kind = await _calendarDayKindForDate(today);
    final configured = await _isCurrentMonthCalendarConfigured();
    final monthKinds = await _loadDashboardCurrentMonthKinds(today);
    if (!mounted) return;
    setState(() {
      _todayCalendarKind = kind;
      _isCalendarConfigured = configured;
      _currentMonthDayKinds
        ..clear()
        ..addAll(monthKinds);
    });
  }

  Future<Map<int, _CalendarDayKind>> _loadDashboardCurrentMonthKinds(
    DateTime date,
  ) async {
    final preferences = await _sharedPreferences();
    final month = DateTime(date.year, date.month);
    final raw = preferences.getString(_calendarLayoutPreferenceKeyFor(month));
    final daysInMonth = DateTime(date.year, date.month + 1, 0).day;
    final result = <int, _CalendarDayKind>{
      for (var day = 1; day <= daysInMonth; day++) day: _CalendarDayKind.off,
    };
    if (raw == null || raw.isEmpty) return result;
    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw));
      for (final entry in decoded.entries) {
        final day = int.tryParse(entry.key);
        if (day == null || day < 1 || day > daysInMonth) continue;
        result[day] = _calendarDayKindFromStoredValue(entry.value?.toString());
      }
    } catch (_) {}
    return result;
  }

  Future<void> _loadDashboardOrderIds() async {
    final meetingIds = await _loadSavedOrderIds(
      _dashboardMeetingOrderPreferenceKey,
    );
    final contactIds = await _loadSavedOrderIds(
      _dashboardContactOrderPreferenceKey,
    );
    if (!mounted) return;
    setState(() {
      _dashboardMeetingOrderIds = meetingIds;
      _dashboardContactOrderIds = contactIds;
    });
  }

  Future<_DashboardData> _fetchDashboardData() async {
    final userId = _supabase.auth.currentUser?.id;
    final contacts = await _fetchActiveContacts();
    final statsContactsQuery = _supabase.from('contacts').select();
    final clientsQuery = _supabase
        .from('clients')
        .select()
        .isFilter('archived_at', null);
    final contactEventsQuery = _supabase.from('contact_events').select();
    final statsContactsData = userId == null
        ? await statsContactsQuery
        : await statsContactsQuery.eq('agent_id', userId);
    final clientsData = userId == null
        ? await clientsQuery
        : await clientsQuery.eq('agent_id', userId);
    final contactEventsData = userId == null
        ? await contactEventsQuery
        : await contactEventsQuery.eq('agent_id', userId);
    final leadSessions = await _fetchLeadSessionsForDashboard();

    final statsContacts = _contactsFromSupabaseData(statsContactsData);
    final clients = clientsData
        .map((item) => Client.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    final contactEvents = contactEventsData
        .map((item) => ContactEvent.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    return _DashboardData(
      contacts: contacts,
      statsContacts: statsContacts,
      clients: clients,
      contactEvents: contactEvents,
      leadSessions: leadSessions
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
    );
  }

  Future<List<dynamic>> _fetchLeadSessionsForDashboard() async {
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
      final data = await _fetchDashboardData().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _dashboardFuture = Future.value(data));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  void _updateDashboardContact(Contact updatedContact) {
    final currentData = _dashboardFuture;
    currentData.then((data) {
      if (!mounted) return;
      final nextContacts = data.contacts
          .map(
            (contact) =>
                contact.id == updatedContact.id ? updatedContact : contact,
          )
          .where((contact) => contact.status != 'signed_contract')
          .toList();
      setState(() {
        _dashboardFuture = Future.value(
          _DashboardData(
            contacts: nextContacts,
            statsContacts: [
              for (final contact in data.statsContacts)
                if (contact.id == updatedContact.id)
                  updatedContact
                else
                  contact,
            ],
            clients: data.clients,
            contactEvents: data.contactEvents,
            leadSessions: data.leadSessions,
          ),
        );
      });
      unawaited(_reload());
    });
  }

  void _updateDashboardClient(Client updatedClient) {
    _dashboardFuture.then((data) {
      if (!mounted) return;
      final nextClients = data.clients
          .map(
            (client) => client.id == updatedClient.id ? updatedClient : client,
          )
          .where(_isActiveRealization)
          .toList();
      setState(() {
        _dashboardFuture = Future.value(
          _DashboardData(
            contacts: data.contacts,
            statsContacts: data.statsContacts,
            clients: nextClients,
            contactEvents: data.contactEvents,
            leadSessions: data.leadSessions,
          ),
        );
      });
    });
  }

  bool _isDashboardMeetingOnDay(Contact contact, DateTime day) {
    if (!_isCurrentOrUpcomingMeeting(contact) || contact.contactDate == null) {
      return false;
    }
    return _isSameDay(contact.contactDate!, day);
  }

  Future<void> _deleteDashboardContact(Contact contact) async {
    await _hideContactFromActiveWork(contact, 'Kontakt usunięty z dashboardu.');
    _reload();
  }

  void _openDashboardMeetingsDay(DateTime day) {
    _meetingsRequestedDayNotifier.value = DateTime(
      day.year,
      day.month,
      day.day,
    );
    _BottomNavController.maybeOf(context)?.jumpTo(2);
  }

  Future<bool?> _askRemoveMeetingFromStats(Contact meeting) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć ze statystyk?'),
        content: Text(
          'Czy spotkanie ${meeting.contactName.isEmpty ? '' : 'z ${meeting.contactName} '}ma zostać odjęte od statystyk?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Zostaw w statystykach'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: appDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Usuń ze statystyk'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: FutureBuilder<_DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać danych startowych.',
              detail: snapshot.error.toString(),
            );
          }

          final data =
              snapshot.data ??
              const _DashboardData(
                contacts: [],
                statsContacts: [],
                clients: [],
                contactEvents: [],
                leadSessions: [],
              );
          final today = DateTime.now();
          final todayOnly = DateTime(today.year, today.month, today.day);
          final tomorrowOnly = todayOnly.add(const Duration(days: 1));
          final todayMeetings =
              data.contacts
                  .where(
                    (contact) => _isDashboardMeetingOnDay(contact, todayOnly),
                  )
                  .toList()
                ..sort(
                  (a, b) =>
                      _compareContactsByDateAndTime(a, b, newestFirst: false),
                );
          final tomorrowMeetings =
              data.contacts
                  .where(
                    (contact) =>
                        _isDashboardMeetingOnDay(contact, tomorrowOnly),
                  )
                  .toList()
                ..sort(
                  (a, b) =>
                      _compareContactsByDateAndTime(a, b, newestFirst: false),
                );
          final plannedContacts = data.contacts
              .where(
                (contact) =>
                    !_isMeetingStatus(contact.status) &&
                    contact.status != 'signed_contract' &&
                    contact.archivedAt == null &&
                    contact.contactNotification != null &&
                    !DateTime(
                      contact.contactNotification!.year,
                      contact.contactNotification!.month,
                      contact.contactNotification!.day,
                    ).isAfter(todayOnly),
              )
              .toList();
          final overdueMeetings = data.contacts.where((contact) {
            return _isUnprocessedMeeting(contact);
          }).toList();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _unprocessedMeetingsNotifier.value = overdueMeetings.length;
          });
          final pulseStats = _buildDashboardPulseStats(data);
          final showTodayMeetings =
              _todayCalendarKind == _CalendarDayKind.sales;
          final dashboardMeetings = _sortItemsBySavedOrder(
            showTodayMeetings ? todayMeetings : tomorrowMeetings,
            _dashboardMeetingOrderIds,
            (contact) => contact.id,
          );
          const dashboardMeetingsTitle = 'Umówione spotkania';
          final dashboardMeetingsDay = showTodayMeetings
              ? todayOnly
              : tomorrowOnly;
          final dashboardMeetingsEmptyText = showTodayMeetings
              ? 'Brak umówionych spotkań na dzisiaj.'
              : 'Brak umówionych spotkań na jutro.';
          plannedContacts.sort(
            (a, b) => (b.createdAt ?? DateTime(1900)).compareTo(
              a.createdAt ?? DateTime(1900),
            ),
          );
          final dashboardContacts = _sortItemsBySavedOrder(
            plannedContacts,
            _dashboardContactOrderIds,
            (contact) => contact.id,
          );
          final importantContacts =
              data.contacts
                  .where(
                    (contact) =>
                        contact.isImportant &&
                        contact.archivedAt == null &&
                        contact.status != 'signed_contract',
                  )
                  .toList()
                ..sort(
                  (a, b) => (b.createdAt ?? DateTime(1900)).compareTo(
                    a.createdAt ?? DateTime(1900),
                  ),
                );
          final activeRealizations = data.clients
              .where(_isActiveRealization)
              .toList();

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const SizedBox(height: 16),
                const _DashboardBodyPadding(child: _FieldSessionControlTile()),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _isCalendarConfigured
                      ? _DashboardPulseTile(stats: pulseStats)
                      : const _DashboardCalendarNotConfiguredTile(),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () =>
                            _openDashboardMeetingsDay(dashboardMeetingsDay),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: _DashboardSectionTitle(
                                  dashboardMeetingsTitle,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: appTextSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _DashboardList(
                        title: dashboardMeetingsTitle,
                        emptyText: dashboardMeetingsEmptyText,
                        contacts: dashboardMeetings,
                        onDelete: _deleteDashboardContact,
                        onContactChanged: _updateDashboardContact,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () =>
                            _BottomNavController.maybeOf(context)?.jumpTo(1),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: _DashboardSectionTitle(
                                  'Dzisiaj do zrobienia',
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: appTextSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _DashboardList(
                        title: 'Dzisiaj do zrobienia',
                        emptyText: 'Brak zaplanowanych kontaktów na dzisiaj.',
                        contacts: dashboardContacts,
                        leadingIcon: Icons.groups_outlined,
                        onDelete: _deleteDashboardContact,
                        onContactChanged: _updateDashboardContact,
                      ),
                    ],
                  ),
                ),
                if (importantContacts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _DashboardBodyPadding(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () =>
                              _BottomNavController.maybeOf(context)?.jumpTo(1),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _DashboardSectionTitle(
                                    'Ważne kontakty',
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: appTextSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _DashboardList(
                          title: 'Ważne kontakty',
                          emptyText: 'Brak ważnych kontaktów.',
                          contacts: importantContacts,
                          onDelete: _deleteDashboardContact,
                          onContactChanged: _updateDashboardContact,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _DashboardRealizationsSection(
                    clients: activeRealizations,
                    onOpen: () =>
                        _BottomNavController.maybeOf(context)?.jumpTo(3),
                    onRefresh: _reload,
                    onClientChanged: _updateDashboardClient,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  _DashboardPulseStats _buildDashboardPulseStats(_DashboardData data) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final thisWeekStart = _weekStart(now);
    final nextWeekStart = thisWeekStart.add(const Duration(days: 7));
    final thisMonthStart = DateTime(now.year, now.month);
    final nextMonthStart = DateTime(now.year, now.month + 1);
    final dayType = switch (_todayCalendarKind) {
      _CalendarDayKind.lead => 'Dzień leadowy',
      _CalendarDayKind.sales => 'Dzień sprzedażowy',
      _CalendarDayKind.mixed => 'Dzień mieszany',
      _ => 'Dzień wolny',
    };

    return _DashboardPulseStats(
      dayType: dayType,
      primaryLabel: (_todayCalendarKind == _CalendarDayKind.sales)
          ? 'Odbyte spotkania'
          : 'Umówione spotkania',
      today: _pulseMetricForPeriod(data, todayStart, tomorrowStart),
      week: _pulseMetricForPeriod(data, thisWeekStart, nextWeekStart),
      month: _pulseMetricForPeriod(data, thisMonthStart, nextMonthStart),
    );
  }

  _DashboardPulseMetric _pulseMetricForPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
  ) {
    final tracksCompleted = _todayCalendarKind == _CalendarDayKind.sales;
    return _DashboardPulseMetric(
      value: tracksCompleted
          ? _eventsInPeriod(data, start, end, {
              'meeting_not_sold',
              'contract_signed',
            })
          : _scheduledMeetingsInPeriod(data, start, end),
      secondaryValue: tracksCompleted
          ? _workdayGoalForPeriod(
              start,
              end,
              kinds: const {_CalendarDayKind.sales, _CalendarDayKind.mixed},
              dailyGoal: 4,
            )
          : _workdayGoalForPeriod(
              start,
              end,
              kinds: const {_CalendarDayKind.lead, _CalendarDayKind.mixed},
              dailyGoal: 9,
            ),
    );
  }

  int _workdayGoalForPeriod(
    DateTime start,
    DateTime end, {
    required Set<_CalendarDayKind> kinds,
    required int dailyGoal,
  }) {
    var days = 0;
    for (
      var day = DateTime(start.year, start.month, start.day);
      day.isBefore(end);
      day = day.add(const Duration(days: 1))
    ) {
      final kind = _calendarKindForLoadedDate(day);
      if (kinds.contains(kind)) days++;
    }
    return days * dailyGoal;
  }

  _CalendarDayKind _calendarKindForLoadedDate(DateTime date) {
    final now = DateTime.now();
    if (date.year != now.year || date.month != now.month) {
      return _CalendarDayKind.off;
    }
    return _currentMonthDayKinds[date.day] ?? _CalendarDayKind.off;
  }

  int _scheduledMeetingsInPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
  ) {
    final returnedIds = data.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_returned_to_contact',
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduledEventContactIds = data.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              {
                'meeting_scheduled',
                'meeting_rescheduled',
              }.contains(event.eventType),
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduledContactIds = data.statsContacts
        .where(
          (contact) =>
              !_isContactExcludedFromStatsByEvents(
                contact,
                data.contactEvents,
              ) &&
              _isStatsScheduledMeetingRecord(contact) &&
              !scheduledEventContactIds.contains(contact.id) &&
              _isDateInPeriod(contact.createdAt, start, end),
        )
        .map((contact) => contact.id)
        .toSet();
    final scheduledEventIds = data.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              {
                'meeting_scheduled',
                'meeting_rescheduled',
              }.contains(event.eventType) &&
              !scheduledContactIds.contains(event.contactId) &&
              _isDateInPeriod(event.createdAt, start, end),
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduled = {...scheduledContactIds, ...scheduledEventIds};
    scheduled.removeAll(returnedIds);
    return scheduled.length;
  }

  int _eventsInPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
    Set<String> eventTypes,
  ) {
    return data.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              eventTypes.contains(event.eventType) &&
              _isCompletedMeetingDashboardEvent(event) &&
              _isDateInPeriod(
                _eventDateForDashboardStats(data, event),
                start,
                end,
              ),
        )
        .length;
  }

  bool _isCompletedMeetingDashboardEvent(ContactEvent event) {
    if (event.eventType != 'meeting_not_sold') return true;
    return !_isMissedMeetingReason(event.metadata['reason']?.toString());
  }

  DateTime? _eventDateForDashboardStats(
    _DashboardData data,
    ContactEvent event,
  ) {
    final metadataDate = DateTime.tryParse(
      event.metadata['contact_date']?.toString() ?? '',
    );
    if (metadataDate != null) return metadataDate;

    for (final contact in data.statsContacts) {
      if (contact.id == event.contactId && contact.contactDate != null) {
        return contact.contactDate;
      }
    }
    return event.createdAt;
  }

  bool _isDateInPeriod(DateTime? date, DateTime start, DateTime end) {
    if (date == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && day.isBefore(end);
  }

  DateTime _weekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }
}

class _FieldSessionControlTile extends StatelessWidget {
  const _FieldSessionControlTile();

  String _format(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_FieldTrackingState>(
      valueListenable: _fieldTrackingNotifier,
      builder: (context, state, _) {
        final isRunning = state.active && !state.paused;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: appSurface,
            borderRadius: BorderRadius.circular(appRadius),
            border: Border.all(
              color: isRunning ? appBrand : appBorderStrong,
              width: isRunning ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  color: isRunning ? appBrand : appTextSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  _format(state.elapsed),
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                if (!state.active)
                  _FieldSessionButton(
                    label: 'START',
                    icon: Icons.play_arrow_rounded,
                    color: appBrand,
                    onPressed: () async {
                      final started = await _startFieldTracking(context);
                      if (!started && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Bez zgody na lokalizację licznik nie zostanie uruchomiony.',
                            ),
                          ),
                        );
                      }
                    },
                  )
                else ...[
                  _FieldSessionButton(
                    label: state.paused ? 'WZNÓW' : 'PAUZA',
                    icon: state.paused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    color: appTextPrimary,
                    onPressed: state.paused
                        ? () => _resumeFieldTracking()
                        : _pauseFieldTracking,
                  ),
                  const SizedBox(width: 6),
                  _FieldSessionButton(
                    label: 'STOP',
                    icon: Icons.stop_rounded,
                    color: appDanger,
                    onPressed: _stopFieldTracking,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FieldSessionButton extends StatelessWidget {
  const _FieldSessionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18, color: color),
      label: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w900),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class _DashboardBodyPadding extends StatelessWidget {
  const _DashboardBodyPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: child,
    );
  }
}

class _DashboardSectionTitle extends StatelessWidget {
  const _DashboardSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: appTextPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _DashboardPulseStats {
  const _DashboardPulseStats({
    required this.dayType,
    required this.primaryLabel,
    required this.today,
    required this.week,
    required this.month,
  });

  final String dayType;
  final String primaryLabel;
  final _DashboardPulseMetric today;
  final _DashboardPulseMetric week;
  final _DashboardPulseMetric month;
}

class _DashboardPulseMetric {
  const _DashboardPulseMetric({
    required this.value,
    required this.secondaryValue,
  });

  final int value;
  final int secondaryValue;
}

class _DashboardRealizationsSection extends StatelessWidget {
  const _DashboardRealizationsSection({
    required this.clients,
    required this.onOpen,
    required this.onRefresh,
    required this.onClientChanged,
  });

  final List<Client> clients;
  final VoidCallback onOpen;
  final Future<void> Function() onRefresh;
  final ValueChanged<Client> onClientChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(child: _DashboardSectionTitle('Realizacje')),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: appTextSecondary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (clients.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: appPixelPanelDecoration(),
            child: const Text(
              'Brak realizacji w trakcie',
              style: TextStyle(color: appTextSecondary, fontSize: 13),
            ),
          )
        else
          Column(
            children: [
              for (var index = 0; index < clients.length; index++) ...[
                if (index > 0) const SizedBox(height: 10),
                _ClientTile(
                  key: ValueKey('dashboard-realization-${clients[index].id}'),
                  client: clients[index],
                  onClientChanged: onClientChanged,
                  onClientRemoved: (_) => unawaited(onRefresh()),
                  onRestoredToMeeting: () {},
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _DashboardCalendarNotConfiguredTile extends StatelessWidget {
  const _DashboardCalendarNotConfiguredTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(),
      child: const Text(
        'Najpierw skonfiguruj kalendarz, żeby wyświetlić statystyki.',
        style: TextStyle(color: appTextSecondary, fontSize: 13, height: 1.35),
      ),
    );
  }
}

class _DashboardPulseTile extends StatelessWidget {
  const _DashboardPulseTile({required this.stats});

  final _DashboardPulseStats stats;

  @override
  Widget build(BuildContext context) {
    final monthProgress = stats.month.secondaryValue <= 0
        ? 0.0
        : (stats.month.value / stats.month.secondaryValue).clamp(0.0, 1.0);
    final monthProgressPercent = (monthProgress * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DashboardPulsePrimary(
            label: stats.primaryLabel,
            value: stats.today.value,
            secondaryValue: stats.today.secondaryValue,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DashboardPulseMini(
                  label: 'Tydzień',
                  value: stats.week.value,
                  secondaryValue: stats.week.secondaryValue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DashboardPulseMini(
                  label: 'Miesiąc',
                  value: stats.month.value,
                  secondaryValue: stats.month.secondaryValue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: monthProgress,
                    minHeight: 6,
                    backgroundColor: appBorder.withValues(alpha: 0.45),
                    valueColor: const AlwaysStoppedAnimation<Color>(appBrand),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$monthProgressPercent%',
                style: const TextStyle(
                  color: appTextSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardPulsePrimary extends StatelessWidget {
  const _DashboardPulsePrimary({
    required this.label,
    required this.value,
    required this.secondaryValue,
  });

  final String label;
  final int value;
  final int secondaryValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: appInsetPanelDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.toString(),
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            '/',
            style: TextStyle(
              color: appTextSecondary,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                secondaryValue.toString(),
                style: const TextStyle(
                  color: appTextPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Cel',
                style: TextStyle(
                  color: appTextSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardPulseMini extends StatelessWidget {
  const _DashboardPulseMini({
    required this.label,
    required this.value,
    required this.secondaryValue,
  });

  final String label;
  final int value;
  final int secondaryValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: appInsetPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: appTextSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value.toString(),
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '/',
                style: TextStyle(
                  color: appTextSecondary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    secondaryValue.toString(),
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Cel',
                    style: TextStyle(
                      color: appTextSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardList extends StatelessWidget {
  const _DashboardList({
    required this.title,
    required this.emptyText,
    required this.contacts,
    required this.onDelete,
    this.onContactChanged,
    this.leadingIcon,
  });

  final String title;
  final String emptyText;
  final List<Contact> contacts;
  final ValueChanged<Contact> onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (contacts.isEmpty)
          SizedBox(
            width: double.infinity,
            child: Text(
              emptyText,
              style: const TextStyle(color: appTextSecondary),
            ),
          )
        else
          for (var index = 0; index < contacts.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            _RecentContactTile(
              contact: contacts[index],
              onDelete: () => onDelete(contacts[index]),
              onContactChanged: onContactChanged,
              canDelete: true,
            ),
          ],
      ],
    );
  }
}

class _RecentContactTile extends StatefulWidget {
  const _RecentContactTile({
    required this.contact,
    required this.onDelete,
    this.onContactChanged,
    this.canDelete = true,
  });

  final Contact contact;
  final VoidCallback onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final bool canDelete;

  @override
  State<_RecentContactTile> createState() => _RecentContactTileState();
}

class _RecentContactTileState extends State<_RecentContactTile> {
  double _dragOffset = 0;
  late Contact _displayContact;

  @override
  void initState() {
    super.initState();
    _displayContact = widget.contact;
  }

  @override
  void didUpdateWidget(covariant _RecentContactTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contact != widget.contact) {
      _displayContact = widget.contact;
    }
  }

  void _closeActions() {
    setState(() {
      _dragOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final contact = _displayContact;
    final isMeeting = _isMeetingStatus(contact.status);
    final trailingText = isMeeting
        ? (contact.contactTime.length >= 5
              ? contact.contactTime.substring(0, 5)
              : contact.contactTime)
        : '';
    final tile = _ContactDashboardTileContent(
      contact: contact,
      trailingText: trailingText,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final actionsWidth = constraints.maxWidth * 0.3;
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            if (!widget.canDelete) return;
            setState(() {
              final nextOffset = _dragOffset + details.delta.dx;
              _dragOffset = nextOffset.clamp(-actionsWidth, 0);
            });
          },
          onHorizontalDragEnd: (details) async {
            if (!widget.canDelete) return;
            final velocity = details.primaryVelocity ?? 0;
            if (_dragOffset <= -actionsWidth || velocity < -1100) {
              _closeActions();
              await _confirmDelete(context);
            } else {
              _closeActions();
            }
          },
          onHorizontalDragCancel: () {
            if (!widget.canDelete) return;
            _closeActions();
          },
          child: Stack(
            children: [
              if (widget.canDelete)
                Positioned.fill(
                  right: 0,
                  child: _SwipeDeleteActionPane(
                    onPressed: () => _confirmDelete(context),
                  ),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(_dragOffset, 0, 0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    final updatedContact = await showContactDetailsSheet(
                      context,
                      contact,
                    );
                    if (updatedContact == null || !mounted) return;
                    setState(() => _displayContact = updatedContact);
                    widget.onContactChanged?.call(updatedContact);
                  },
                  child: tile,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (!widget.canDelete) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 18, 12, 8),
        title: _DialogTitleWithClose(
          title: 'Czy na pewno chcesz usunąć?',
          onClose: () => Navigator.of(context).pop(false),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: appDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      widget.onDelete();
    } else if (mounted) {
      _closeActions();
    }
  }
}

class _ContactDashboardTileContent extends StatelessWidget {
  const _ContactDashboardTileContent({
    required this.contact,
    required this.trailingText,
  });

  final Contact contact;
  final String trailingText;

  @override
  Widget build(BuildContext context) {
    final isMeeting = _isMeetingStatus(contact.status);
    return Material(
      color: appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            if (isMeeting && trailingText.isNotEmpty) ...[
              Expanded(
                flex: 15,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    trailingText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ] else ...[
              CircleAvatar(
                radius: 18,
                backgroundColor: appBrandSoft,
                foregroundColor: appBrand,
                child: Text(
                  _initials(contact.contactName),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            Expanded(
              flex: isMeeting ? 85 : 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _DashboardContactText(contact: contact),
              ),
            ),
            if (!isMeeting && trailingText.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                trailingText,
                style: const TextStyle(
                  color: appBrand,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardContactText extends StatelessWidget {
  const _DashboardContactText({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final subtitle = _dashboardContactSubtitle(context, contact);
    final isMeeting = _isMeetingStatus(contact.status);
    final locality = isMeeting ? _displayTileContactAddress(contact) : '';
    final intuition = contact.agentIntuition ?? 'unknown';

    if (isMeeting) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  contact.contactName.isEmpty
                      ? 'Bez nazwy'
                      : contact.contactName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (contact.isImportant) ...[
                const SizedBox(width: 5),
                const Icon(
                  Icons.priority_high_rounded,
                  size: 16,
                  color: appDanger,
                ),
              ],
            ],
          ),
          if (locality.isNotEmpty)
            Text(
              locality,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
              style: const TextStyle(color: appTextSecondary, fontSize: 12),
            ),
          ],
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: appTextPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (contact.isImportant) ...[
              const SizedBox(width: 5),
              const Icon(
                Icons.priority_high_rounded,
                size: 16,
                color: appDanger,
              ),
            ],
            if (intuition != 'unknown') ...[
              const SizedBox(width: 5),
              _AgentIntuitionLabel(value: intuition),
            ],
            if (!isMeeting && contact.contactNotification != null) ...[
              const SizedBox(width: 6),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: appDanger,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            if (locality.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(width: 1, height: 14, color: appBorderStrong),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  locality,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  softWrap: true,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: appTextSecondary, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

String _dashboardContactSubtitle(BuildContext context, Contact contact) {
  if (_isMeetingStatus(contact.status)) {
    return contact.note;
  }

  final parts = <String>[];
  if (contact.contactDate != null && contact.contactTime.isNotEmpty) {
    parts.add(_displayDateTime(contact.contactDate!, contact.contactTime));
  } else if (contact.contactNotification != null) {
    parts.add(
      _displayDateTime(
        contact.contactNotification!,
        TimeOfDay.fromDateTime(contact.contactNotification!).format(context),
      ),
    );
  }
  if (contact.address.isNotEmpty) {
    parts.add(_displayTileContactAddress(contact));
  }
  if (contact.note.isNotEmpty) parts.add(contact.note);
  return parts.join(' | ');
}
