part of '../../main.dart';

const _pendingOfflineContactsKey = 'pending_offline_contacts_v1';

Future<bool?> showAddContactSheet(
  BuildContext context, {
  String initialStatus = 'scheduled_meeting',
  bool addToMeetingDefault = false,
  String? initialAddress,
  double? initialLatitude,
  double? initialLongitude,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddContactSheet(
      initialStatus: initialStatus,
      addToMeetingDefault: addToMeetingDefault,
      initialAddress: initialAddress,
      initialLatitude: initialLatitude,
      initialLongitude: initialLongitude,
    ),
  );
}

Future<void> _syncPendingOfflineContacts() async {
  final user = _supabase.auth.currentUser;
  if (user == null) return;

  final prefs = await _sharedPreferences();
  final rawItems = prefs.getStringList(_pendingOfflineContactsKey) ?? const [];
  if (rawItems.isEmpty) return;

  final remaining = <String>[];
  for (final rawItem in rawItems) {
    try {
      final decoded = jsonDecode(rawItem);
      if (decoded is! Map) continue;
      final item = Map<String, dynamic>.from(decoded);
      final payload = Map<String, dynamic>.from(item['payload'] as Map);
      if (payload['agent_id']?.toString() != user.id) {
        remaining.add(rawItem);
        continue;
      }
      final isMeeting = item['is_meeting'] == true;
      final countInStats = item['count_in_stats'] != false;
      final syncedPayload = await _withResolvedLocation(payload);
      final data = await _supabase
          .from('contacts')
          .insert(syncedPayload)
          .select()
          .single();
      final contact = Contact.fromMap(Map<String, dynamic>.from(data));
      await _logContactEvent(
        contact: contact,
        eventType: isMeeting ? 'meeting_scheduled' : 'contact_created',
        eventNote: isMeeting ? 'Umówiono spotkanie.' : 'Utworzono kontakt.',
        metadata: {
          'status': contact.status,
          'contact_date': contact.contactDate?.toIso8601String(),
          'contact_time': contact.contactTime,
          'count_in_stats': countInStats,
          'synced_from_offline_queue': true,
        },
      );
    } catch (_) {
      remaining.add(rawItem);
    }
  }

  await prefs.setStringList(_pendingOfflineContactsKey, remaining);
}

Future<void> _queueOfflineContact({
  required Map<String, dynamic> payload,
  required bool isMeeting,
  required bool countInStats,
}) async {
  final prefs = await _sharedPreferences();
  final items = prefs.getStringList(_pendingOfflineContactsKey) ?? <String>[];
  items.add(
    jsonEncode({
      'payload': payload,
      'is_meeting': isMeeting,
      'count_in_stats': countInStats,
      'created_at': DateTime.now().toIso8601String(),
    }),
  );
  await prefs.setStringList(_pendingOfflineContactsKey, items);
}

Future<Map<String, dynamic>> _withResolvedLocation(
  Map<String, dynamic> payload,
) async {
  if (payload['latitude'] != null && payload['longitude'] != null) {
    return payload;
  }
  final address = payload['address']?.toString().trim() ?? '';
  if (address.length < 3) return payload;

  try {
    final suggestion = await _fetchContactAddressSuggestions(
      address,
      limit: 1,
      timeout: const Duration(seconds: 8),
    ).then((suggestions) => suggestions.isEmpty ? null : suggestions.first);
    if (suggestion == null) return payload;
    return {
      ...payload,
      'latitude': suggestion.latitude,
      'longitude': suggestion.longitude,
      'map_address': suggestion.label,
      'geocoded_at': DateTime.now().toIso8601String(),
    };
  } catch (_) {
    return payload;
  }
}

Future<List<_FieldAddressSuggestion>> _fetchContactAddressSuggestions(
  String query, {
  required int limit,
  Duration timeout = const Duration(seconds: 8),
}) async {
  final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
    'q': '$query, Polska',
    'format': 'jsonv2',
    'limit': limit.toString(),
    'countrycodes': 'pl',
    'addressdetails': '1',
  });
  final response = await http
      .get(
        uri,
        headers: const {
          'User-Agent': 'Doorka/1.0 io.doorka.app',
          'Accept': 'application/json',
        },
      )
      .timeout(timeout);

  if (response.statusCode < 200 || response.statusCode >= 300) {
    return const [];
  }

  final decoded = jsonDecode(response.body);
  if (decoded is! List) return const [];

  return [
        for (final item in decoded)
          if (item is Map)
            _FieldAddressSuggestion.fromMap(Map<String, dynamic>.from(item)),
      ]
      .where((suggestion) => suggestion != null)
      .cast<_FieldAddressSuggestion>()
      .toList();
}

class AddContactSheet extends StatefulWidget {
  const AddContactSheet({
    super.key,
    required this.initialStatus,
    required this.addToMeetingDefault,
    this.initialAddress,
    this.initialLatitude,
    this.initialLongitude,
  });

  final String initialStatus;
  final bool addToMeetingDefault;
  final String? initialAddress;
  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<AddContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();
  Timer? _addressSearchDebounce;
  late String _status;
  DateTime _contactDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _contactTime = const TimeOfDay(hour: 18, minute: 0);
  String? _contactType;
  int _contactQualityStars = 0;
  String _agentIntuition = 'unknown';
  late bool _addToMeeting;
  bool _scheduleContact = false;
  bool _countInStats = true;
  bool _meetingDateTouched = false;
  bool _isSaving = false;
  bool _isLoadingAddressSuggestions = false;
  bool _isResolvingCurrentAddress = false;
  _FieldAddressSuggestion? _selectedAddressSuggestion;
  List<_FieldAddressSuggestion> _addressSuggestions = [];

  @override
  void initState() {
    super.initState();
    unawaited(_syncPendingOfflineContacts());
    final initialStage = _stageForContactStatus(widget.initialStatus);
    final stageStatuses = _statusesForStage(initialStage);
    _status = initialStage == 'contact'
        ? 'contact'
        : stageStatuses.any((status) => status.value == widget.initialStatus)
        ? widget.initialStatus
        : stageStatuses.first.value;
    _addToMeeting = true;
    _contactType = _contactProductCategories.first.products.first.value;
    final initialAddress = widget.initialAddress?.trim();
    if (initialAddress != null && initialAddress.isNotEmpty) {
      _addressController.text = initialAddress;
    }
    if (_addToMeeting) {
      unawaited(_setDefaultMeetingDateFromCalendar());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressSearchDebounce?.cancel();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    final isMeeting = _addToMeeting;
    final isScheduledAction = _scheduleContact;
    final payload = <String, dynamic>{
      'agent_id': user.id,
      'contact_name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'status': isMeeting ? 'scheduled_meeting' : 'contact',
      'note': _noteController.text.trim(),
      'contact_type': _contactType,
      'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
      'agent_intuition': _agentIntuition,
      'latitude':
          widget.initialLatitude ?? _selectedAddressSuggestion?.latitude,
      'longitude':
          widget.initialLongitude ?? _selectedAddressSuggestion?.longitude,
      'map_address': widget.initialAddress ?? _selectedAddressSuggestion?.label,
    };

    if (isMeeting) {
      payload.addAll({
        'contact_date': _dateOnly(_contactDate),
        'contact_time': _timeOnly(_contactTime),
        'meeting_time': _timeOnly(_contactTime),
      });
    } else if (isScheduledAction) {
      payload.addAll({'contact_notification': _dateOnly(_contactDate)});
    }

    try {
      final phone = payload['phone']?.toString() ?? '';
      final duplicateContact = phone.isEmpty
          ? null
          : await _findDuplicateContactByPhone(user.id, phone);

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

      final savedContact = await _insertContactPayload(
        await _withResolvedLocation(payload),
      );
      await _logContactEvent(
        contact: savedContact,
        eventType: isMeeting
            ? 'meeting_scheduled'
            : isScheduledAction
            ? 'contact_follow_up_scheduled'
            : 'contact_created',
        eventNote: isMeeting
            ? 'Umówiono spotkanie.'
            : isScheduledAction
            ? 'Zaplanowano kontakt.'
            : 'Utworzono kontakt.',
        metadata: {
          'status': savedContact.status,
          'contact_date': savedContact.contactDate?.toIso8601String(),
          'contact_time': savedContact.contactTime,
          'count_in_stats': _countInStats,
          if (isScheduledAction) ...{
            'follow_up_type': 'contact',
            'follow_up_date': _dateOnly(_contactDate),
          },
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
      await _queueOfflineContact(
        payload: payload,
        isMeeting: isMeeting,
        countInStats: _countInStats,
      );
      _statsRefreshNotifier.value++;
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Brak połączenia. Kontakt zapisany lokalnie do synchronizacji.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _onAddressChanged(String value) {
    _selectedAddressSuggestion = null;
    _addressSearchDebounce?.cancel();
    final query = value.trim();
    if (query.length < 3) {
      setState(() {
        _addressSuggestions = [];
        _isLoadingAddressSuggestions = false;
      });
      return;
    }

    setState(() => _isLoadingAddressSuggestions = true);
    _addressSearchDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(_loadAddressSuggestions(query));
    });
  }

  Future<void> _loadAddressSuggestions(String query) async {
    try {
      final suggestions = await _fetchContactAddressSuggestions(
        query,
        limit: 5,
      );
      if (!mounted || _addressController.text.trim() != query) return;
      setState(() {
        _addressSuggestions = suggestions;
        _isLoadingAddressSuggestions = false;
      });
    } catch (_) {
      if (!mounted || _addressController.text.trim() != query) return;
      setState(() {
        _addressSuggestions = [];
        _isLoadingAddressSuggestions = false;
      });
    }
  }

  Future<void> _fillAddressFromCurrentLocation() async {
    if (_isResolvingCurrentAddress) return;
    setState(() => _isResolvingCurrentAddress = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showError('Włącz lokalizację w systemie.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showError('Daj zgodę na lokalizację, żeby pobrać adres.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      final suggestion = await _reverseContactAddressFromPosition(position);
      if (!mounted || suggestion == null) {
        _showError('Nie udało się odczytać adresu z lokalizacji.');
        return;
      }
      _selectAddressSuggestion(suggestion);
    } catch (_) {
      if (!mounted) return;
      _showError('Nie udało się pobrać aktualnej lokalizacji.');
    } finally {
      if (mounted) setState(() => _isResolvingCurrentAddress = false);
    }
  }

  Future<_FieldAddressSuggestion?> _reverseContactAddressFromPosition(
    Position position,
  ) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': position.latitude.toString(),
      'lon': position.longitude.toString(),
      'format': 'jsonv2',
      'zoom': '18',
      'addressdetails': '1',
    });
    final response = await http
        .get(
          uri,
          headers: const {
            'User-Agent': 'Doorka/1.0 io.doorka.app',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) return null;
    final data = Map<String, dynamic>.from(decoded);
    data['lat'] ??= position.latitude.toString();
    data['lon'] ??= position.longitude.toString();
    return _FieldAddressSuggestion.fromMap(data);
  }

  void _selectAddressSuggestion(_FieldAddressSuggestion suggestion) {
    _addressSearchDebounce?.cancel();
    final cleanedAddress = _cleanMapAddress(suggestion.label);
    setState(() {
      _selectedAddressSuggestion = suggestion;
      _addressController.text = cleanedAddress.isEmpty
          ? suggestion.shortLabel
          : cleanedAddress;
      _addressSuggestions = [];
      _isLoadingAddressSuggestions = false;
    });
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
    setState(() {
      _addToMeeting = value;
      if (value) {
        _scheduleContact = false;
      }
    });
    if (value) {
      unawaited(_setDefaultMeetingDateFromCalendar());
    }
  }

  void _setScheduledAction(bool value) {
    setState(() {
      _addToMeeting = false;
      _scheduleContact = value;
    });
    unawaited(_setDefaultMeetingDateFromCalendar());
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
            const ListTile(
              title: Text(
                'Etykieta kontaktu',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            for (final label in _contactLabels)
              ListTile(
                leading: Icon(label.icon, color: label.color),
                title: Text(label.label),
                onTap: () => Navigator.of(context).pop(label.value),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(
        () => _agentIntuition = _normalizeContactThinkingStyle(selected),
      );
    }
  }

  String get _formTitle {
    return 'Dodaj kontakt';
  }

  String get _contactTypeLabel {
    final selectedType = _contactType;
    if (selectedType == null || selectedType.isEmpty) return 'Produkt';
    for (final type in _statusesForStage('contact_type')) {
      if (type.value == selectedType) return type.label;
    }
    return 'Produkt';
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
                onChanged: _onAddressChanged,
                decoration: InputDecoration(
                  hintText: 'Adres',
                  suffixIcon: IconButton(
                    tooltip: 'Pobierz moją lokalizację',
                    onPressed: _isResolvingCurrentAddress
                        ? null
                        : () => unawaited(_fillAddressFromCurrentLocation()),
                    icon: Icon(
                      _isResolvingCurrentAddress
                          ? Icons.hourglass_top_rounded
                          : Icons.my_location_rounded,
                    ),
                  ),
                ),
              ),
              if (_addressSuggestions.isNotEmpty ||
                  _isLoadingAddressSuggestions) ...[
                const SizedBox(height: 6),
                _AddContactAddressSuggestionsPanel(
                  suggestions: _addressSuggestions,
                  isLoading: _isLoadingAddressSuggestions,
                  onSelect: _selectAddressSuggestion,
                ),
              ],
              const SizedBox(height: 12),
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
              CheckboxListTile(
                value: _addToMeeting,
                onChanged: (value) => _setAddToMeeting(value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -4),
                title: const Text(
                  'Umówione spotkanie',
                  style: TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              CheckboxListTile(
                value: _scheduleContact,
                onChanged: (value) => value == true
                    ? _setScheduledAction(true)
                    : setState(() => _scheduleContact = false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -4),
                title: const Text(
                  'Zaplanuj kontakt',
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
                      label: _contactProcessStageLabel(_agentIntuition),
                      icon: _hasContactLabel(_agentIntuition)
                          ? _contactLabelStatus(_agentIntuition).icon ??
                                Icons.sell_outlined
                          : Icons.sell_outlined,
                      onTap: _pickAgentIntuition,
                    ),
                  ),
                ],
              ),
              if (isMeetingForm || _scheduleContact) ...[
                const SizedBox(height: 12),
                _MeetingFields(
                  date: _contactDate,
                  time: _contactTime,
                  onPickDate: _pickContactDate,
                  onPickTime: isMeetingForm ? _pickContactTime : null,
                  dateOnly: _scheduleContact && !isMeetingForm,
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

class _AddContactAddressSuggestionsPanel extends StatelessWidget {
  const _AddContactAddressSuggestionsPanel({
    required this.suggestions,
    required this.isLoading,
    required this.onSelect,
  });

  final List<_FieldAddressSuggestion> suggestions;
  final bool isLoading;
  final ValueChanged<_FieldAddressSuggestion> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 210),
        child: isLoading && suggestions.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Szukam adresu...',
                      style: TextStyle(
                        color: appTextSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: suggestions.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: appBorder),
                itemBuilder: (context, index) {
                  final suggestion = suggestions[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined, size: 18),
                    title: Text(
                      suggestion.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Text(
                      suggestion.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => onSelect(suggestion),
                  );
                },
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
    this.dateOnly = false,
  });

  final DateTime date;
  final TimeOfDay time;
  final VoidCallback? onPickDate;
  final VoidCallback? onPickTime;
  final bool dateOnly;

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
            if (!dateOnly) ...[
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(_timeOnly(time)),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
