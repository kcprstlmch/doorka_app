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
    required this.contactEvents,
    required this.leadSessions,
  });

  final List<Contact> contacts;
  final List<Contact> statsContacts;
  final List<ContactEvent> contactEvents;
  final List<Map<String, dynamic>> leadSessions;
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<_DashboardData> _dashboardFuture;
  _CalendarDayKind _todayCalendarKind = _CalendarDayKind.off;
  bool _isCalendarConfigured = false;
  final Map<int, _CalendarDayKind> _currentMonthDayKinds = {};
  _DashboardLayout _layout = _DashboardLayout();
  bool _savingCollapse = false;
  String _dashboardSearch = '';

  bool contactMatchesSearch(Contact contact, String query) {
    final text = _normalizeContactSearch(
      '${contact.contactName} ${contact.phone} ${contact.address} ${contact.note}',
    );
    final normalized = _normalizeContactSearch(query.trim());
    final digits = query.replaceAll(RegExp(r'\D'), '');
    return text.contains(normalized) ||
        (digits.isNotEmpty &&
            contact.phone.replaceAll(RegExp(r'\D'), '').contains(digits));
  }

  Future<void> _toggleSection(String id) async {
    if (_savingCollapse) return;
    final previous = _layout;
    final key = _dashboardLayoutKey();
    final collapsed = Set<String>.of(previous.collapsed);
    if (!collapsed.remove(id)) collapsed.add(id);
    final next = _DashboardLayout(
      order: List.of(previous.order),
      hidden: Set.of(previous.hidden),
      collapsed: collapsed,
    );
    setState(() {
      _layout = next;
      _savingCollapse = true;
    });
    try {
      await _saveDashboardLayout(key, next);
    } catch (_) {
      if (!mounted || key != _dashboardLayoutKey()) return;
      setState(() => _layout = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się zapisać układu.')),
      );
    } finally {
      if (mounted) setState(() => _savingCollapse = false);
    }
  }

  Future<void> _loadLayout() async {
    final key = _dashboardLayoutKey();
    final layout = await _loadDashboardLayout(key);
    if (!mounted || key != _dashboardLayoutKey()) return;
    setState(() => _layout = layout);
  }

  Widget _searchSection(List<Contact> contacts) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _DashboardBodyPadding(
        child: Padding(
          padding: EdgeInsets.zero,
          child: TextField(
            onChanged: (value) => setState(() => _dashboardSearch = value),
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w300,
              color: context.appColors.textSecondary,
            ),
            decoration: InputDecoration(
              hintText: 'Kliknij sekcję, aby wyszukać',
              hintStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: context.appColors.textSecondary,
              ),
              // Filled Material fields add another 4 px before the text.
              contentPadding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
              suffixIconConstraints: const BoxConstraints.tightFor(
                width: 46,
                height: 48,
              ),
              suffixIcon: Icon(
                Icons.search,
                size: 22,
                color: context.appColors.textSecondary,
              ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(
                  color: context.appColors.border,
                  width: 1,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(
                  color: context.appColors.border,
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(
                  color: context.appColors.brand,
                  width: 1,
                ),
              ),
            ),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
        ),
      ),
      if (_dashboardSearch.trim().isNotEmpty)
        _DashboardBodyPadding(
          child: Column(
            children: [
              for (final contact in contacts.where(
                (item) => contactMatchesSearch(item, _dashboardSearch),
              ))
                ListTile(
                  title: Text(contact.contactName),
                  subtitle: Text(contact.phone),
                  onTap: () async {
                    final updated = await showContactDetailsSheet(
                      context,
                      contact,
                    );
                    if (updated != null) _updateDashboardContact(updated);
                  },
                ),
              if (!contacts.any(
                (item) => contactMatchesSearch(item, _dashboardSearch),
              ))
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Brak wyników'),
                ),
            ],
          ),
        ),
    ],
  );

  Widget _planner(Map<String, Widget> sections, List<Contact> contacts) {
    sections = {
      'voice_notes': const _DashboardBodyPadding(child: DashboardVoiceNotes()),
      'text_notes': _DashboardBodyPadding(
        child: DashboardTextNotes(
          agentId: Supabase.instance.client.auth.currentUser?.id ?? '',
        ),
      ),
      'search': _searchSection(contacts),
      'route_plan': const _DashboardBodyPadding(child: _DashboardRouteTile()),
      ...sections,
    };
    final order = List<String>.of(_layout.order);
    if (!order.contains('voice_notes')) order.insert(0, 'voice_notes');
    if (!order.contains('text_notes')) {
      order.insert(order.indexOf('voice_notes') + 1, 'text_notes');
    }
    if (!order.contains('route_plan')) {
      final searchIndex = order.indexOf('search');
      order.insert(searchIndex < 0 ? 0 : searchIndex + 1, 'route_plan');
    }
    order.removeWhere((id) => id == 'realizations');
    order.remove('field');
    order.insert(0, 'field');
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final id in order)
          if ((!_layout.hidden.contains(id) ||
                  _requiredDashboardSections.contains(id)) &&
              sections.containsKey(id))
            Padding(
              key: ValueKey('dashboard-section-$id'),
              padding: const EdgeInsets.only(top: 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: sections[id]!,
              ),
            ),
      ],
    );
  }

  Widget _pendingDashboard(Widget status) => ListView(
    padding: const EdgeInsets.only(bottom: 96),
    children: [
      const Padding(
        key: ValueKey('dashboard-section-voice_notes'),
        padding: EdgeInsets.only(top: 14),
        child: _DashboardBodyPadding(child: DashboardVoiceNotes()),
      ),
      Padding(padding: const EdgeInsets.all(20), child: status),
    ],
  );

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboardData();
    _loadCalendarState();
    _loadLayout();
    _dashboardLayoutRefreshNotifier.addListener(_loadLayout);
    _authRefreshNotifier.addListener(_loadLayout);
    _calendarLayoutRefreshNotifier.addListener(_loadCalendarState);
    _contactsRefreshNotifier.addListener(_reload);
    _statsRefreshNotifier.addListener(_reload);
  }

  @override
  void dispose() {
    _dashboardLayoutRefreshNotifier.removeListener(_loadLayout);
    _authRefreshNotifier.removeListener(_loadLayout);
    _calendarLayoutRefreshNotifier.removeListener(_loadCalendarState);
    _contactsRefreshNotifier.removeListener(_reload);
    _statsRefreshNotifier.removeListener(_reload);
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

  Future<_DashboardData> _fetchDashboardData() async {
    final userId = _supabase.auth.currentUser?.id;
    final contacts = await _fetchActiveContacts();
    final statsContactsQuery = _supabase.from('contacts').select();
    final contactEventsFuture = _fetchContactStatisticsEvents(userId: userId);
    final statsContactsData = userId == null
        ? await statsContactsQuery
        : await statsContactsQuery.eq('agent_id', userId);
    final contactEvents = await contactEventsFuture;
    final leadSessions = await _fetchLeadSessionsForDashboard();

    final statsContacts = _contactsFromSupabaseData(statsContactsData);
    return _DashboardData(
      contacts: contacts,
      statsContacts: statsContacts,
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
            contactEvents: data.contactEvents,
            leadSessions: data.leadSessions,
          ),
        );
      });
      unawaited(_reload());
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: FutureBuilder<_DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _pendingDashboard(
              const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return _pendingDashboard(
              _EmptyState(
                icon: Icons.error_outline,
                text: 'Nie udało się pobrać danych startowych.',
                detail: snapshot.error.toString(),
              ),
            );
          }

          final data =
              snapshot.data ??
              const _DashboardData(
                contacts: [],
                statsContacts: [],
                contactEvents: [],
                leadSessions: [],
              );
          final overdueMeetings = data.contacts.where((contact) {
            return _isUnprocessedMeeting(contact);
          }).toList();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _unprocessedMeetingsNotifier.value = overdueMeetings.length;
          });
          final pulseStats = _buildDashboardPulseStats(data);
          return RefreshIndicator(
            onRefresh: _reload,
            child: _planner({
              'field': const _DashboardBodyPadding(
                child: _FieldSessionControlTile(),
              ),
              'stats': _DashboardBodyPadding(
                child: _isCalendarConfigured
                    ? _DashboardPulseTile(stats: pulseStats)
                    : const _DashboardCalendarNotConfiguredTile(),
              ),
            }, data.contacts),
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
        return DecoratedBox(
          key: const ValueKey('field-session-panel'),
          decoration: BoxDecoration(
            color: context.appColors.textSecondary,
            borderRadius: BorderRadius.circular(6),
            border: DashboardFlatSection.of(context)
                ? null
                : Border.all(color: context.appColors.textSecondary, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 22, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    _format(state.elapsed),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  if (!state.active)
                    IconButton(
                      tooltip: 'Start',
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerRight,
                      style: IconButton.styleFrom(
                        minimumSize: const Size(22, 22),
                        maximumSize: const Size(22, 22),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        Icons.play_circle_fill,
                        size: 22,
                        color: Colors.white,
                      ),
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
                      color: Colors.white,
                      onPressed: state.paused
                          ? () => _resumeFieldTracking()
                          : _pauseFieldTracking,
                    ),
                    const SizedBox(width: 6),
                    _FieldSessionButton(
                      label: 'STOP',
                      icon: Icons.stop_rounded,
                      color: Colors.white,
                      onPressed: _stopFieldTracking,
                    ),
                  ],
                ],
              ),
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
    this.showBorder = true,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: appIconSize, color: color),
      label: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: showBorder ? BorderSide(color: color) : BorderSide.none,
        padding: EdgeInsets.symmetric(
          horizontal: DashboardFlatSection.of(context) ? 0 : 10,
          vertical: 8,
        ),
        minimumSize: const Size(0, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class DashboardImportantContacts extends StatelessWidget {
  const DashboardImportantContacts({
    super.key,
    required this.contacts,
    required this.onContactChanged,
  });
  final List<Contact> contacts;
  final ValueChanged<Contact> onContactChanged;

  @override
  Widget build(BuildContext context) => contacts.isEmpty
      ? Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            border: Border.all(color: context.appColors.border, width: 1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Dodaj kontakt do ulubionych, aby go wyświetlić',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w300,
                    color: context.appColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.star,
                size: 22,
                color: context.appColors.textSecondary,
              ),
            ],
          ),
        )
      : Container(
          key: const ValueKey('important-contacts-group'),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(6),
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: context.appColors.danger.withValues(alpha: 0.4),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: DashboardFlatSection(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < contacts.length; index++) ...[
                  if (index > 0)
                    FractionallySizedBox(
                      widthFactor: 0.9,
                      alignment: Alignment.center,
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: context.appColors.border,
                      ),
                    ),
                  _RecentContactTile(
                    contact: contacts[index],
                    onContactChanged: onContactChanged,
                    canDelete: false,
                    onDelete: () async {},
                  ),
                ],
              ],
            ),
          ),
        );
}

class _DashboardRouteTile extends StatelessWidget {
  const _DashboardRouteTile();

  @override
  Widget build(BuildContext context) => Material(
    color: context.appColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: DashboardFlatSection.of(context)
          ? BorderSide.none
          : BorderSide(color: context.appColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: const ValueKey('dashboard-plan-route'),
      onTap: () => _BottomNavController.maybeOf(context)?.jumpTo(3),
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
                    'Kliknij sekcję, aby zaplanować trasę',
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
                _BottomNavBarState._items[3].icon,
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

class _DashboardBodyPadding extends StatelessWidget {
  const _DashboardBodyPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: DashboardFlatSection.of(context) ? 0 : 20,
      ),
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
      style: TextStyle(
        color: context.appColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w700,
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

class _DashboardCalendarNotConfiguredTile extends StatelessWidget {
  const _DashboardCalendarNotConfiguredTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: appPixelPanelDecoration(
        context,
        borderColor: context.appColors.border,
      ).copyWith(borderRadius: BorderRadius.circular(6)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Skonfiguruj kalendarz, aby wyświetlić statystyki.',
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w300,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.bar_chart,
            size: 22,
            color: context.appColors.textSecondary,
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: appPixelPanelDecoration(
        context,
        borderColor: context.appColors.border,
      ).copyWith(borderRadius: BorderRadius.circular(6)),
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
                    backgroundColor: context.appColors.border.withValues(
                      alpha: 0.45,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      context.appColors.brand,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$monthProgressPercent%',
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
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
      padding: EdgeInsets.symmetric(
        horizontal: DashboardFlatSection.of(context) ? 0 : 12,
        vertical: 12,
      ),
      decoration: appInsetPanelDecoration(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.toString(),
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '/',
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                secondaryValue.toString(),
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Cel',
                style: TextStyle(
                  color: context.appColors.textSecondary,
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
      padding: EdgeInsets.symmetric(
        horizontal: DashboardFlatSection.of(context) ? 0 : 10,
        vertical: 9,
      ),
      decoration: appInsetPanelDecoration(context),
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
                      style: TextStyle(
                        color: context.appColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value.toString(),
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '/',
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    secondaryValue.toString(),
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Cel',
                    style: TextStyle(
                      color: context.appColors.textSecondary,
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
  final Future<void> Function(Contact) onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (contacts.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: DashboardFlatSection.of(context) ? 12 : 0,
              vertical: DashboardFlatSection.of(context) ? 10 : 0,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                emptyText,
                style: TextStyle(color: context.appColors.textSecondary),
              ),
            ),
          )
        else
          for (var index = 0; index < contacts.length; index++) ...[
            if (index > 0)
              if (DashboardFlatSection.of(context))
                Divider(
                  height: 1,
                  thickness: 1,
                  color: context.appColors.borderStrong,
                )
              else
                const SizedBox(height: 10),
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
  final Future<void> Function() onDelete;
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

    if (!isMeeting) {
      return InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => unawaited(_openDetails(context)),
        onLongPress: () {},
        child: tile,
      );
    }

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
                  borderRadius: BorderRadius.circular(6),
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

  Future<void> _openDetails(BuildContext context) async {
    final updated = await showContactDetailsSheet(context, _displayContact);
    if (updated == null || !mounted) return;
    setState(() => _displayContact = updated);
    widget.onContactChanged?.call(updated);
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
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.dangerFill,
            ),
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
      color: context.appColors.surfaceSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: DashboardFlatSection.of(context)
            ? BorderSide.none
            : BorderSide(color: context.appColors.border, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: !isMeeting
            ? DashboardContactInfoRow(contact: contact)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                      style: TextStyle(
                        color: context.appColors.brand,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class DashboardContactInfoRow extends StatelessWidget {
  const DashboardContactInfoRow({super.key, required this.contact});
  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final date = contact.contactDate ?? contact.contactNotification;
    final time = date == null
        ? contact.contactTime
        : _displayDateTime(
            date,
            contact.contactTime.isNotEmpty
                ? contact.contactTime
                : TimeOfDay.fromDateTime(date).format(context),
          );
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0, constraints.maxWidth - 141),
            ),
            child: Text(
              contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.appColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _DashboardInfoIcon(
            icon: Icons.schedule,
            label: 'Godzina',
            value: time,
          ),
          const SizedBox(width: 4),
          _DashboardInfoIcon(
            icon: Icons.sticky_note_2_outlined,
            label: 'Notatka',
            value: contact.note,
          ),
          const Spacer(),
          const SizedBox(width: 6),
          SizedBox(
            key: const ValueKey('dashboard-contact-actions-divider'),
            width: 1,
            height: 16,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                4,
                (_) => Container(
                  width: 1,
                  height: 2.5,
                  color: context.appColors.border,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _DashboardInfoIcon(
            icon: Icons.phone_outlined,
            label: 'Telefon',
            value: contact.phone,
            alignment: Alignment.centerRight,
          ),
          const SizedBox(width: 4),
          _DashboardInfoIcon(
            icon: Icons.location_on_outlined,
            label: 'Adres',
            value: _displayTileContactAddress(contact),
            alignment: Alignment.centerRight,
          ),
        ],
      ),
    );
  }
}

class _DashboardInfoIcon extends StatefulWidget {
  const _DashboardInfoIcon({
    required this.icon,
    required this.label,
    required this.value,
    this.alignment = Alignment.center,
    this.iconSize = 22,
  });
  final IconData icon;
  final String label;
  final String value;
  final Alignment alignment;
  final double iconSize;

  @override
  State<_DashboardInfoIcon> createState() => _DashboardInfoIconState();
}

class _DashboardInfoIconState extends State<_DashboardInfoIcon> {
  final _controller = OverlayPortalController();
  final _group = Object();
  double _left = 0;
  double _top = 0;
  double _width = 0;

  String get _message =>
      widget.value.trim().isEmpty ? 'Brak informacji' : widget.value;
  TextStyle get _popupStyle => TextStyle(
    inherit: false,
    fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 1.25,
    color: context.appColors.textPrimary,
  );

  void _toggle() {
    if (_controller.isShowing) {
      _controller.hide();
      return;
    }
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final maxWidth = math.min(280.0, overlay.size.width - 24);
    final painter = TextPainter(
      text: TextSpan(text: _message, style: _popupStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: maxWidth - 20);
    _width = math.min(maxWidth, painter.width.ceilToDouble() + 20);
    _left = (origin.dx + box.size.width / 2 - _width / 2).clamp(
      12.0,
      overlay.size.width - _width - 12,
    );
    _top = math.max(
      MediaQuery.paddingOf(context).top + 8,
      origin.dy - painter.height - 20 - 8,
    );
    painter.dispose();
    _controller.show();
  }

  @override
  Widget build(BuildContext context) => TapRegion(
    groupId: _group,
    onTapOutside: (_) => _controller.hide(),
    child: OverlayPortal(
      controller: _controller,
      overlayChildBuilder: (context) => Positioned(
        left: _left,
        top: _top,
        width: _width,
        child: TapRegion(
          groupId: _group,
          child: Material(
            elevation: 4,
            color: context.appColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: BorderSide(color: context.appColors.borderStrong),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(_message, style: _popupStyle),
            ),
          ),
        ),
      ),
      child: Semantics(
        label: widget.label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: SizedBox(
            width: 28,
            height: 28,
            child: OverflowBox(
              alignment: widget.alignment,
              minWidth: widget.iconSize,
              maxWidth: widget.iconSize,
              minHeight: widget.iconSize,
              maxHeight: widget.iconSize,
              child: Transform.flip(
                flipX: widget.icon == Icons.phone_outlined,
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: widget.icon == Icons.location_on_outlined
                      ? context.appColors.warning
                      : widget.icon == Icons.phone_outlined
                      ? context.appColors.brand
                      : context.appColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DashboardContactText extends StatelessWidget {
  const _DashboardContactText({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final subtitle = _dashboardContactSubtitle(context, contact);
    final isMeeting = _isMeetingStatus(contact.status);
    final locality = isMeeting ? _displayTileContactAddress(contact) : '';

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
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (locality.isNotEmpty)
            Text(
              locality,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 12,
              ),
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
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (locality.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                width: 1,
                height: 14,
                color: context.appColors.borderStrong,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  locality,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  softWrap: true,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 12,
            ),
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
