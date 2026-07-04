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
  bool _sortContactsByQuality = true;
  List<String> _contactOrderIds = [];
  List<String> _waitingContactOrderIds = [];

  @override
  void initState() {
    super.initState();
    _loadContactSortPreference();
    _loadContactOrderIds();
    _contactsFuture = _fetchContacts();
  }

  Future<void> _loadContactSortPreference() async {
    final preferences = await _sharedPreferences();
    if (!mounted) return;
    final mode = preferences.getString(_contactSortModePreferenceKey);
    setState(() => _sortContactsByQuality = mode != 'latest');
  }

  Future<void> _setContactSortMode(bool sortByQuality) async {
    final preferences = await _sharedPreferences();
    await preferences.setString(
      _contactSortModePreferenceKey,
      sortByQuality ? 'quality' : 'latest',
    );
    if (!mounted) return;
    setState(() => _sortContactsByQuality = sortByQuality);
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
    visibleContacts.sort(_compareContactsByFavorite);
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
      _reload();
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
    nextContacts.sort(_compareContactsByFavorite);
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
      nextContacts.sort(_compareContactsByFavorite);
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

    nextContacts.sort(_compareContactsByFavorite);
    setState(() => _contactsCache = nextContacts);
  }

  List<Contact> _sortedContacts(List<Contact> contacts) {
    final sortedContacts = [...contacts];
    final contactTypes = _statusesForStage('contact_type');
    sortedContacts.sort((a, b) {
      final typeCompare = _contactTypeOrderIndex(
        a,
        contactTypes,
      ).compareTo(_contactTypeOrderIndex(b, contactTypes));
      if (typeCompare != 0) return typeCompare;

      return _sortContactsByQuality
          ? _compareContactsByFavorite(a, b)
          : (b.createdAt ?? DateTime(1900)).compareTo(
              a.createdAt ?? DateTime(1900),
            );
    });
    return sortedContacts;
  }

  List<Contact> _sortedActiveContacts(List<Contact> contacts) {
    return _sortItemsBySavedOrder(
      _sortedContacts(contacts),
      _contactOrderIds,
      (contact) => contact.id,
    );
  }

  List<Contact> _sortedWaitingContacts(List<Contact> contacts) {
    return _sortItemsBySavedOrder(
      _sortedContacts(contacts),
      _waitingContactOrderIds,
      (contact) => contact.id,
    );
  }

  Future<void> _reorderVisibleContacts(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    await _reorderContactsWithPreference(
      visibleContacts,
      oldIndex,
      newIndex,
      _contactOrderPreferenceKey,
      (ids) => _contactOrderIds = ids,
    );
  }

  Future<void> _reorderWaitingContacts(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    await _reorderContactsWithPreference(
      visibleContacts,
      oldIndex,
      newIndex,
      _waitingContactOrderPreferenceKey,
      (ids) => _waitingContactOrderIds = ids,
    );
  }

  Future<void> _reorderContactsWithPreference(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
    String preferenceKey,
    void Function(List<String> ids) updateOrderIds,
  ) async {
    final nextVisible = [...visibleContacts];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedContact = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedContact);
    final nextIds = nextVisible.map((contact) => contact.id).toList();
    setState(() => updateOrderIds(nextIds));
    await _saveSavedOrderIds(preferenceKey, nextIds);
  }

  int _contactTypeOrderIndex(
    Contact contact,
    List<ContactStatus> contactTypes,
  ) {
    final values = _contactTypeValuesFromRaw(contact.contactType);
    if (values.isEmpty) return contactTypes.length + 1;
    final index = contactTypes.indexWhere((type) => type.value == values.first);
    return index == -1 ? contactTypes.length + 1 : index;
  }

  Future<void> _reorderContactTypePriority(int oldIndex, int newIndex) async {
    final types = _statusesForStage('contact_type');
    if (oldIndex < 0 ||
        oldIndex >= types.length ||
        newIndex < 0 ||
        newIndex >= types.length ||
        oldIndex == newIndex) {
      return;
    }

    final movedValue = types[oldIndex].value;
    final targetValue = types[newIndex].value;
    final previousStatuses = [..._customContactStatusesNotifier.value];
    final contactTypes = previousStatuses
        .where((status) => status.stage == 'contact_type')
        .toList();
    final movedIndex = contactTypes.indexWhere(
      (status) => status.value == movedValue,
    );
    final targetIndex = contactTypes.indexWhere(
      (status) => status.value == targetValue,
    );
    if (movedIndex == -1 || targetIndex == -1) return;

    final movedType = contactTypes.removeAt(movedIndex);
    contactTypes.insert(targetIndex, movedType);

    var typeIndex = 0;
    final nextStatuses = previousStatuses.map((status) {
      if (status.stage != 'contact_type') return status;
      return contactTypes[typeIndex++];
    }).toList();

    try {
      await _saveCustomContactStatuses(nextStatuses);
      if (!mounted) return;
      setState(() {});
    } catch (error) {
      _customContactStatusesNotifier.value = previousStatuses;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Nie udało się zapisać kolejności: $error')),
        );
    }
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
            contacts.where(_isWaitingContact).toList(),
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
                          sortByQuality: _sortContactsByQuality,
                          contactCount: contacts.length,
                          onSelectQuality: () => _setContactSortMode(true),
                          onSelectLatest: () => _setContactSortMode(false),
                        ),
                        _ContactTypeOrderTabs(
                          onReorder: _reorderContactTypePriority,
                        ),
                        _ReorderableContactTileList(
                          contacts: activeContacts,
                          onReorder: (oldIndex, newIndex) =>
                              _reorderVisibleContacts(
                                activeContacts,
                                oldIndex,
                                newIndex,
                              ),
                          itemBuilder: (contact) => _ContactTile(
                            key: ValueKey(contact.id),
                            contact: contact,
                            isSelected: _selectedContactIds.contains(
                              contact.id,
                            ),
                            isSelectionMode: _selectedContactIds.isNotEmpty,
                            primaryActionIcon: Icons.event_available_outlined,
                            primaryActionLabel: 'Umów',
                            onPrimaryAction: () =>
                                _moveContactToMeeting(contact),
                            onDelete: () => _deleteContact(contact),
                            onContactChanged: _updateContactInList,
                            onToggleSelection: () =>
                                _toggleContactSelection(contact),
                            resetSignal: _contactTilesResetSignal,
                          ),
                        ),
                        if (waitingContacts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const _ContactDetailsSectionTitle('Do przeczekania'),
                          const SizedBox(height: 8),
                          _ReorderableContactTileList(
                            contacts: waitingContacts,
                            onReorder: (oldIndex, newIndex) =>
                                _reorderWaitingContacts(
                                  waitingContacts,
                                  oldIndex,
                                  newIndex,
                                ),
                            itemBuilder: (contact) => _ContactTile(
                              key: ValueKey('waiting-${contact.id}'),
                              contact: contact,
                              isSelected: _selectedContactIds.contains(
                                contact.id,
                              ),
                              isSelectionMode: _selectedContactIds.isNotEmpty,
                              primaryActionIcon: Icons.event_available_outlined,
                              primaryActionLabel: 'Umów',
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
    required this.onReorder,
    required this.itemBuilder,
  });

  final List<Contact> contacts;
  final ReorderCallback onReorder;
  final Widget Function(Contact contact) itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) return const SizedBox.shrink();

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      proxyDecorator: _reorderProxyDecorator,
      onReorderItem: onReorder,
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return Stack(
          key: ValueKey('contact-reorder-${contact.id}'),
          children: [
            itemBuilder(contact),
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
    );
  }
}
