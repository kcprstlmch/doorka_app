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
  String? _activeDashboardMeetingId;
  List<String> _dashboardMeetingOrderIds = [];
  List<String> _dashboardContactOrderIds = [];

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboardData();
    _loadCalendarState();
    _loadDashboardPinnedClientIds().then((ids) {
      _dashboardPinnedClientIdsNotifier.value = ids;
    });
    _loadDashboardOrderIds();
    _calendarLayoutRefreshNotifier.addListener(_loadCalendarState);
  }

  @override
  void dispose() {
    _calendarLayoutRefreshNotifier.removeListener(_loadCalendarState);
    super.dispose();
  }

  Future<void> _loadCalendarState() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final kind = await _calendarDayKindForDate(today);
    final configured = await _isCurrentMonthCalendarConfigured();
    if (!mounted) return;
    setState(() {
      _todayCalendarKind = kind;
      _isCalendarConfigured = configured;
    });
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
    });
  }

  bool _isDashboardMeetingOnDay(Contact contact, DateTime day) {
    if (!_isCurrentOrUpcomingMeeting(contact) || contact.contactDate == null) {
      return false;
    }
    return _isSameDay(contact.contactDate!, day);
  }

  bool _isDashboardWeeklyFollowUp(
    Contact contact,
    DateTime weekStart,
    DateTime nextWeekStart,
  ) {
    if (_isMeetingStatus(contact.status) ||
        contact.contactNotification == null) {
      return false;
    }
    final reminder = contact.contactNotification!;
    return !reminder.isBefore(weekStart) && reminder.isBefore(nextWeekStart);
  }

  Future<void> _runDashboardMeetingAction(
    Future<void> Function() action,
  ) async {
    await action();
    if (!mounted) return;
    setState(() => _activeDashboardMeetingId = null);
    await _reload();
  }

  Future<void> _handleDashboardSold(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _sellUnprocessedMeeting(context, meeting),
    );
  }

  Future<void> _handleDashboardNotSold(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _finishNotSoldMeetingFromDashboard(context, meeting),
    );
  }

  Future<void> _handleDashboardPostponed(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _postponeUnprocessedMeetingWithPicker(context, meeting),
    );
  }

  Future<void> _handleDashboardLost(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _deleteUnprocessedMeeting(context, meeting),
    );
  }

  Future<void> _deleteDashboardContact(Contact contact) async {
    await _hideContactFromActiveWork(contact, 'Kontakt usunięty z dashboardu.');
    _reload();
  }

  Future<void> _addDashboardContact() async {
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'contact',
      addToMeetingDefault: true,
    );
    if (saved == true) _reload();
  }

  Future<void> _reorderDashboardMeetings(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    final nextVisible = [...visibleContacts];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedContact = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedContact);
    final nextIds = nextVisible.map((contact) => contact.id).toList();
    setState(() => _dashboardMeetingOrderIds = nextIds);
    await _saveSavedOrderIds(_dashboardMeetingOrderPreferenceKey, nextIds);
  }

  Future<void> _reorderDashboardContacts(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    final nextVisible = [...visibleContacts];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedContact = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedContact);
    final nextIds = nextVisible.map((contact) => contact.id).toList();
    setState(() => _dashboardContactOrderIds = nextIds);
    await _saveSavedOrderIds(_dashboardContactOrderPreferenceKey, nextIds);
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
          final weekStart = _weekStart(today);
          final nextWeekStart = weekStart.add(const Duration(days: 7));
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
          final collectedContacts = data.contacts
              .where(
                (contact) => _isDashboardWeeklyFollowUp(
                  contact,
                  weekStart,
                  nextWeekStart,
                ),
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
          final dashboardMeetings = showTodayMeetings
              ? _sortItemsBySavedOrder(
                  todayMeetings,
                  _dashboardMeetingOrderIds,
                  (contact) => contact.id,
                )
              : _sortItemsBySavedOrder(
                  tomorrowMeetings,
                  _dashboardMeetingOrderIds,
                  (contact) => contact.id,
                );
          final dashboardMeetingsTitle = showTodayMeetings
              ? 'Umówione na dzisiaj'
              : 'Umówione na jutro';
          final dashboardMeetingsEmptyText = showTodayMeetings
              ? 'Brak umówionych spotkań na dzisiaj.'
              : 'Brak umówionych spotkań na jutro.';
          Contact? activeMeeting;
          for (final meeting in todayMeetings) {
            if (meeting.id == _activeDashboardMeetingId) {
              activeMeeting = meeting;
              break;
            }
          }
          final dashboardContacts = _sortItemsBySavedOrder(
            collectedContacts,
            _dashboardContactOrderIds,
            (contact) => contact.id,
          );
          final activeRealizationsCount = data.clients
              .where(_isActiveRealization)
              .length;

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _DashboardBodyPadding(
                  child: _DashboardQuickActionsTile(
                    dayKind: _todayCalendarKind,
                    calendarConfigured: _isCalendarConfigured,
                    activeMeeting: activeMeeting,
                    nextMeeting: todayMeetings.isEmpty
                        ? null
                        : todayMeetings.first,
                    todayMeetingCount: todayMeetings.length,
                    todayScheduledCount: pulseStats.today.value,
                    todaySecondaryCount: pulseStats.today.secondaryValue,
                    onAddContact: _addDashboardContact,
                    onSold: activeMeeting == null
                        ? null
                        : () => _handleDashboardSold(activeMeeting!),
                    onNotSold: activeMeeting == null
                        ? null
                        : () => _handleDashboardNotSold(activeMeeting!),
                    onPostpone: activeMeeting == null
                        ? null
                        : () => _handleDashboardPostponed(activeMeeting!),
                    onLost: activeMeeting == null
                        ? null
                        : () => _handleDashboardLost(activeMeeting!),
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showTodayMeetings) ...[
                        _DashboardSectionTitle(dashboardMeetingsTitle),
                        const SizedBox(height: 6),
                      ],
                      _DashboardList(
                        title: dashboardMeetingsTitle,
                        emptyText: dashboardMeetingsEmptyText,
                        contacts: dashboardMeetings,
                        activeMeetingId: _activeDashboardMeetingId,
                        onToggleActiveMeeting: (meeting) {
                          setState(() {
                            _activeDashboardMeetingId =
                                _activeDashboardMeetingId == meeting.id
                                ? null
                                : meeting.id;
                          });
                        },
                        onDelete: _deleteDashboardContact,
                        onContactChanged: _updateDashboardContact,
                        onReorder: (oldIndex, newIndex) =>
                            _reorderDashboardMeetings(
                              dashboardMeetings,
                              oldIndex,
                              newIndex,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _isCalendarConfigured
                      ? _DashboardPulseTile(stats: pulseStats)
                      : const _DashboardCalendarNotConfiguredTile(),
                ),
                ValueListenableBuilder<Set<String>>(
                  valueListenable: _dashboardPinnedClientIdsNotifier,
                  builder: (context, pinnedClientIds, _) {
                    final pinnedClients = data.clients
                        .where(
                          (client) =>
                              pinnedClientIds.contains(client.id) &&
                              _isActiveRealization(client),
                        )
                        .toList();
                    if (pinnedClients.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      children: [
                        const SizedBox(height: 16),
                        _DashboardBodyPadding(
                          child: Column(
                            children: [
                              for (final client in pinnedClients)
                                _ClientTile(
                                  key: ValueKey(
                                    'dashboard-pinned-${client.id}',
                                  ),
                                  client: client,
                                  onClientChanged: (_) => unawaited(_reload()),
                                  onClientRemoved: (_) => unawaited(_reload()),
                                  onRestoredToMeeting: () =>
                                      unawaited(_reload()),
                                  pinnedToDashboard: true,
                                  onToggleDashboardPin: () async {
                                    final nextIds = {
                                      ..._dashboardPinnedClientIdsNotifier
                                          .value,
                                    }..remove(client.id);
                                    await _saveDashboardPinnedClientIds(
                                      nextIds,
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _DashboardList(
                    title: 'Kontakty na ten tydzień',
                    emptyText: 'Brak ostatnio dodanych kontaktów',
                    contacts: dashboardContacts,
                    leadingIcon: Icons.groups_outlined,
                    onDelete: _deleteDashboardContact,
                    onContactChanged: _updateDashboardContact,
                    onReorder: (oldIndex, newIndex) =>
                        _reorderDashboardContacts(
                          dashboardContacts,
                          oldIndex,
                          newIndex,
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _DashboardRealizationsTile(
                    count: activeRealizationsCount,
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
      primaryLabel:
          (_todayCalendarKind == _CalendarDayKind.sales ||
              _todayCalendarKind == _CalendarDayKind.mixed)
          ? 'Odbyte spotkania'
          : 'Umówione spotkania',
      secondaryLabel:
          (_todayCalendarKind == _CalendarDayKind.sales ||
              _todayCalendarKind == _CalendarDayKind.mixed)
          ? 'Spisane umowy'
          : 'Zebrane kontakty',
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
    if (_todayCalendarKind == _CalendarDayKind.sales ||
        _todayCalendarKind == _CalendarDayKind.mixed) {
      return _DashboardPulseMetric(
        value: _eventsInPeriod(data, start, end, {
          'meeting_not_sold',
          'meeting_missed',
          'contract_signed',
        }),
        secondaryValue: _eventsInPeriod(data, start, end, {'contract_signed'}),
      );
    }

    return _DashboardPulseMetric(
      value: _scheduledMeetingsInPeriod(data, start, end),
      secondaryValue: _eventsInPeriod(data, start, end, {'contact_created'}),
    );
  }

  int _scheduledMeetingsInPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
  ) {
    final scheduled = _eventsInPeriod(data, start, end, {
      'meeting_scheduled',
      'meeting_rescheduled',
    });
    final removed = _eventsInPeriod(data, start, end, {
      'meeting_returned_to_contact',
    });
    return (scheduled - removed).clamp(0, scheduled);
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
              _isDateInPeriod(event.createdAt, start, end),
        )
        .length;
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

class _DashboardQuickActionsTile extends StatelessWidget {
  const _DashboardQuickActionsTile({
    required this.dayKind,
    required this.calendarConfigured,
    required this.activeMeeting,
    required this.nextMeeting,
    required this.todayMeetingCount,
    required this.todayScheduledCount,
    required this.todaySecondaryCount,
    required this.onAddContact,
    required this.onSold,
    required this.onNotSold,
    required this.onPostpone,
    required this.onLost,
  });

  final _CalendarDayKind dayKind;
  final bool calendarConfigured;
  final Contact? activeMeeting;
  final Contact? nextMeeting;
  final int todayMeetingCount;
  final int todayScheduledCount;
  final int todaySecondaryCount;
  final VoidCallback onAddContact;
  final VoidCallback? onSold;
  final VoidCallback? onNotSold;
  final VoidCallback? onPostpone;
  final VoidCallback? onLost;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 245,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black,
            border: Border.all(color: appBorderStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/active-lead-session-bg.webp',
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(color: Colors.black.withValues(alpha: 0.74)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 60, 10, 40),
                child: _DashboardDayTileContent(
                  dayKind: dayKind,
                  calendarConfigured: calendarConfigured,
                  activeMeeting: activeMeeting,
                  nextMeeting: nextMeeting,
                  todayMeetingCount: todayMeetingCount,
                  todayScheduledCount: todayScheduledCount,
                  todaySecondaryCount: todaySecondaryCount,
                  onAddContact: onAddContact,
                  onSold: onSold,
                  onNotSold: onNotSold,
                  onPostpone: onPostpone,
                  onLost: onLost,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardDayTileContent extends StatelessWidget {
  const _DashboardDayTileContent({
    required this.dayKind,
    required this.calendarConfigured,
    required this.activeMeeting,
    required this.nextMeeting,
    required this.todayMeetingCount,
    required this.todayScheduledCount,
    required this.todaySecondaryCount,
    required this.onAddContact,
    required this.onSold,
    required this.onNotSold,
    required this.onPostpone,
    required this.onLost,
  });

  final _CalendarDayKind dayKind;
  final bool calendarConfigured;
  final Contact? activeMeeting;
  final Contact? nextMeeting;
  final int todayMeetingCount;
  final int todayScheduledCount;
  final int todaySecondaryCount;
  final VoidCallback onAddContact;
  final VoidCallback? onSold;
  final VoidCallback? onNotSold;
  final VoidCallback? onPostpone;
  final VoidCallback? onLost;

  String _meetingTime(Contact meeting) {
    final time = meeting.contactTime.trim();
    if (time.length >= 5) return time.substring(0, 5);
    return time.isEmpty ? '--:--' : time;
  }

  @override
  Widget build(BuildContext context) {
    if (!calendarConfigured) {
      return const _DashboardDayMessage(
        title: 'Skonfiguruj kalendarz pracy',
        subtitle:
            'Ustaw kalendarz, żeby Dashboard wiedział, co robisz dzisiaj.',
      );
    }

    if (dayKind == _CalendarDayKind.off || dayKind == _CalendarDayKind.empty) {
      return const _DashboardDayMessage(
        title: 'Dzisiaj dzień wolny',
        subtitle: 'Odpocznij spokojnie. Praca wróci w kolejnym dniu roboczym.',
      );
    }

    if (dayKind == _CalendarDayKind.lead) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Dzisiaj leadowanie',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$todayScheduledCount umówionych • $todaySecondaryCount kontaktów',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 190,
                child: _DashboardQuickActionButton(
                  label: 'Dodaj kontakt',
                  icon: Icons.person_add_alt_1_outlined,
                  onPressed: onAddContact,
                  backgroundColor: const Color(0xFFCFE9D6),
                  foregroundColor: const Color(0xFF1E6B36),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (activeMeeting != null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 330),
          child: Row(
            children: [
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Spisana umowa',
                  icon: Icons.check_circle_outline,
                  onPressed: onSold,
                  backgroundColor: const Color(0xFFCFE9D6),
                  foregroundColor: const Color(0xFF1E6B36),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Nie sprzedane',
                  icon: Icons.warning_amber_rounded,
                  onPressed: onNotSold,
                  backgroundColor: const Color(0xFFF7E7AE),
                  foregroundColor: const Color(0xFF755400),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Przełożone',
                  icon: Icons.redo_rounded,
                  onPressed: onPostpone,
                  backgroundColor: const Color(0xFFCFE0F4),
                  foregroundColor: const Color(0xFF1D5E9D),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Spad',
                  icon: Icons.close_rounded,
                  onPressed: onLost,
                  backgroundColor: const Color(0xFFF1CACA),
                  foregroundColor: const Color(0xFF9E2B2B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final meeting = nextMeeting;
    if (meeting == null) {
      return const _DashboardDayMessage(
        title: 'Dzisiaj spotkania',
        subtitle: 'Nie masz jeszcze spotkania na dzisiaj.',
      );
    }

    return _DashboardDayMessage(
      title: 'Dzisiaj spotkania',
      subtitle:
          'Najbliższe: ${_meetingTime(meeting)} • ${meeting.contactName.isEmpty ? 'Bez nazwy' : meeting.contactName}',
      footer: '$todayMeetingCount spotkań na dzisiaj',
    );
  }
}

class _DashboardDayMessage extends StatelessWidget {
  const _DashboardDayMessage({
    required this.title,
    required this.subtitle,
    this.footer,
  });

  final String title;
  final String subtitle;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.18,
              ),
            ),
            if (footer != null) ...[
              const SizedBox(height: 8),
              Text(
                footer!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardQuickActionButton extends StatelessWidget {
  const _DashboardQuickActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(58),
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: foregroundColor),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardPulseStats {
  const _DashboardPulseStats({
    required this.dayType,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.today,
    required this.week,
    required this.month,
  });

  final String dayType;
  final String primaryLabel;
  final String secondaryLabel;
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

class _DashboardRealizationsTile extends StatelessWidget {
  const _DashboardRealizationsTile({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final hasRealizations = count > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(5),
      decoration: appPixelPanelDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              hasRealizations ? 'Realizacji' : 'Nie ma realizacji w tym czasie',
              style: const TextStyle(color: appTextSecondary, fontSize: 13),
            ),
          ),
          if (hasRealizations)
            Text(
              count.toString(),
              style: const TextStyle(color: appTextSecondary, fontSize: 13),
            ),
        ],
      ),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DashboardPulsePrimary(
            label: stats.primaryLabel,
            value: stats.today.value,
            secondaryLabel: stats.secondaryLabel,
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
        ],
      ),
    );
  }
}

class _DashboardPulsePrimary extends StatelessWidget {
  const _DashboardPulsePrimary({
    required this.label,
    required this.value,
    required this.secondaryLabel,
    required this.secondaryValue,
  });

  final String label;
  final int value;
  final String secondaryLabel;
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
          Container(width: 1, height: 42, color: appBorderStrong),
          const SizedBox(width: 12),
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
              Text(
                secondaryLabel,
                textAlign: TextAlign.right,
                style: const TextStyle(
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
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            '$value / $secondaryValue',
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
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
    this.activeMeetingId,
    this.onToggleActiveMeeting,
    this.leadingIcon,
    this.onReorder,
  });

  final String title;
  final String emptyText;
  final List<Contact> contacts;
  final ValueChanged<Contact> onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final String? activeMeetingId;
  final ValueChanged<Contact>? onToggleActiveMeeting;
  final IconData? leadingIcon;
  final ReorderCallback? onReorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: appPixelPanelDecoration(),
      child: Column(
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
          else if (onReorder == null)
            for (var index = 0; index < contacts.length; index++) ...[
              if (index > 0)
                const Divider(height: 10, thickness: 1, color: appBorder),
              _RecentContactTile(
                contact: contacts[index],
                onDelete: () => onDelete(contacts[index]),
                onContactChanged: onContactChanged,
                canDelete: true,
                meetingActive: contacts[index].id == activeMeetingId,
                onToggleMeetingActive: onToggleActiveMeeting == null
                    ? null
                    : () => onToggleActiveMeeting!(contacts[index]),
              ),
            ]
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: onReorder!,
              proxyDecorator: _reorderProxyDecorator,
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return Stack(
                  key: ValueKey('dashboard-reorder-${contact.id}'),
                  children: [
                    _RecentContactTile(
                      contact: contact,
                      onDelete: () => onDelete(contact),
                      onContactChanged: onContactChanged,
                      canDelete: true,
                      meetingActive: contact.id == activeMeetingId,
                      onToggleMeetingActive: onToggleActiveMeeting == null
                          ? null
                          : () => onToggleActiveMeeting!(contact),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: ReorderableDragStartListener(
                        index: index,
                        child: const _ReorderDragHandle(),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RecentContactTile extends StatefulWidget {
  const _RecentContactTile({
    required this.contact,
    required this.onDelete,
    this.onContactChanged,
    this.canDelete = true,
    this.meetingActive = false,
    this.onToggleMeetingActive,
  });

  final Contact contact;
  final VoidCallback onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final bool canDelete;
  final bool meetingActive;
  final VoidCallback? onToggleMeetingActive;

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
      trailingActionIcon: isMeeting && widget.onToggleMeetingActive != null
          ? (widget.meetingActive
                ? Icons.stop_rounded
                : Icons.play_arrow_rounded)
          : null,
      trailingActionTooltip: widget.meetingActive
          ? 'Zakończ rozliczanie'
          : 'Rozlicz spotkanie',
      onTrailingAction: widget.onToggleMeetingActive,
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
          title: 'Usunąć kontakt na stałe?',
          onClose: () => Navigator.of(context).pop(false),
        ),
        content: const Text('Kontakt zostanie usunięty z aplikacji.'),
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
    this.trailingActionIcon,
    this.trailingActionTooltip,
    this.onTrailingAction,
  });

  final Contact contact;
  final String trailingText;
  final IconData? trailingActionIcon;
  final String? trailingActionTooltip;
  final VoidCallback? onTrailingAction;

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
              flex: isMeeting ? 70 : 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _DashboardContactText(contact: contact),
              ),
            ),
            if (isMeeting &&
                trailingActionIcon != null &&
                onTrailingAction != null) ...[
              const SizedBox(width: 8),
              Expanded(
                flex: 15,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: IconButton(
                      tooltip: trailingActionTooltip,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      onPressed: onTrailingAction,
                      icon: Icon(
                        trailingActionIcon,
                        color: const Color(0xFF1E6B36),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
            if (!isMeeting &&
                trailingActionIcon != null &&
                onTrailingAction != null) ...[
              const SizedBox(width: 4),
              SizedBox(
                width: 34,
                height: 34,
                child: IconButton(
                  tooltip: trailingActionTooltip,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  onPressed: onTrailingAction,
                  icon: Icon(
                    trailingActionIcon,
                    color: appTextPrimary,
                    size: 24,
                  ),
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
    final city = isMeeting ? _addressCity(contact.address) : '';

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
            if (city.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(width: 1, height: 14, color: appBorderStrong),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 12,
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
  if (contact.address.isNotEmpty) parts.add(contact.address);
  if (contact.note.isNotEmpty) parts.add(contact.note);
  return parts.join(' | ');
}
