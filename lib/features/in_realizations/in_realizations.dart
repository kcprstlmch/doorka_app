part of '../../main.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key, required this.onContactRestored});

  final VoidCallback onContactRestored;

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  late Future<List<Client>> _clientsFuture;
  List<Client> _clientsCache = [];
  Set<String> _dashboardPinnedClientIds = {};

  @override
  void initState() {
    super.initState();
    _clientsFuture = _fetchClients();
    _loadDashboardPinnedClients();
  }

  Future<void> _loadDashboardPinnedClients() async {
    final ids = await _loadDashboardPinnedClientIds();
    if (!mounted) return;
    setState(() => _dashboardPinnedClientIds = ids);
    _dashboardPinnedClientIdsNotifier.value = {...ids};
  }

  Future<List<Client>> _fetchClients() async {
    final data = await _supabase
        .from('clients')
        .select()
        .isFilter('archived_at', null);

    final clients = (data as List)
        .map((item) => Client.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    _clientsCache = await _sortClientsBySavedOrder(clients);
    return _clientsCache;
  }

  Future<List<Client>> _sortClientsBySavedOrder(List<Client> clients) async {
    final savedOrder = await _loadSavedOrderIds(_clientOrderPreferenceKey);
    return _sortItemsBySavedOrder(clients, savedOrder, (client) => client.id);
  }

  Future<void> _saveClientOrder(List<Client> clients) async {
    await _saveSavedOrderIds(
      _clientOrderPreferenceKey,
      clients.map((client) => client.id).toList(),
    );
  }

  Future<void> _toggleDashboardPinnedClient(Client client) async {
    final nextIds = {..._dashboardPinnedClientIds};
    if (!nextIds.add(client.id)) {
      nextIds.remove(client.id);
    }
    setState(() => _dashboardPinnedClientIds = nextIds);
    await _saveDashboardPinnedClientIds(nextIds);
  }

  Future<void> _reload() async {
    try {
      final clients = await _fetchClients().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _clientsFuture = Future.value(clients));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  void _updateClientInList(Client updatedClient) {
    final hadClient = _clientsCache.any(
      (client) => client.id == updatedClient.id,
    );
    final nextClients = hadClient
        ? [
            for (final client in _clientsCache)
              if (client.id == updatedClient.id) updatedClient else client,
          ]
        : [..._clientsCache, updatedClient];

    setState(() {
      _clientsCache = nextClients;
      _clientsFuture = Future.value(nextClients);
    });
  }

  void _removeClientFromList(Client removedClient) {
    final nextClients = [
      for (final client in _clientsCache)
        if (client.id != removedClient.id) client,
    ];

    setState(() {
      _clientsCache = nextClients;
      _clientsFuture = Future.value(nextClients);
    });
  }

  Future<void> _reorderActiveClients(int oldIndex, int newIndex) async {
    final activeClients = _clientsCache.where(_isActiveRealization).toList();
    final completedClients = _clientsCache
        .where((client) => !_isActiveRealization(client))
        .toList();
    if (oldIndex < 0 || oldIndex >= activeClients.length) return;
    var targetIndex = newIndex;
    targetIndex = targetIndex.clamp(0, activeClients.length - 1).toInt();

    final movedClient = activeClients.removeAt(oldIndex);
    activeClients.insert(targetIndex, movedClient);
    final nextClients = [...activeClients, ...completedClients];

    setState(() {
      _clientsCache = nextClients;
      _clientsFuture = Future.value(nextClients);
    });
    await _saveClientOrder(nextClients);
  }

  Future<void> _addManualRealization() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final basics = await _showManualRealizationBasicsDialog(context);
    if (basics == null || !mounted) return;

    final intake = await _showRealizationIntakeDialog(
      context,
      contactName: basics.clientName,
      phone: basics.phone,
      meetingAddress: basics.address,
    );
    if (intake == null) return;

    final data = await _supabase
        .from('clients')
        .insert({
          'agent_id': user.id,
          'client_name': basics.clientName,
          'phone': basics.phone,
          'correspondence_address': basics.address,
          'installation_address': intake.installationAddress,
          'product_name': intake.productName,
          'contract_signed_at': _dateOnly(DateTime.now()),
          'execution_method': intake.executionMethod,
          'gross_amount': intake.amount,
          'status': intake.status,
        })
        .select()
        .single();

    final client = Client.fromMap(Map<String, dynamic>.from(data));
    final nextClients = await _sortClientsBySavedOrder([
      ..._clientsCache,
      client,
    ]);
    if (!mounted) return;
    setState(() {
      _clientsCache = nextClients;
      _clientsFuture = Future.value(nextClients);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Dodano do realizacji.')));
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<List<Client>>(
        future: _clientsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać realizacji.',
              detail: snapshot.error.toString(),
            );
          }

          final clients = snapshot.data ?? [];
          if (clients.isEmpty) {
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
                                  icon: Icons.precision_manufacturing_outlined,
                                  text: 'Nie masz jeszcze realizacji.',
                                  detail:
                                      'Przesuń kontakt w prawo, gdy umowa jest gotowa do realizacji.',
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
                      onPressed: _addManualRealization,
                      label: 'Dodaj do realizacji',
                      icon: Icons.assignment_turned_in_outlined,
                    ),
                  ),
                ),
              ],
            );
          }

          final activeClients = clients.where(_isActiveRealization).toList();
          final completedClients = clients
              .where((client) => !_isActiveRealization(client))
              .toList();

          return Stack(
            children: [
              Positioned.fill(
                child: RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [
                      _RealizationSection(
                        title: 'Aktywne realizacje',
                        initiallyExpanded: true,
                        emptyText: 'Brak aktywnych realizacji.',
                        clients: activeClients,
                        onClientChanged: _updateClientInList,
                        onClientRemoved: _removeClientFromList,
                        onRestoredToMeeting: widget.onContactRestored,
                        onReorder: _reorderActiveClients,
                        dashboardPinnedClientIds: _dashboardPinnedClientIds,
                        onToggleDashboardPin: _toggleDashboardPinnedClient,
                      ),
                      const SizedBox(height: 16),
                      _RealizationSection(
                        title: 'Już zrealizowane',
                        initiallyExpanded: false,
                        emptyText: 'Brak zrealizowanych inwestycji.',
                        clients: completedClients,
                        onClientChanged: _updateClientInList,
                        onClientRemoved: _removeClientFromList,
                        onRestoredToMeeting: widget.onContactRestored,
                        dashboardPinnedClientIds: _dashboardPinnedClientIds,
                        onToggleDashboardPin: _toggleDashboardPinnedClient,
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: _AddContactHorizontalButton(
                    onPressed: _addManualRealization,
                    label: 'Dodaj do realizacji',
                    icon: Icons.assignment_turned_in_outlined,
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

class _ManualRealizationBasics {
  const _ManualRealizationBasics({
    required this.clientName,
    required this.phone,
    required this.address,
  });

  final String clientName;
  final String phone;
  final String address;
}

Future<_ManualRealizationBasics?> _showManualRealizationBasicsDialog(
  BuildContext context,
) {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  return showDialog<_ManualRealizationBasics>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Dodaj do realizacji'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Dane klienta'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(hintText: 'Telefon'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: addressController,
            decoration: const InputDecoration(hintText: 'Adres'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              _ManualRealizationBasics(
                clientName: nameController.text.trim(),
                phone: phoneController.text.trim(),
                address: addressController.text.trim(),
              ),
            );
          },
          child: const Text('Dalej'),
        ),
      ],
    ),
  ).whenComplete(() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
  });
}

bool _isActiveRealization(Client client) {
  return _realizationStageOrder(client.status) < 6;
}

int _realizationStageOrder(String status) {
  return switch (status) {
    'signed_contract' => 1,
    'financing_approved' || 'partial_payment_paid' => 2,
    'welcome_call_done' => 3,
    'scheduling_installation' => 4,
    'in_installation' => 5,
    'installed' => 6,
    'reported_to_grid_operator' => 7,
    'subsidy_reported' => 8,
    'lost' => 9,
    _ => 1,
  };
}

class _RealizationSection extends StatefulWidget {
  const _RealizationSection({
    required this.title,
    required this.initiallyExpanded,
    required this.emptyText,
    required this.clients,
    required this.onClientChanged,
    required this.onClientRemoved,
    required this.onRestoredToMeeting,
    this.onReorder,
    this.dashboardPinnedClientIds = const <String>{},
    this.onToggleDashboardPin,
  });

  final String title;
  final bool initiallyExpanded;
  final String emptyText;
  final List<Client> clients;
  final ValueChanged<Client> onClientChanged;
  final ValueChanged<Client> onClientRemoved;
  final VoidCallback onRestoredToMeeting;
  final ReorderCallback? onReorder;
  final Set<String> dashboardPinnedClientIds;
  final ValueChanged<Client>? onToggleDashboardPin;

  @override
  State<_RealizationSection> createState() => _RealizationSectionState();
}

class _RealizationSectionState extends State<_RealizationSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: appTextPrimary,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: appBrandSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.initiallyExpanded
                          ? Icons.route_outlined
                          : Icons.task_alt_outlined,
                      color: appBrand,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: appSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: appSurface.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      widget.clients.length.toString(),
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: appSurface,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 10),
          if (widget.clients.isEmpty)
            _EmptyState(
              icon: Icons.task_alt_outlined,
              text: widget.emptyText,
              detail: '',
            )
          else if (widget.onReorder == null)
            for (final client in widget.clients)
              _ClientTile(
                key: ValueKey('${widget.title}-${client.id}'),
                client: client,
                onClientChanged: widget.onClientChanged,
                onClientRemoved: widget.onClientRemoved,
                onRestoredToMeeting: widget.onRestoredToMeeting,
                pinnedToDashboard: widget.dashboardPinnedClientIds.contains(
                  client.id,
                ),
                onToggleDashboardPin: widget.onToggleDashboardPin == null
                    ? null
                    : () => widget.onToggleDashboardPin!(client),
              )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: _reorderProxyDecorator,
              itemCount: widget.clients.length,
              onReorderItem: widget.onReorder!,
              itemBuilder: (context, index) {
                final client = widget.clients[index];
                return Stack(
                  key: ValueKey('realization-reorder-${client.id}'),
                  children: [
                    _ClientTile(
                      key: ValueKey('${widget.title}-${client.id}'),
                      client: client,
                      onClientChanged: widget.onClientChanged,
                      onClientRemoved: widget.onClientRemoved,
                      onRestoredToMeeting: widget.onRestoredToMeeting,
                      pinnedToDashboard: widget.dashboardPinnedClientIds
                          .contains(client.id),
                      onToggleDashboardPin: widget.onToggleDashboardPin == null
                          ? null
                          : () => widget.onToggleDashboardPin!(client),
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
      ],
    );
  }
}

class _ClientTile extends StatefulWidget {
  const _ClientTile({
    super.key,
    required this.client,
    required this.onClientChanged,
    required this.onClientRemoved,
    required this.onRestoredToMeeting,
    this.pinnedToDashboard = false,
    this.onToggleDashboardPin,
  });

  final Client client;
  final ValueChanged<Client> onClientChanged;
  final ValueChanged<Client> onClientRemoved;
  final VoidCallback onRestoredToMeeting;
  final bool pinnedToDashboard;
  final VoidCallback? onToggleDashboardPin;

  @override
  State<_ClientTile> createState() => _ClientTileState();
}

class _ClientTileState extends State<_ClientTile> {
  late Client _displayClient;

  @override
  void initState() {
    super.initState();
    _displayClient = widget.client;
  }

  @override
  void didUpdateWidget(covariant _ClientTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client) {
      _displayClient = widget.client;
    }
  }

  Future<void> _archiveClient(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć realizację?'),
        content: const Text(
          'Realizacja zniknie z aktywnej kolejki, ale zostanie w historii.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: appDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _supabase
          .from('clients')
          .update({'archived_at': DateTime.now().toIso8601String()})
          .eq('id', _displayClient.id);
      if (!context.mounted) return;
      widget.onClientRemoved(_displayClient);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Realizacja przeniesiona do historii.')),
        );
    } on PostgrestException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _restoreToMeeting(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Przywrócić do spotkań?'),
        content: const Text(
          'Realizacja zniknie z aktywnej kolejki, a klient wróci jako umówione spotkanie.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Przywróć'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final meetingPayload = {
      'agent_id': user.id,
      'contact_name': _displayClient.clientName,
      'phone': _displayClient.phone,
      'address': _displayClient.correspondenceAddress.isNotEmpty
          ? _displayClient.correspondenceAddress
          : _displayClient.installationAddress,
      'status': 'scheduled_meeting',
      'contact_date': _dateOnly(DateTime.now().add(const Duration(days: 1))),
      'contact_time': '10:00:00',
      'meeting_time': '10:00:00',
      'note': _mergeContactNote(
        _displayClient.clientProcessNote,
        'Przywrócono z sekcji W realizacji do umówionego spotkania.',
      ),
    };

    try {
      if (_displayClient.sourceContactId.isNotEmpty) {
        await _supabase
            .from('contacts')
            .update(meetingPayload)
            .eq('id', _displayClient.sourceContactId);
      } else {
        await _supabase.from('contacts').insert(meetingPayload);
      }
      await _supabase
          .from('clients')
          .update({'archived_at': DateTime.now().toIso8601String()})
          .eq('id', _displayClient.id);

      if (!context.mounted) return;
      widget.onClientRemoved(_displayClient);
      widget.onRestoredToMeeting();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Przywrócono do umówionych spotkań.')),
        );
    } on PostgrestException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Widget _dismissBackground({
    required Color color,
    required IconData icon,
    required String label,
    required Alignment alignment,
    double widthFactor = 1,
  }) {
    return Align(
      alignment: alignment,
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        heightFactor: 1,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: alignment,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: alignment == Alignment.centerLeft
                ? MainAxisAlignment.start
                : MainAxisAlignment.end,
            children: [
              if (alignment == Alignment.centerLeft) ...[
                Icon(icon, color: Colors.white),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (alignment == Alignment.centerRight) ...[
                const SizedBox(width: 8),
                Icon(icon, color: Colors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final client = _displayClient;
    final statusStyle = _clientStatusStyle(client.status);
    final progress = _realizationProgress(client.status);
    final currentStage = _realizationStageNumber(client.status);
    final nextStage = _nextRealizationStageNumber(client);
    final currentStageName = _realizationShortStageName(client.status);
    final currentStageDate = _realizationStageDate(client);
    final nextStageName = _nextRealizationShortStageName(client);
    final realizationType = _executionMethodLabel(client.executionMethod);
    final address = client.installationAddress.isNotEmpty
        ? client.installationAddress
        : client.correspondenceAddress;

    return Dismissible(
      key: ValueKey('client-dismiss-${client.id}'),
      direction: DismissDirection.horizontal,
      background: _dismissBackground(
        color: appBrand,
        icon: Icons.event_available_outlined,
        label: 'Przywróć do umówionego spotkania',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _SwipeDeleteActionPane(onPressed: () => _archiveClient(context)),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _restoreToMeeting(context);
        } else if (direction == DismissDirection.endToStart) {
          await _archiveClient(context);
        }
        return false;
      },
      dismissThresholds: const {
        DismissDirection.startToEnd: 0.3,
        DismissDirection.endToStart: 0.3,
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: statusStyle.color.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: statusStyle.color.withValues(alpha: 0.38)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              final updatedClient = await showClientDetailsSheet(
                context,
                client,
              );
              if (updatedClient != null) {
                setState(() => _displayClient = updatedClient);
                widget.onClientChanged(updatedClient);
              }
            },
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 42, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 122,
                        child: _RealizationStagePreview(
                          color: statusStyle.color,
                          currentStage: currentStage,
                          currentStageName: currentStageName,
                          currentStageDate: currentStageDate,
                          nextStage: nextStage,
                          nextStageName: nextStageName,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                client.clientName.isEmpty
                                    ? 'Bez nazwy'
                                    : client.clientName,
                                if (address.isNotEmpty) address,
                              ].join(' | '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: appTextSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor: appSurface,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  statusStyle.color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            if (client.productName.isNotEmpty ||
                                realizationType.isNotEmpty)
                              Text(
                                [
                                  if (client.productName.isNotEmpty)
                                    client.productName,
                                  if (realizationType.isNotEmpty)
                                    realizationType,
                                ].join(' | '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: appTextSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onToggleDashboardPin != null)
                  Positioned(
                    right: 7,
                    bottom: 7,
                    child: Tooltip(
                      message: widget.pinnedToDashboard
                          ? 'Ukryj na Dashboardzie'
                          : 'Pokaż na Dashboardzie',
                      child: InkResponse(
                        radius: 18,
                        onTap: widget.onToggleDashboardPin,
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            Icons.visibility_outlined,
                            size: 18,
                            color: widget.pinnedToDashboard
                                ? appBrand
                                : appTextPrimary.withValues(alpha: 0.34),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RealizationStagePreview extends StatelessWidget {
  const _RealizationStagePreview({
    required this.color,
    required this.currentStage,
    required this.currentStageName,
    required this.currentStageDate,
    required this.nextStage,
    required this.nextStageName,
  });

  final Color color;
  final String currentStage;
  final String currentStageName;
  final String currentStageDate;
  final String nextStage;
  final String nextStageName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StageStepPill(
          number: currentStage,
          label: currentStageName,
          helper: currentStageDate,
          color: color,
          active: true,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 15, top: 5, bottom: 5),
          child: Container(
            width: 3,
            height: 24,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        _StageStepPill(
          number: nextStage,
          label: nextStageName,
          helper: '',
          color: color,
          active: false,
        ),
      ],
    );
  }
}

class _StageStepPill extends StatelessWidget {
  const _StageStepPill({
    required this.number,
    required this.label,
    required this.helper,
    required this.color,
    required this.active,
  });

  final String number;
  final String label;
  final String helper;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: active ? 32 : 28,
          height: active ? 32 : 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : appSurface,
            shape: BoxShape.circle,
            border: active
                ? null
                : Border.all(color: color.withValues(alpha: 0.48)),
          ),
          child: Text(
            number,
            style: TextStyle(
              color: active ? appSurface : color,
              fontSize: active ? 13 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? appTextPrimary : appTextSecondary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
              if (helper.isNotEmpty)
                Text(
                  helper,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _executionMethodLabel(String method) {
  return switch (method) {
    'gotowka' => 'Gotówkowy',
    'finansowanie' => 'Na raty',
    _ => '',
  };
}

String _executionMethodDetailsLabel(String method) {
  return switch (method) {
    'gotowka' => 'Klient gotówkowy',
    'finansowanie' => 'Klient na raty',
    _ => '',
  };
}

bool _isCashRealization(Client client) {
  return client.executionMethod == 'gotowka';
}

String _realizationStageDate(Client client) {
  final date = client.contractSignedAt;
  if (date == null) return '';
  return _shortDate(date);
}

String _stageTwoLabelFor(Client client) {
  return _isCashRealization(client) ? 'Zaliczka' : 'Finansowanie';
}

class _ClientStatusStyle {
  const _ClientStatusStyle(this.label, this.color);

  final String label;
  final Color color;
}

_ClientStatusStyle _clientStatusStyle(String status) {
  return switch (status) {
    'signed_contract' => const _ClientStatusStyle(
      'Spisana umowa',
      Color(0xFF2F5D50),
    ),
    'financing_approved' => const _ClientStatusStyle(
      'Po finansowaniu',
      Color(0xFF2563A9),
    ),
    'partial_payment_paid' => const _ClientStatusStyle(
      'Wpłacona zaliczka',
      Color(0xFF8A5A12),
    ),
    'welcome_call_done' => const _ClientStatusStyle(
      'Po telefonie powitalnym',
      Color(0xFF5B7CFA),
    ),
    'scheduling_installation' => const _ClientStatusStyle(
      'W trakcie umawiania montażu',
      Color(0xFFF0A202),
    ),
    'in_installation' => const _ClientStatusStyle(
      'W trakcie montażu',
      Color(0xFF7C3AED),
    ),
    'installed' => const _ClientStatusStyle(
      'Zamontowany / po montażu',
      Color(0xFF147D64),
    ),
    'reported_to_grid_operator' => const _ClientStatusStyle(
      'Zgłoszony do ZEI',
      Color(0xFF4B6584),
    ),
    'subsidy_reported' => const _ClientStatusStyle(
      'Przyznana dotacja',
      Color(0xFF0F766E),
    ),
    'lost' => const _ClientStatusStyle('Spad', Color(0xFF2E2D2A)),
    _ => _ClientStatusStyle(status, const Color(0xFF2F5D50)),
  };
}

double _realizationProgress(String status) {
  return switch (status) {
    'signed_contract' => 0.18,
    'financing_approved' => 0.28,
    'partial_payment_paid' => 0.28,
    'welcome_call_done' => 0.40,
    'scheduling_installation' => 0.55,
    'in_installation' => 0.70,
    'installed' => 0.82,
    'reported_to_grid_operator' => 0.92,
    'subsidy_reported' => 1.00,
    'lost' => 1.00,
    _ => 0.16,
  };
}

String _realizationStageNumber(String status) {
  return switch (status) {
    'signed_contract' => '1',
    'financing_approved' || 'partial_payment_paid' => '2',
    'welcome_call_done' => '3',
    'scheduling_installation' => '4',
    'in_installation' => '5',
    'installed' => '6',
    'reported_to_grid_operator' => '7',
    'subsidy_reported' => '8',
    'lost' => '!',
    _ => '1',
  };
}

String _nextRealizationStageNumber(Client client) {
  return switch (client.status) {
    'signed_contract' => '2',
    'financing_approved' || 'partial_payment_paid' => '3',
    'welcome_call_done' => '4',
    'scheduling_installation' => '5',
    'in_installation' => '6',
    'installed' => '7',
    'reported_to_grid_operator' => '8',
    'subsidy_reported' => '✓',
    'lost' => '✓',
    _ => '2',
  };
}

String _realizationShortStageName(String status) {
  return switch (status) {
    'signed_contract' => 'Spisana umowa',
    'financing_approved' => 'Finansowanie',
    'partial_payment_paid' => 'Zaliczka',
    'welcome_call_done' => 'Phone call',
    'scheduling_installation' => 'Umawianie',
    'in_installation' => 'Montaż',
    'installed' => 'Po montażu',
    'reported_to_grid_operator' => 'ZEI',
    'subsidy_reported' => 'Dotacja',
    'lost' => 'Spad',
    _ => 'Spisana umowa',
  };
}

String _nextRealizationShortStageName(Client client) {
  return switch (client.status) {
    'signed_contract' => _stageTwoLabelFor(client),
    'financing_approved' || 'partial_payment_paid' => 'Phone call',
    'welcome_call_done' => 'Umawianie',
    'scheduling_installation' => 'Montaż',
    'in_installation' => 'Po montażu',
    'installed' => 'ZEI',
    'reported_to_grid_operator' => 'Dotacja',
    'subsidy_reported' => 'Koniec',
    'lost' => 'Koniec',
    _ => 'Finansowanie',
  };
}

Future<Client?> showClientDetailsSheet(BuildContext context, Client client) {
  return showModalBottomSheet<Client>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ClientDetailsSheet(client: client),
  );
}

class ClientDetailsSheet extends StatefulWidget {
  const ClientDetailsSheet({super.key, required this.client});

  final Client client;

  @override
  State<ClientDetailsSheet> createState() => _ClientDetailsSheetState();
}

class _ClientDetailsSheetState extends State<ClientDetailsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _correspondenceAddressController;
  late final TextEditingController _installationAddressController;
  late final TextEditingController _productController;
  late final TextEditingController _contractNumberController;
  late final TextEditingController _netAmountController;
  late final TextEditingController _grossAmountController;
  late final TextEditingController _commissionAmountController;
  late final TextEditingController _clientProcessNoteController;
  late final TextEditingController _document1NameController;
  late final TextEditingController _document1PathController;
  late final TextEditingController _document2NameController;
  late final TextEditingController _document2PathController;
  late String _status;
  late String _executionMethod;
  late String _paymentMethod;
  bool _isEditing = false;
  bool _isSaving = false;
  late Client _currentClient;

  Client get client => _currentClient;

  double? _nullableAmount(TextEditingController controller) {
    final normalized = controller.text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  @override
  void initState() {
    super.initState();
    _currentClient = widget.client;
    _nameController = TextEditingController(text: client.clientName);
    _phoneController = TextEditingController(text: client.phone);
    _correspondenceAddressController = TextEditingController(
      text: client.correspondenceAddress,
    );
    _installationAddressController = TextEditingController(
      text: client.installationAddress,
    );
    _productController = TextEditingController(text: client.productName);
    _contractNumberController = TextEditingController(
      text: client.contractNumber,
    );
    _netAmountController = TextEditingController(text: client.netAmount);
    _grossAmountController = TextEditingController(text: client.grossAmount);
    _commissionAmountController = TextEditingController(
      text: client.commissionAmount,
    );
    _clientProcessNoteController = TextEditingController(
      text: client.clientProcessNote,
    );
    _document1NameController = TextEditingController(
      text: client.document1Name,
    );
    _document1PathController = TextEditingController(
      text: client.document1Path,
    );
    _document2NameController = TextEditingController(
      text: client.document2Name,
    );
    _document2PathController = TextEditingController(
      text: client.document2Path,
    );
    _status = client.status;
    _executionMethod = normalizeExecutionMethod(client.executionMethod);
    _paymentMethod = client.paymentMethod;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _correspondenceAddressController.dispose();
    _installationAddressController.dispose();
    _productController.dispose();
    _contractNumberController.dispose();
    _netAmountController.dispose();
    _grossAmountController.dispose();
    _commissionAmountController.dispose();
    _clientProcessNoteController.dispose();
    _document1NameController.dispose();
    _document1PathController.dispose();
    _document2NameController.dispose();
    _document2PathController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final nextPhone = _phoneController.text.trim();
      final duplicateClient = nextPhone.isEmpty
          ? null
          : await _findDuplicateClientByPhone(user.id, nextPhone);
      if (duplicateClient != null) {
        if (!mounted) return;
        final action = await _showClientPhoneConflictDialog(duplicateClient);
        if (action == null) return;
        if (action == 'keep_existing') {
          await _deleteCurrentClient();
          return;
        }
        if (action == 'replace_existing') {
          await _replaceDuplicateClient(duplicateClient);
          return;
        }
      }

      final updatedData = await _supabase
          .from('clients')
          .update({
            'client_name': _nameController.text.trim(),
            'phone': nextPhone,
            'correspondence_address': _correspondenceAddressController.text
                .trim(),
            'installation_address': _installationAddressController.text.trim(),
            'product_name': _productController.text.trim(),
            'execution_method': _executionMethod,
            'payment_method': _paymentMethod,
            'contract_number': _contractNumberController.text.trim(),
            'net_amount': _nullableAmount(_netAmountController),
            'gross_amount': _nullableAmount(_grossAmountController),
            'commission_amount': _nullableAmount(_commissionAmountController),
            'client_process_note': _clientProcessNoteController.text.trim(),
            'document_1_name': _document1NameController.text.trim(),
            'document_1_path': _document1PathController.text.trim(),
            'document_2_name': _document2NameController.text.trim(),
            'document_2_path': _document2PathController.text.trim(),
            'status': _status,
          })
          .eq('id', client.id)
          .select()
          .single();

      if (!mounted) return;
      final updatedClient = Client.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      setState(() {
        _currentClient = updatedClient;
        _nameController.text = updatedClient.clientName;
        _phoneController.text = updatedClient.phone;
        _correspondenceAddressController.text =
            updatedClient.correspondenceAddress;
        _installationAddressController.text = updatedClient.installationAddress;
        _productController.text = updatedClient.productName;
        _contractNumberController.text = updatedClient.contractNumber;
        _netAmountController.text = updatedClient.netAmount;
        _grossAmountController.text = updatedClient.grossAmount;
        _commissionAmountController.text = updatedClient.commissionAmount;
        _clientProcessNoteController.text = updatedClient.clientProcessNote;
        _document1NameController.text = updatedClient.document1Name;
        _document1PathController.text = updatedClient.document1Path;
        _document2NameController.text = updatedClient.document2Name;
        _document2PathController.text = updatedClient.document2Path;
        _status = updatedClient.status;
        _executionMethod = normalizeExecutionMethod(
          updatedClient.executionMethod,
        );
        _paymentMethod = updatedClient.paymentMethod;
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Realizacja została zaktualizowana.')),
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<Client?> _findDuplicateClientByPhone(
    String agentId,
    String phone,
  ) async {
    final normalizedPhone = _normalizePhone(phone);
    if (normalizedPhone.isEmpty) return null;

    final data = await _supabase
        .from('clients')
        .select()
        .eq('agent_id', agentId);

    for (final item in data as List) {
      final candidate = Client.fromMap(Map<String, dynamic>.from(item));
      if (candidate.id == client.id) continue;
      if (_normalizePhone(candidate.phone) == normalizedPhone) {
        return candidate;
      }
    }
    return null;
  }

  Future<String?> _showClientPhoneConflictDialog(Client duplicateClient) {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ten numer już istnieje'),
        content: Text(
          'Numer telefonu jest już przypisany do: ${duplicateClient.clientName.isEmpty ? 'innej realizacji' : duplicateClient.clientName}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep_duplicate'),
            child: const Text('Zostaw duplikat'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep_existing'),
            child: const Text('Usuń ten wpis'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('replace_existing'),
            child: const Text('Zamień dane'),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _clientUpdatePayload() {
    return {
      'client_name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'correspondence_address': _correspondenceAddressController.text.trim(),
      'installation_address': _installationAddressController.text.trim(),
      'product_name': _productController.text.trim(),
      'execution_method': _executionMethod,
      'payment_method': _paymentMethod,
      'contract_number': _contractNumberController.text.trim(),
      'net_amount': _nullableAmount(_netAmountController),
      'gross_amount': _nullableAmount(_grossAmountController),
      'commission_amount': _nullableAmount(_commissionAmountController),
      'client_process_note': _clientProcessNoteController.text.trim(),
      'document_1_name': _document1NameController.text.trim(),
      'document_1_path': _document1PathController.text.trim(),
      'document_2_name': _document2NameController.text.trim(),
      'document_2_path': _document2PathController.text.trim(),
      'status': _status,
    };
  }

  Future<void> _deleteCurrentClient() async {
    await _supabase.from('clients').delete().eq('id', client.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bieżący wpis został usunięty.')),
    );
  }

  Future<void> _replaceDuplicateClient(Client duplicateClient) async {
    final updatedData = await _supabase
        .from('clients')
        .update(_clientUpdatePayload())
        .eq('id', duplicateClient.id)
        .select()
        .single();
    await _supabase.from('clients').delete().eq('id', client.id);

    if (!mounted) return;
    final updatedClient = Client.fromMap(
      Map<String, dynamic>.from(updatedData),
    );
    Navigator.of(context).pop(updatedClient);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dane zostały przeniesione do istniejącego wpisu.'),
      ),
    );
  }

  Future<void> _saveStatusInline(String status) async {
    if (_isSaving || status == _status) return;

    final previousStatus = _status;
    setState(() {
      _status = status;
      _isSaving = true;
    });

    try {
      final updatedData = await _supabase
          .from('clients')
          .update({'status': status})
          .eq('id', client.id)
          .select()
          .single();

      if (!mounted) return;
      final updatedClient = Client.fromMap(
        Map<String, dynamic>.from(updatedData),
      ).copyWith(status: status);
      setState(() {
        _currentClient = updatedClient;
        _status = status;
      });
      if (updatedClient.sourceContactId.isNotEmpty) {
        try {
          await _logContactEvent(
            contact: Contact(
              id: updatedClient.sourceContactId,
              contactName: updatedClient.clientName,
              phone: updatedClient.phone,
              address: updatedClient.installationAddress.isNotEmpty
                  ? updatedClient.installationAddress
                  : updatedClient.correspondenceAddress,
              status: 'signed_contract',
              contactType: '',
              contactStatus: null,
              note: '',
              contactDate: null,
              contactTime: '',
              contactQuality: '',
              meetingResult: '',
              notInterestedReason: '',
              contactNotification: null,
              archivedAt: null,
              createdAt: null,
            ),
            eventType: 'realization_stage_changed',
            eventNote:
                'Zmieniono etap realizacji: ${_clientStatusStyle(status).label}.',
            metadata: {
              'previous_status': previousStatus,
              'current_status': status,
            },
          );
        } catch (_) {
          // Historia zdarzeń nie może cofać skutecznie zapisanego etapu.
        }
      }
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() => _status = previousStatus);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusStyle = _clientStatusStyle(_status);
    final address = _installationAddressController.text.trim().isNotEmpty
        ? _installationAddressController.text.trim()
        : _correspondenceAddressController.text.trim();
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: statusStyle.color.withValues(alpha: 0.14),
                  foregroundColor: statusStyle.color,
                  child: Text(_initials(client.clientName)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameController.text.trim().isEmpty
                            ? 'Bez nazwy'
                            : _nameController.text.trim(),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusStyle.label,
                        style: TextStyle(
                          color: statusStyle.color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: _isEditing ? 'Zapisz' : 'Edytuj',
                      onPressed: _isSaving
                          ? null
                          : () {
                              if (_isEditing) {
                                unawaited(_save());
                              } else {
                                setState(() => _isEditing = true);
                              }
                            },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 120),
                        child: Icon(
                          _isEditing ? Icons.check : Icons.edit,
                          key: ValueKey(_isEditing),
                          color: _isEditing ? appTextPrimary : null,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(_currentClient),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (_phoneController.text.trim().isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _callPhone(context, _phoneController.text.trim()),
                      icon: const Icon(Icons.phone),
                      label: const Text('Zadzwoń'),
                    ),
                  ),
                if (_phoneController.text.trim().isNotEmpty &&
                    address.isNotEmpty)
                  const SizedBox(width: 10),
                if (address.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openMap(context, address),
                      icon: const Icon(Icons.home),
                      label: const Text('Nawiguj'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _RealizationStagePicker(
              client: client.copyWith(status: _status),
              enabled: !_isSaving,
              onChanged: _saveStatusInline,
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _isEditing ? _buildEditView() : _buildPreviewCards(),
            ),
            const SizedBox(height: 18),
            _ClientRealizationEventsTimeline(client: client),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCards() {
    final statusStyle = _clientStatusStyle(_status);

    return Column(
      key: const ValueKey('client-preview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ClientInfoCard(
          icon: Icons.person,
          title: 'Dane realizacji',
          rows: [
            _InfoLine('Imię i nazwisko', _nameController.text.trim()),
            _InfoLine('Nr telefonu', _phoneController.text.trim()),
            _InfoLine('Produkt', _productController.text.trim()),
            _InfoLine(
              'Typ klienta / forma płatności',
              _executionMethodDetailsLabel(_executionMethod),
            ),
            _InfoLine('Etap', statusStyle.label),
          ],
        ),
        const SizedBox(height: 10),
        _ClientInfoCard(
          icon: Icons.home,
          title: 'Adresy',
          rows: [
            _InfoLine(
              'Adres korespondencyjny',
              _correspondenceAddressController.text.trim(),
            ),
            _InfoLine(
              'Adres montażu',
              _installationAddressController.text.trim(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditView() {
    return Column(
      key: const ValueKey('client-edit'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Imię i nazwisko'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Nr telefonu'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _correspondenceAddressController,
          decoration: const InputDecoration(
            labelText: 'Adres korespondencyjny',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _installationAddressController,
          decoration: const InputDecoration(labelText: 'Adres montażu'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _productController,
          decoration: const InputDecoration(labelText: 'Produkt'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _executionMethod,
          decoration: const InputDecoration(labelText: 'Typ klienta'),
          items: const [
            DropdownMenuItem(value: 'gotowka', child: Text('Gotówkowy')),
            DropdownMenuItem(value: 'finansowanie', child: Text('Na raty')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _executionMethod = value);
          },
        ),
      ],
    );
  }
}

class _RealizationStageDefinition {
  const _RealizationStageDefinition({
    required this.status,
    required this.number,
    required this.label,
  });

  final String status;
  final String number;
  final String label;
}

List<_RealizationStageDefinition> _realizationStagesFor(Client client) {
  return [
    const _RealizationStageDefinition(
      status: 'signed_contract',
      number: '1',
      label: 'Spisana umowa',
    ),
    _RealizationStageDefinition(
      status: _isCashRealization(client)
          ? 'partial_payment_paid'
          : 'financing_approved',
      number: '2',
      label: _isCashRealization(client)
          ? 'Wpłacona zaliczka'
          : 'Po finansowaniu',
    ),
    const _RealizationStageDefinition(
      status: 'welcome_call_done',
      number: '3',
      label: 'Po telefonie powitalnym',
    ),
    const _RealizationStageDefinition(
      status: 'scheduling_installation',
      number: '4',
      label: 'W trakcie umawiania montażu',
    ),
    const _RealizationStageDefinition(
      status: 'in_installation',
      number: '5',
      label: 'W trakcie montażu',
    ),
    const _RealizationStageDefinition(
      status: 'installed',
      number: '6',
      label: 'Zamontowany / po montażu',
    ),
    const _RealizationStageDefinition(
      status: 'reported_to_grid_operator',
      number: '7',
      label: 'Zgłoszony do ZEI',
    ),
    const _RealizationStageDefinition(
      status: 'subsidy_reported',
      number: '8',
      label: 'Przyznana dotacja',
    ),
    const _RealizationStageDefinition(
      status: 'lost',
      number: '!',
      label: 'Spad',
    ),
  ];
}

class _RealizationStagePicker extends StatefulWidget {
  const _RealizationStagePicker({
    required this.client,
    required this.enabled,
    required this.onChanged,
    this.selectedStatus,
    this.requireExplicitSelection = false,
  });

  final Client client;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final String? selectedStatus;
  final bool requireExplicitSelection;

  @override
  State<_RealizationStagePicker> createState() =>
      _RealizationStagePickerState();
}

class _RealizationStagePickerState extends State<_RealizationStagePicker> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive());
  }

  @override
  void didUpdateWidget(covariant _RealizationStagePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client.status != widget.client.status) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollToActive() {
    if (!_controller.hasClients) return;
    final stages = _realizationStagesFor(widget.client);
    final activeStatus = widget.requireExplicitSelection
        ? widget.selectedStatus
        : widget.selectedStatus ?? widget.client.status;
    if (activeStatus == null) return;
    final activeIndex = stages.indexWhere(
      (stage) => stage.status == activeStatus,
    );
    final index = activeIndex < 0 ? 0 : activeIndex;
    final target = (index * 46.0 - 42).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stages = _realizationStagesFor(widget.client);
    final activeStatus = widget.requireExplicitSelection
        ? widget.selectedStatus
        : widget.selectedStatus ?? widget.client.status;
    final activeIndex = stages.indexWhere(
      (stage) => stage.status == activeStatus,
    );
    final normalizedActiveIndex = activeIndex;
    final color = activeStatus == null
        ? appBrand
        : _clientStatusStyle(activeStatus).color;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: appPixelPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Etap realizacji',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 196,
            child: Scrollbar(
              controller: _controller,
              thumbVisibility: false,
              child: ListView.builder(
                controller: _controller,
                padding: EdgeInsets.zero,
                itemCount: stages.length,
                itemBuilder: (context, index) {
                  return _RealizationStagePickerRow(
                    stage: stages[index],
                    active: index == normalizedActiveIndex,
                    completed:
                        normalizedActiveIndex >= 0 &&
                        index < normalizedActiveIndex,
                    isLast: index == stages.length - 1,
                    color: color,
                    enabled: widget.enabled,
                    onTap: () => widget.onChanged(stages[index].status),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RealizationStagePickerRow extends StatelessWidget {
  const _RealizationStagePickerRow({
    required this.stage,
    required this.active,
    required this.completed,
    required this.isLast,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  final _RealizationStageDefinition stage;
  final bool active;
  final bool completed;
  final bool isLast;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final circleSize = active
        ? 34.0
        : completed
        ? 24.0
        : 21.0;
    const rowHeight = 46.0;
    final circleColor = active || completed ? color : appSurface;
    final textColor = active ? appTextPrimary : appTextSecondary;
    final rowBackground = active
        ? color.withValues(alpha: 0.10)
        : completed
        ? color.withValues(alpha: 0.05)
        : Colors.transparent;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: enabled ? onTap : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 3),
        padding: EdgeInsets.fromLTRB(1, active ? 5 : 3, 6, active ? 5 : 3),
        decoration: BoxDecoration(
          color: rowBackground,
          borderRadius: BorderRadius.circular(8),
          border: active
              ? Border.all(color: color.withValues(alpha: 0.24))
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 30,
              height: rowHeight,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!isLast)
                    Positioned(
                      top: 0,
                      bottom: -12,
                      child: Container(
                        width: 3,
                        decoration: BoxDecoration(
                          color: color.withValues(
                            alpha: completed ? 0.42 : 0.16,
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  Container(
                    width: circleSize,
                    height: circleSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: circleColor,
                      shape: BoxShape.circle,
                      border: active || completed
                          ? null
                          : Border.all(color: color.withValues(alpha: 0.42)),
                    ),
                    child: Text(
                      stage.number,
                      style: TextStyle(
                        color: active || completed ? appSurface : color,
                        fontWeight: FontWeight.w900,
                        fontSize: active ? 15 : 9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                stage.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                  fontSize: active ? 15 : 11,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 24,
              height: 32,
              child: active
                  ? Icon(Icons.check_circle, color: color, size: 22)
                  : completed
                  ? Icon(
                      Icons.check_circle_outline,
                      color: color.withValues(alpha: 0.38),
                      size: 18,
                    )
                  : Icon(
                      Icons.radio_button_unchecked,
                      color: appTextSecondary.withValues(alpha: 0.36),
                      size: 19,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine {
  const _InfoLine(this.label, this.value);

  final String label;
  final String value;
}

class _RealizationIntakeData {
  const _RealizationIntakeData({
    required this.executionMethod,
    required this.amount,
    required this.installationAddress,
    required this.productName,
    required this.status,
  });

  final String executionMethod;
  final double? amount;
  final String installationAddress;
  final String productName;
  final String status;
}

Future<_RealizationIntakeData?> _showRealizationIntakeDialog(
  BuildContext context, {
  required String contactName,
  required String phone,
  required String meetingAddress,
}) {
  return showDialog<_RealizationIntakeData>(
    context: context,
    builder: (context) => _RealizationIntakeDialog(
      contactName: contactName,
      phone: phone,
      meetingAddress: meetingAddress,
    ),
  );
}

class _RealizationIntakeDialog extends StatefulWidget {
  const _RealizationIntakeDialog({
    required this.contactName,
    required this.phone,
    required this.meetingAddress,
  });

  final String contactName;
  final String phone;
  final String meetingAddress;

  @override
  State<_RealizationIntakeDialog> createState() =>
      _RealizationIntakeDialogState();
}

class _RealizationIntakeDialogState extends State<_RealizationIntakeDialog> {
  final _amountController = TextEditingController();
  final _installationAddressController = TextEditingController();
  final _customProductController = TextEditingController();
  int _step = 0;
  String _executionMethod = 'finansowanie';
  bool? _sameInstallationAddress;
  String? _productName;
  String? _selectedStartStatus;
  String _vatRate = '8%';

  static const _products = [
    'Panele z magazynem energii',
    'Panele',
    'Magazyn energii',
    'Dach',
    'Ocieplenie',
    'Ogrzewanie',
    'Turbina wiatrowa',
    'Własny produkt',
  ];

  @override
  void initState() {
    super.initState();
    _installationAddressController.text = widget.meetingAddress;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _installationAddressController.dispose();
    _customProductController.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < 4) {
      setState(() => _step++);
      return;
    }
    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    final product = _productName == 'Własny produkt'
        ? _customProductController.text.trim()
        : (_productName ?? '');
    Navigator.of(context).pop(
      _RealizationIntakeData(
        executionMethod: _executionMethod,
        amount: amount,
        installationAddress: _installationAddressController.text.trim(),
        productName: product,
        status: _selectedStartStatus ?? 'signed_contract',
      ),
    );
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step--);
  }

  void _selectExecutionMethod(String value) {
    setState(() {
      _executionMethod = value;
      _selectedStartStatus = null;
      _step = 1;
    });
  }

  void _selectSameInstallationAddress(bool value) {
    setState(() {
      _sameInstallationAddress = value;
      if (value) {
        _installationAddressController.text = widget.meetingAddress;
        _step = 3;
      } else {
        _installationAddressController.clear();
      }
    });
  }

  void _selectProduct(String value) {
    setState(() => _productName = value);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 38,
                    height: 38,
                    child: IconButton(
                      tooltip: _step == 0 ? 'Zamknij' : 'Wróć',
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
                  const Expanded(child: SizedBox.shrink()),
                  const SizedBox(width: 38),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: _buildStep(),
              ),
              if (_showContinueButton) ...[
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _canContinue ? _next : null,
                  child: Text(_step == 4 ? 'Przenieś do realizacji' : 'Dalej'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool get _canContinue {
    if (_step == 1) return _amountController.text.trim().isNotEmpty;
    if (_step == 2) {
      return _sameInstallationAddress == true ||
          _installationAddressController.text.trim().isNotEmpty;
    }
    if (_step == 3) {
      return _productName != 'Własny produkt' ||
          _customProductController.text.trim().isNotEmpty;
    }
    if (_step == 4) return _selectedStartStatus != null;
    return true;
  }

  bool get _showContinueButton {
    if (_step == 0) return false;
    if (_step == 2) return _sameInstallationAddress == false;
    if (_step == 3) return _productName != null;
    return true;
  }

  Widget _buildStep() {
    return switch (_step) {
      0 => _choiceStep(
        title: 'Sposób realizacji',
        titleGap: 24,
        child: _centeredChoiceButtons([
          _IntakeChoiceButton.neutral(
            label: 'Gotówka',
            onTap: () => _selectExecutionMethod('gotowka'),
          ),
          _IntakeChoiceButton.neutral(
            label: 'Finansowanie',
            onTap: () => _selectExecutionMethod('finansowanie'),
          ),
        ]),
      ),
      1 => _fieldStep(
        title: 'Jaka kwota produktu? [zł]',
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(hintText: 'Kwota'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 92,
              child: DropdownButtonFormField<String>(
                initialValue: _vatRate,
                isDense: true,
                decoration: const InputDecoration(
                  labelText: 'VAT',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: '8%', child: Text('8%')),
                  DropdownMenuItem(value: '23%', child: Text('23%')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _vatRate = value);
                },
              ),
            ),
          ],
        ),
      ),
      2 => _addressStep(),
      3 => _productStep(),
      _ => _stageStep(),
    };
  }

  Widget _choiceStep({
    required String title,
    required Widget child,
    double titleGap = 12,
  }) {
    return Column(
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _IntakeTitle(title),
        SizedBox(height: titleGap),
        child,
      ],
    );
  }

  Widget _centeredChoiceButtons(List<Widget> children) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < children.length; index++) ...[
          SizedBox(width: 132, child: children[index]),
          if (index != children.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }

  Widget _fieldStep({required String title, required Widget child}) {
    return Column(
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_IntakeTitle(title), const SizedBox(height: 12), child],
    );
  }

  Widget _addressStep() {
    return Column(
      key: const ValueKey('address'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _IntakeTitle('Adres spotkania to adres montażu?'),
        const SizedBox(height: 24),
        _centeredChoiceButtons([
          _IntakeChoiceButton.neutral(
            label: 'Tak',
            onTap: () => _selectSameInstallationAddress(true),
          ),
          _IntakeChoiceButton.neutral(
            label: 'Nie',
            onTap: () => _selectSameInstallationAddress(false),
          ),
        ]),
        if (_sameInstallationAddress == false) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _installationAddressController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Adres montażu'),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ],
    );
  }

  Widget _productStep() {
    return Column(
      key: const ValueKey('product'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _IntakeTitle('Jaki produkt?'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final product in _products)
              ChoiceChip(
                label: Text(
                  product,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                selected: _productName == product,
                onSelected: (_) => _selectProduct(product),
              ),
          ],
        ),
        if (_productName == 'Własny produkt') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customProductController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Wpisz produkt'),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ],
    );
  }

  Widget _stageStep() {
    final draft = Client(
      id: '',
      sourceContactId: '',
      clientName: widget.contactName,
      phone: widget.phone,
      correspondenceAddress: widget.meetingAddress,
      installationAddress: _installationAddressController.text.trim(),
      productName: _productName ?? '',
      executionMethod: _executionMethod,
      paymentMethod: '',
      contractNumber: '',
      netAmount: '',
      grossAmount: '',
      commissionAmount: '',
      clientProcessNote: '',
      document1Name: '',
      document1Path: '',
      document2Name: '',
      document2Path: '',
      status: _selectedStartStatus ?? 'signed_contract',
      contractSignedAt: DateTime.now(),
    );

    return Column(
      key: const ValueKey('stage'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _IntakeTitle('Jaki etap startowy?'),
        const SizedBox(height: 12),
        _RealizationStagePicker(
          client: draft,
          enabled: true,
          selectedStatus: _selectedStartStatus,
          requireExplicitSelection: true,
          onChanged: (status) {
            if (_selectedStartStatus == status) return;
            setState(() => _selectedStartStatus = status);
          },
        ),
      ],
    );
  }
}

class _IntakeTitle extends StatelessWidget {
  const _IntakeTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: appTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _IntakeChoiceButton extends StatelessWidget {
  const _IntakeChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
  }) : forceNeutral = false;

  const _IntakeChoiceButton.neutral({required this.label, required this.onTap})
    : selected = false,
      forceNeutral = true;

  final String label;
  final bool selected;
  final bool forceNeutral;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: selected && !forceNeutral
            ? appSurface
            : appTextPrimary,
        backgroundColor: selected && !forceNeutral ? appBrand : appSurface,
        side: BorderSide(color: selected ? appBrand : appBorderStrong),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
    );
  }
}

class _ClientInfoCard extends StatelessWidget {
  const _ClientInfoCard({
    required this.icon,
    required this.title,
    required this.rows,
  });

  final IconData icon;
  final String title;
  final List<_InfoLine> rows;

  @override
  Widget build(BuildContext context) {
    final visibleRows = rows
        .where((row) => row.value.trim().isNotEmpty)
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: appBrand),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (visibleRows.isEmpty)
            const Text('Brak danych', style: TextStyle(color: appTextSecondary))
          else
            for (final row in visibleRows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _DetailRow(label: row.label, value: row.value),
              ),
        ],
      ),
    );
  }
}
