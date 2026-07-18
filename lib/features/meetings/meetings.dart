part of '../../main.dart';

class MeetingsPage extends StatefulWidget {
  const MeetingsPage({super.key});

  @override
  State<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends State<MeetingsPage> {
  late Future<List<Contact>> _meetingsFuture;
  List<Contact> _meetingsCache = [];
  int _meetingTilesResetSignal = 0;
  DateTime? _selectedMeetingDay;
  List<String> _meetingOrderIds = [];

  @override
  void initState() {
    super.initState();
    _meetingsFuture = _fetchMeetings();
    _loadMeetingOrderIds();
    _meetingsRequestedDayNotifier.addListener(_applyRequestedMeetingDay);
    _statsRefreshNotifier.addListener(_statsRefreshListener);
  }

  @override
  void dispose() {
    _meetingsRequestedDayNotifier.removeListener(_applyRequestedMeetingDay);
    _statsRefreshNotifier.removeListener(_statsRefreshListener);
    super.dispose();
  }

  void _statsRefreshListener() {
    unawaited(_reload());
  }

  void _applyRequestedMeetingDay() {
    final requestedDay = _meetingsRequestedDayNotifier.value;
    if (requestedDay == null || !mounted) return;
    setState(() {
      _selectedMeetingDay = DateTime(
        requestedDay.year,
        requestedDay.month,
        requestedDay.day,
      );
    });
  }

  Future<void> _loadMeetingOrderIds() async {
    final ids = await _loadSavedOrderIds(_meetingOrderPreferenceKey);
    if (!mounted) return;
    setState(() {
      _meetingOrderIds = ids;
      if (_meetingsCache.isNotEmpty) {
        _meetingsCache = _sortItemsBySavedOrder(
          _meetingsCache,
          ids,
          (meeting) => meeting.id,
        );
        _meetingsFuture = Future.value(_meetingsCache);
      }
    });
  }

  Future<List<Contact>> _fetchMeetings() async {
    final contacts = await _fetchActiveContacts();
    final meetings = _deduplicateMeetings(
      contacts
          .where(
            (contact) =>
                _isCurrentOrUpcomingMeeting(contact) ||
                _isUnprocessedMeeting(contact),
          )
          .toList(),
    )..sort((a, b) => _compareContactsByDateAndTime(a, b, newestFirst: false));
    _meetingsCache = _sortItemsBySavedOrder(
      meetings,
      _meetingOrderIds,
      (meeting) => meeting.id,
    );
    final requestedDay = _meetingsRequestedDayNotifier.value;
    _selectedMeetingDay = requestedDay == null
        ? _normalizedSelectedMeetingDay(meetings)
        : DateTime(requestedDay.year, requestedDay.month, requestedDay.day);
    return _meetingsCache;
  }

  Future<void> _reload() async {
    if (!mounted) return;
    try {
      final previousIds = _meetingsCache.map((meeting) => meeting.id).toSet();
      final meetings = await _fetchMeetings().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      final newMeetings = meetings
          .where((meeting) => !previousIds.contains(meeting.id))
          .toList();
      Contact? newMeeting;
      for (final meeting in newMeetings) {
        final latestDate = newMeeting?.contactDate ?? DateTime(1900);
        final meetingDate = meeting.contactDate ?? DateTime(1900);
        if (newMeeting == null || meetingDate.isAfter(latestDate)) {
          newMeeting = meeting;
        }
      }
      if (newMeeting?.contactDate != null) {
        _selectedMeetingDay = DateTime(
          newMeeting!.contactDate!.year,
          newMeeting.contactDate!.month,
          newMeeting.contactDate!.day,
        );
      }
      setState(() => _meetingsFuture = Future.value(meetings));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  Future<void> _addMeeting() async {
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'scheduled_meeting',
    );
    if (saved == true) await _reload();
  }

  void _resetOpenMeetingTiles() {
    if (!mounted) return;
    setState(() => _meetingTilesResetSignal++);
  }

  void _updateMeetingInList(Contact updatedContact) {
    if (updatedContact.status == 'signed_contract' ||
        updatedContact.status == 'meeting_done') {
      final nextMeetings = _meetingsCache
          .where((contact) => contact.id != updatedContact.id)
          .toList();
      setState(() {
        _meetingsCache = nextMeetings;
        _meetingsFuture = Future.value(nextMeetings);
      });
      return;
    }

    if (!_isMeetingStatus(updatedContact.status)) {
      final nextMeetings = _meetingsCache
          .where((contact) => contact.id != updatedContact.id)
          .toList();
      if (mounted) {
        setState(() {
          _meetingsCache = nextMeetings;
          _meetingsFuture = Future.value(nextMeetings);
        });
      }
      _contactsRefreshNotifier.value++;
      return;
    }

    final hadMeeting = _meetingsCache.any(
      (contact) => contact.id == updatedContact.id,
    );
    final nextMeetings = hadMeeting
        ? [
            for (final contact in _meetingsCache)
              if (contact.id == updatedContact.id) updatedContact else contact,
          ]
        : [..._meetingsCache, updatedContact];
    nextMeetings.sort(
      (a, b) => _compareContactsByDateAndTime(a, b, newestFirst: false),
    );
    final orderedMeetings = _sortItemsBySavedOrder(
      nextMeetings,
      _meetingOrderIds,
      (meeting) => meeting.id,
    );

    setState(() {
      _meetingsCache = orderedMeetings;
      _selectedMeetingDay = _normalizedSelectedMeetingDay(orderedMeetings);
      _meetingsFuture = Future.value(orderedMeetings);
    });
  }

  DateTime? _normalizedSelectedMeetingDay(List<Contact> meetings) {
    final days = _meetingDaysFor(meetings);
    if (days.isEmpty) return null;
    final selected = _selectedMeetingDay;
    if (selected != null && days.any((day) => _isSameDay(day, selected))) {
      return DateTime(selected.year, selected.month, selected.day);
    }
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    return days.firstWhere(
      (day) => !day.isBefore(todayOnly),
      orElse: () => days.first,
    );
  }

  List<DateTime> _meetingDaysFor(List<Contact> meetings) {
    final days = <DateTime>[];
    for (final meeting in meetings) {
      final date = meeting.contactDate;
      if (date == null) continue;
      final day = DateTime(date.year, date.month, date.day);
      if (!days.any((item) => _isSameDay(item, day))) {
        days.add(day);
      }
    }
    days.sort();
    return days;
  }

  Map<DateTime, int> _meetingCountsByDay(List<Contact> meetings) {
    final counts = <DateTime, int>{};
    for (final meeting in meetings) {
      final date = meeting.contactDate;
      if (date == null) continue;
      final day = DateTime(date.year, date.month, date.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return counts;
  }

  List<Contact> _deduplicateMeetings(List<Contact> meetings) {
    final seen = <String>{};
    final unique = <Contact>[];
    for (final meeting in meetings) {
      final date = meeting.contactDate;
      final key = [
        meeting.contactName.trim().toLowerCase(),
        meeting.phone.trim(),
        meeting.address.trim().toLowerCase(),
        date == null ? '' : _dateOnly(date),
        meeting.contactTime.trim(),
      ].join('|');
      if (seen.add(key)) unique.add(meeting);
    }
    return unique;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _moveMeetingToClients(Contact contact) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    final intake = await _showRealizationIntakeDialog(
      context,
      contactName: contact.contactName,
      phone: contact.phone,
      meetingAddress: contact.address,
    );
    if (intake == null) return;

    await _supabase.from('clients').insert({
      'agent_id': user.id,
      'source_contact_id': contact.id,
      'client_name': contact.contactName,
      'phone': contact.phone,
      'correspondence_address': contact.address,
      'installation_address': intake.installationAddress,
      'product_name': intake.productName,
      'contract_signed_at': _dateOnly(DateTime.now()),
      'execution_method': intake.executionMethod,
      'gross_amount': intake.amount,
      'status': intake.status,
    });

    final updatedData = await _supabase
        .from('contacts')
        .update({
          'status': 'signed_contract',
          'moved_to_client_at': DateTime.now().toIso8601String(),
        })
        .eq('id', contact.id)
        .select()
        .single();
    final updatedContact = Contact.fromMap(
      Map<String, dynamic>.from(updatedData),
    );
    await _logContactEvent(
      contact: updatedContact,
      eventType: 'contract_signed',
      eventNote: 'Spisano umowę i przeniesiono kontakt do realizacji.',
      metadata: {
        'previous_status': contact.status,
        'contact_date': updatedContact.contactDate?.toIso8601String(),
        'contact_time': updatedContact.contactTime,
      },
    );

    _updateMeetingInList(updatedContact);
  }

  Future<void> _deleteMeetingFromSchedule(Contact contact) async {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final scheduledEvents = await _supabase
        .from('contact_events')
        .select('created_at')
        .eq('contact_id', contact.id)
        .eq('event_type', 'meeting_scheduled')
        .order('created_at', ascending: false)
        .limit(1);
    if (scheduledEvents.isNotEmpty) {
      final createdAt = DateTime.tryParse(
        scheduledEvents.first['created_at']?.toString() ?? '',
      )?.toLocal();
      if (createdAt != null &&
          DateTime(createdAt.year, createdAt.month, createdAt.day) ==
              todayOnly) {
        await _setContactStatsCounting(contact: contact, countInStats: false);
        _statsRefreshNotifier.value++;
      }
    }
    await _supabase.from('contacts').delete().eq('id', contact.id);
    final nextMeetings = _meetingsCache
        .where((item) => item.id != contact.id)
        .toList();
    if (!mounted) return;
    setState(() {
      _meetingsCache = nextMeetings;
      _selectedMeetingDay = _normalizedSelectedMeetingDay(nextMeetings);
      _meetingsFuture = Future.value(nextMeetings);
    });
  }

  Future<void> _returnMeetingToContacts(Contact contact) async {
    final updatedData = await _supabase
        .from('contacts')
        .update({
          'status': 'contact',
          'contact_date': null,
          'contact_time': null,
          'meeting_time': null,
        })
        .eq('id', contact.id)
        .select()
        .single();
    final updatedContact = Contact.fromMap(
      Map<String, dynamic>.from(updatedData),
    );
    await _logContactEvent(
      contact: updatedContact,
      eventType: 'meeting_returned_to_contact',
      eventNote: 'Przywrócono spotkanie do kontaktów.',
      metadata: {
        'previous_status': contact.status,
        'next_status': updatedContact.status,
      },
    );
    if (!mounted) return;
    setState(() {
      _meetingsCache = _meetingsCache
          .where((item) => item.id != contact.id)
          .toList();
      _meetingsFuture = Future.value(_meetingsCache);
    });
    _statsRefreshNotifier.value++;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Spotkanie przywrócono do kontaktów.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<List<Contact>>(
        future: _meetingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać spotkań.',
              detail: snapshot.error.toString(),
            );
          }

          final meetings = _meetingsCache;
          final meetingDays = _meetingDaysFor(meetings);
          final meetingCountsByDay = _meetingCountsByDay(meetings);
          final selectedDay = _normalizedSelectedMeetingDay(meetings);
          final visibleMeetings = _sortItemsBySavedOrder(
            (selectedDay == null
                  ? [...meetings]
                  : meetings
                        .where(
                          (meeting) =>
                              meeting.contactDate != null &&
                              _isSameDay(meeting.contactDate!, selectedDay),
                        )
                        .toList())
              ..sort(
                (a, b) =>
                    _compareContactsByDateAndTime(a, b, newestFirst: false),
              ),
            _meetingOrderIds,
            (meeting) => meeting.id,
          );
          final selectedDayMeetingCount = visibleMeetings.length;
          const showMeetingActions = true;

          if (meetings.isEmpty) {
            return Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return RefreshIndicator(
                        onRefresh: _reload,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: constraints.maxHeight,
                              child: const Center(
                                child: _EmptyState(
                                  icon: Icons.event_available_outlined,
                                  text: 'Nie masz umówionych spotkań.',
                                  detail:
                                      'Dodaj spotkanie albo przenieś kontakt dalej.',
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: _AddContactHorizontalButton(
                      onPressed: _addMeeting,
                      label: 'Dodaj spotkanie',
                      icon: Icons.event_available_outlined,
                    ),
                  ),
                ),
              ],
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: RefreshIndicator(
                  onRefresh: _reload,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _resetOpenMeetingTiles,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 96),
                      children: [
                        _MeetingDayFilterHeader(
                          days: meetingDays,
                          selectedDay: selectedDay,
                          meetingCount: selectedDayMeetingCount,
                          meetingCountsByDay: meetingCountsByDay,
                          onChanged: (day) {
                            if (day == null) return;
                            setState(() => _selectedMeetingDay = day);
                          },
                        ),
                        const SizedBox(height: 10),
                        if (visibleMeetings.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: _EmptyState(
                              icon: Icons.event_available_outlined,
                              text: 'Brak spotkań w wybranym dniu.',
                              detail: 'Wybierz inny dzień z listy.',
                            ),
                          )
                        else
                          _ReorderableContactTileList(
                            contacts: visibleMeetings,
                            itemBuilder: (meeting) => _ContactTile(
                              key: ValueKey(meeting.id),
                              contact: meeting,
                              isSelected: false,
                              isSelectionMode: false,
                              showContactTypePill: false,
                              showMeetingHeader: true,
                              showMeetingActions: showMeetingActions,
                              primaryActionIcon: Icons.arrow_back_outlined,
                              primaryActionLabel: '',
                              onPrimaryAction: () =>
                                  _returnMeetingToContacts(meeting),
                              primaryActionColor: Colors.orange.shade700,
                              secondaryActionIcon: Icons.delete_outline,
                              secondaryActionLabel: 'Usuń',
                              secondaryConfirmationTitle:
                                  'Czy na pewno chcesz usunąć?',
                              secondaryConfirmationMessage: '',
                              secondaryActionColor: appDanger,
                              onDelete: () =>
                                  _deleteMeetingFromSchedule(meeting),
                              onContactChanged: _updateMeetingInList,
                              onToggleSelection: () {},
                              resetSignal: _meetingTilesResetSignal,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: _AddContactHorizontalButton(
                    onPressed: _addMeeting,
                    label: 'Umów spotkanie',
                    icon: Icons.event_available_outlined,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MeetingDayFilterHeader extends StatefulWidget {
  const _MeetingDayFilterHeader({
    required this.days,
    required this.selectedDay,
    required this.meetingCount,
    required this.meetingCountsByDay,
    required this.onChanged,
  });

  final List<DateTime> days;
  final DateTime? selectedDay;
  final int meetingCount;
  final Map<DateTime, int> meetingCountsByDay;
  final ValueChanged<DateTime?> onChanged;

  @override
  State<_MeetingDayFilterHeader> createState() =>
      _MeetingDayFilterHeaderState();
}

class _MeetingDayFilterHeaderState extends State<_MeetingDayFilterHeader> {
  final _anchorKey = GlobalKey();
  DateTime? _nextSalesDay;

  @override
  void initState() {
    super.initState();
    unawaited(_loadNextSalesDay());
  }

  @override
  void didUpdateWidget(covariant _MeetingDayFilterHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days != widget.days) {
      unawaited(_loadNextSalesDay());
    }
  }

  Future<void> _loadNextSalesDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [...widget.days]..sort();
    DateTime? nextSalesDay;
    for (final day in days) {
      final normalized = DateTime(day.year, day.month, day.day);
      if (normalized.isBefore(today)) continue;
      final kind = await _calendarDayKindForDate(normalized);
      if (kind == _CalendarDayKind.sales || kind == _CalendarDayKind.mixed) {
        nextSalesDay = normalized;
        break;
      }
    }
    if (!mounted) return;
    setState(() => _nextSalesDay = nextSalesDay);
  }

  bool _isNextSalesDay(DateTime day) {
    final nextSalesDay = _nextSalesDay;
    if (nextSalesDay == null) return false;
    return day.year == nextSalesDay.year &&
        day.month == nextSalesDay.month &&
        day.day == nextSalesDay.day;
  }

  Future<void> _showDayMenu(List<DateTime> menuDays) async {
    final anchorContext = _anchorKey.currentContext;
    if (anchorContext == null) return;
    final anchorBox = anchorContext.findRenderObject() as RenderBox?;
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (anchorBox == null || overlayBox == null) return;

    final anchorTopLeft = anchorBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    final anchorBottomRight = anchorBox.localToGlobal(
      anchorBox.size.bottomRight(Offset.zero),
      ancestor: overlayBox,
    );
    final selected = await showMenu<DateTime>(
      context: context,
      color: appSurfaceSoft,
      elevation: 0,
      menuPadding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: anchorBox.size.width),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: appBorderStrong),
      ),
      position: RelativeRect.fromLTRB(
        anchorTopLeft.dx,
        anchorBottomRight.dy,
        overlayBox.size.width - anchorBottomRight.dx,
        overlayBox.size.height - anchorBottomRight.dy,
      ),
      items: [
        for (var index = 0; index < menuDays.length; index++) ...[
          PopupMenuItem<DateTime>(
            value: menuDays[index],
            height: 42,
            padding: EdgeInsets.zero,
            child: Builder(
              builder: (context) {
                final highlighted = _isNextSalesDay(menuDays[index]);
                return Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  color: highlighted ? appBrand : appSurfaceSoft,
                  child: Center(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            '${_shortDate(menuDays[index])} | ${_weekdayNameFull(menuDays[index])}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: highlighted
                                  ? Colors.white
                                  : appTextPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _MeetingCountBadge(
                          count:
                              widget.meetingCountsByDay[menuDays[index]] ?? 0,
                          highlighted: highlighted,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (index + 1 < menuDays.length)
            const PopupMenuItem<DateTime>(
              enabled: false,
              height: 1,
              padding: EdgeInsets.zero,
              child: Divider(height: 1, thickness: 1, color: appBorder),
            ),
        ],
      ],
    );
    if (selected != null) widget.onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final menuDays = [...widget.days]..sort();
    return Padding(
      padding: EdgeInsets.zero,
      child: Material(
        key: _anchorKey,
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _showDayMenu(menuDays),
          child: Container(
            width: double.infinity,
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appBorderStrong),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: appTextSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.selectedDay == null
                        ? 'Wybierz dzień'
                        : '${_shortDate(widget.selectedDay!)} | ${_weekdayNameFull(widget.selectedDay!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _MeetingCountBadge(count: widget.meetingCount),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down, color: appTextSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MeetingCountBadge extends StatelessWidget {
  const _MeetingCountBadge({required this.count, this.highlighted = false});

  final int count;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: highlighted ? Colors.white.withValues(alpha: 0.18) : appSurface,
        shape: BoxShape.circle,
        border: Border.all(
          color: highlighted
              ? Colors.white.withValues(alpha: 0.72)
              : appBorderStrong,
        ),
      ),
      child: Text(
        count.toString(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: highlighted ? Colors.white : appTextPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

class _AddContactHorizontalButton extends StatelessWidget {
  const _AddContactHorizontalButton({
    required this.onPressed,
    this.label = 'Dodaj kontakt',
    this.icon = Icons.person_add_alt_1_rounded,
  });

  final VoidCallback onPressed;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: appBrand,
          foregroundColor: appSurface,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}
