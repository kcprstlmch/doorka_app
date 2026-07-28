part of '../../main.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key, required this.refreshSignal});

  final int refreshSignal;

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  late Future<List<Contact>> _contactsFuture;
  List<Contact> _contactsCache = [];
  final Set<String> _selectedContactIds = {};
  int _contactTilesResetSignal = 0;
  String _contactSortMode = 'latest';
  List<String> _contactOrderIds = [];
  List<String> _waitingContactOrderIds = [];
  bool _scheduledVisitsExpanded = true;
  bool _scheduledPhonesExpanded = true;
  int _contactColumns = 1;

  @override
  void initState() {
    super.initState();
    _loadContactSortPreference();
    _loadContactOrderIds();
    _contactsFuture = _fetchContacts();
    _contactsRefreshNotifier.addListener(_handleExternalRefresh);
  }

  void _handleExternalRefresh() {
    unawaited(_reload());
  }

  @override
  void dispose() {
    _contactsRefreshNotifier.removeListener(_handleExternalRefresh);
    super.dispose();
  }

  Future<void> _loadContactSortPreference() async {
    final preferences = await _sharedPreferences();
    if (!mounted) return;
    final mode = preferences.getString(_contactSortModePreferenceKey);
    setState(() => _contactSortMode = mode ?? 'latest');
  }

  Future<void> _setContactSortMode(String mode) async {
    final preferences = await _sharedPreferences();
    await preferences.setString(_contactSortModePreferenceKey, mode);
    if (!mounted) return;
    setState(() => _contactSortMode = mode);
  }

  Future<void> _loadContactOrderIds() async {
    final contactIds = await _loadSavedOrderIds(_contactOrderPreferenceKey);
    final waitingIds = await _loadSavedOrderIds(
      _waitingContactOrderPreferenceKey,
    );
    if (!mounted) return;
    setState(() {
      _contactOrderIds = contactIds;
      _waitingContactOrderIds = waitingIds;
    });
  }

  @override
  void didUpdateWidget(covariant ContactsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      _reload();
    }
  }

  Future<List<Contact>> _fetchContacts() async {
    final contacts = await _fetchActiveContacts();
    final visibleContacts = contacts
        .where((contact) => !_isMeetingStatus(contact.status))
        .toList();
    visibleContacts.sort(_compareContactsByLatest);
    _contactsCache = visibleContacts;
    return visibleContacts;
  }

  bool _isWaitingContact(Contact contact) =>
      contact.contactNotification != null;

  Future<void> _reload() async {
    if (!mounted) return;
    try {
      final contacts = await _fetchContacts().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _contactsFuture = Future.value(contacts));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  Future<void> _addContact() async {
    final saved = await showAddContactSheet(context, initialStatus: 'contact');
    if (saved == true) {
      await _reload();
    }
  }

  void _resetOpenContactTiles() {
    if (!mounted) return;
    setState(() => _contactTilesResetSignal++);
  }

  Future<void> _deleteContact(Contact contact) async {
    await _hideContactFromActiveWork(
      contact,
      'Kontakt usunięty z aktywnej listy.',
    );
    final nextContacts = _contactsCache
        .where((item) => item.id != contact.id)
        .toList();
    nextContacts.sort(_compareContactsByLatest);
    setState(() => _contactsCache = nextContacts);
  }

  Future<void> _moveContactToMeeting(Contact contact) async {
    final updatedData = await _supabase
        .from('contacts')
        .update({
          'status': 'scheduled_meeting',
          'contact_date': _dateOnly(
            DateTime.now().add(const Duration(days: 1)),
          ),
          'contact_time': '18:00:00',
          'meeting_time': '18:00:00',
        })
        .eq('id', contact.id)
        .select()
        .single();
    final updatedContact = Contact.fromMap(
      Map<String, dynamic>.from(updatedData),
    );
    await _logContactEvent(
      contact: updatedContact,
      eventType: 'meeting_scheduled',
      eventNote: 'Kontakt przeniesiony do umówionych spotkań.',
      metadata: {
        'previous_status': contact.status,
        'next_status': updatedContact.status,
        'contact_date': updatedContact.contactDate?.toIso8601String(),
        'contact_time': updatedContact.contactTime,
      },
    );
    _updateContactInList(updatedContact);
  }

  void _toggleContactSelection(Contact contact) {
    if (!mounted) return;
    setState(() {
      if (_selectedContactIds.contains(contact.id)) {
        _selectedContactIds.remove(contact.id);
      } else {
        _selectedContactIds.add(contact.id);
      }
    });
  }

  void _updateContactInList(Contact updatedContact) {
    if (_isMeetingStatus(updatedContact.status)) {
      final nextContacts = _contactsCache
          .where((contact) => contact.id != updatedContact.id)
          .toList();
      nextContacts.sort(_compareContactsByLatest);
      setState(() => _contactsCache = nextContacts);
      return;
    }

    final hadContact = _contactsCache.any(
      (contact) => contact.id == updatedContact.id,
    );
    final nextContacts = hadContact
        ? [
            for (final contact in _contactsCache)
              if (contact.id == updatedContact.id) updatedContact else contact,
          ]
        : [..._contactsCache, updatedContact];

    nextContacts.sort(_compareContactsByLatest);
    setState(() => _contactsCache = nextContacts);
  }

  List<Contact> _sortedContacts(List<Contact> contacts) {
    final typeFilter = _contactSortMode.startsWith('type:')
        ? _contactSortMode.substring('type:'.length)
        : null;
    final sortedContacts = contacts.where((contact) {
      if (typeFilter == null || typeFilter.isEmpty) return true;
      return _contactTypeValuesFromRaw(
        contact.contactType,
      ).contains(typeFilter);
    }).toList();

    sortedContacts.sort(_compareContactsByLatest);
    return sortedContacts;
  }

  int _compareContactsByLatest(Contact a, Contact b) {
    final dateCompare = (b.createdAt ?? DateTime(1900)).compareTo(
      a.createdAt ?? DateTime(1900),
    );
    if (dateCompare != 0) return dateCompare;
    return b.id.compareTo(a.id);
  }

  List<Contact> _sortedActiveContacts(List<Contact> contacts) {
    if (_contactSortMode == 'latest') {
      return _sortedContacts(contacts);
    }
    return _sortItemsBySavedOrder(
      _sortedContacts(contacts),
      _contactOrderIds,
      (contact) => contact.id,
    );
  }

  List<Contact> _sortedWaitingContacts(List<Contact> contacts) {
    if (_contactSortMode == 'latest') {
      return _sortedContacts(contacts);
    }
    return _sortItemsBySavedOrder(
      _sortedContacts(contacts),
      _waitingContactOrderIds,
      (contact) => contact.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<List<Contact>>(
        future: _contactsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać kontaktów.',
              detail: snapshot.error.toString(),
            );
          }

          final contacts = _contactsCache;
          final activeContacts = _sortedActiveContacts(
            contacts.where((contact) => !_isWaitingContact(contact)).toList(),
          );
          final waitingContacts = _sortedWaitingContacts(
            contacts
                .where(
                  (contact) =>
                      _isWaitingContact(contact) &&
                      (contact.contactFollowUpType == null ||
                          contact.contactFollowUpType!.isEmpty),
                )
                .toList(),
          );
          final scheduledVisits = _sortedWaitingContacts(
            contacts
                .where((contact) => contact.contactFollowUpType == 'visit')
                .toList(),
          );
          final scheduledPhones = _sortedWaitingContacts(
            contacts
                .where((contact) => contact.contactFollowUpType == 'phone')
                .toList(),
          );

          if (contacts.isEmpty) {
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
                                  icon: Icons.contacts_outlined,
                                  text: 'Nie masz jeszcze kontaktów.',
                                  detail: 'Dodaj pierwszy kontakt.',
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
                    child: _AddContactHorizontalButton(onPressed: _addContact),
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
                    onTap: _resetOpenContactTiles,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 96),
                      children: [
                        _ContactSortBar(
                          selectedMode: _contactSortMode,
                          contactCount: contacts.length,
                          onChanged: _setContactSortMode,
                          columns: _contactColumns,
                          onColumnsChanged: (value) =>
                              setState(() => _contactColumns = value),
                        ),
                        _ReorderableContactTileList(
                          contacts: activeContacts,
                          columns: _contactColumns,
                          itemBuilder: (contact) => _ContactTile(
                            key: ValueKey(contact.id),
                            contact: contact,
                            isSelected: _selectedContactIds.contains(
                              contact.id,
                            ),
                            isSelectionMode: _selectedContactIds.isNotEmpty,
                            primaryActionIcon: Icons.event_available_outlined,
                            primaryActionLabel: 'Umów',
                            showContactTypePill: false,
                            onPrimaryAction: () =>
                                _moveContactToMeeting(contact),
                            onDelete: () => _deleteContact(contact),
                            onContactChanged: _updateContactInList,
                            onToggleSelection: () =>
                                _toggleContactSelection(contact),
                            resetSignal: _contactTilesResetSignal,
                          ),
                        ),
                        if (scheduledVisits.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _ContactDetailsToggle(
                            title: 'Zaplanowane wizyty',
                            expanded: _scheduledVisitsExpanded,
                            onTap: () => setState(() {
                              _scheduledVisitsExpanded =
                                  !_scheduledVisitsExpanded;
                            }),
                          ),
                          if (_scheduledVisitsExpanded) ...[
                            const SizedBox(height: 8),
                            _ReorderableContactTileList(
                              contacts: scheduledVisits,
                              columns: _contactColumns,
                              itemBuilder: (contact) => _ContactTile(
                                key: ValueKey('visit-${contact.id}'),
                                contact: contact,
                                isSelected: _selectedContactIds.contains(
                                  contact.id,
                                ),
                                isSelectionMode: _selectedContactIds.isNotEmpty,
                                primaryActionIcon:
                                    Icons.event_available_outlined,
                                primaryActionLabel: 'Umów',
                                showContactTypePill: false,
                                onPrimaryAction: () =>
                                    _moveContactToMeeting(contact),
                                onDelete: () => _deleteContact(contact),
                                onContactChanged: _updateContactInList,
                                onToggleSelection: () =>
                                    _toggleContactSelection(contact),
                                resetSignal: _contactTilesResetSignal,
                              ),
                            ),
                          ],
                        ],
                        if (scheduledPhones.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _ContactDetailsToggle(
                            title: 'Zaplanowane telefony',
                            expanded: _scheduledPhonesExpanded,
                            onTap: () => setState(() {
                              _scheduledPhonesExpanded =
                                  !_scheduledPhonesExpanded;
                            }),
                          ),
                          if (_scheduledPhonesExpanded) ...[
                            const SizedBox(height: 8),
                            _ReorderableContactTileList(
                              contacts: scheduledPhones,
                              columns: _contactColumns,
                              itemBuilder: (contact) => _ContactTile(
                                key: ValueKey('phone-${contact.id}'),
                                contact: contact,
                                isSelected: _selectedContactIds.contains(
                                  contact.id,
                                ),
                                isSelectionMode: _selectedContactIds.isNotEmpty,
                                primaryActionIcon:
                                    Icons.event_available_outlined,
                                primaryActionLabel: 'Umów',
                                showContactTypePill: false,
                                onPrimaryAction: () =>
                                    _moveContactToMeeting(contact),
                                onDelete: () => _deleteContact(contact),
                                onContactChanged: _updateContactInList,
                                onToggleSelection: () =>
                                    _toggleContactSelection(contact),
                                resetSignal: _contactTilesResetSignal,
                              ),
                            ),
                          ],
                        ],
                        if (waitingContacts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const _ContactDetailsSectionTitle('Do przeczekania'),
                          const SizedBox(height: 8),
                          _ReorderableContactTileList(
                            contacts: waitingContacts,
                            columns: _contactColumns,
                            itemBuilder: (contact) => _ContactTile(
                              key: ValueKey('waiting-${contact.id}'),
                              contact: contact,
                              isSelected: _selectedContactIds.contains(
                                contact.id,
                              ),
                              isSelectionMode: _selectedContactIds.isNotEmpty,
                              primaryActionIcon: Icons.event_available_outlined,
                              primaryActionLabel: 'Umów',
                              showContactTypePill: false,
                              onPrimaryAction: () =>
                                  _moveContactToMeeting(contact),
                              onDelete: () => _deleteContact(contact),
                              onContactChanged: _updateContactInList,
                              onToggleSelection: () =>
                                  _toggleContactSelection(contact),
                              resetSignal: _contactTilesResetSignal,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: _AddContactHorizontalButton(onPressed: _addContact),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReorderableContactTileList extends StatelessWidget {
  const _ReorderableContactTileList({
    required this.contacts,
    required this.itemBuilder,
    this.columns = 1,
  });

  final List<Contact> contacts;
  final Widget Function(Contact contact) itemBuilder;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) return const SizedBox.shrink();

    if (columns == 1) {
      return Column(
        children: [
          for (final contact in contacts)
            KeyedSubtree(
              key: ValueKey('contact-${contact.id}'),
              child: itemBuilder(contact),
            ),
        ],
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: contacts.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: columns == 3 ? 0.82 : 0.92,
      ),
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return KeyedSubtree(
          key: ValueKey('contact-${contact.id}'),
          child: itemBuilder(contact),
        );
      },
    );
  }
}
