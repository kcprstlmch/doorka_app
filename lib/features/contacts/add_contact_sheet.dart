part of '../../main.dart';

Future<bool?> showAddContactSheet(
  BuildContext context, {
  String initialStatus = 'scheduled_meeting',
  bool addToMeetingDefault = false,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddContactSheet(
      initialStatus: initialStatus,
      addToMeetingDefault: addToMeetingDefault,
    ),
  );
}

class AddContactSheet extends StatefulWidget {
  const AddContactSheet({
    super.key,
    required this.initialStatus,
    required this.addToMeetingDefault,
  });

  final String initialStatus;
  final bool addToMeetingDefault;

  @override
  State<AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<AddContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();
  late String _status;
  DateTime _contactDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _contactTime = const TimeOfDay(hour: 10, minute: 0);
  String? _contactType;
  int _contactQualityStars = 0;
  String _agentIntuition = 'unknown';
  late bool _addToMeeting;
  bool _countInStats = true;
  bool _meetingDateTouched = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initialStage = _stageForContactStatus(widget.initialStatus);
    final stageStatuses = _statusesForStage(initialStage);
    _status = initialStage == 'contact'
        ? 'contact'
        : stageStatuses.any((status) => status.value == widget.initialStatus)
        ? widget.initialStatus
        : stageStatuses.first.value;
    _addToMeeting = initialStage == 'meeting' || widget.addToMeetingDefault;
    if (_addToMeeting) {
      unawaited(_setDefaultMeetingDateFromCalendar());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final phone = _phoneController.text.trim();
      final duplicateContact = phone.isEmpty
          ? null
          : await _findDuplicateContactByPhone(user.id, phone);
      final isMeeting = _addToMeeting;

      final payload = <String, dynamic>{
        'agent_id': user.id,
        'contact_name': _nameController.text.trim(),
        'phone': phone,
        'address': _addressController.text.trim(),
        'status': isMeeting ? 'scheduled_meeting' : 'contact',
        'note': _noteController.text.trim(),
        'contact_type': _contactType,
        'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
        'agent_intuition': _agentIntuition,
      };

      if (isMeeting) {
        payload.addAll({
          'contact_date': _dateOnly(_contactDate),
          'contact_time': _timeOnly(_contactTime),
          'meeting_time': _timeOnly(_contactTime),
        });
      }

      if (duplicateContact != null) {
        if (!mounted) return;
        final action = await _showContactPhoneConflictDialog(duplicateContact);
        if (action == null || action == 'keep_existing') return;
        if (action == 'replace_existing') {
          final savedContact = await _updateContactPayload(
            duplicateContact.id,
            payload,
          );
          await _logContactEvent(
            contact: savedContact,
            eventType: 'contact_updated',
            eventNote:
                'Zamieniono dane po wykryciu tego samego numeru telefonu.',
            metadata: {'phone': savedContact.phone},
          );
          _statsRefreshNotifier.value++;

          if (!mounted) return;
          Navigator.of(context).pop(true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Istniejący kontakt został zaktualizowany.'),
            ),
          );
          return;
        }
      }

      final savedContact = await _insertContactPayload(payload);
      await _logContactEvent(
        contact: savedContact,
        eventType: isMeeting ? 'meeting_scheduled' : 'contact_created',
        eventNote: isMeeting ? 'Umówiono spotkanie.' : 'Utworzono kontakt.',
        metadata: {
          'status': savedContact.status,
          'contact_date': savedContact.contactDate?.toIso8601String(),
          'contact_time': savedContact.contactTime,
          'count_in_stats': _countInStats,
        },
      );
      _statsRefreshNotifier.value++;

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kontakt został dodany.')));
    } on PostgrestException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Nie udało się dodać kontaktu.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<Contact> _insertContactPayload(Map<String, dynamic> payload) async {
    final data = await _supabase
        .from('contacts')
        .insert(payload)
        .select()
        .single();
    return Contact.fromMap(Map<String, dynamic>.from(data));
  }

  Future<Contact> _updateContactPayload(
    String contactId,
    Map<String, dynamic> payload,
  ) async {
    final data = await _supabase
        .from('contacts')
        .update(payload)
        .eq('id', contactId)
        .select()
        .single();
    return Contact.fromMap(Map<String, dynamic>.from(data));
  }

  Future<Contact?> _findDuplicateContactByPhone(
    String agentId,
    String phone,
  ) async {
    final normalizedPhone = _normalizePhone(phone);
    if (normalizedPhone.isEmpty) return null;

    final data = await _supabase
        .from('contacts')
        .select()
        .eq('agent_id', agentId)
        .isFilter('moved_to_client_at', null);

    for (final item in data as List) {
      final candidate = Contact.fromMap(Map<String, dynamic>.from(item));
      if (_normalizePhone(candidate.phone) == normalizedPhone) {
        return candidate;
      }
    }
    return null;
  }

  Future<String?> _showContactPhoneConflictDialog(Contact duplicateContact) {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ten numer już istnieje'),
        content: Text(
          'Numer telefonu jest już przypisany do: ${duplicateContact.contactName.isEmpty ? 'innego kontaktu' : duplicateContact.contactName}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep_duplicate'),
            child: const Text('Zostaw duplikat'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep_existing'),
            child: const Text('Zostaw istniejący'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('replace_existing'),
            child: const Text('Zamień dane'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickContactDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _contactDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _contactDate = picked;
      _meetingDateTouched = true;
    });
  }

  Future<void> _setDefaultMeetingDateFromCalendar() async {
    if (_meetingDateTouched) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final nextSalesDay = await _nextSalesDayAfter(today, ordinal: 1);
    if (!mounted || !_addToMeeting || _meetingDateTouched) return;
    setState(() => _contactDate = nextSalesDay);
  }

  void _setAddToMeeting(bool value) {
    setState(() => _addToMeeting = value);
    if (value) {
      unawaited(_setDefaultMeetingDateFromCalendar());
    }
  }

  Future<void> _pickContactTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _contactTime,
    );
    if (picked == null) return;
    setState(() => _contactTime = picked);
  }

  Future<void> _pickContactType() async {
    final selected = await _showContactTypesPicker(
      context,
      selectedValue: _contactType,
      onOpenSettings: () =>
          _pushSettingsSubpage(context, const ContactStatusesPage()),
    );
    if (!mounted) return;
    setState(() => _contactType = selected);
  }

  Future<void> _pickContactQuality() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Jakość kontaktu',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'TOP kontakt',
                  stars: 3,
                  selected: _contactQualityStars == 3,
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'Dobry kontakt',
                  stars: 2,
                  selected: _contactQualityStars == 2,
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'Średni kontakt',
                  stars: 1,
                  selected: _contactQualityStars == 1,
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'Słaby kontakt',
                  stars: 0,
                  selected: _contactQualityStars == 0,
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _contactQualityStars = selected);
  }

  Future<void> _pickAgentIntuition() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in const [
              ('will_sell', 'Tak'),
              ('likely_will_sell', 'Raczej tak'),
              ('unknown', 'Nie wiem'),
              ('likely_will_not_sell', 'Raczej nie'),
              ('will_not_sell', 'Nie'),
            ])
              ListTile(
                title: Text(option.$2),
                onTap: () => Navigator.of(context).pop(option.$1),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _agentIntuition = selected);
    }
  }

  String get _formTitle {
    return 'Dodaj kontakt';
  }

  String get _contactTypeLabel {
    final selectedType = _contactType;
    if (selectedType == null || selectedType.isEmpty) return 'Powód kontaktu';
    for (final type in _statusesForStage('contact_type')) {
      if (type.value == selectedType) return type.label;
    }
    return 'Powód kontaktu';
  }

  String get _contactQualityLabel {
    return switch (_contactQualityStars) {
      3 => 'TOP',
      2 => 'Mocny',
      1 => 'Średni',
      _ => 'Jakość',
    };
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isMeetingForm = _addToMeeting;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _formTitle,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(hintText: 'Dane kontaktu'),
                validator: (value) {
                  if (_status == 'scheduled_meeting' &&
                      (value ?? '').trim().isEmpty) {
                    return 'Wpisz dane kontaktu.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'Nr telefonu'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(hintText: 'Adres'),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _addToMeeting,
                onChanged: (value) => _setAddToMeeting(value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -4),
                title: const Text(
                  'Dodaj do umówionych spotkań',
                  style: TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              CheckboxListTile(
                value: _countInStats,
                onChanged: (value) =>
                    setState(() => _countInStats = value ?? true),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -4),
                title: const Text(
                  'Dolicz do statystyk',
                  style: TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _AddContactMetaButton(
                      label: _contactTypeLabel,
                      icon: Icons.label_outline,
                      onTap: _pickContactType,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AddContactMetaButton(
                      label: switch (_agentIntuition) {
                        'will_sell' => 'Tak',
                        'likely_will_sell' => 'Raczej tak',
                        'likely_will_not_sell' => 'Raczej nie',
                        'will_not_sell' => 'Nie',
                        _ => 'Czy klient kupi?',
                      },
                      icon: Icons.psychology_outlined,
                      onTap: _pickAgentIntuition,
                    ),
                  ),
                ],
              ),
              if (isMeetingForm) ...[
                const SizedBox(height: 12),
                _MeetingFields(
                  date: _contactDate,
                  time: _contactTime,
                  onPickDate: _pickContactDate,
                  onPickTime: _pickContactTime,
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(hintText: 'Uwagi / notatki'),
                validator: (value) {
                  final phone = _phoneController.text.trim();
                  final address = _addressController.text.trim();
                  final note = (value ?? '').trim();
                  final name = _nameController.text.trim();
                  if (_addToMeeting && address.isEmpty) {
                    return 'Umówione spotkanie musi mieć adres.';
                  }
                  if (!_addToMeeting &&
                      name.isEmpty &&
                      phone.isEmpty &&
                      address.isEmpty &&
                      note.isEmpty) {
                    return 'Dodaj dane kontaktu, telefon, adres albo notatkę.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(
                  _isSaving
                      ? (_addToMeeting ? 'Umawiam...' : 'Zapisuję...')
                      : (_addToMeeting
                            ? 'Dodaj i umów spotkanie'
                            : 'Dodaj kontakt'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddContactMetaButton extends StatelessWidget {
  const _AddContactMetaButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: appTextSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactQualityOptionTile extends StatelessWidget {
  const _ContactQualityOptionTile({
    required this.label,
    required this.stars,
    required this.selected,
  });

  final String label;
  final int stars;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? appTextPrimary : appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).pop(stars),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? appTextPrimary : appBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _ContactQualityStars(
                value: stars,
                size: 18,
                showEmptyStars: stars == 0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeetingFields extends StatelessWidget {
  const _MeetingFields({
    required this.date,
    required this.time,
    required this.onPickDate,
    required this.onPickTime,
  });

  final DateTime date;
  final TimeOfDay time;
  final VoidCallback? onPickDate;
  final VoidCallback? onPickTime;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('${_shortDate(date)} (${_weekdayName(date)})'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickTime,
                icon: const Icon(Icons.schedule),
                label: Text(_timeOnly(time)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
