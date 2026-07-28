part of '../../main.dart';

class _FieldTrackingState {
  const _FieldTrackingState({
    this.active = false,
    this.paused = false,
    this.position,
    this.elapsed = Duration.zero,
  });

  final bool active;
  final bool paused;
  final Position? position;
  final Duration elapsed;
}

final ValueNotifier<_FieldTrackingState> _fieldTrackingNotifier = ValueNotifier(
  const _FieldTrackingState(),
);
List<Contact> _fieldMapContactCache = [];
List<_FieldNote> _fieldNoteCache = [];
StreamSubscription<Position>? _fieldTrackingPositionSubscription;
Timer? _fieldTrackingTimer;
DateTime? _fieldTrackingStartedAt;
Duration _fieldTrackingAccumulated = Duration.zero;

Future<bool> _startFieldTracking(BuildContext context) async {
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Rozpocząć pracę w terenie?'),
      content: const Text(
        'Aplikacja potrzebuje dostępu do lokalizacji, aby pokazać Twoje położenie na mapie i uruchomić licznik.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Nie'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Tak'),
        ),
      ],
    ),
  );
  if (accepted != true) return false;

  if (!await Geolocator.isLocationServiceEnabled()) return false;
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return false;
  }

  await _fieldTrackingPositionSubscription?.cancel();
  _fieldTrackingAccumulated = Duration.zero;
  _fieldTrackingStartedAt = DateTime.now();
  _fieldTrackingTimer?.cancel();
  _fieldTrackingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
    final startedAt = _fieldTrackingStartedAt;
    if (startedAt == null) return;
    _fieldTrackingNotifier.value = _FieldTrackingState(
      active: true,
      position: _fieldTrackingNotifier.value.position,
      elapsed: _fieldTrackingAccumulated + DateTime.now().difference(startedAt),
    );
  });
  _fieldTrackingPositionSubscription =
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen((position) {
        final state = _fieldTrackingNotifier.value;
        _fieldTrackingNotifier.value = _FieldTrackingState(
          active: true,
          position: position,
          elapsed: state.elapsed,
        );
      });
  _fieldTrackingNotifier.value = _FieldTrackingState(
    active: true,
    position: _fieldTrackingNotifier.value.position,
  );
  return true;
}

void _pauseFieldTracking() {
  final state = _fieldTrackingNotifier.value;
  if (!state.active || state.paused) return;
  final startedAt = _fieldTrackingStartedAt;
  if (startedAt != null) {
    _fieldTrackingAccumulated += DateTime.now().difference(startedAt);
  }
  _fieldTrackingStartedAt = null;
  _fieldTrackingTimer?.cancel();
  _fieldTrackingNotifier.value = _FieldTrackingState(
    active: true,
    paused: true,
    position: state.position,
    elapsed: _fieldTrackingAccumulated,
  );
}

void _resumeFieldTracking() {
  final state = _fieldTrackingNotifier.value;
  if (!state.active || !state.paused) return;
  _fieldTrackingStartedAt = DateTime.now();
  _fieldTrackingTimer?.cancel();
  _fieldTrackingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
    final startedAt = _fieldTrackingStartedAt;
    if (startedAt == null) return;
    _fieldTrackingNotifier.value = _FieldTrackingState(
      active: true,
      position: _fieldTrackingNotifier.value.position,
      elapsed: _fieldTrackingAccumulated + DateTime.now().difference(startedAt),
    );
  });
  _fieldTrackingNotifier.value = _FieldTrackingState(
    active: true,
    position: state.position,
    elapsed: state.elapsed,
  );
}

void _stopFieldTracking() {
  _fieldTrackingPositionSubscription?.cancel();
  _fieldTrackingPositionSubscription = null;
  _fieldTrackingTimer?.cancel();
  _fieldTrackingTimer = null;
  _fieldTrackingStartedAt = null;
  _fieldTrackingAccumulated = Duration.zero;
  _fieldTrackingNotifier.value = const _FieldTrackingState();
}

class FieldPage extends StatefulWidget {
  const FieldPage({super.key});

  @override
  State<FieldPage> createState() => _FieldPageState();
}

class _FieldPageState extends State<FieldPage> {
  static const _polandCenter = LatLng(52.0693, 19.4803);
  static const _defaultZoom = 6.0;
  static const _cityZoom = 13.0;
  static const _agentLocationZoom = 17.0;

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  LatLng _center = _polandCenter;
  LatLng? _selectedPoint;
  double _zoom = _defaultZoom;
  bool _isLocating = true;
  bool _isSearching = false;
  bool _isLoadingSuggestions = false;
  bool _isResolvingAddress = false;
  bool _isLoadingContacts = false;
  bool _isSyncingContacts = false;
  bool _centeredOnLastMeeting = false;
  bool _isSatelliteMap = false;
  List<Contact> _mapContacts = [];
  List<_FieldNote> _fieldNotes = [];
  List<_FieldAddressSuggestion> _addressSuggestions = [];
  String? _selectedAddress;
  String? _locationMessage;
  Position? _trackedPosition;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchFocusNode.dispose();
    _searchController.dispose();
    _fieldTrackingNotifier.removeListener(_onTrackingChanged);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    if (_fieldMapContactCache.isNotEmpty) {
      _mapContacts = List<Contact>.from(_fieldMapContactCache);
    }
    if (_fieldNoteCache.isNotEmpty) {
      _fieldNotes = List<_FieldNote>.from(_fieldNoteCache);
    }
    unawaited(_syncPendingOfflineContacts());
    unawaited(_centerOnAgentLocation());
    unawaited(_loadMapContacts());
    _trackedPosition = _fieldTrackingNotifier.value.position;
    _fieldTrackingNotifier.addListener(_onTrackingChanged);
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onTrackingChanged() {
    if (!mounted) return;
    setState(() => _trackedPosition = _fieldTrackingNotifier.value.position);
  }

  Future<void> _centerOnAgentLocation() async {
    setState(() {
      _isLocating = true;
      _locationMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _usePolandFallback('Włącz lokalizację w systemie.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _usePolandFallback(
          'Daj zgodę na lokalizację, żeby mapa pokazała Twoje miasto.',
        );
        return;
      }

      final lastKnownPosition = await Geolocator.getLastKnownPosition();
      if (lastKnownPosition != null && _isPositionInPoland(lastKnownPosition)) {
        _showAgentPosition(
          lastKnownPosition,
          zoom: _cityZoom,
          initialOnly: true,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!_isPositionInPoland(position)) {
        _usePolandFallback(
          'Urządzenie zwraca lokalizację poza Polską. Wpisz miejscowość.',
        );
        return;
      }
      _showAgentPosition(position, zoom: _cityZoom, initialOnly: true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _locationMessage =
            _locationMessage ?? 'Nie udało się pobrać lokalizacji.';
      });
    }
  }

  Future<void> _centerOnCurrentAgentLocation() async {
    setState(() {
      _isLocating = true;
      _locationMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _usePolandFallback('Włącz lokalizację w systemie.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _usePolandFallback(
          'Daj zgodę na lokalizację, żeby mapa pokazała Twoje miejsce.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!_isPositionInPoland(position)) {
        _usePolandFallback(
          'Urządzenie zwraca lokalizację poza Polską. Wpisz miejscowość.',
        );
        return;
      }
      _showAgentPosition(position, zoom: _agentLocationZoom);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _locationMessage = 'Nie udało się pobrać aktualnej lokalizacji.';
      });
    }
  }

  void _showAgentPosition(
    Position position, {
    required double zoom,
    bool initialOnly = false,
  }) {
    if (!mounted || (initialOnly && _centeredOnLastMeeting)) return;
    final center = LatLng(position.latitude, position.longitude);
    setState(() {
      _center = center;
      _zoom = zoom;
      _isLocating = false;
      _locationMessage = null;
    });
    _mapController.move(center, zoom);
  }

  bool _isPositionInPoland(Position position) {
    return position.latitude >= 49.0 &&
        position.latitude <= 55.2 &&
        position.longitude >= 14.0 &&
        position.longitude <= 24.5;
  }

  void _usePolandFallback(String message) {
    if (!mounted) return;
    setState(() {
      _center = _polandCenter;
      _zoom = _defaultZoom;
      _isLocating = false;
      _locationMessage = message;
    });
    _mapController.move(_polandCenter, _defaultZoom);
  }

  void _zoomBy(double delta) {
    final nextZoom = (_mapController.camera.zoom + delta).clamp(4.0, 19.0);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  Future<void> _selectMapPoint(LatLng point) async {
    setState(() {
      _selectedPoint = point;
      _selectedAddress = null;
      _isResolvingAddress = true;
      _locationMessage = null;
    });

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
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
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        _setSelectedAddress(_coordinatesLabel(point));
        return;
      }

      final decoded = Map<String, dynamic>.from(jsonDecode(response.body));
      final displayName = decoded['display_name']?.toString().trim();
      _setSelectedAddress(
        displayName == null || displayName.isEmpty
            ? _coordinatesLabel(point)
            : displayName,
      );
    } catch (_) {
      _setSelectedAddress(_coordinatesLabel(point));
    }
  }

  Future<void> _loadMapContacts() async {
    final user = _supabase.auth.currentUser;
    if (user == null || _isSyncingContacts) return;
    final preferences = await _sharedPreferences();
    final cacheKey = _userScopedPreferenceKey('field_map_contacts_cache');
    var hasCachedContacts = _mapContacts.isNotEmpty;
    if (!hasCachedContacts) {
      final cachedRaw = preferences.getString(cacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          final cached = jsonDecode(cachedRaw);
          if (cached is List) {
            _mapContacts = cached
                .whereType<Map>()
                .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
                .where(
                  (contact) =>
                      contact.latitude != null && contact.longitude != null,
                )
                .toList();
            _fieldMapContactCache = List<Contact>.from(_mapContacts);
            hasCachedContacts = _mapContacts.isNotEmpty;
          }
        } catch (_) {}
      }
    }
    if (hasCachedContacts) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _centerOnLastScheduledMeeting(_mapContacts);
      });
    }
    _isSyncingContacts = true;
    final showLoading = !hasCachedContacts;
    if (showLoading && mounted) setState(() => _isLoadingContacts = true);

    try {
      final data = await _supabase
          .from('contacts')
          .select()
          .eq('agent_id', user.id)
          .isFilter('archived_at', null)
          .isFilter('moved_to_client_at', null);

      final contacts = (data as List)
          .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
          .where(
            (contact) => contact.latitude != null && contact.longitude != null,
          )
          .toList();
      final notesData = await _supabase
          .from('field_notes')
          .select()
          .eq('agent_id', user.id)
          .order('created_at', ascending: false);
      final notes = (notesData as List)
          .map((item) => _FieldNote.fromMap(Map<String, dynamic>.from(item)))
          .toList();

      if (!mounted) {
        _isSyncingContacts = false;
        return;
      }
      setState(() {
        _mapContacts = contacts;
        _fieldNotes = notes;
        _fieldMapContactCache = List<Contact>.from(contacts);
        _fieldNoteCache = List<_FieldNote>.from(notes);
        _isLoadingContacts = false;
        _isSyncingContacts = false;
      });
      _centerOnLastScheduledMeeting(contacts);
      await preferences.setString(cacheKey, jsonEncode(data));
    } catch (_) {
      if (!mounted) {
        _isSyncingContacts = false;
        return;
      }
      if (showLoading) setState(() => _isLoadingContacts = false);
      _isSyncingContacts = false;
    }
  }

  void _centerOnLastScheduledMeeting(List<Contact> contacts) {
    if (!mounted || _centeredOnLastMeeting) return;
    final meetings = contacts
        .where(
          (contact) =>
              contact.status == 'scheduled_meeting' &&
              contact.latitude != null &&
              contact.longitude != null,
        )
        .toList();
    if (meetings.isEmpty) return;

    meetings.sort((a, b) {
      final aDate = a.contactDate ?? a.createdAt ?? DateTime(1900);
      final bDate = b.contactDate ?? b.createdAt ?? DateTime(1900);
      final byDate = bDate.compareTo(aDate);
      if (byDate != 0) return byDate;
      return b.contactTime.compareTo(a.contactTime);
    });

    final meeting = meetings.first;
    final center = LatLng(meeting.latitude!, meeting.longitude!);
    _centeredOnLastMeeting = true;
    setState(() {
      _center = center;
      _zoom = _cityZoom;
      _isLocating = false;
      _locationMessage = meeting.address.isEmpty
          ? 'Ostatnie umówione spotkanie'
          : meeting.address;
    });
    _mapController.move(center, _cityZoom);
  }

  void _setSelectedAddress(String address) {
    if (!mounted) return;
    setState(() {
      _selectedAddress = address;
      _isResolvingAddress = false;
    });
  }

  String _coordinatesLabel(LatLng point) {
    return '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';
  }

  Future<void> _addContactAtSelectedPoint() async {
    final point = _selectedPoint;
    if (point == null) return;
    final address = _selectedAddress?.trim().isNotEmpty == true
        ? _selectedAddress!.trim()
        : _coordinatesLabel(point);
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'contact',
      initialAddress: address,
      initialLatitude: point.latitude,
      initialLongitude: point.longitude,
    );
    if (!mounted) return;
    if (saved == true) {
      setState(() {
        _selectedPoint = null;
        _selectedAddress = null;
      });
      unawaited(_loadMapContacts());
    }
  }

  Contact? _contactAtSelectedPoint() {
    final point = _selectedPoint;
    if (point == null) return null;
    for (final contact in _mapContacts) {
      if (contact.latitude == null || contact.longitude == null) continue;
      final distance =
          (contact.latitude! - point.latitude).abs() +
          (contact.longitude! - point.longitude).abs();
      if (distance < 0.0002) return contact;
    }
    return null;
  }

  Future<void> _scheduleMeetingAtSelectedPoint() async {
    final point = _selectedPoint;
    if (point == null) return;
    final address = _selectedAddress?.trim().isNotEmpty == true
        ? _selectedAddress!.trim()
        : _coordinatesLabel(point);
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'scheduled_meeting',
      addToMeetingDefault: true,
      initialAddress: address,
      initialLatitude: point.latitude,
      initialLongitude: point.longitude,
    );
    if (!mounted) return;
    if (saved == true) {
      setState(() {
        _selectedPoint = null;
        _selectedAddress = null;
      });
      unawaited(_loadMapContacts());
    }
  }

  Future<void> _addNoteAtSelectedPoint() async {
    final point = _selectedPoint;
    if (point == null) return;
    final address = _selectedAddress?.trim().isNotEmpty == true
        ? _selectedAddress!.trim()
        : _coordinatesLabel(point);
    final note = await _showFieldNoteEditor(title: 'Dodaj notatkę');
    if (!mounted || note == null || note.trim().isEmpty) return;
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      await _supabase.from('field_notes').insert({
        'agent_id': user.id,
        'note': note.trim(),
        'latitude': point.latitude,
        'longitude': point.longitude,
        'address': address,
      });
      if (!mounted) return;
      setState(() {
        _selectedPoint = null;
        _selectedAddress = null;
      });
      unawaited(_loadMapContacts());
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<String?> _showFieldNoteEditor({
    required String title,
    String initialText = '',
  }) async {
    return showDialog<String>(
      context: context,
      builder: (context) =>
          _FieldNoteEditorDialog(title: title, initialText: initialText),
    );
  }

  Future<void> _showFieldNoteDetails(_FieldNote note) async {
    final action = await showDialog<String>(
      context: context,
      builder: (context) => _FieldNoteDetailsDialog(note: note.note),
    );
    if (!mounted || action != 'delete') return;

    try {
      await _supabase.from('field_notes').delete().eq('id', note.id);
      if (!mounted) return;
      setState(() {
        _fieldNotes = _fieldNotes.where((item) => item.id != note.id).toList();
        _fieldNoteCache = List<_FieldNote>.from(_fieldNotes);
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _showAddressActions() async {
    final contact = _contactAtSelectedPoint();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_remove_outlined),
              title: const Text('Usuń kontakt'),
              enabled: contact != null,
              onTap: contact == null
                  ? null
                  : () => Navigator.of(context).pop('contact'),
            ),
            ListTile(
              leading: const Icon(Icons.event_busy_outlined),
              title: const Text('Usuń spotkanie'),
              enabled: contact?.status == 'scheduled_meeting',
              onTap: contact?.status != 'scheduled_meeting'
                  ? null
                  : () => Navigator.of(context).pop('meeting'),
            ),
            ListTile(
              leading: const Icon(Icons.note_alt_outlined),
              title: const Text('Usuń notatkę'),
              enabled: contact?.note.trim().isNotEmpty == true,
              onTap: contact?.note.trim().isNotEmpty != true
                  ? null
                  : () => Navigator.of(context).pop('note'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || contact == null || action == null) return;

    try {
      if (action == 'contact') {
        await _supabase.from('contacts').delete().eq('id', contact.id);
      } else if (action == 'meeting') {
        await _supabase
            .from('contacts')
            .update({
              'status': 'contact',
              'contact_date': null,
              'contact_time': null,
              'meeting_time': null,
            })
            .eq('id', contact.id);
      } else if (action == 'note') {
        await _supabase
            .from('contacts')
            .update({'note': null})
            .eq('id', contact.id);
      }
      if (!mounted) return;
      setState(() {
        _selectedPoint = null;
        _selectedAddress = null;
      });
      await _loadMapContacts();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _searchPlace() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _isSearching) return;

    setState(() {
      _isSearching = true;
      _locationMessage = null;
    });

    try {
      final suggestions = await _fetchAddressSuggestions(query, limit: 1);
      if (suggestions.isEmpty) {
        _showSearchMessage('Nie znaleziono takiej miejscowości.');
        return;
      }

      _moveToSuggestion(suggestions.first);
    } catch (_) {
      _showSearchMessage('Nie udało się wyszukać miejscowości.');
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query.length < 3) {
      setState(() {
        _addressSuggestions = [];
        _isLoadingSuggestions = false;
      });
      return;
    }

    setState(() => _isLoadingSuggestions = true);
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(_loadAddressSuggestions(query));
    });
  }

  void _clearSearchFocus() {
    _searchDebounce?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      _addressSuggestions = [];
      _isLoadingSuggestions = false;
    });
  }

  Future<void> _loadAddressSuggestions(String query) async {
    try {
      final suggestions = await _fetchAddressSuggestions(query, limit: 5);
      if (!mounted || _searchController.text.trim() != query) return;
      setState(() {
        _addressSuggestions = suggestions;
        _isLoadingSuggestions = false;
      });
    } catch (_) {
      if (!mounted || _searchController.text.trim() != query) return;
      setState(() {
        _addressSuggestions = [];
        _isLoadingSuggestions = false;
      });
    }
  }

  Future<List<_FieldAddressSuggestion>> _fetchAddressSuggestions(
    String query, {
    required int limit,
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
        .timeout(const Duration(seconds: 12));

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

  void _moveToSuggestion(_FieldAddressSuggestion suggestion) {
    final center = LatLng(suggestion.latitude, suggestion.longitude);
    setState(() {
      _center = center;
      _zoom = _agentLocationZoom;
      _isSearching = false;
      _isLoadingSuggestions = false;
      _addressSuggestions = [];
      _locationMessage = suggestion.label;
      _searchController.text = suggestion.shortLabel;
    });
    _mapController.move(center, _agentLocationZoom);
  }

  void _showSearchMessage(String message) {
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      _locationMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchText = _searchController.text.trim();
    final isTypingSearch =
        _searchFocusNode.hasFocus ||
        searchText.isNotEmpty ||
        _addressSuggestions.isNotEmpty ||
        _isLoadingSuggestions;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: _zoom,
            minZoom: 4,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, point) => unawaited(_selectMapPoint(point)),
          ),
          children: [
            TileLayer(
              urlTemplate: _isSatelliteMap
                  ? 'https://server.arcgisonline.com/ArcGIS/rest/services/'
                        'World_Imagery/MapServer/tile/{z}/{y}/{x}'
                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'io.doorka.app',
            ),
            if (_isSatelliteMap)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'io.doorka.app',
                tileDisplay: const TileDisplay.instantaneous(opacity: 0.36),
              ),
            if (_selectedPoint != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPoint!,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.location_on,
                      color: Color(0xFFC23B22),
                      size: 42,
                    ),
                  ),
                ],
              ),
            if (_mapContacts.isNotEmpty)
              MarkerLayer(
                markers: [
                  for (final contact in _mapContacts)
                    if (contact.latitude != null && contact.longitude != null)
                      Marker(
                        point: LatLng(contact.latitude!, contact.longitude!),
                        width: 46,
                        height: 46,
                        child: GestureDetector(
                          onTap: () => unawaited(
                            showContactDetailsSheet(
                              context,
                              contact,
                              allowMeetingActions: false,
                            ),
                          ),
                          onLongPress: () {
                            setState(() {
                              _selectedPoint = LatLng(
                                contact.latitude!,
                                contact.longitude!,
                              );
                              _selectedAddress = contact.address;
                              _isResolvingAddress = false;
                            });
                            unawaited(_showAddressActions());
                          },
                          child: _FieldContactMarker(contact: contact),
                        ),
                      ),
                ],
              ),
            if (_fieldNotes.isNotEmpty)
              MarkerLayer(
                markers: [
                  for (final note in _fieldNotes)
                    Marker(
                      point: LatLng(note.latitude, note.longitude),
                      width: 34,
                      height: 34,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => unawaited(_showFieldNoteDetails(note)),
                        child: const Center(
                          child: Icon(
                            Icons.edit_outlined,
                            color: appTextSecondary,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            if (_trackedPosition != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(
                      _trackedPosition!.latitude,
                      _trackedPosition!.longitude,
                    ),
                    width: 30,
                    height: 30,
                    child: Container(
                      decoration: BoxDecoration(
                        color: appDanger,
                        shape: BoxShape.circle,
                        border: Border.all(color: appSurface, width: 4),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 6),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          left: 12,
          right: 12,
          top: 12,
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => unawaited(_searchPlace()),
                    decoration: InputDecoration(
                      hintText: _locationMessage ?? 'Wpisz miejscowość',
                      filled: true,
                      fillColor: appSurface.withValues(alpha: 0.94),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                        borderSide: const BorderSide(color: appBorderStrong),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                        borderSide: const BorderSide(color: appBorderStrong),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                        borderSide: const BorderSide(color: appBrand),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: IconButton(
                        tooltip: isTypingSearch ? 'Zamknij' : 'Szukaj',
                        onPressed: _isSearching
                            ? null
                            : isTypingSearch
                            ? _clearSearchFocus
                            : _searchPlace,
                        icon: Icon(
                          _isSearching
                              ? Icons.hourglass_top_rounded
                              : isTypingSearch
                              ? Icons.close_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                      ),
                    ),
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _FieldMapButton(
                  tooltip: 'Moja lokalizacja',
                  icon: _isLocating
                      ? Icons.hourglass_top_rounded
                      : Icons.my_location_rounded,
                  onPressed: _isLocating ? null : _centerOnCurrentAgentLocation,
                ),
              ],
            ),
          ),
        ),
        if (_addressSuggestions.isNotEmpty || _isLoadingSuggestions)
          Positioned(
            left: 12,
            right: 68,
            top: 78,
            child: SafeArea(
              top: false,
              bottom: false,
              child: _FieldAddressSuggestionsPanel(
                suggestions: _addressSuggestions,
                isLoading: _isLoadingSuggestions,
                onSelect: _moveToSuggestion,
              ),
            ),
          ),
        if (_isLoadingContacts)
          Positioned(
            left: 12,
            right: 12,
            bottom: 96,
            child: SafeArea(
              top: false,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: appSurface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(appRadius),
                  border: Border.all(color: appBorderStrong),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Wczytuję spotkania i kontakty na mapie...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: appTextPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 18,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _FieldMapButton(
                  tooltip: _isSatelliteMap ? 'Mapa' : 'Satelita',
                  icon: _isSatelliteMap
                      ? Icons.map_outlined
                      : Icons.satellite_alt_outlined,
                  onPressed: () {
                    setState(() => _isSatelliteMap = !_isSatelliteMap);
                  },
                ),
                const SizedBox(height: 8),
                _FieldMapButton(
                  tooltip: 'Przybliż',
                  icon: Icons.add,
                  onPressed: () => _zoomBy(1),
                ),
                const SizedBox(height: 8),
                _FieldMapButton(
                  tooltip: 'Oddal',
                  icon: Icons.remove,
                  onPressed: () => _zoomBy(-1),
                ),
              ],
            ),
          ),
        ),
        if (_selectedPoint != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: _SelectedMapPointPanel(
                address: _isResolvingAddress
                    ? 'Pobieram adres...'
                    : (_selectedAddress ?? _coordinatesLabel(_selectedPoint!)),
                onClose: () {
                  setState(() {
                    _selectedPoint = null;
                    _selectedAddress = null;
                    _isResolvingAddress = false;
                  });
                },
                onAddContact: _isResolvingAddress
                    ? null
                    : () => unawaited(_addContactAtSelectedPoint()),
                onScheduleMeeting: _isResolvingAddress
                    ? null
                    : () => unawaited(_scheduleMeetingAtSelectedPoint()),
                onAddNote: _isResolvingAddress
                    ? null
                    : () => unawaited(_addNoteAtSelectedPoint()),
                onLongPress: () => unawaited(_showAddressActions()),
              ),
            ),
          ),
      ],
    );
  }
}

class _FieldContactMarker extends StatelessWidget {
  const _FieldContactMarker({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final style = _FieldContactMarkerStyle.fromContact(contact);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: style.backgroundColor,
            gradient: style.gradient,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: appTextPrimary, width: 1),
          ),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Text(
                _initials(contact.contactName),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: style.textColor,
                  fontSize: 13,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldNote {
  const _FieldNote({
    required this.id,
    required this.note,
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  final String id;
  final String note;
  final double latitude;
  final double longitude;
  final String address;

  factory _FieldNote.fromMap(Map<String, dynamic> data) {
    return _FieldNote(
      id: data['id']?.toString() ?? '',
      note: data['note']?.toString() ?? '',
      latitude: _fieldDoubleFromMapValue(data['latitude']) ?? 0,
      longitude: _fieldDoubleFromMapValue(data['longitude']) ?? 0,
      address: data['address']?.toString() ?? '',
    );
  }
}

double? _fieldDoubleFromMapValue(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

class _FieldNoteEditorDialog extends StatefulWidget {
  const _FieldNoteEditorDialog({
    required this.title,
    required this.initialText,
  });

  final String title;
  final String initialText;

  @override
  State<_FieldNoteEditorDialog> createState() => _FieldNoteEditorDialogState();
}

class _FieldNoteEditorDialogState extends State<_FieldNoteEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: widget.initialText.isEmpty,
        minLines: 4,
        maxLines: 7,
        decoration: const InputDecoration(
          hintText: 'Notatka',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Zapisz'),
        ),
      ],
    );
  }
}

class _FieldNoteDetailsDialog extends StatefulWidget {
  const _FieldNoteDetailsDialog({required this.note});

  final String note;

  @override
  State<_FieldNoteDetailsDialog> createState() =>
      _FieldNoteDetailsDialogState();
}

class _FieldNoteDetailsDialogState extends State<_FieldNoteDetailsDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.note);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Notatka'),
      content: TextField(
        controller: _controller,
        readOnly: true,
        minLines: 4,
        maxLines: 7,
        decoration: const InputDecoration(
          hintText: 'Notatka',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zamknij'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: appDanger),
          onPressed: () => Navigator.of(context).pop('delete'),
          child: const Text('USUŃ NOTATKĘ'),
        ),
      ],
    );
  }
}

class _FieldContactMarkerStyle {
  const _FieldContactMarkerStyle({
    required this.backgroundColor,
    required this.textColor,
    this.gradient,
  });

  final Color backgroundColor;
  final Color textColor;
  final Gradient? gradient;

  static _FieldContactMarkerStyle fromContact(Contact contact) {
    if (contact.status == 'signed_contract') {
      return const _FieldContactMarkerStyle(
        backgroundColor: Color(0xFFE1BD36),
        textColor: appTextPrimary,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE1BD36),
            Color(0xFFFFF1B8),
            Color(0xFFF8DE75),
            Color(0xFFB88922),
          ],
          stops: [0, 0.42, 0.58, 1],
        ),
      );
    }

    if (contact.status == 'meeting_done') {
      if (contact.meetingResult == 'missed') {
        return const _FieldContactMarkerStyle(
          backgroundColor: appDanger,
          textColor: appSurface,
        );
      }
      return const _FieldContactMarkerStyle(
        backgroundColor: Color(0xFF7A4FBD),
        textColor: appSurface,
      );
    }

    if (contact.status == 'scheduled_meeting') {
      return const _FieldContactMarkerStyle(
        backgroundColor: appBrand,
        textColor: appSurface,
      );
    }

    if (contact.status == 'postponed') {
      return const _FieldContactMarkerStyle(
        backgroundColor: appSurface,
        textColor: appTextPrimary,
      );
    }

    return const _FieldContactMarkerStyle(
      backgroundColor: appSurface,
      textColor: appTextPrimary,
    );
  }
}

class _SelectedMapPointPanel extends StatelessWidget {
  const _SelectedMapPointPanel({
    required this.address,
    required this.onClose,
    required this.onAddContact,
    required this.onScheduleMeeting,
    required this.onAddNote,
    required this.onLongPress,
  });

  final String address;
  final VoidCallback onClose;
  final VoidCallback? onAddContact;
  final VoidCallback? onScheduleMeeting;
  final VoidCallback? onAddNote;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: appSurface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(appRadius),
        border: Border.all(color: appBorderStrong),
      ),
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.place_outlined, color: appTextPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: onClose,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _FieldActionBubble(
                    icon: Icons.person_add_alt_1_outlined,
                    onPressed: onAddContact,
                  ),
                  const SizedBox(width: 12),
                  _FieldActionBubble(
                    icon: Icons.event_outlined,
                    onPressed: onScheduleMeeting,
                  ),
                  const SizedBox(width: 12),
                  _FieldActionBubble(
                    icon: Icons.edit_outlined,
                    onPressed: onAddNote,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldActionBubble extends StatelessWidget {
  const _FieldActionBubble({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appSurface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: 'Akcja',
        onPressed: onPressed,
        icon: Icon(icon, color: appTextPrimary),
      ),
    );
  }
}

class _FieldAddressSuggestion {
  const _FieldAddressSuggestion({
    required this.label,
    required this.shortLabel,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final String shortLabel;
  final double latitude;
  final double longitude;

  static _FieldAddressSuggestion? fromMap(Map<String, dynamic> data) {
    final latitude = double.tryParse(data['lat']?.toString() ?? '');
    final longitude = double.tryParse(data['lon']?.toString() ?? '');
    final label = data['display_name']?.toString().trim();
    if (latitude == null ||
        longitude == null ||
        label == null ||
        label.isEmpty) {
      return null;
    }

    final rawAddress = data['address'];
    final address = rawAddress is Map
        ? Map<String, dynamic>.from(rawAddress)
        : const <String, dynamic>{};
    final road = address['road']?.toString();
    final houseNumber = address['house_number']?.toString();
    final city =
        address['city']?.toString() ??
        address['town']?.toString() ??
        address['village']?.toString() ??
        address['municipality']?.toString();
    final shortParts = [
      if (road != null && road.isNotEmpty)
        houseNumber != null && houseNumber.isNotEmpty
            ? '$road $houseNumber'
            : road,
      if (city != null && city.isNotEmpty) city,
    ];

    return _FieldAddressSuggestion(
      label: label,
      shortLabel: shortParts.isEmpty ? label : shortParts.join(', '),
      latitude: latitude,
      longitude: longitude,
    );
  }
}

class _FieldAddressSuggestionsPanel extends StatelessWidget {
  const _FieldAddressSuggestionsPanel({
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
        color: appSurface.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(appRadius),
        border: Border.all(color: appBorderStrong),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 250),
        child: isLoading && suggestions.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(14),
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
                padding: const EdgeInsets.symmetric(vertical: 4),
                shrinkWrap: true,
                itemCount: suggestions.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: appBorder),
                itemBuilder: (context, index) {
                  final suggestion = suggestions[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(
                      suggestion.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    subtitle: Text(
                      suggestion.label,
                      maxLines: 2,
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

class _FieldMapButton extends StatelessWidget {
  const _FieldMapButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appSurface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(appRadius),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        color: appTextPrimary,
        icon: Icon(icon),
      ),
    );
  }
}
