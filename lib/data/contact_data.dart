part of '../main.dart';

class ContactStatus {
  const ContactStatus(
    this.value,
    this.label,
    this.color, {
    required this.stage,
    this.icon,
    this.isSystem = true,
  });

  final String value;
  final String label;
  final Color color;
  final String stage;
  final IconData? icon;
  final bool isSystem;

  Map<String, dynamic> toJson() {
    return {
      'value': value,
      'label': label,
      'color': color.toARGB32(),
      'stage': stage,
      'icon': icon?.codePoint,
    };
  }

  static ContactStatus fromJson(Map<String, dynamic> json) {
    return ContactStatus(
      json['value']?.toString() ?? '',
      json['label']?.toString() ?? '',
      Color((json['color'] as num?)?.toInt() ?? 0xFF6D6A75),
      stage: json['stage']?.toString() ?? 'contact',
      icon: _contactStatusIconFromCodePoint((json['icon'] as num?)?.toInt()),
      isSystem: false,
    );
  }
}

const _contactStatuses = [
  ContactStatus(
    'scheduled_meeting',
    'Umówione spotkanie',
    Color(0xFF2F5D50),
    stage: 'meeting',
  ),
  ContactStatus(
    'meeting_active',
    'Spotkanie trwa',
    Color(0xFF0F766E),
    stage: 'meeting',
  ),
  ContactStatus(
    'meeting_done',
    'Spotkanie odbyte',
    Color(0xFF2374AB),
    stage: 'meeting',
  ),
  ContactStatus(
    'signed_contract',
    'Spisana umowa',
    Color(0xFF1E8E3E),
    stage: 'meeting',
  ),
  ContactStatus(
    'interested',
    'Zainteresowany',
    Color(0xFF5B7CFA),
    stage: 'contact',
  ),
  ContactStatus('contact', 'Kontakt', Color(0xFF6D6A75), stage: 'contact'),
  ContactStatus('postponed', 'Przełożone', Color(0xFFB7791F), stage: 'meeting'),
  ContactStatus(
    'not_interested',
    'Niezainteresowany',
    Color(0xFFD64545),
    stage: 'contact',
  ),
  ContactStatus(
    'no_contact',
    'Brak kontaktu',
    Color(0xFF8A8F98),
    stage: 'contact',
  ),
];

const _defaultEditableContactStatuses = <ContactStatus>[];

const _defaultEditableContactTypes = [
  ContactStatus(
    'contact_type_oze',
    'OZE',
    Color(0xFF2F8F83),
    stage: 'contact_type',
  ),
  ContactStatus(
    'contact_type_law',
    'PRAWO',
    Color(0xFF6D6A75),
    stage: 'contact_type',
  ),
  ContactStatus(
    'contact_type_health',
    'ZDROWIE',
    Color(0xFF2374AB),
    stage: 'contact_type',
  ),
];

class ContactProductCategory {
  const ContactProductCategory({
    required this.value,
    required this.label,
    required this.icon,
    required this.products,
  });

  final String value;
  final String label;
  final IconData icon;
  final List<ContactStatus> products;
}

const _contactProductCategories = <ContactProductCategory>[
  ContactProductCategory(
    value: 'contact_type_oze',
    label: 'OZE',
    icon: Icons.bolt_outlined,
    products: [
      ContactStatus(
        'product_photovoltaics',
        'Fotowoltaika',
        Color(0xFF2F8F83),
        stage: 'contact_type',
        icon: Icons.solar_power_outlined,
      ),
      ContactStatus(
        'product_energy_storage',
        'Magazyny energii',
        Color(0xFF2374AB),
        stage: 'contact_type',
        icon: Icons.battery_charging_full_outlined,
      ),
      ContactStatus(
        'product_upsell',
        'Upsell',
        Color(0xFFB7791F),
        stage: 'contact_type',
        icon: Icons.trending_up_outlined,
      ),
      ContactStatus(
        'product_heat_pump',
        'Pompy ciepła',
        Color(0xFF0F766E),
        stage: 'contact_type',
        icon: Icons.heat_pump_outlined,
      ),
      ContactStatus(
        'product_wind_turbines',
        'Turbiny wiatrowe',
        Color(0xFF5B7CFA),
        stage: 'contact_type',
        icon: Icons.air_outlined,
      ),
      ContactStatus(
        'product_eternity',
        'Eternity',
        Color(0xFF6D6A75),
        stage: 'contact_type',
        icon: Icons.roofing_outlined,
      ),
    ],
  ),
  ContactProductCategory(
    value: 'contact_type_law',
    label: 'PRAWO',
    icon: Icons.account_balance_outlined,
    products: [
      ContactStatus(
        'product_transmission_easement',
        'Służebność przesyłowa',
        Color(0xFF6D6A75),
        stage: 'contact_type',
        icon: Icons.balance_outlined,
      ),
    ],
  ),
  ContactProductCategory(
    value: 'contact_type_health',
    label: 'ZDROWIE',
    icon: Icons.health_and_safety_outlined,
    products: [
      ContactStatus(
        'product_supporting_benefits',
        'Świadczenia wspierające',
        Color(0xFF2374AB),
        stage: 'contact_type',
        icon: Icons.volunteer_activism_outlined,
      ),
    ],
  ),
];

List<ContactStatus> _contactProductStatuses() {
  return [
    for (final category in _contactProductCategories)
      for (final product in category.products) product,
  ];
}

const _contactLabels = <ContactStatus>[
  ContactStatus(
    'label_decision_maker',
    'Decyzyjny',
    Color(0xFF2F5D50),
    stage: 'contact_label',
    icon: Icons.gavel_outlined,
  ),
  ContactStatus(
    'label_relationship',
    'Relacyjny',
    Color(0xFF2374AB),
    stage: 'contact_label',
    icon: Icons.favorite_border_outlined,
  ),
  ContactStatus(
    'label_offer_hunter',
    'Ofertowicz',
    Color(0xFFB7791F),
    stage: 'contact_label',
    icon: Icons.request_quote_outlined,
  ),
  ContactStatus(
    'label_suspicious',
    'Podejrzliwy',
    Color(0xFFD64545),
    stage: 'contact_label',
    icon: Icons.visibility_outlined,
  ),
  ContactStatus(
    'label_specific',
    'Konkretny',
    Color(0xFF0F766E),
    stage: 'contact_label',
    icon: Icons.task_alt_outlined,
  ),
];

String _normalizeContactThinkingStyle(String? value) {
  final raw = value?.trim();
  return switch (raw) {
    'will_sell' => 'label_specific',
    'likely_will_sell' => 'label_relationship',
    'decision_maker' => 'label_decision_maker',
    'relationship' => 'label_relationship',
    'offer_hunter' => 'label_offer_hunter',
    'suspicious' => 'label_suspicious',
    'specific' => 'label_specific',
    'label_decision_maker' ||
    'label_relationship' ||
    'label_offer_hunter' ||
    'label_suspicious' ||
    'label_specific' => raw!,
    _ => 'unknown',
  };
}

bool _hasContactLabel(String? value) {
  final normalized = _normalizeContactThinkingStyle(value);
  return normalized != 'unknown';
}

ContactStatus _contactLabelStatus(String? value) {
  final normalized = _normalizeContactThinkingStyle(value);
  return _contactLabels.firstWhere(
    (label) => label.value == normalized,
    orElse: () => _contactLabels.last,
  );
}

String _contactProcessStageLabel(String? value) {
  if (!_hasContactLabel(value)) return 'Etykieta kontaktu';
  return _contactLabelStatus(value).label;
}

const _statusPalette = [
  Color(0xFF2F5D50),
  Color(0xFF0F766E),
  Color(0xFF2374AB),
  Color(0xFF5B7CFA),
  Color(0xFF7B61FF),
  Color(0xFFB7791F),
  Color(0xFFF0A202),
  Color(0xFFD64545),
  Color(0xFF6D6A75),
  Color(0xFF2E2D2A),
];

IconData? _contactStatusIconFromCodePoint(int? codePoint) => null;

Color _automaticStatusColor(String stage) {
  final customCount = _customContactStatusesNotifier.value
      .where((status) => status.stage == stage && !status.isSystem)
      .length;
  return _statusPalette[customCount % _statusPalette.length];
}

const _maxContactQualityStars = 3;

const _meetingStatuses = {
  'scheduled_meeting',
  'meeting_active',
  'meeting_done',
  'signed_contract',
  'postponed',
};

bool _isMeetingStatus(String status) {
  return _meetingStatuses.contains(status) ||
      _customContactStatusesNotifier.value.any(
        (item) => item.value == status && item.stage == 'meeting',
      );
}

bool _isUnprocessedMeeting(Contact contact) {
  if (contact.status != 'scheduled_meeting' || contact.contactDate == null) {
    return false;
  }
  final today = DateTime.now();
  final todayOnly = DateTime(today.year, today.month, today.day);
  final contactDay = DateTime(
    contact.contactDate!.year,
    contact.contactDate!.month,
    contact.contactDate!.day,
  );
  return contactDay.isBefore(todayOnly);
}

bool _isCurrentOrUpcomingMeeting(Contact contact) {
  if (!_isMeetingStatus(contact.status) ||
      contact.status == 'signed_contract') {
    return false;
  }
  if (contact.status == 'meeting_done') {
    return contact.archivedAt == null;
  }
  return !_isUnprocessedMeeting(contact);
}

int _compareContactsByDateAndTime(
  Contact a,
  Contact b, {
  required bool newestFirst,
}) {
  final fallback = newestFirst ? DateTime(1900) : DateTime(9999);
  final aDate = a.contactDate ?? fallback;
  final bDate = b.contactDate ?? fallback;
  final dateCompare = newestFirst
      ? bDate.compareTo(aDate)
      : aDate.compareTo(bDate);
  if (dateCompare != 0) return dateCompare;
  return newestFirst
      ? b.contactTime.compareTo(a.contactTime)
      : a.contactTime.compareTo(b.contactTime);
}

List<Contact> _contactsFromSupabaseData(Object? data) {
  return (data as List)
      .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
      .toList();
}

List<ContactEvent> _contactEventsFromSupabaseData(Object? data) {
  return (data as List)
      .map((item) => ContactEvent.fromMap(Map<String, dynamic>.from(item)))
      .toList();
}

bool _contactEventCountsInStats(ContactEvent event) {
  return event.metadata['count_in_stats'] != false;
}

bool _isStatsScheduledMeetingRecord(Contact contact) {
  if (contact.contactDate == null) return false;
  if (_isMeetingStatus(contact.status)) return true;
  if (contact.status == 'contact') return false;
  return contact.contactTime.trim().isNotEmpty ||
      contact.contactQuality.trim().isNotEmpty;
}

bool _isContactExcludedFromStatsByEvents(
  Contact contact,
  List<ContactEvent> events,
) {
  final eventType = _isStatsScheduledMeetingRecord(contact)
      ? 'meeting_scheduled'
      : 'contact_created';
  final matchingEvents =
      events
          .where(
            (event) =>
                event.contactId == contact.id && event.eventType == eventType,
          )
          .toList()
        ..sort((a, b) {
          final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });
  if (matchingEvents.isEmpty) return false;
  return !_contactEventCountsInStats(matchingEvents.first);
}

Future<void> _setContactStatsCounting({
  required Contact contact,
  required bool countInStats,
}) async {
  final eventType = _isStatsScheduledMeetingRecord(contact)
      ? 'meeting_scheduled'
      : 'contact_created';
  try {
    final data = await _supabase
        .from('contact_events')
        .select()
        .eq('contact_id', contact.id)
        .eq('event_type', eventType)
        .order('created_at', ascending: false)
        .limit(1);
    if (data.isNotEmpty) {
      final event = ContactEvent.fromMap(Map<String, dynamic>.from(data.first));
      await _supabase
          .from('contact_events')
          .update({
            'metadata': {
              ...event.metadata,
              'count_in_stats': countInStats,
              'contact_date': contact.contactDate?.toIso8601String(),
              'contact_time': contact.contactTime,
            },
          })
          .eq('id', event.id);
      return;
    }
  } catch (_) {}

  await _logContactEvent(
    contact: contact,
    eventType: eventType,
    eventNote: eventType == 'meeting_scheduled'
        ? 'Ustawiono liczenie spotkania w statystykach.'
        : 'Ustawiono liczenie kontaktu w statystykach.',
    metadata: {
      'status': contact.status,
      'contact_date': contact.contactDate?.toIso8601String(),
      'contact_time': contact.contactTime,
      'count_in_stats': countInStats,
    },
  );
}

Future<void> _logContactEvent({
  required Contact contact,
  required String eventType,
  required String eventNote,
  Map<String, dynamic> metadata = const {},
}) async {
  final user = _supabase.auth.currentUser;
  if (user == null || contact.id.isEmpty) return;

  try {
    await _supabase.from('contact_events').insert({
      'agent_id': user.id,
      'contact_id': contact.id,
      'event_type': eventType,
      'event_note': eventNote,
      'metadata': metadata,
    });
  } catch (_) {
    // Dziennik nie moze blokowac pracy agenta, szczegolnie przed wgraniem migracji.
  }
}

Future<List<ContactEvent>> _fetchContactEvents(String contactId) async {
  try {
    final data = await _supabase
        .from('contact_events')
        .select()
        .eq('contact_id', contactId)
        .order('created_at', ascending: false);
    return _contactEventsFromSupabaseData(data);
  } catch (_) {
    return const [];
  }
}

Future<void> _hideContactFromActiveWork(Contact contact, String note) async {
  await _removeSameDayScheduledMeetingFromStatsIfNeeded(contact);
  final archivedAt = DateTime.now().toIso8601String();
  await _supabase
      .from('contacts')
      .update({'archived_at': archivedAt})
      .eq('id', contact.id);
  await _logContactEvent(
    contact: contact,
    eventType: 'contact_hidden',
    eventNote: note,
    metadata: {'archived_at': archivedAt},
  );
}

Future<void> _removeSameDayScheduledMeetingFromStatsIfNeeded(
  Contact contact,
) async {
  if (!_isMeetingStatus(contact.status)) return;

  final today = DateTime.now();
  final todayOnly = DateTime(today.year, today.month, today.day);
  try {
    final scheduledEvents = await _supabase
        .from('contact_events')
        .select('created_at')
        .eq('contact_id', contact.id)
        .inFilter('event_type', ['meeting_scheduled', 'meeting_rescheduled'])
        .order('created_at', ascending: false)
        .limit(1);
    if (scheduledEvents.isEmpty) return;
    final createdAt = DateTime.tryParse(
      scheduledEvents.first['created_at']?.toString() ?? '',
    )?.toLocal();
    if (createdAt == null) return;
    final createdDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
    if (!createdDay.isAtSameMomentAs(todayOnly)) return;

    await _setContactStatsCounting(contact: contact, countInStats: false);
    _statsRefreshNotifier.value++;
  } catch (_) {}
}

Future<List<Contact>> _fetchActiveContacts() async {
  final data = await _supabase
      .from('contacts')
      .select()
      .isFilter('archived_at', null)
      .isFilter('moved_to_client_at', null);

  final contacts = _contactsFromSupabaseData(data);
  return _movePostponedMeetingsToTomorrow(contacts);
}

Future<List<Contact>> _movePostponedMeetingsToTomorrow(
  List<Contact> contacts,
) async {
  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final targetDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  final updatedContacts = <Contact>[];

  for (final contact in contacts) {
    if (contact.status != 'postponed') {
      updatedContacts.add(contact);
      continue;
    }

    final targetTime = contact.contactTime.trim().isEmpty
        ? '10:00:00'
        : contact.contactTime;
    final note = _mergeContactNote(
      contact.note,
      'Przełożone bez terminu przeniesione na ${_shortDate(targetDate)} (${_weekdayName(targetDate)}).',
    );

    try {
      await _supabase
          .from('contacts')
          .update({
            'status': 'scheduled_meeting',
            'contact_date': _dateOnly(targetDate),
            'contact_time': targetTime,
            'meeting_time': targetTime,
            'contact_notification': null,
            'note': note,
          })
          .eq('id', contact.id);
      await _logContactEvent(
        contact: contact,
        eventType: 'meeting_rescheduled',
        eventNote:
            'Przełożone bez terminu przeniesione na ${_shortDate(targetDate)}.',
        metadata: {
          'contact_date': _dateOnly(targetDate),
          if (contact.contactDate != null)
            'previous_contact_date': _dateOnly(contact.contactDate!),
          'contact_time': targetTime,
          'source': 'postponed_without_term_cleanup',
        },
      );
      updatedContacts.add(
        contact.copyWith(
          status: 'scheduled_meeting',
          contactDate: targetDate,
          contactTime: targetTime,
          note: note,
        ),
      );
    } catch (_) {
      updatedContacts.add(contact);
    }
  }

  return updatedContacts;
}

const _notSoldReasons = [
  'Brak potrzeby',
  'Wysoka cena',
  'Brak zaufania',
  'Nie teraz',
  'Brak kontaktu',
  'Nie zainteresowany',
  'Brak osoby decyzyjnej',
  'Brak domknięcia',
  'Brak zdolności kredytowej',
  'Spotkanie się nie odbyło',
  'Przełożone',
];

bool _isMissedMeetingReason(String? reason) {
  final normalized = (reason ?? '').trim().toLowerCase();
  return normalized == 'brak kontaktu' ||
      normalized == 'spotkanie się nie odbyło' ||
      normalized == 'nie zainteresowany' ||
      normalized == 'niezainteresowany';
}

ContactStatus _statusByValue(String value) {
  return [
    ..._contactStatuses,
    ..._customContactStatusesNotifier.value,
    ..._defaultEditableContactStatuses,
  ].firstWhere(
    (status) => status.value == value,
    orElse: () => _contactStatuses.first,
  );
}

List<ContactStatus> _statusesForStage(String stage) {
  if (stage == 'contact') {
    return _customContactStatusesNotifier.value
        .where((status) => status.stage == stage)
        .toList();
  }

  final statuses = [
    ..._contactStatuses.where((status) => status.stage == stage),
    ..._customContactStatusesNotifier.value.where(
      (status) => status.stage == stage,
    ),
  ];
  if (stage == 'contact_type') {
    final contactTypes = [
      ..._contactProductStatuses(),
      ...statuses.where((status) => !_isRemovedDefaultContactType(status)),
    ];
    final seenValues = <String>{};
    return [
      for (final status in contactTypes)
        if (seenValues.add(status.value)) status,
    ];
  }
  return statuses;
}

String _stageForContactStatus(String status) {
  return _statusByValue(status).stage;
}

List<String> _contactTypeValuesFromRaw(String raw) {
  return raw
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .map(_normalizeContactProductValue)
      .toSet()
      .take(1)
      .toList();
}

String _contactTypeValuesToRaw(List<String> values) {
  return values
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .map(_normalizeContactProductValue)
      .toSet()
      .take(1)
      .join(',');
}

String _normalizeContactProductValue(String value) {
  return switch (value.trim()) {
    'contact_type_energy_bills' => 'product_photovoltaics',
    'contact_type_grid_outages' => 'product_energy_storage',
    'contact_type_health' => 'product_supporting_benefits',
    'contact_type_transmission_easement' => 'product_transmission_easement',
    'contact_type_oze' => 'product_photovoltaics',
    'contact_type_law' => 'product_transmission_easement',
    'product_energy_storage_backup' => 'product_energy_storage',
    'product_easement_compensation' => 'product_transmission_easement',
    'product_easement_audit' => 'product_transmission_easement',
    'product_water_filter' => 'product_supporting_benefits',
    'product_air_conditioning' => 'product_supporting_benefits',
    _ => value.trim(),
  };
}

List<ContactStatus> _contactTypeStatusesFor(Contact contact) {
  final rawTypes = contact.contactType.isNotEmpty
      ? contact.contactType
      : contact.contactQuality;
  final values = _contactTypeValuesFromRaw(rawTypes);
  final types = _statusesForStage('contact_type');
  final statuses = <ContactStatus>[];

  for (final value in values) {
    for (final type in types) {
      if (type.value == value) {
        statuses.add(type);
        break;
      }
    }
  }

  if (statuses.isEmpty) return [];
  return statuses.take(1).toList();
}

int _contactQualityStarsFromRaw(String rawQuality) {
  var stars = 0;
  for (final value
      in rawQuality
          .split(RegExp(r'[,;/\s]+'))
          .map((value) => value.trim().toLowerCase())) {
    if (value == 'stars_3' || value == 'top' || value == 'favorite') {
      stars = stars < 3 ? 3 : stars;
    } else if (value == 'stars_2' || value == 'strong') {
      stars = stars < 2 ? 2 : stars;
    } else if (value == 'stars_1' || value == 'relation') {
      stars = stars < 1 ? 1 : stars;
    }
  }
  return stars.clamp(0, _maxContactQualityStars);
}

String? _contactQualityRawFromStars(int stars) {
  final safeStars = stars.clamp(0, _maxContactQualityStars);
  return safeStars == 0 ? null : 'stars_$safeStars';
}

int _compareContactsByFavorite(Contact a, Contact b) {
  final qualityCompare = _contactQualityStarsFromRaw(
    b.contactQuality,
  ).compareTo(_contactQualityStarsFromRaw(a.contactQuality));
  if (qualityCompare != 0) return qualityCompare;

  final createdCompare = (b.createdAt ?? DateTime(1900)).compareTo(
    a.createdAt ?? DateTime(1900),
  );
  if (createdCompare != 0) return createdCompare;

  return a.contactName.toLowerCase().compareTo(b.contactName.toLowerCase());
}

Future<void> _loadCustomContactStatuses() async {
  final preferences = await _sharedPreferences();
  final raw = preferences.getString(
    _userScopedPreferenceKey(_customContactStatusesPreferenceKey),
  );
  if (raw == null || raw.isEmpty) {
    final seededStatuses = _seedDefaultEditableStatuses(const []);
    await _saveCustomContactStatuses(seededStatuses);
    return;
  }

  try {
    final decoded = jsonDecode(raw) as List;
    final loadedStatuses = decoded
        .map((item) => ContactStatus.fromJson(Map<String, dynamic>.from(item)))
        .where((status) => status.value.isNotEmpty && status.label.isNotEmpty)
        .toList();
    final seededStatuses = _seedDefaultEditableStatuses(loadedStatuses);
    await _saveCustomContactStatuses(seededStatuses);
  } catch (_) {
    final seededStatuses = _seedDefaultEditableStatuses(const []);
    await _saveCustomContactStatuses(seededStatuses);
  }
}

List<ContactStatus> _seedDefaultEditableStatuses(List<ContactStatus> statuses) {
  final normalizedStatuses = statuses
      .map(_normalizeEditableStatus)
      .where((status) => !_isRemovedDefaultContactType(status))
      .toList();
  final nextStatuses = [...normalizedStatuses];

  void addDefault(ContactStatus defaultStatus) {
    final hasValue = nextStatuses.any(
      (status) => status.value == defaultStatus.value,
    );
    final hasLabel = nextStatuses.any(
      (status) =>
          status.stage == defaultStatus.stage &&
          _normalizedStatusLabel(status.label) ==
              _normalizedStatusLabel(defaultStatus.label),
    );
    if (!hasValue && !hasLabel) nextStatuses.add(defaultStatus);
  }

  for (final status in _defaultEditableContactStatuses) {
    addDefault(status);
  }
  for (final type in _defaultEditableContactTypes) {
    addDefault(type);
  }
  for (final product in _contactProductStatuses()) {
    addDefault(product);
  }

  return nextStatuses;
}

bool _isRemovedDefaultContactType(ContactStatus status) {
  if (status.stage != 'contact_type') return false;
  return status.value == 'contact_type_panels_storage' ||
      status.value == 'contact_type_installation_expansion' ||
      status.value == 'contact_type_energy_bills' ||
      status.value == 'contact_type_grid_outages' ||
      status.value == 'contact_type_transmission_easement' ||
      status.value == 'product_energy_storage_backup' ||
      status.value == 'product_off_grid' ||
      status.value == 'product_easement_compensation' ||
      status.value == 'product_easement_audit' ||
      status.value == 'product_water_filter' ||
      status.value == 'product_air_conditioning' ||
      _normalizedStatusLabel(status.label) == 'panele z magazynem energii' ||
      _normalizedStatusLabel(status.label) == 'rozbudowa instalacji' ||
      _normalizedStatusLabel(status.label) == 'dopłaty do prądu' ||
      _normalizedStatusLabel(status.label) == 'wyłączenia sieci' ||
      _normalizedStatusLabel(status.label) == 'off-grid' ||
      _normalizedStatusLabel(status.label) == 'filtr wody' ||
      _normalizedStatusLabel(status.label) == 'klimatyzacja';
}

ContactStatus _normalizeEditableStatus(ContactStatus status) {
  ContactStatus? matchingDefault;
  for (final defaultStatus in [
    ..._defaultEditableContactStatuses,
    ..._defaultEditableContactTypes,
  ]) {
    if (defaultStatus.value == status.value) {
      matchingDefault = defaultStatus;
      break;
    }
  }

  final normalizedLabel =
      status.stage == 'contact_type' &&
          _normalizedStatusLabel(status.label) == 'dotacja'
      ? 'OZE'
      : status.label;

  if (matchingDefault == null &&
      normalizedLabel == status.label &&
      status.icon != null) {
    return status;
  }

  return ContactStatus(
    status.value,
    normalizedLabel,
    status.color,
    stage: status.stage,
    icon: status.icon ?? matchingDefault?.icon,
    isSystem: status.isSystem,
  );
}

String _normalizedStatusLabel(String label) {
  return label.trim().toLowerCase();
}

Future<void> _saveCustomContactStatuses(List<ContactStatus> statuses) async {
  _customContactStatusesNotifier.value = statuses;
  final preferences = await _sharedPreferences();
  await preferences.setString(
    _userScopedPreferenceKey(_customContactStatusesPreferenceKey),
    jsonEncode(statuses.map((status) => status.toJson()).toList()),
  );
}

Future<void> _renameContactType(ContactStatus status, String label) async {
  final nextLabel = label.trim();
  if (nextLabel.isEmpty || nextLabel == status.label) return;

  final previousStatuses = [..._customContactStatusesNotifier.value];
  final statuses = [
    for (final item in previousStatuses)
      if (item.value == status.value)
        ContactStatus(
          item.value,
          nextLabel,
          item.color,
          stage: item.stage,
          icon: item.icon,
          isSystem: item.isSystem,
        )
      else
        item,
  ];

  try {
    await _saveCustomContactStatuses(statuses);
  } catch (_) {
    _customContactStatusesNotifier.value = previousStatuses;
    rethrow;
  }
}

Future<void> _pushSettingsSubpage(BuildContext context, Widget page) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(opacity: curvedAnimation, child: child),
        );
      },
    ),
  );
}

String _dateOnly(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String _timeOnly(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _shortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month';
}

String _weekdayName(DateTime date) {
  return const [
    'pon.',
    'wt.',
    'śr.',
    'czw.',
    'pt.',
    'sob.',
    'nd.',
  ][date.weekday - 1];
}

String _weekdayNameFull(DateTime date) {
  return const [
    'Poniedziałek',
    'Wtorek',
    'Środa',
    'Czwartek',
    'Piątek',
    'Sobota',
    'Niedziela',
  ][date.weekday - 1];
}

String _displayDateTime(DateTime date, String time) {
  final shortTime = time.length >= 5 ? time.substring(0, 5) : time;
  return '${_shortDate(date)} (${_weekdayName(date)}), $shortTime';
}

String _meetingAddressLabel(Contact contact) {
  return _formatAddressLabel(
    address: contact.address,
    mapAddress: contact.mapAddress,
  );
}

String _formatAddressLabel({required String address, String? mapAddress}) {
  final contactAddress = _cleanMapAddress(address.trim());
  final cleanedMapAddress = _cleanMapAddress(mapAddress?.trim() ?? '');
  final contactHasPostal = RegExp(r'\b\d{2}-\d{3}\b').hasMatch(contactAddress);
  final raw = contactHasPostal || cleanedMapAddress.isEmpty
      ? contactAddress
      : cleanedMapAddress;
  if (raw.isEmpty) return 'Brak adresu';
  final parts = raw.split(',').map((part) => part.trim()).toList();
  if (parts.isEmpty) return raw;
  if (parts.length == 1) return _normalizeLocalityHouseOrder(parts.first);

  final postal = parts.firstWhere(
    (part) => _looksLikePostalCode(part),
    orElse: () => '',
  );
  final addressParts = parts.where((part) => part != postal).toList();
  final normalizedInlineAddressParts = addressParts
      .map(_normalizeLocalityHouseOrder)
      .toList();
  final houseNumberIndex = normalizedInlineAddressParts.indexWhere(
    _looksLikeHouseNumber,
  );
  if (houseNumberIndex >= 0) {
    final houseNumber = normalizedInlineAddressParts[houseNumberIndex];
    final localityParts = normalizedInlineAddressParts
        .where((part) => part != houseNumber)
        .where((part) => part.isNotEmpty)
        .toList();
    final locality = localityParts.isEmpty ? '' : localityParts.last;
    if (locality.isNotEmpty) {
      final formatted = '$locality $houseNumber';
      return postal.isEmpty ? formatted : '$formatted, $postal';
    }
  }

  final formatted = normalizedInlineAddressParts.join(', ');
  return postal.isEmpty ? formatted : '$formatted, $postal';
}

String _displayContactAddress(Contact contact) {
  return _meetingAddressLabel(contact);
}

String _displayTileContactAddress(Contact contact) {
  final formatted = _meetingAddressLabel(contact);
  if (formatted.isEmpty || formatted == 'Brak adresu') return formatted;
  return formatted
      .split(',')
      .map((part) => part.trim())
      .where((part) => !_looksLikePostalCode(part))
      .join(', ');
}

String _cleanMapAddress(String raw) {
  final parts = raw.split(',').map((part) => part.trim()).where((part) {
    final normalized = part.toLowerCase();
    return part.isNotEmpty &&
        normalized != 'polska' &&
        !normalized.startsWith('gmina ') &&
        !normalized.startsWith('powiat ') &&
        !normalized.startsWith('województwo ');
  }).toList();
  return parts.join(', ');
}

bool _looksLikePostalCode(String value) {
  return RegExp(r'^\d{2}-\d{3}$').hasMatch(value.trim());
}

bool _looksLikeHouseNumber(String value) {
  return RegExp(r'^\d+[a-zA-Z]?/?\d*[a-zA-Z]?$').hasMatch(value.trim());
}

String _normalizeLocalityHouseOrder(String value) {
  final trimmed = value.trim();
  final match = RegExp(
    r'^(\d+[a-zA-Z]?/?\d*[a-zA-Z]?)\s+(.+)$',
  ).firstMatch(trimmed);
  if (match == null) return trimmed;
  return '${match.group(2)!.trim()} ${match.group(1)!.trim()}';
}

bool _isSameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final letters = parts
      .take(2)
      .map((part) => part.characters.first.toUpperCase());
  final result = letters.join();
  return result.isEmpty ? '?' : result;
}

String _userDisplayName(User? user) {
  final metadata = user?.userMetadata ?? <String, dynamic>{};
  final name =
      (metadata['full_name'] ?? metadata['name'] ?? metadata['display_name'])
          ?.toString()
          .trim();
  if (name != null && name.isNotEmpty) return name;

  final email = user?.email ?? '';
  final localPart = email.split('@').first;
  if (localPart.isEmpty) return 'Agent';

  return localPart.replaceAll(RegExp(r'[._-]+'), ' ');
}

String _userInitials(User? user) {
  final displayName = _userDisplayName(user);
  final initials = _initials(displayName);
  if (initials != '?') return initials;

  final email = user?.email ?? '';
  return email.isEmpty ? 'A' : email.characters.first.toUpperCase();
}

Future<void> _callPhone(BuildContext context, String phone) async {
  final uri = Uri(scheme: 'tel', path: _normalizePhone(phone));
  final launched = await launchUrl(uri);
  if (launched || !context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Nie udało się wykonać połączenia.')),
    );
}

Future<void> _sendSms(BuildContext context, String phone) async {
  final uri = Uri(scheme: 'sms', path: _normalizePhone(phone));
  final launched = await launchUrl(uri);
  if (launched || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Nie udało się otworzyć wiadomości SMS.')),
    );
}

String _businessCardObjectPath(String userId) {
  return '$userId/business_card.png';
}

Future<File> _businessCardLocalFile() async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/doorka_business_card.png');
}

String _fileNameFromPath(String path) {
  return path.split(RegExp(r'[/\\]')).last;
}

Future<String> _businessCardDisplayName(String path) async {
  final preferences = await _sharedPreferences();
  final savedName = preferences
      .getString(_businessCardFileNamePreferenceKey)
      ?.trim();
  if (savedName != null && savedName.isNotEmpty) return savedName;
  return _fileNameFromPath(path);
}

Future<String?> _loadBusinessCardPath() async {
  final preferences = await _sharedPreferences();
  final savedPath = preferences.getString(_businessCardPathPreferenceKey);
  if (savedPath != null && savedPath.isNotEmpty) {
    final savedFile = File(savedPath);
    if (await savedFile.exists()) {
      _businessCardPathNotifier.value = savedPath;
      return savedPath;
    }
  }

  final userId = _supabase.auth.currentUser?.id;
  if (userId == null) return null;

  try {
    final bytes = await _supabase.storage
        .from(_businessCardStorageBucket)
        .download(_businessCardObjectPath(userId));
    final file = await _businessCardLocalFile();
    await file.writeAsBytes(bytes, flush: true);
    await preferences.setString(_businessCardPathPreferenceKey, file.path);
    _businessCardPathNotifier.value = file.path;
    return file.path;
  } catch (_) {
    _businessCardPathNotifier.value = null;
    return null;
  }
}

class _BusinessCardUploadException implements Exception {
  const _BusinessCardUploadException(this.message);

  final String message;
}

Future<String?> _uploadBusinessCard(XFile image) async {
  final userId = _supabase.auth.currentUser?.id;
  if (userId == null) return null;

  final lowerPath = image.path.toLowerCase();
  if (!lowerPath.endsWith('.png')) {
    throw const _BusinessCardUploadException('Wizytówka musi być plikiem PNG.');
  }

  final sourceFile = File(image.path);
  final length = await sourceFile.length();
  if (length > 2 * 1024 * 1024) {
    throw const _BusinessCardUploadException('Wgrywany plik jest za duży.');
  }

  final bytes = await sourceFile.readAsBytes();
  await _supabase.storage
      .from(_businessCardStorageBucket)
      .uploadBinary(
        _businessCardObjectPath(userId),
        bytes,
        fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
      );

  final localFile = await _businessCardLocalFile();
  await localFile.writeAsBytes(bytes, flush: true);
  final preferences = await _sharedPreferences();
  await preferences.setString(_businessCardPathPreferenceKey, localFile.path);
  await preferences.setString(
    _businessCardFileNamePreferenceKey,
    image.name.trim().isEmpty ? _fileNameFromPath(image.path) : image.name,
  );
  _businessCardPathNotifier.value = localFile.path;
  return localFile.path;
}

Future<void> _sendBusinessCard(
  BuildContext context, {
  String phone = '',
}) async {
  if (phone.trim().isEmpty) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Kontakt nie ma numeru telefonu.')),
      );
    return;
  }

  final path = await _loadBusinessCardPath();
  if (path == null || path.isEmpty) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Najpierw wgraj wizytówkę w ustawieniach.'),
        ),
      );
    return;
  }

  try {
    await const MethodChannel('doorka/messaging').invokeMethod<void>(
      'sendBusinessCard',
      {'phone': _normalizePhone(phone), 'path': path},
    );
  } on MissingPluginException catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Zainstaluj aplikację ponownie, żeby uruchomić wysyłkę wizytówki.',
          ),
        ),
      );
  } on PlatformException catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Nie udało się otworzyć wiadomości z wizytówką.'),
        ),
      );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Nie udało się wysłać wizytówki.')),
      );
  }
}

String _normalizePhone(String phone) {
  return phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
}

Future<void> _openMap(BuildContext context, String address) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': address,
  });
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (launched || !context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Nie udało się otworzyć mapy.')),
    );
}
