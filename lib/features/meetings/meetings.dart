part of '../../main.dart';

List<Contact> mainPanelMeetings(
  List<Contact> contacts, {
  DateTime? selectedDay,
  DateTime? now,
  List<String> orderIds = const [],
}) {
  final meetings = _deduplicateMeetings(
    contacts
        .where(
          (contact) =>
              _isCurrentOrUpcomingMeeting(contact) ||
              _isUnprocessedMeeting(contact),
        )
        .toList(),
  );
  final days =
      meetings
          .where((meeting) => meeting.contactDate != null)
          .map((meeting) {
            final date = meeting.contactDate!;
            return DateTime(date.year, date.month, date.day);
          })
          .toSet()
          .toList()
        ..sort();
  if (days.isEmpty)
    return _sortItemsBySavedOrder(meetings, orderIds, (meeting) => meeting.id);
  final date = now ?? DateTime.now();
  final today = DateTime(date.year, date.month, date.day);
  final requested = selectedDay == null
      ? null
      : DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
  final day = days.contains(requested)
      ? requested!
      : days.firstWhere(
          (day) => !day.isBefore(today),
          orElse: () => days.first,
        );
  final visible =
      meetings.where((meeting) {
        final date = meeting.contactDate;
        return date != null &&
            date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).toList()..sort(
        (a, b) => _compareContactsByDateAndTime(a, b, newestFirst: false),
      );
  return _sortItemsBySavedOrder(visible, orderIds, (meeting) => meeting.id);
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

Future<Contact?> showMeetingDetailsSheet(
  BuildContext context,
  Contact meeting, {
  ContactEvent? historyEvent,
}) => showModalBottomSheet<Contact>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) =>
      MeetingDetailsSheet(meeting: meeting, historyEvent: historyEvent),
);

class MeetingDetailsSheet extends StatefulWidget {
  const MeetingDetailsSheet({
    super.key,
    required this.meeting,
    this.historyEvent,
  });

  final Contact meeting;
  final ContactEvent? historyEvent;
  bool get historical => historyEvent != null;

  @override
  State<MeetingDetailsSheet> createState() => _MeetingDetailsSheetState();
}

class _MeetingDetailsSheetState extends State<MeetingDetailsSheet> {
  bool _isSaving = false;
  bool _meetingDidNotHappen = false;
  bool? _wasSalesMeeting;
  bool? _allDecisionMakersPresent;

  final _decisionReason = TextEditingController();
  final _salesReasonController = TextEditingController();
  final _attendanceReasonController = TextEditingController();
  late final PageController _pageController;
  int? _questionStep;
  String? _influence;

  Future<List<ContactEvent>>? _comments;

  Future<List<ContactEvent>> _loadMeetingComments() async {
    final events = await _fetchContactEvents(widget.meeting.id);
    return events
        .takeWhile(
          (event) => !const {
            'meeting_scheduled',
            'meeting_returned_to_contact',
            'meeting_not_sold',
            'contract_signed',
            'meeting_missed',
          }.contains(event.eventType),
        )
        .where(
          (event) =>
              event.eventType == 'contact_updated' &&
              event.metadata['meeting_comment'] is String &&
              event.createdAt != null,
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    if (!widget.historical) _comments = _loadMeetingComments();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _salesReasonController.dispose();
    _decisionReason.dispose();
    _attendanceReasonController.dispose();
    super.dispose();
  }

  void _startSummary() {
    setState(() {
      _meetingDidNotHappen = false;
      _wasSalesMeeting = null;
      _allDecisionMakersPresent = null;
      _attendanceReasonController.clear();
      _salesReasonController.clear();
      _decisionReason.clear();
      _influence = null;
    });
    _goToReasonStep(7);
  }

  Future<void> _goToReasonStep(int step) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (step >= 7) {
      setState(() => _questionStep = step);
      return;
    }
    if (_questionStep != null) {
      _pageController.jumpToPage(step);
      setState(() => _questionStep = null);
      return;
    }
    await _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _selectReason(String reason) async {
    if (reason.trim().isEmpty) return;
    await _saveOutcome(reason);
  }

  Widget _reasonOption(
    String label, {
    required VoidCallback onPressed,
    TextAlign? textAlign,
    bool showTrailingArrow = false,
    bool selected = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          foregroundColor: selected ? context.appColors.success : null,
          side: BorderSide(
            width: selected ? 2 : 1,
            color: selected
                ? context.appColors.success
                : context.appColors.border,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        onPressed: _isSaving ? null : onPressed,
        child: Row(
          children: [
            Expanded(child: Text(label, textAlign: textAlign)),
            if (showTrailingArrow) const Icon(Icons.arrow_forward),
          ],
        ),
      ),
    );
  }

  Widget _whyHeading() {
    return Text(
      'Dlaczego?',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: context.appColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _questionPage({
    required String title,
    bool answeredNo = false,
    TextEditingController? explanation,
    required VoidCallback selectNo,
    required int next,
    String explanationHint = 'Odpowiedź wpisz tutaj',
    String? outcome,
    String? yesOutcome,
    VoidCallback? selectYes,
    VoidCallback? selectUnknown,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _reasonOption(
                          'Nie',
                          textAlign: TextAlign.center,
                          selected: answeredNo,
                          onPressed: selectNo,
                        ),
                      ),
                      if (selectUnknown != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: _reasonOption(
                            'Nie wiem',
                            textAlign: TextAlign.center,
                            onPressed: selectUnknown,
                          ),
                        ),
                      ],
                      SizedBox(width: selectUnknown == null ? 20 : 8),
                      Expanded(
                        child: _reasonOption(
                          'Tak',
                          textAlign: TextAlign.center,
                          onPressed: () {
                            selectYes?.call();
                            explanation?.clear();
                            if (yesOutcome != null) {
                              _saveOutcome(
                                yesOutcome,
                                interested: yesOutcome == 'Spisane umowy'
                                    ? true
                                    : null,
                              );
                            } else {
                              _goToReasonStep(next);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  if (answeredNo && explanation != null) ...[
                    const SizedBox(height: 12),
                    _whyHeading(),
                    const SizedBox(height: 10),
                    TextField(
                      controller: explanation,
                      onChanged: (_) => setState(() {}),
                      minLines: 3,
                      maxLines: 6,
                      style: const TextStyle(fontSize: 13),
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: explanationHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              IconButton(
                tooltip: 'Wróć',
                icon: const Icon(Icons.arrow_back),
                onPressed: _isSaving
                    ? null
                    : () {
                        final step = _questionStep;
                        if (step == null) return;
                        _influence = null;
                        _goToReasonStep(step == 12 || step == 7 ? 0 : step - 1);
                      },
              ),
              if (answeredNo &&
                  explanation != null &&
                  explanation.text.trim().isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    child: FilledButton(
                      onPressed: _isSaving
                          ? null
                          : () {
                              if (outcome != null) {
                                _saveOutcome(
                                  outcome,
                                  attendanceNote: explanation.text,
                                );
                              } else {
                                _goToReasonStep(next);
                              }
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: context.appColors.success,
                        foregroundColor: Colors.white,
                        side: BorderSide.none,
                      ),
                      child: const Text('Zapisz'),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReasonPage({
    required String title,
    required List<String> reasons,
    String prefix = '',
    int backStep = 10,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final reason in reasons)
                    _reasonOption(
                      reason,
                      showTrailingArrow: reason == 'Nie teraz',
                      onPressed: () => reason == 'Nie teraz'
                          ? _goToReasonStep(3)
                          : _selectReason('$prefix$reason'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              if (_isSaving)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Center(child: CircularProgressIndicator()),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Wróć',
                  onPressed: () => _goToReasonStep(backStep),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _meetingCommentRow(ContactEvent comment) {
    final date = comment.createdAt!.toLocal();
    final user = _supabase.auth.currentUser;
    final author =
        comment.metadata['author_name']?.toString() ??
        (comment.agentId == user?.id ? _userDisplayName(user) : 'Agent');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_shortDate(date)} ${_shortTimeFromDateTime(date)}',
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$author: ',
                  style: const TextStyle(fontSize: 11),
                ),
                TextSpan(text: comment.metadata['meeting_comment'] as String),
              ],
            ),
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editMeeting(String action) async {
    if (_isSaving) return;
    final meeting = widget.meeting;
    final event = widget.historyEvent;
    setState(() => _isSaving = true);
    try {
      final fields = <String, dynamic>{};
      if (action == 'forget') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Czy na pewno?'),
            content: Text(
              event == null
                  ? 'Spotkanie zostanie usunięte z terminarza. Tej operacji nie można cofnąć. Kontakt pozostanie w bazie.'
                  : 'Wpis o tym spotkaniu zostanie usunięty z historii. Tej operacji nie można cofnąć.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Anuluj'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Zapomnij spotkanie'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        fields.addAll({
          'status': 'contact',
          'contact_date': null,
          'contact_time': null,
          'meeting_time': null,
          'meeting_result': null,
          'not_interested_reason': null,
          'contact_notification': null,
        });
      } else if (action == 'schedule') {
        final date = await _askPostponedDateTime(context, meeting);
        if (date == null) return;
        fields.addAll({
          'contact_date': _dateOnly(date),
          'contact_time': _timeFromDateTime(date),
          if (event == null) 'meeting_time': _timeFromDateTime(date),
        });
      } else {
        var draft = '';
        final note = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Dodaj komentarz do spotkania'),
            content: SingleChildScrollView(
              child: TextFormField(
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Komentarz'),
                onChanged: (value) => draft = value,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Anuluj'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, draft.trim()),
                child: const Text('Zapisz'),
              ),
            ],
          ),
        );
        if (note == null || note.isEmpty || !mounted) return;
        final user = _supabase.auth.currentUser;
        if (user == null) throw StateError('Zaloguj się ponownie.');
        await _supabase.from('contact_events').insert({
          'agent_id': user.id,
          'contact_id': meeting.id,
          'event_type': 'contact_updated',
          'event_note': '',
          'metadata': {
            'meeting_comment': note,
            'author_name': _userDisplayName(user),
          },
        });
        if (mounted) setState(() => _comments = _loadMeetingComments());
        return;
      }
      if (!mounted) return;
      final user = _supabase.auth.currentUser;
      if (user == null) throw StateError('Zaloguj się ponownie.');
      var updated = meeting;
      if (event != null) {
        final events = _supabase.from('contact_events');
        final mutation = action == 'forget'
            ? events.delete()
            : events.update({
                'metadata': {...event.metadata, ...fields},
              });
        await mutation
            .eq('id', event.id)
            .eq('contact_id', meeting.id)
            .eq('agent_id', user.id)
            .select('id')
            .single();
      } else {
        final row = await _supabase
            .from('contacts')
            .update(fields)
            .eq('id', meeting.id)
            .eq('agent_id', user.id)
            .eq('status', meeting.status)
            .select()
            .single();
        updated = Contact.fromMap(row);
        {
          await _logContactEvent(
            contact: updated,
            eventType: action == 'forget'
                ? 'meeting_returned_to_contact'
                : 'meeting_rescheduled',
            eventNote: action == 'forget'
                ? 'Usunięto spotkanie z terminarza.'
                : 'Zmieniono termin spotkania.',
            metadata: {
              if (meeting.contactDate != null)
                'previous_contact_date': _dateOnly(meeting.contactDate!),
              'contact_date':
                  fields['contact_date'] ??
                  (meeting.contactDate == null
                      ? null
                      : _dateOnly(meeting.contactDate!)),
              'contact_time': fields['contact_time'] ?? meeting.contactTime,
            },
          );
        }
      }
      _contactsRefreshNotifier.value++;
      _statsRefreshNotifier.value++;
      if (mounted) Navigator.pop(context, updated);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nie udało się zapisać zmiany: $error')),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveOutcome(
    String reason, {
    String? attendanceNote,
    bool countInStats = true,
    bool? interested,
  }) async {
    if (_isSaving || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final updated = await _completeMeetingWithOutcome(
        widget.meeting,
        reason,
        attendanceNote: attendanceNote,
        influence: _influence,
        countInStats: countInStats,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Center(
            child: Text(
              interested == true
                  ? 'Gratulacje, dobra robota!'
                  : interested == false
                  ? 'Gratulacje, dobra robota!\n*dość duże prawdopodobieństwo spadu'
                  : _influence == 'Nie wiem'
                  ? 'Spotkanie zapisane'
                  : 'Dodane do statystyk',
            ),
          ),
          content: Text(
            _influence == 'Nie wiem'
                ? 'Omów spotkanie ze swoim dyrektorem, żeby wspólnie ustalić, dlaczego nie doszło do podpisania umowy.'
                : updated.status == 'signed_contract'
                ? 'Kontakt znajdziesz w grupie „Spisani”.'
                : 'Spotkanie zostało zakończone, a kontakt przeniesiony do archiwum.',
            textAlign: TextAlign.center,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Gotowe'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(updated);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nie udało się zakończyć spotkania: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.meeting.contactDate;
    final time = widget.meeting.contactTime.trim();
    final outcome = widget.meeting.status == 'signed_contract'
        ? 'Zamknięty deal'
        : widget.meeting.notInterestedReason;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    final questionStep = _questionStep;
    final questions = [
      _questionPage(
        title: 'Czy spotkanie się odbyło?',
        answeredNo: _meetingDidNotHappen,
        explanation: _attendanceReasonController,
        selectNo: () => setState(() => _meetingDidNotHappen = true),
        selectYes: () => setState(() => _meetingDidNotHappen = false),
        next: 8,
        outcome: 'Spotkanie się nie odbyło',
      ),
      _questionPage(
        title: 'Czy to było spotkanie sprzedażowe?',
        answeredNo: _wasSalesMeeting == false,
        explanation: _salesReasonController,
        explanationHint: 'Odpowiedz swoimi słowami',
        selectNo: () => setState(() => _wasSalesMeeting = false),
        selectYes: () => setState(() => _wasSalesMeeting = true),
        next: 9,
        outcome: 'BSS',
      ),
      _questionPage(
        title: 'Czy na spotkaniu był komplet osób decyzyjnych?',
        answeredNo: _allDecisionMakersPresent == false,
        explanation: _decisionReason,
        selectNo: () => setState(() => _allDecisionMakersPresent = false),
        selectYes: () => setState(() => _allDecisionMakersPresent = true),
        next: 10,
      ),
      _questionPage(
        title: 'Miałeś wpływ na wynik spotkania?',
        selectNo: () {
          _influence = 'Nie';
          _goToReasonStep(1);
        },
        selectYes: () => _influence = 'Tak',
        selectUnknown: () {
          _influence = 'Nie wiem';
          _goToReasonStep(11);
        },
        next: 2,
      ),
      _questionPage(
        title: 'Zapisujemy wynik w statystykach?',
        selectNo: () => _saveOutcome('Trudno określić', countInStats: false),
        yesOutcome: 'Trudno określić',
        next: 11,
      ),
      _questionPage(
        title:
            'Czy klient wykazywał jakiekolwiek zainteresowanie produktem, z którym do niego przyszedłeś?',
        selectNo: () => _saveOutcome('Spisane umowy', interested: false),
        yesOutcome: 'Spisane umowy',
        next: 12,
      ),
    ];
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        if (questionStep != null)
          Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: questions[questionStep - 7],
          ),
        Offstage(
          offstage: questionStep != null,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.84,
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                Stack(
                  children: [
                    Positioned.fill(
                      bottom: widget.historical ? 0 : 72 + safeBottom,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const SizedBox(width: 48),
                                Expanded(
                                  child: Text(
                                    widget.historical
                                        ? 'Szczegóły odbytego spotkania'
                                        : 'Szczegóły umówionego spotkania',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: context.appColors.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: 'Opcje spotkania',
                                  icon: const Icon(Icons.more_vert),
                                  enabled: !_isSaving,
                                  onSelected: _editMeeting,
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'forget',
                                      child: Text('Zapomnij spotkanie'),
                                    ),
                                    PopupMenuItem(
                                      value: 'schedule',
                                      child: Text('Zmień datę i godzinę'),
                                    ),
                                    if (!widget.historical)
                                      const PopupMenuItem(
                                        value: 'comment',
                                        child: Text(
                                          'Dodaj komentarz do spotkania',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            _ContactDetailsInfoRow(
                              label: 'Kontakt',
                              value: widget.meeting.contactName,
                            ),
                            _ContactDetailsInfoRow(
                              label: 'Telefon',
                              value: widget.meeting.phone,
                            ),
                            _ContactDetailsInfoRow(
                              label: 'Adres',
                              value: widget.meeting.address,
                            ),
                            _ContactDetailsInfoRow(
                              label: 'Data spotkania',
                              value: [
                                if (date != null)
                                  '${_shortDate(date)} (${_weekdayNameFull(date)})',
                                if (time.isNotEmpty)
                                  time.length >= 5
                                      ? time.substring(0, 5)
                                      : time,
                                if (date == null && time.isEmpty) 'Brak',
                              ].join(', '),
                            ),
                            _ContactDetailsInfoRow(
                              label: 'Notatka',
                              value: widget.meeting.note,
                              showDivider: widget.historical,
                            ),
                            if (!widget.historical)
                              FutureBuilder<List<ContactEvent>>(
                                future: _comments,
                                builder: (context, snapshot) {
                                  if (snapshot.hasError) {
                                    return TextButton(
                                      onPressed: () => setState(
                                        () =>
                                            _comments = _loadMeetingComments(),
                                      ),
                                      child: const Text(
                                        'Wczytaj komentarze ponownie',
                                      ),
                                    );
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final comment
                                          in snapshot.data ??
                                              const <ContactEvent>[])
                                        _meetingCommentRow(comment),
                                    ],
                                  );
                                },
                              ),
                            if (widget.historical)
                              _ContactDetailsInfoRow(
                                label: 'Wynik spotkania',
                                value: outcome,
                                showDivider: false,
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (!widget.historical)
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: safeBottom + 12,
                        child: Row(
                          children: [
                            Expanded(
                              child: _MeetingDecisionButton(
                                label: 'Spisana umowa',
                                filled: true,
                                labelFontSize: 13,
                                onTap: _isSaving
                                    ? null
                                    : () => _goToReasonStep(12),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _MeetingDecisionButton(
                                label: 'Podsumuj spotkanie',
                                backgroundColor: context.appColors.warning,
                                foregroundColor: Colors.white,
                                labelFontSize: 13,
                                onTap: _isSaving ? null : _startSummary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                _buildReasonPage(
                  title: 'Nie miałem wpływu',
                  reasons: _externalReasons,
                ),
                _buildReasonPage(
                  title: 'Miałem wpływ',
                  reasons: _agentReasons,
                  prefix: 'Miałem wpływ: ',
                ),
                _buildReasonPage(
                  title: 'Nie teraz',
                  reasons: _notNowReasons,
                  prefix: 'Nie teraz: ',
                  backStep: 1,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class MeetingsPage extends StatefulWidget {
  const MeetingsPage({super.key});

  @override
  State<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends State<MeetingsPage> {
  final _dayMenuKey = GlobalKey<_MeetingDayFilterHeaderState>();

  void _openDayMenu(BuildContext anchorContext) {
    _dayMenuKey.currentState?._showDayMenu(
      _meetingDaysFor(_meetingsCache)..sort(),
      externalAnchor: anchorContext,
    );
  }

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
      _contactsRefreshNotifier.value++;
      _statsRefreshNotifier.value++;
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

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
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
                          key: _dayMenuKey,
                          meetings: meetings,
                          onMeetingChanged: _updateMeetingInList,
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
                            itemBuilder: (meeting) => ContactTile(
                              key: ValueKey(meeting.id),
                              contact: meeting,
                              showContactTypePill: false,
                              showMeetingHeader: true,
                              showMeetingActions: true,
                              meetingDetailsMode: true,
                              flatHistoryStyle: true,
                              bottomSpacing:
                                  meeting.id == visibleMeetings.last.id ? 0 : 8,
                              onContactChanged: _updateMeetingInList,
                              resetSignal: _meetingTilesResetSignal,
                            ),
                          ),
                      ],
                    ),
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
    super.key,
    required this.meetings,
    required this.onMeetingChanged,
    required this.days,
    required this.selectedDay,
    required this.meetingCount,
    required this.meetingCountsByDay,
    required this.onChanged,
  });

  final List<DateTime> days;
  final List<Contact> meetings;
  final ValueChanged<Contact> onMeetingChanged;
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

  Future<void> _showDayMenu(
    List<DateTime> menuDays, {
    BuildContext? externalAnchor,
  }) async {
    if (menuDays.isEmpty) return;
    final anchorContext = externalAnchor ?? _anchorKey.currentContext;
    if (anchorContext == null) return;
    final anchorBox = anchorContext.findRenderObject() as RenderBox?;
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (anchorBox == null || overlayBox == null) return;

    final anchorBottomRight = anchorBox.localToGlobal(
      anchorBox.size.bottomRight(Offset.zero),
      ancestor: overlayBox,
    );
    await showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (dialogContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          0,
          anchorBottomRight.dy + 8,
          0,
          MediaQuery.paddingOf(dialogContext).bottom + 20,
        ),
        child: Align(
          alignment: Alignment.topRight,
          child: SizedBox(
            width: double.infinity,
            child: Material(
              color: context.appColors.surfaceSoft,
              shape: const RoundedRectangleBorder(),
              clipBehavior: Clip.antiAlias,
              child: _ExpandableMeetingDays(
                meetings: widget.meetings,
                onChanged: widget.onMeetingChanged,
                highlightedDay: _nextSalesDay,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final menuDays = [...widget.days]..sort();
    return Padding(
      padding: EdgeInsets.zero,
      child: Material(
        key: _anchorKey,
        color: context.appColors.surfaceSoft,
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
              border: Border.all(color: context.appColors.borderStrong),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: appIconSize,
                  color: context.appColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.selectedDay == null
                        ? 'Wybierz dzień'
                        : '${_shortDate(widget.selectedDay!)} | ${_weekdayNameFull(widget.selectedDay!)}',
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
                _MeetingCountBadge(count: widget.meetingCount),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: context.appColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandableMeetingDays extends StatefulWidget {
  const _ExpandableMeetingDays({
    required this.meetings,
    required this.onChanged,
    this.highlightedDay,
    this.overdueOnly = false,
    this.scrollable = true,
  });
  final List<Contact> meetings;
  final ValueChanged<Contact> onChanged;
  final DateTime? highlightedDay;
  final bool overdueOnly;
  final bool scrollable;

  @override
  State<_ExpandableMeetingDays> createState() => _ExpandableMeetingDaysState();
}

class _ExpandableMeetingDaysState extends State<_ExpandableMeetingDays> {
  late List<Contact> _meetings = [...widget.meetings];

  @override
  void didUpdateWidget(covariant _ExpandableMeetingDays oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.meetings != widget.meetings) {
      _meetings = [...widget.meetings];
    }
  }

  void _update(Contact updated) {
    setState(() {
      _meetings = [
        for (final meeting in _meetings)
          if (meeting.id != updated.id) meeting,
        if (widget.overdueOnly
            ? _isUnprocessedMeeting(updated) && updated.archivedAt == null
            : _isCurrentOrUpcomingMeeting(updated) ||
                  _isUnprocessedMeeting(updated))
          updated,
      ];
    });
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final groups = <DateTime, List<Contact>>{};
    for (final meeting in _meetings) {
      final date = meeting.contactDate;
      if (date == null) continue;
      final day = DateTime(date.year, date.month, date.day);
      groups.putIfAbsent(day, () => []).add(meeting);
    }
    final days = groups.keys.toList()..sort();
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (days.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Brak spotkań.'),
          ),
        for (final day in days)
          ExpansionTile(
            key: PageStorageKey(day),
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: EdgeInsets.zero,
            backgroundColor: const Color(0xFF3D4248),
            collapsedBackgroundColor: const Color(0xFF3D4248),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white,
            title: Text(
              '${_shortDate(day)} | ${_weekdayNameFull(day)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            leading: _MeetingCountBadge(
              count: groups[day]!.length,
              highlighted: true,
            ),
            children: [
              Container(
                width: double.infinity,
                color: context.appColors.surfaceSoft,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final meeting
                        in (groups[day]!..sort(
                          (a, b) => _compareContactsByDateAndTime(
                            a,
                            b,
                            newestFirst: false,
                          ),
                        ))) ...[
                      if (meeting.id != groups[day]!.first.id)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.black,
                        ),
                      ContactTile(
                        key: ValueKey(meeting.id),
                        contact: meeting,
                        showContactTypePill: false,
                        showMeetingHeader: true,
                        showMeetingActions: true,
                        meetingDetailsMode: true,
                        flatHistoryStyle: true,
                        onContactChanged: _update,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
      ],
    );
    return widget.scrollable ? SingleChildScrollView(child: content) : content;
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
        color: highlighted
            ? Colors.white.withValues(alpha: 0.18)
            : context.appColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: highlighted
              ? Colors.white.withValues(alpha: 0.72)
              : context.appColors.borderStrong,
        ),
      ),
      child: Text(
        count.toString(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: highlighted ? Colors.white : context.appColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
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
          backgroundColor: context.appColors.brandFill,
          foregroundColor: context.appColors.onAccent,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: appIconSize),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
