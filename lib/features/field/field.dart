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
List<_FieldAddressProduct> _fieldAddressProductCache = [];
final _localFieldImportProducts = <_FieldImportProductPoint>[
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_44f_1',
    mapAddress: 'Gierałtowiec 44F/1, 59-511',
    latitude: 51.178483,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ 170zl/6msc tak',
    addedAt: DateTime(2026, 7, 28, 13, 5),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_44e_2',
    mapAddress: 'Gierałtowiec 44E/2, 59-511',
    latitude: 51.178803,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ male tak',
    addedAt: DateTime(2026, 7, 28, 13, 9),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_37',
    mapAddress: 'Gierałtowiec 37, 59-511',
    latitude: 51.179123,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka* PV',
    addedAt: DateTime(2026, 7, 28, 13, 19),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_27',
    mapAddress: 'Gierałtowiec 27, 59-511',
    latitude: 51.179443,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note:
        'SZ miesięczne rozliczenie | teraz nie podjechać po żniwach, przejście na miesięczne rozliczenie teraz, a było roczne',
    addedAt: DateTime(2026, 7, 28, 13, 24),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_26',
    mapAddress: 'Gierałtowiec 26, 59-511',
    latitude: 51.179763,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 13, 26),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_24b',
    mapAddress: 'Gierałtowiec 24B, 59-511',
    latitude: 51.180083,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 13, 29),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_giera_towiec_23',
    mapAddress: 'Gierałtowiec 23, 59-511',
    latitude: 51.180403,
    longitude: 15.991145,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ brak tak',
    addedAt: DateTime(2026, 7, 28, 13, 34),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_lubiatow_17',
    mapAddress: 'Lubiatów 17, 59-500',
    latitude: 51.164240,
    longitude: 16.026780,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ 80zl tak tak',
    addedAt: DateTime(2026, 7, 28, 13, 52),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_lubiatow_18',
    mapAddress: 'Lubiatów 18, 59-500',
    latitude: 51.164560,
    longitude: 16.026780,
    productIds: ['fotowoltaika', 'magazyn_energii'],
    visitState: 'produkt',
    note: 'NZ 50zl miesięcznie',
    addedAt: DateTime(2026, 7, 28, 13, 57),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_lubiatow_9',
    mapAddress: 'Lubiatów 9, 59-500',
    latitude: 51.164880,
    longitude: 16.026780,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: '500zl/msc tak nie tak',
    addedAt: DateTime(2026, 7, 28, 14, 16),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_brennik_47',
    mapAddress: 'Brennik 47, 59-500',
    latitude: 51.129840,
    longitude: 15.976280,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'NZ ? ? Tak 10kW 1 faza',
    addedAt: DateTime(2026, 7, 28, 14, 48),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_brennik_53',
    mapAddress: 'Brennik 53, 59-500',
    latitude: 51.130160,
    longitude: 15.976280,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note:
        'NZ 300zl/2msc ? Raczej nie, skoro dopłaca ogólnie warto tu kiedy indziej podjechać',
    addedAt: DateTime(2026, 7, 28, 14, 56),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_brennik_57a',
    mapAddress: 'Brennik 57A, 59-500',
    latitude: 51.130480,
    longitude: 15.976280,
    productIds: ['fotowoltaika', 'magazyn_energii'],
    visitState: 'produkt',
    note: 'NZ brak dopłat',
    addedAt: DateTime(2026, 7, 28, 15, 2),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_wyskok_15',
    mapAddress: 'Wyskok 15, 59-500',
    latitude: 51.110740,
    longitude: 15.943980,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 15, 53),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_wyskok_5f',
    mapAddress: 'Wyskok 5f, 59-500',
    latitude: 51.111060,
    longitude: 15.943980,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note:
        'SZ 500zl miesięcznie nie przeszkadza bo wszystko na prąd mąż na tirach',
    addedAt: DateTime(2026, 7, 28, 15, 57),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_wyskok_7',
    mapAddress: 'Wyskok 7, 59-500',
    latitude: 51.111380,
    longitude: 15.943980,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 16, 4),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_pyskowice_5',
    mapAddress: 'Pyskowice 5, 59-500',
    latitude: 51.138540,
    longitude: 15.970380,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 16, 12),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_pyskowice_2',
    mapAddress: 'Pyskowice 2, 59-500',
    latitude: 51.138860,
    longitude: 15.970380,
    productIds: ['fotowoltaika', 'pompa_ciepla'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 16, 17),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_pyskowice_13',
    mapAddress: 'Pyskowice 13, 59-500',
    latitude: 51.139180,
    longitude: 15.970380,
    productIds: ['fotowoltaika', 'magazyn_energii'],
    visitState: 'produkt',
    note: 'NZ',
    addedAt: DateTime(2026, 7, 28, 16, 22),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_pyskowice_8',
    mapAddress: 'Pyskowice 8, 59-500',
    latitude: 51.139500,
    longitude: 15.970380,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ zadowoleni brak dopłat żniwa',
    addedAt: DateTime(2026, 7, 28, 16, 28),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_pyskowice_12',
    mapAddress: 'Pyskowice 12, 59-500',
    latitude: 51.139820,
    longitude: 15.970380,
    productIds: ['fotowoltaika', 'pompa_ciepla'],
    visitState: 'produkt',
    note: 'SZ WARTO WRÓCIĆ zadowoleni',
    addedAt: DateTime(2026, 7, 28, 16, 33),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_pyskowice_18',
    mapAddress: 'Pyskowice 18, 59-500',
    latitude: 51.140140,
    longitude: 15.970380,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'zadowolona nie chce rozmawiać SZ 7 lat ma',
    addedAt: DateTime(2026, 7, 28, 16, 47),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_ukaszow_12_4',
    mapAddress: 'Łukaszów 12/4, 59-516',
    latitude: 51.164340,
    longitude: 15.875480,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka* off-grid PV',
    addedAt: DateTime(2026, 7, 28, 17, 6),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_ukaszow_23_2',
    mapAddress: 'Łukaszów 23/2, 59-516',
    latitude: 51.164660,
    longitude: 15.875480,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ nie dopłaca brak przepięć',
    addedAt: DateTime(2026, 7, 28, 17, 13),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_ukaszow_17',
    mapAddress: 'Łukaszów 17, 59-516',
    latitude: 51.164980,
    longitude: 15.875480,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV SZ przegląd był na wiosnę 2026 brak dopłat nie ma wyłączeń',
    addedAt: DateTime(2026, 7, 28, 17, 20),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_ukaszow_7',
    mapAddress: 'Łukaszów 7, 59-516',
    latitude: 51.165300,
    longitude: 15.875480,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV SZ brak wyłączeń nie chce',
    addedAt: DateTime(2026, 7, 28, 17, 23),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_ukaszow_14a',
    mapAddress: 'Łukaszów 14a, 59-516',
    latitude: 51.165620,
    longitude: 15.875480,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: '781743499 Rejmund kontakt czwartek 30.07',
    addedAt: DateTime(2026, 7, 28, 17, 27),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_nowa_wies_z_otoryjska_5p',
    mapAddress: 'Nowa Wieś Złotoryjska 5P, 59-500',
    latitude: 51.155840,
    longitude: 15.881180,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 17, 38),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_nowa_wies_z_otoryjska_5t',
    mapAddress: 'Nowa Wieś Złotoryjska 5T, 59-500',
    latitude: 51.156160,
    longitude: 15.881180,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV SZ nie',
    addedAt: DateTime(2026, 7, 28, 17, 46),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_nowa_wies_z_otoryjska_15',
    mapAddress: 'Nowa Wieś Złotoryjska 15, 59-500',
    latitude: 51.156480,
    longitude: 15.881180,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV SZ zadowoleni nieświadomi',
    addedAt: DateTime(2026, 7, 28, 17, 52),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_nowa_wies_z_otoryjska_25',
    mapAddress: 'Nowa Wieś Złotoryjska 25, 59-500',
    latitude: 51.156800,
    longitude: 15.881180,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: '*karteczka* wizytówką wysłana podjechać przyszły tydzień',
    addedAt: DateTime(2026, 7, 28, 18, 0),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_nowa_wies_z_otoryjska_36',
    mapAddress: 'Nowa Wieś Złotoryjska 36, 59-500',
    latitude: 51.157120,
    longitude: 15.881180,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV SZ dopłaty żniwa',
    addedAt: DateTime(2026, 7, 28, 18, 34),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_nowa_wies_z_otoryjska_37',
    mapAddress: 'Nowa Wieś Złotoryjska 37, 59-500',
    latitude: 51.157440,
    longitude: 15.881180,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 18, 37),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_1',
    mapAddress: 'Podolany 1, 59-500',
    latitude: 51.125240,
    longitude: 15.908280,
    productIds: ['fotowoltaika', 'pompa_ciepla', 'magazyn_energii'],
    visitState: 'produkt',
    note: 'NZ 20kWp 2PV',
    addedAt: DateTime(2026, 7, 28, 18, 51),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_5d',
    mapAddress: 'Podolany 5d, 59-500',
    latitude: 51.125560,
    longitude: 15.908280,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ nie dopłaca zadowolony elektryki dwa',
    addedAt: DateTime(2026, 7, 28, 19, 6),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_13',
    mapAddress: 'Podolany 13, 59-500',
    latitude: 51.125880,
    longitude: 15.908280,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'SZ brak dopłat dziwaki zadowoleni',
    addedAt: DateTime(2026, 7, 28, 19, 16),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_15a_2',
    mapAddress: 'Podolany 15A/2, 59-500',
    latitude: 51.126200,
    longitude: 15.908280,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: 'karteczka',
    addedAt: DateTime(2026, 7, 28, 19, 18),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_21',
    mapAddress: 'Podolany 21, 59-500',
    latitude: 51.126520,
    longitude: 15.908280,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: 'karteczka',
    addedAt: DateTime(2026, 7, 28, 19, 25),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_28',
    mapAddress: 'Podolany 28, 59-500',
    latitude: 51.126840,
    longitude: 15.908280,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV SZ brak dopłat brak wyłączeń',
    addedAt: DateTime(2026, 7, 28, 19, 31),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_39',
    mapAddress: 'Podolany 39, 59-500',
    latitude: 51.127160,
    longitude: 15.908280,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'NZ przepięcia ostatni na sieci',
    addedAt: DateTime(2026, 7, 28, 19, 44),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_podolany_39a',
    mapAddress: 'Podolany 39a, 59-500',
    latitude: 51.125240,
    longitude: 15.908700,
    productIds: ['fotowoltaika'],
    visitState: 'karteczka',
    note: '*karteczka*',
    addedAt: DateTime(2026, 7, 28, 19, 50),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_strupice_15a',
    mapAddress: 'Strupice 15A, 59-225',
    latitude: 51.213440,
    longitude: 16.119880,
    productIds: ['fotowoltaika', 'pompa_ciepla'],
    visitState: 'produkt',
    note: 'SZ dopłaca 6000zl unikać jak ognia',
    addedAt: DateTime(2026, 7, 28, 20, 1),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_strupice_33_1',
    mapAddress: 'Strupice 33/1, 59-225',
    latitude: 51.213760,
    longitude: 16.119880,
    productIds: ['fotowoltaika', 'magazyn_energii'],
    visitState: 'produkt',
    note: 'NZ 10kW dopłacają',
    addedAt: DateTime(2026, 7, 28, 20, 20),
  ),
  _FieldImportProductPoint(
    id: 'teren_2026_07_28_strupice_33_2',
    mapAddress: 'Strupice 33/2, 59-225',
    latitude: 51.214080,
    longitude: 16.119880,
    productIds: ['fotowoltaika'],
    visitState: 'produkt',
    note: 'PV kontakt po żniwach',
    addedAt: DateTime(2026, 7, 28, 20, 22),
  ),
];
StreamSubscription<Position>? _fieldTrackingPositionSubscription;
Timer? _fieldTrackingTimer;
DateTime? _fieldTrackingStartedAt;
Duration _fieldTrackingAccumulated = Duration.zero;

Future<bool> _ensureFieldPositionStream({bool activeTracking = false}) async {
  if (!await Geolocator.isLocationServiceEnabled()) return false;
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return false;
  }

  _fieldTrackingPositionSubscription ??=
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 3,
        ),
      ).listen((position) {
        final state = _fieldTrackingNotifier.value;
        _fieldTrackingNotifier.value = _FieldTrackingState(
          active: state.active,
          paused: state.paused,
          position: position,
          elapsed: state.elapsed,
        );
      });

  final state = _fieldTrackingNotifier.value;
  _fieldTrackingNotifier.value = _FieldTrackingState(
    active: activeTracking || state.active,
    paused: state.paused,
    position: state.position,
    elapsed: state.elapsed,
  );
  return true;
}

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

  if (!await _ensureFieldPositionStream(activeTracking: true)) return false;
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
  _fieldTrackingNotifier.value = _FieldTrackingState(
    active: true,
    paused: false,
    position: _fieldTrackingNotifier.value.position,
    elapsed: _fieldTrackingNotifier.value.elapsed,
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
  _fieldTrackingTimer?.cancel();
  _fieldTrackingTimer = null;
  _fieldTrackingStartedAt = null;
  _fieldTrackingAccumulated = Duration.zero;
  _fieldTrackingNotifier.value = _FieldTrackingState(
    position: _fieldTrackingNotifier.value.position,
  );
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
  static const _agentLocationZoom = 18.0;
  static const _localityMarkerZoomThreshold = 13.4;

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  LatLng _center = _polandCenter;
  LatLng? _selectedPoint;
  double _zoom = _defaultZoom;
  bool _hasManualMapView = false;
  bool _followAgent = true;
  int _mapViewRevision = 0;
  bool _isLocating = true;
  bool _isSearching = false;
  bool _isLoadingSuggestions = false;
  bool _isLoadingContacts = false;
  bool _isSyncingContacts = false;
  bool _centeredOnLastMeeting = false;
  List<Contact> _mapContacts = [];
  List<_FieldProductDefinition> _fieldProducts = _defaultFieldProducts;
  List<_FieldAddressProduct> _fieldAddressProducts = [];
  List<_FieldAddressSuggestion> _addressSuggestions = [];
  Set<String> _visibleLegendKeys = {};
  String? _selectedAddress;
  String? _locationMessage;
  Position? _trackedPosition;
  LatLng? _previousTrackedPoint;
  double _trackedHeading = 0;
  bool _isAgentWalking = false;
  String? _selectedLocality;
  bool _isLoadingLocalityBoundary = false;
  final Map<String, List<LatLng>> _localityBoundaryCache = {};
  List<LatLng>? _selectedLocalityBoundary;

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
    if (_fieldAddressProductCache.isNotEmpty) {
      _fieldAddressProducts = List<_FieldAddressProduct>.from(
        _fieldAddressProductCache,
      );
    }
    unawaited(_syncPendingOfflineContacts());
    unawaited(_loadLegendVisibility());
    _trackedPosition = _fieldTrackingNotifier.value.position;
    _fieldTrackingNotifier.addListener(_onTrackingChanged);
    if (_localFieldImportProducts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _centerOnLocalFieldImport();
      });
    }
    unawaited(_startAutomaticAgentLocation());
    unawaited(_loadMapContacts());
    unawaited(_loadFieldProducts());
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onTrackingChanged() {
    if (!mounted) return;
    final trackingState = _fieldTrackingNotifier.value;
    final position = trackingState.position;
    if (position == null) {
      setState(() {
        _trackedPosition = null;
        _previousTrackedPoint = null;
        _isAgentWalking = false;
      });
      return;
    }

    final point = LatLng(position.latitude, position.longitude);
    final previousPoint = _previousTrackedPoint;
    final movedDistance = previousPoint == null
        ? 0.0
        : const Distance().as(LengthUnit.Meter, previousPoint, point);
    final speed = position.speed.isFinite ? position.speed : 0.0;
    final isWalking =
        !trackingState.paused && (speed > 0.45 || movedDistance > 2.0);
    final heading = position.heading.isFinite && position.heading >= 0
        ? position.heading
        : previousPoint == null || movedDistance <= 0
        ? _trackedHeading
        : Geolocator.bearingBetween(
            previousPoint.latitude,
            previousPoint.longitude,
            point.latitude,
            point.longitude,
          );

    setState(() {
      _trackedPosition = position;
      _previousTrackedPoint = point;
      _trackedHeading = heading;
      _isAgentWalking = isWalking;
      if (!trackingState.paused && _followAgent) {
        _center = point;
      }
    });
    if (!trackingState.paused && _followAgent) {
      _mapController.move(point, _zoom);
    }
  }

  Future<void> _startAutomaticAgentLocation() async {
    if (!mounted) return;
    final streamStarted = await _ensureFieldPositionStream();
    if (!mounted) return;
    if (!streamStarted) {
      setState(() {
        _isLocating = false;
        _locationMessage = _locationMessage ?? 'Wpisz miejscowość';
      });
      return;
    }

    try {
      final lastKnownPosition = await Geolocator.getLastKnownPosition();
      if (lastKnownPosition != null && _isPositionInPoland(lastKnownPosition)) {
        _fieldTrackingNotifier.value = _FieldTrackingState(
          active: _fieldTrackingNotifier.value.active,
          paused: _fieldTrackingNotifier.value.paused,
          position: lastKnownPosition,
          elapsed: _fieldTrackingNotifier.value.elapsed,
        );
        _showAgentPosition(
          lastKnownPosition,
          zoom: _agentLocationZoom,
          initialOnly: true,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!_isPositionInPoland(position)) return;
      _fieldTrackingNotifier.value = _FieldTrackingState(
        active: _fieldTrackingNotifier.value.active,
        paused: _fieldTrackingNotifier.value.paused,
        position: position,
        elapsed: _fieldTrackingNotifier.value.elapsed,
      );
      _showAgentPosition(position, zoom: _agentLocationZoom, initialOnly: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLocating = false);
    }
  }

  Future<void> _centerOnCurrentAgentLocation() async {
    final viewRevision = _mapViewRevision;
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
      if (!mounted) return;
      if (viewRevision != _mapViewRevision) {
        setState(() => _isLocating = false);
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
    if (!mounted) return;
    if (initialOnly && (_centeredOnLastMeeting || _hasManualMapView)) {
      setState(() => _isLocating = false);
      return;
    }
    final center = LatLng(position.latitude, position.longitude);
    setState(() {
      _center = center;
      _zoom = zoom;
      _isLocating = false;
      _locationMessage = null;
      _followAgent = true;
      if (!initialOnly) _hasManualMapView = true;
    });
    _mapController.move(center, zoom);
  }

  void _centerOnLocalFieldImport() {
    if (!mounted || _hasManualMapView || _localFieldImportProducts.isEmpty) {
      return;
    }
    final averageLatitude =
        _localFieldImportProducts
            .map((item) => item.latitude)
            .reduce((a, b) => a + b) /
        _localFieldImportProducts.length;
    final averageLongitude =
        _localFieldImportProducts
            .map((item) => item.longitude)
            .reduce((a, b) => a + b) /
        _localFieldImportProducts.length;
    final center = LatLng(averageLatitude, averageLongitude);
    setState(() {
      _center = center;
      _zoom = 12.0;
      _isLocating = false;
      _locationMessage =
          'Testowy import: ${_localFieldImportProducts.length} produkty';
    });
    _mapController.move(center, 12.0);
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
      _isLocating = false;
      _locationMessage = message;
    });
  }

  void _keepManualMapView() {
    _hasManualMapView = true;
    _followAgent = false;
    _mapViewRevision++;
  }

  void _zoomBy(double delta) {
    _keepManualMapView();
    final nextZoom = (_mapController.camera.zoom + delta).clamp(4.0, 19.0);
    if (nextZoom < _localityMarkerZoomThreshold && _selectedLocality != null) {
      setState(() {
        _selectedLocality = null;
        _selectedLocalityBoundary = null;
        _isLoadingLocalityBoundary = false;
      });
    }
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  bool get _showsAddressLevel =>
      _zoom >= _localityMarkerZoomThreshold || _selectedLocality != null;

  // Keep locality overlays available while the map prioritizes contacts.
  final bool _showLocalityInfo = false;

  List<_FieldLocalityGroup> _fieldLocalityGroups() {
    final groups = <String, List<_FieldLocalityPoint>>{};
    for (final contact in _mapContacts) {
      if (contact.latitude == null ||
          contact.longitude == null ||
          !_isLegendVisible(_legendKeyForContact(contact))) {
        continue;
      }
      final locality = _localityFromAddress(
        contact.mapAddress?.trim().isNotEmpty == true
            ? contact.mapAddress!
            : contact.address,
      );
      if (locality.isEmpty) continue;
      groups
          .putIfAbsent(locality, () => [])
          .add(
            _FieldLocalityPoint(
              locality: locality,
              point: LatLng(contact.latitude!, contact.longitude!),
              kind: _FieldLocalityPointKind.contact,
              contact: contact,
            ),
          );
    }
    for (final item in _fieldAddressProducts) {
      final product = item.product;
      if (product == null || !_isLegendVisible(product.legendKey)) continue;
      final locality = _localityFromAddress(item.mapAddress);
      if (locality.isEmpty) continue;
      groups
          .putIfAbsent(locality, () => [])
          .add(
            _FieldLocalityPoint(
              locality: locality,
              point: LatLng(item.latitude, item.longitude),
              kind: _FieldLocalityPointKind.product,
              product: item,
            ),
          );
    }
    for (final item in _localFieldImportProducts) {
      final locality = _localityFromAddress(item.mapAddress);
      if (locality.isEmpty) continue;
      groups
          .putIfAbsent(locality, () => [])
          .add(
            _FieldLocalityPoint(
              locality: locality,
              point: LatLng(item.latitude, item.longitude),
              kind: _FieldLocalityPointKind.importedProduct,
              importedProduct: item,
            ),
          );
    }

    final result = groups.entries
        .map((entry) => _FieldLocalityGroup(entry.key, entry.value))
        .toList();
    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  String _localityFromAddress(String address) {
    final locality = _fieldLocalityFromAddress(address);
    if (locality == _coordinatesLabel(_center)) return '';
    return locality;
  }

  bool _isPointInSelectedLocality(String address) {
    final selected = _selectedLocality;
    if (selected == null) return true;
    return _localityFromAddress(address) == selected;
  }

  Future<void> _openLocality(_FieldLocalityGroup group) async {
    _keepManualMapView();
    final points = group.points.map((item) => item.point).toList();
    if (points.isEmpty) return;
    final center = group.center;
    setState(() {
      _selectedLocality = group.name;
      _selectedLocalityBoundary = _localityBoundaryCache[group.name];
      _isLoadingLocalityBoundary = !_localityBoundaryCache.containsKey(
        group.name,
      );
      _center = center;
      _zoom = math.max(_localityMarkerZoomThreshold + 0.8, _cityZoom);
    });
    if (points.length == 1) {
      _mapController.move(center, math.max(_cityZoom, 15.0));
    } else {
      try {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(72),
          ),
        );
      } catch (_) {
        _mapController.move(center, math.max(_cityZoom, 15.0));
      }
    }
    await _loadLocalityBoundary(group.name, center);
  }

  void _closeLocalityPanel() {
    setState(() => _selectedLocality = null);
  }

  Future<void> _loadLocalityBoundary(String locality, LatLng center) async {
    if (_localityBoundaryCache.containsKey(locality)) return;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': '$locality, dolnośląskie, Polska',
        'format': 'jsonv2',
        'polygon_geojson': '1',
        'limit': '1',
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
        if (mounted && _selectedLocality == locality) {
          setState(() => _isLoadingLocalityBoundary = false);
        }
        return;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! List || decoded.isEmpty) {
        if (mounted && _selectedLocality == locality) {
          setState(() => _isLoadingLocalityBoundary = false);
        }
        return;
      }
      final item = Map<String, dynamic>.from(decoded.first as Map);
      final geometry = item['geojson'];
      final boundary = _latLngsFromGeoJsonGeometry(geometry);
      if (boundary.isEmpty) {
        if (mounted && _selectedLocality == locality) {
          setState(() => _isLoadingLocalityBoundary = false);
        }
        return;
      }
      _localityBoundaryCache[locality] = boundary;
      if (!mounted || _selectedLocality != locality) return;
      setState(() {
        _selectedLocalityBoundary = boundary;
        _isLoadingLocalityBoundary = false;
      });
    } catch (_) {
      if (!mounted || _selectedLocality != locality) return;
      setState(() => _isLoadingLocalityBoundary = false);
    }
  }

  List<LatLng> _latLngsFromGeoJsonGeometry(dynamic geometry) {
    if (geometry is! Map) return const [];
    final type = geometry['type']?.toString();
    final coordinates = geometry['coordinates'];
    if (type == 'Polygon' && coordinates is List && coordinates.isNotEmpty) {
      return _latLngsFromCoordinateRing(coordinates.first);
    }
    if (type == 'MultiPolygon' &&
        coordinates is List &&
        coordinates.isNotEmpty) {
      List<LatLng> best = const [];
      for (final polygon in coordinates) {
        if (polygon is! List || polygon.isEmpty) continue;
        final ring = _latLngsFromCoordinateRing(polygon.first);
        if (ring.length > best.length) best = ring;
      }
      return best;
    }
    return const [];
  }

  List<LatLng> _latLngsFromCoordinateRing(dynamic ring) {
    if (ring is! List) return const [];
    return ring
        .whereType<List>()
        .where((point) => point.length >= 2)
        .map((point) {
          final longitude = _fieldDoubleFromMapValue(point[0]);
          final latitude = _fieldDoubleFromMapValue(point[1]);
          if (latitude == null || longitude == null) return null;
          return LatLng(latitude, longitude);
        })
        .whereType<LatLng>()
        .toList();
  }

  Future<void> _selectMapPoint(LatLng point) async {
    setState(() {
      _selectedPoint = point;
      _selectedAddress = null;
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
        final address = _coordinatesLabel(point);
        _setSelectedAddress(address);
        unawaited(_showMapIconPicker(point, address));
        return;
      }

      final decoded = Map<String, dynamic>.from(jsonDecode(response.body));
      final displayName = decoded['display_name']?.toString().trim();
      final address = displayName == null || displayName.isEmpty
          ? _coordinatesLabel(point)
          : displayName;
      _setSelectedAddress(address);
      unawaited(_showMapIconPicker(point, address));
    } catch (_) {
      final address = _coordinatesLabel(point);
      _setSelectedAddress(address);
      unawaited(_showMapIconPicker(point, address));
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
          .isFilter('archived_at', null);

      final contacts = (data as List)
          .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
          .where(
            (contact) => contact.latitude != null && contact.longitude != null,
          )
          .toList();

      if (!mounted) {
        _isSyncingContacts = false;
        return;
      }
      setState(() {
        _mapContacts = contacts;
        _fieldMapContactCache = List<Contact>.from(contacts);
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

  Future<void> _loadLegendVisibility() async {
    final preferences = await _sharedPreferences();
    final raw = preferences.getString(
      _userScopedPreferenceKey('field_legend_visible_keys'),
    );
    if (!mounted) return;
    if (raw == null || raw.isEmpty) {
      setState(() => _visibleLegendKeys = _defaultLegendKeys().toSet());
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        setState(
          () => _visibleLegendKeys = decoded.map((item) => '$item').toSet(),
        );
      }
    } catch (_) {
      setState(() => _visibleLegendKeys = _defaultLegendKeys().toSet());
    }
  }

  Future<void> _saveLegendVisibility() async {
    final preferences = await _sharedPreferences();
    await preferences.setString(
      _userScopedPreferenceKey('field_legend_visible_keys'),
      jsonEncode(_visibleLegendKeys.toList()),
    );
  }

  bool _isLegendVisible(String key) {
    if (_visibleLegendKeys.isEmpty) return true;
    return _visibleLegendKeys.contains(key);
  }

  List<String> _defaultLegendKeys() {
    return [
      ..._baseLegendItems.map((item) => item.key),
      ..._fieldProducts.map((product) => product.legendKey),
    ];
  }

  Future<void> _loadFieldProducts() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    try {
      final productsData = await _supabase
          .from('product_definitions')
          .select('id, slug, name, icon_key, color_hex')
          .order('sort_order');
      final addressProductsData = await _supabase
          .from('field_address_products')
          .select(
            'id, product_id, latitude, longitude, map_address, note, created_at',
          )
          .eq('agent_id', user.id)
          .order('created_at');

      final products = (productsData as List)
          .map(
            (item) => _FieldProductDefinition.fromMap(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList();
      final knownProducts = products.isEmpty ? _defaultFieldProducts : products;
      final productById = {
        for (final product in knownProducts) product.id: product,
      };
      final addressProducts = (addressProductsData as List)
          .map(
            (item) => _FieldAddressProduct.fromMap(
              Map<String, dynamic>.from(item),
              productById,
            ),
          )
          .where((item) => item.product != null)
          .toList();

      if (!mounted) return;
      setState(() {
        _fieldProducts = knownProducts;
        _fieldAddressProducts = addressProducts;
        _fieldAddressProductCache = List<_FieldAddressProduct>.from(
          addressProducts,
        );
        if (_visibleLegendKeys.isEmpty) {
          _visibleLegendKeys = _defaultLegendKeys().toSet();
        } else {
          _visibleLegendKeys = {
            ..._visibleLegendKeys,
            ...knownProducts.map((product) => product.legendKey),
          };
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fieldProducts = _defaultFieldProducts;
        if (_visibleLegendKeys.isEmpty) {
          _visibleLegendKeys = _defaultLegendKeys().toSet();
        }
      });
    }
  }

  void _centerOnLastScheduledMeeting(List<Contact> contacts) {
    if (!mounted ||
        _hasManualMapView ||
        _centeredOnLastMeeting ||
        _trackedPosition != null ||
        _localFieldImportProducts.isNotEmpty) {
      return;
    }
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
    });
  }

  String _coordinatesLabel(LatLng point) {
    return '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';
  }

  Future<void> _addContactAtPoint(LatLng point, String address) async {
    final fallbackAddress = _selectedAddress?.trim() ?? '';
    final addressLabel = address.trim().isNotEmpty
        ? address.trim()
        : fallbackAddress.isNotEmpty
        ? fallbackAddress
        : _coordinatesLabel(point);
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'contact',
      initialAddress: addressLabel,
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

  Future<void> _scheduleMeetingAtPoint(LatLng point, String address) async {
    final fallbackAddress = _selectedAddress?.trim() ?? '';
    final addressLabel = address.trim().isNotEmpty
        ? address.trim()
        : fallbackAddress.isNotEmpty
        ? fallbackAddress
        : _coordinatesLabel(point);
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'scheduled_meeting',
      addToMeetingDefault: true,
      initialAddress: addressLabel,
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

  Future<void> _showMapIconPicker(LatLng point, String address) async {
    if (!mounted) return;
    final addressItems = _fieldAddressProducts
        .where((item) => _isSameMapAddress(item, point, address))
        .toList();
    await showDialog<void>(
      context: context,
      builder: (context) => _FieldMapIconPickerDialog(
        address: address,
        addedAt: _fieldAddressAddedAt(addressItems) ?? DateTime.now(),
        initialNote: _fieldAddressNote(addressItems),
        baseItems: _baseLegendItems,
        products: _fieldProducts,
        activeProductIds: addressItems.map((item) => item.productId).toSet(),
        onAddContact: () {
          Navigator.of(context).pop();
          unawaited(_addContactAtPoint(point, address));
        },
        onScheduleMeeting: () {
          Navigator.of(context).pop();
          unawaited(_scheduleMeetingAtPoint(point, address));
        },
        onConfirmProducts: (result) => unawaited(
          _setAddressProducts(
            selectedProductIds: result.selectedProductIds,
            note: result.note,
            point: point,
            address: address,
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _selectedPoint = null;
      _selectedAddress = null;
    });
  }

  DateTime? _fieldAddressAddedAt(List<_FieldAddressProduct> items) {
    final dates =
        items.map((item) => item.createdAt).whereType<DateTime>().toList()
          ..sort();
    return dates.firstOrNull;
  }

  String _fieldAddressNote(List<_FieldAddressProduct> items) {
    for (final item in items) {
      final note = item.note.trim();
      if (note.isNotEmpty) return note;
    }
    return '';
  }

  void _showAddressProductDetails(_FieldAddressProduct item) {
    final point = LatLng(item.latitude, item.longitude);
    final siblings = _fieldAddressProducts
        .where((other) => _isSameMapAddress(other, point, item.mapAddress))
        .toList();
    final products = siblings
        .map((sibling) => sibling.product)
        .whereType<_FieldProductDefinition>()
        .toList();
    final addedAt = _fieldAddressAddedAt(siblings) ?? item.createdAt;
    final note = _fieldAddressNote(siblings);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item.mapAddress,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final product in products)
                    _FieldImportInfoChip(
                      icon: product.icon,
                      label: product.name,
                      color: product.color,
                    ),
                ],
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Notatka', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(note, style: Theme.of(context).textTheme.bodyMedium),
              ],
              if (addedAt != null) ...[
                const SizedBox(height: 14),
                Text(
                  'Dodano: ${_shortDate(addedAt)} ${_timeOnly(TimeOfDay.fromDateTime(addedAt))}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.appColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.appColors.warning,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        unawaited(_showMapIconPicker(point, item.mapAddress));
                      },
                      child: const Text('Edytuj'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.appColors.dangerFill,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        unawaited(
                          _setAddressProducts(
                            selectedProductIds: const <String>{},
                            note: '',
                            point: point,
                            address: item.mapAddress,
                          ),
                        );
                      },
                      child: const Text('Usuń'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImportedProductDetails(_FieldImportProductPoint item) {
    final productsById = {
      for (final product in _fieldProducts) product.id: product,
    };
    final products = item.productIds
        .map((id) => productsById[id])
        .whereType<_FieldProductDefinition>()
        .toList();
    var activeItem = item;
    var isEditing = false;
    var leafletSelected = activeItem.isLeaflet;
    final noteController = TextEditingController(text: activeItem.note);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        activeItem.mapAddress,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        if (isEditing) {
                          final updatedItem = activeItem.copyWith(
                            visitState: leafletSelected
                                ? 'karteczka'
                                : 'produkt',
                            note: noteController.text.trim(),
                          );
                          final index = _localFieldImportProducts.indexWhere(
                            (point) => point.id == updatedItem.id,
                          );
                          if (index >= 0) {
                            setState(() {
                              _localFieldImportProducts[index] = updatedItem;
                            });
                          }
                          setDialogState(() {
                            activeItem = updatedItem;
                            isEditing = false;
                          });
                          return;
                        }
                        setDialogState(() => isEditing = true);
                      },
                      child: Text(isEditing ? 'Zapisz' : 'Edytuj'),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _localFieldImportProducts.removeWhere(
                            (point) => point.id == activeItem.id,
                          );
                        });
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        'Usuń',
                        style: TextStyle(
                          color: context.appColors.danger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Przypięte produkty',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final product in products)
                      _FieldImportInfoChip(
                        icon: product.icon,
                        label: product.name,
                        color: product.color,
                      ),
                    if (activeItem.isLeaflet)
                      _FieldImportInfoChip(
                        icon: DoorkaIcons.sticky_note_2_outlined,
                        label: 'Karteczka',
                        color: context.appColors.warning,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (isEditing) ...[
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: leafletSelected,
                    title: const Text('Karteczka'),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (value) {
                      setDialogState(() => leafletSelected = value ?? false);
                    },
                  ),
                  TextField(
                    controller: noteController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Notatka'),
                  ),
                ] else if (activeItem.note.isNotEmpty) ...[
                  Text(
                    'Notatka',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activeItem.note,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Dodano: ${_shortDate(activeItem.addedAt)} ${_timeOnly(TimeOfDay.fromDateTime(activeItem.addedAt))}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.appColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(noteController.dispose);
  }

  bool _isSameMapAddress(
    _FieldAddressProduct item,
    LatLng point,
    String address,
  ) {
    if (item.mapAddress == address) return true;
    final distance =
        (item.latitude - point.latitude).abs() +
        (item.longitude - point.longitude).abs();
    return distance < 0.00005;
  }

  Future<void> _setAddressProducts({
    required Set<String> selectedProductIds,
    required String note,
    required LatLng point,
    required String address,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final currentItems = _fieldAddressProducts
        .where((item) => _isSameMapAddress(item, point, address))
        .toList();
    final currentProductIds = currentItems
        .map((item) => item.productId)
        .toSet();
    final productsById = {
      for (final product in _fieldProducts) product.id: product,
    };
    final productIdsToDelete = currentProductIds.difference(selectedProductIds);
    final productIdsToAdd = selectedProductIds.difference(currentProductIds);
    final trimmedNote = note.trim();

    try {
      for (final item in currentItems) {
        if (!productIdsToDelete.contains(item.productId)) continue;
        await _supabase
            .from('field_address_products')
            .delete()
            .eq('id', item.id);
      }

      final addedItems = <_FieldAddressProduct>[];
      for (final productId in productIdsToAdd) {
        final product = productsById[productId];
        if (product == null) continue;
        final inserted = await _supabase
            .from('field_address_products')
            .insert({
              'agent_id': user.id,
              'product_id': product.id,
              'latitude': point.latitude,
              'longitude': point.longitude,
              'map_address': address,
              'note': trimmedNote.isEmpty ? null : trimmedNote,
            })
            .select()
            .single();
        final item = _FieldAddressProduct.fromMap(
          Map<String, dynamic>.from(inserted),
          {product.id: product},
        );
        if (item.product != null) addedItems.add(item);
      }

      for (final item in currentItems) {
        if (productIdsToDelete.contains(item.productId)) continue;
        await _supabase
            .from('field_address_products')
            .update({'note': trimmedNote.isEmpty ? null : trimmedNote})
            .eq('id', item.id);
      }

      if (!mounted) return;
      setState(() {
        _fieldAddressProducts = [
          ..._fieldAddressProducts
              .where(
                (item) =>
                    !_isSameMapAddress(item, point, address) ||
                    !productIdsToDelete.contains(item.productId),
              )
              .map(
                (item) => _isSameMapAddress(item, point, address)
                    ? item.copyWith(note: trimmedNote)
                    : item,
              ),
          ...addedItems,
        ];
        _visibleLegendKeys = {
          ..._visibleLegendKeys,
          ...selectedProductIds.map((id) => 'product:$id'),
        };
        _fieldAddressProductCache = List<_FieldAddressProduct>.from(
          _fieldAddressProducts,
        );
      });
      unawaited(_saveLegendVisibility());
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  String _legendKeyForContact(Contact contact) {
    if (contact.status == 'scheduled_meeting') return 'scheduled_meetings';
    if (contact.status == 'postponed') return 'meeting_postponed';
    if (contact.status == 'meeting_done' && contact.meetingResult == 'missed') {
      return 'meeting_missed';
    }
    if (contact.status == 'meeting_done') return 'meeting_done';
    if (contact.status == 'signed_contract') return 'signed_contract';
    return 'contacts';
  }

  _FieldLegendItem _legendItemForContact(Contact contact) {
    final key = _legendKeyForContact(contact);
    return _baseLegendItems.firstWhere(
      (item) => item.key == key,
      orElse: () => _baseLegendItems.first,
    );
  }

  LatLng _productMarkerPoint(_FieldAddressProduct item) {
    final siblings = _fieldAddressProducts
        .where(
          (other) =>
              other.mapAddress == item.mapAddress ||
              ((other.latitude - item.latitude).abs() +
                      (other.longitude - item.longitude).abs()) <
                  0.00005,
        )
        .toList();
    if (siblings.length <= 1) return LatLng(item.latitude, item.longitude);
    final index = siblings.indexWhere((other) => other.id == item.id);
    final offset = (index - ((siblings.length - 1) / 2)) * 0.000035;
    return LatLng(item.latitude, item.longitude + offset);
  }

  Future<void> _showLegendDialog() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _FieldLegendDialog(
        items: [
          ..._baseLegendItems,
          ..._fieldProducts.map(
            (product) => _FieldLegendItem(
              key: product.legendKey,
              label: product.name,
              icon: product.icon,
              color: product.color,
            ),
          ),
        ],
        visibleKeys: _visibleLegendKeys,
        onToggle: (key) {
          setState(() {
            if (_isLegendVisible(key)) {
              _visibleLegendKeys.remove(key);
            } else {
              _visibleLegendKeys.add(key);
            }
          });
          unawaited(_saveLegendVisibility());
        },
      ),
    );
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
              leading: const Icon(DoorkaIcons.person_remove_outlined),
              title: const Text('Usuń kontakt'),
              enabled: contact != null,
              onTap: contact == null
                  ? null
                  : () => Navigator.of(context).pop('contact'),
            ),
            ListTile(
              leading: const Icon(DoorkaIcons.event_busy_outlined),
              title: const Text('Usuń spotkanie'),
              enabled: contact?.status == 'scheduled_meeting',
              onTap: contact?.status != 'scheduled_meeting'
                  ? null
                  : () => Navigator.of(context).pop('meeting'),
            ),
            ListTile(
              leading: const Icon(DoorkaIcons.note_alt_outlined),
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
        await _deleteContactPreservingStatistics(contact.id);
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
    _keepManualMapView();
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
    final localityGroups = _fieldLocalityGroups();
    final showAddressLevel = _showsAddressLevel;
    final selectedLocalityGroup = _selectedLocality == null
        ? null
        : localityGroups
              .where((group) => group.name == _selectedLocality)
              .firstOrNull;

    final map = Stack(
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
            onPositionChanged: (camera, hasGesture) {
              if (!mounted) return;
              if (hasGesture) _keepManualMapView();
              final nextZoom = camera.zoom;
              final shouldClearLocality =
                  hasGesture &&
                  nextZoom < _localityMarkerZoomThreshold &&
                  _selectedLocality != null;
              setState(() {
                _center = camera.center;
                _zoom = nextZoom;
                if (shouldClearLocality) {
                  _selectedLocality = null;
                  _selectedLocalityBoundary = null;
                  _isLoadingLocalityBoundary = false;
                }
              });
            },
            onTap: (_, point) => unawaited(_selectMapPoint(point)),
          ),
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                0.2126,
                0.7152,
                0.0722,
                0,
                0,
                0.2126,
                0.7152,
                0.0722,
                0,
                0,
                0.2126,
                0.7152,
                0.0722,
                0,
                0,
                0,
                0,
                0,
                1,
                0,
              ]),
              child: TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'io.doorka.app',
              ),
            ),
            if (_showLocalityInfo && _selectedLocalityBoundary != null)
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _selectedLocalityBoundary!,
                    color: context.appColors.danger.withValues(alpha: 0.08),
                    borderColor: context.appColors.danger,
                    borderStrokeWidth: 3,
                  ),
                ],
              ),
            if (_selectedPoint != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPoint!,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      DoorkaIcons.location_on,
                      color: Color(0xFFC23B22),
                      size: appIconSize,
                    ),
                  ),
                ],
              ),
            if (_showLocalityInfo &&
                (!showAddressLevel || _selectedLocality != null) &&
                localityGroups.isNotEmpty)
              MarkerLayer(
                markers: [
                  for (final group in localityGroups)
                    if (group.name != _selectedLocality)
                      Marker(
                        point: group.center,
                        width: 42,
                        height: 42,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => unawaited(_openLocality(group)),
                          child: const _FieldLocalityMapIcon(),
                        ),
                      ),
                ],
              ),
            if (_mapContacts.isNotEmpty)
              MarkerLayer(
                markers: [
                  for (final contact in _mapContacts)
                    if (contact.latitude != null &&
                        contact.longitude != null &&
                        _isLegendVisible(_legendKeyForContact(contact)) &&
                        (!_showLocalityInfo ||
                            _isPointInSelectedLocality(
                              contact.mapAddress?.trim().isNotEmpty == true
                                  ? contact.mapAddress!
                                  : contact.address,
                            )))
                      Marker(
                        point: LatLng(contact.latitude!, contact.longitude!),
                        width: 34,
                        height: 34,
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
                            });
                            unawaited(_showAddressActions());
                          },
                          child: _FieldMapMarkerIcon(
                            item: _legendItemForContact(contact),
                          ),
                        ),
                      ),
                ],
              ),
            if (showAddressLevel && _fieldAddressProducts.isNotEmpty)
              MarkerLayer(
                markers: [
                  for (final item in _fieldAddressProducts)
                    if (item.product != null &&
                        _isLegendVisible(item.product!.legendKey) &&
                        _isPointInSelectedLocality(item.mapAddress))
                      Marker(
                        point: _productMarkerPoint(item),
                        width: 28,
                        height: 28,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showAddressProductDetails(item),
                          child: _FieldProductMapIcon(product: item.product!),
                        ),
                      ),
                ],
              ),
            if (showAddressLevel && _localFieldImportProducts.isNotEmpty)
              MarkerLayer(
                markers: [
                  for (final item in _localFieldImportProducts)
                    if (_isPointInSelectedLocality(item.mapAddress))
                      Marker(
                        point: LatLng(item.latitude, item.longitude),
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showImportedProductDetails(item),
                          child: _FieldImportProductMapIcon(
                            item: item,
                            products: _fieldProducts,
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
                    width: 58,
                    height: 58,
                    child: _FieldAgentLocationMarker(
                      isWalking: _isAgentWalking,
                      heading: _trackedHeading,
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (_showLocalityInfo && selectedLocalityGroup != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 86,
            child: SafeArea(
              top: false,
              child: _FieldLocalityStatsPanel(
                group: selectedLocalityGroup,
                isLoadingBoundary: _isLoadingLocalityBoundary,
                hasBoundary: _selectedLocalityBoundary != null,
                onClose: _closeLocalityPanel,
              ),
            ),
          ),
        if (_addressSuggestions.isNotEmpty || _isLoadingSuggestions)
          Positioned(
            left: 12,
            right: 68,
            top: 0,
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
                  color: context.appColors.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(appRadius),
                  border: Border.all(color: context.appColors.borderStrong),
                ),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Wczytuję spotkania i kontakty na mapie...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _FieldMapButton(
                  tooltip: 'Zaplanuj trasę',
                  icon: DoorkaIcons.route,
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _Planner(_mapContacts,_trackedPosition))),
                ),
                const SizedBox(height: 8),
                _FieldMapButton(
                  tooltip: 'Moja lokalizacja',
                  icon: _isLocating
                      ? DoorkaIcons.hourglass_top_rounded
                      : DoorkaIcons.my_location_rounded,
                  onPressed: _isLocating ? null : _centerOnCurrentAgentLocation,
                ),
                const SizedBox(height: 8),
                _FieldMapButton(
                  tooltip: 'Legenda',
                  icon: DoorkaIcons.star_outline_rounded,
                  onPressed: () => unawaited(_showLegendDialog()),
                ),
                const SizedBox(height: 8),
                _FieldMapButton(
                  tooltip: 'Przybliż',
                  icon: DoorkaIcons.add,
                  onPressed: () => _zoomBy(1),
                ),
                const SizedBox(height: 8),
                _FieldMapButton(
                  tooltip: 'Oddal',
                  icon: DoorkaIcons.remove,
                  onPressed: () => _zoomBy(-1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    return Column(
      children: [
        SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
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
                      fillColor: context.appColors.surface.withValues(
                        alpha: 0.94,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                        borderSide: BorderSide(
                          color: context.appColors.borderStrong,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                        borderSide: BorderSide(
                          color: context.appColors.borderStrong,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                        borderSide: BorderSide(color: context.appColors.brand),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      prefixIcon: const Icon(DoorkaIcons.search, size: appIconSize),
                      suffixIcon: IconButton(
                        tooltip: isTypingSearch ? 'Zamknij' : 'Szukaj',
                        onPressed: _isSearching
                            ? null
                            : isTypingSearch
                            ? _clearSearchFocus
                            : _searchPlace,
                        icon: Icon(
                          _isSearching
                              ? DoorkaIcons.hourglass_top_rounded
                              : isTypingSearch
                              ? DoorkaIcons.close_rounded
                              : DoorkaIcons.arrow_forward_rounded,
                        ),
                      ),
                    ),
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: context.appColors.brand, width: 2),
              borderRadius: BorderRadius.circular(appRadius),
            ),
            child: const AccountPage(profileOnly: true),
          ),
        ),
        Expanded(child: map),
      ],
    );
  }
}

class FieldContactMapDot extends StatelessWidget {
  const FieldContactMapDot({super.key, required this.isMeeting});
  final bool isMeeting;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      key: const ValueKey('field-contact-map-dot'),
      width: 8,
      height: 8,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isMeeting
              ? context.appColors.brand
              : context.appColors.warning,
        ),
      ),
    ),
  );
}

class _FieldMapMarkerIcon extends StatelessWidget {
  const _FieldMapMarkerIcon({required this.item});

  final _FieldLegendItem item;

  @override
  Widget build(BuildContext context) {
    if (item.key == 'contacts' || item.key == 'scheduled_meetings') {
      return FieldContactMapDot(isMeeting: item.key == 'scheduled_meetings');
    }
    return RepaintBoundary(
      child: Center(
        child: CustomPaint(
          size: const Size(34, 34),
          painter: _FieldFloatingPersonPainter(item.color),
        ),
      ),
    );
  }
}

class _FieldFloatingPersonPainter extends CustomPainter {
  const _FieldFloatingPersonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 34, size.height / 34);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(17, 29.5), width: 14, height: 3),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.translate((34 - appIconSize) / 2, 1);
    final icon = DoorkaIcons.account_circle;
    final textPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: appIconSize,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, Offset.zero);
    textPainter.dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FieldFloatingPersonPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _FieldAgentLocationMarker extends StatefulWidget {
  const _FieldAgentLocationMarker({
    required this.isWalking,
    required this.heading,
  });

  final bool isWalking;
  final double heading;

  @override
  State<_FieldAgentLocationMarker> createState() =>
      _FieldAgentLocationMarkerState();
}

class _FieldAgentLocationMarkerState extends State<_FieldAgentLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    if (widget.isWalking) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _FieldAgentLocationMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isWalking && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isWalking && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: widget.heading * math.pi / 180),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (context, angle, child) {
        return Transform.rotate(angle: angle, child: child);
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = widget.isWalking ? _controller.value : 0.0;
          final step = math.sin(progress * math.pi * 2);
          final bounce = widget.isWalking ? -2.8 * step.abs() : 0.0;
          final lean = widget.isWalking ? step * 0.10 : 0.0;
          final shadowScale = widget.isWalking
              ? 1.0 - (step.abs() * 0.14)
              : 1.0;

          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                bottom: 6,
                child: Transform.scale(
                  scaleX: shadowScale,
                  child: Container(
                    width: 24,
                    height: 7,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, bounce),
                child: Transform.rotate(
                  angle: lean,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: -8,
                        child: Icon(
                          DoorkaIcons.navigation_rounded,
                          color: context.appColors.danger,
                          size: appIconSize,
                        ),
                      ),
                      Icon(
                        widget.isWalking
                            ? DoorkaIcons.directions_walk_rounded
                            : DoorkaIcons.accessibility_new_rounded,
                        color: context.appColors.brand,
                        size: appIconSize,
                        shadows: [
                          Shadow(
                            color: Colors.black38,
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                          Shadow(
                            color: context.appColors.surface,
                            blurRadius: 2,
                            offset: Offset(0, 0),
                          ),
                        ],
                      ),
                    ],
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

class _FieldLocalityMapIcon extends StatelessWidget {
  const _FieldLocalityMapIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: context.appColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: context.appColors.borderStrong, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)],
      ),
      child: Icon(
        DoorkaIcons.location_city_rounded,
        color: context.appColors.textPrimary,
        size: appIconSize,
      ),
    );
  }
}

class _FieldLocalityStatsPanel extends StatelessWidget {
  const _FieldLocalityStatsPanel({
    required this.group,
    required this.isLoadingBoundary,
    required this.hasBoundary,
    required this.onClose,
  });

  final _FieldLocalityGroup group;
  final bool isLoadingBoundary;
  final bool hasBoundary;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final stats = group.stats;
    final productSummary = stats.productCounts.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join(', ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.appColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(appRadius),
        border: Border.all(color: context.appColors.borderStrong),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12)],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  DoorkaIcons.location_city_rounded,
                  color: context.appColors.textPrimary,
                  size: appIconSize,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Zamknij',
                  onPressed: onClose,
                  icon: const Icon(DoorkaIcons.close_rounded, size: appIconSize),
                  color: context.appColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _FieldLocalityStatChip(
                  label: 'Produkty',
                  value: stats.products.toString(),
                  icon: DoorkaIcons.widgets_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Kontakty',
                  value: stats.contacts.toString(),
                  icon: DoorkaIcons.person_outline,
                ),
                _FieldLocalityStatChip(
                  label: 'Umówione',
                  value: stats.meetings.toString(),
                  icon: DoorkaIcons.event_available_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Nie sprzedane',
                  value: stats.notSold.toString(),
                  icon: DoorkaIcons.cancel_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Nieodbyte',
                  value: stats.missed.toString(),
                  icon: DoorkaIcons.event_busy_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Karteczki',
                  value: stats.leaflets.toString(),
                  icon: DoorkaIcons.sticky_note_2_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Ważne',
                  value: stats.important.toString(),
                  icon: DoorkaIcons.priority_high_rounded,
                ),
              ],
            ),
            if (productSummary.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                productSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (isLoadingBoundary || hasBoundary) ...[
              const SizedBox(height: 7),
              Text(
                hasBoundary
                    ? 'Obrys miejscowości pobrany z OSM.'
                    : 'Pobieram obrys miejscowości...',
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontSize: 10,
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

class _FieldLocalityStatChip extends StatelessWidget {
  const _FieldLocalityStatChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: context.appColors.surfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.appColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldProductMapIcon extends StatelessWidget {
  const _FieldProductMapIcon({required this.product});

  final _FieldProductDefinition product;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(product.icon, color: product.color, size: appIconSize),
    );
  }
}

class _FieldImportProductMapIcon extends StatelessWidget {
  const _FieldImportProductMapIcon({
    required this.item,
    required this.products,
  });

  final _FieldImportProductPoint item;
  final List<_FieldProductDefinition> products;

  @override
  Widget build(BuildContext context) {
    final productsById = {for (final product in products) product.id: product};
    final firstProduct =
        productsById[item.productIds.firstOrNull] ??
        _defaultFieldProducts.first;
    final hasMultipleProducts = item.productIds.length > 1;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: context.appColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: firstProduct.color, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: Icon(
            firstProduct.icon,
            color: firstProduct.color,
            size: appIconSize,
          ),
        ),
        if (hasMultipleProducts)
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 17,
              height: 17,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.appColors.workDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.appColors.surface,
                  width: 1.5,
                ),
              ),
              child: Text(
                item.productIds.length.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (item.isLeaflet)
          Positioned(
            left: -4,
            top: -4,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: context.appColors.warning,
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.appColors.surface,
                  width: 1.5,
                ),
              ),
              child: const Icon(
                DoorkaIcons.sticky_note_2_outlined,
                color: Colors.white,
                size: appIconSize,
              ),
            ),
          ),
      ],
    );
  }
}

class _FieldImportInfoChip extends StatelessWidget {
  const _FieldImportInfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: appIconSize),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

enum _FieldLocalityPointKind { contact, product, importedProduct }

class _FieldLocalityPoint {
  const _FieldLocalityPoint({
    required this.locality,
    required this.point,
    required this.kind,
    this.contact,
    this.product,
    this.importedProduct,
  });

  final String locality;
  final LatLng point;
  final _FieldLocalityPointKind kind;
  final Contact? contact;
  final _FieldAddressProduct? product;
  final _FieldImportProductPoint? importedProduct;
}

class _FieldLocalityGroup {
  const _FieldLocalityGroup(this.name, this.points);

  final String name;
  final List<_FieldLocalityPoint> points;

  LatLng get center {
    final latitude =
        points.map((item) => item.point.latitude).reduce((a, b) => a + b) /
        points.length;
    final longitude =
        points.map((item) => item.point.longitude).reduce((a, b) => a + b) /
        points.length;
    return LatLng(latitude, longitude);
  }

  _FieldLocalityStats get stats {
    final productCounts = <String, int>{};
    var products = 0;
    var contacts = 0;
    var meetings = 0;
    var notSold = 0;
    var missed = 0;
    var leaflets = 0;
    var important = 0;

    for (final point in points) {
      final contact = point.contact;
      if (contact != null) {
        contacts++;
        if (contact.status == 'scheduled_meeting') meetings++;
        if (contact.meetingResult == 'not_interested') notSold++;
        if (contact.meetingResult == 'missed') missed++;
        if (contact.isImportant) important++;
      }

      final product = point.product?.product;
      if (product != null) {
        products++;
        final label = product.name.isEmpty ? product.slug : product.name;
        productCounts[label] = (productCounts[label] ?? 0) + 1;
        if (product.slug == 'karteczka' || product.iconKey == 'leaflet') {
          leaflets++;
        }
        if (product.slug == 'wazne' || product.iconKey == 'important') {
          important++;
        }
      }

      final imported = point.importedProduct;
      if (imported != null) {
        products += imported.productIds.length;
        for (final productId in imported.productIds) {
          final label = _fieldProductLabel(productId);
          productCounts[label] = (productCounts[label] ?? 0) + 1;
        }
        if (imported.isLeaflet) leaflets++;
      }
    }

    return _FieldLocalityStats(
      products: products,
      contacts: contacts,
      meetings: meetings,
      notSold: notSold,
      missed: missed,
      leaflets: leaflets,
      important: important,
      productCounts: productCounts,
    );
  }
}

class _FieldLocalityStats {
  const _FieldLocalityStats({
    required this.products,
    required this.contacts,
    required this.meetings,
    required this.notSold,
    required this.missed,
    required this.leaflets,
    required this.important,
    required this.productCounts,
  });

  final int products;
  final int contacts;
  final int meetings;
  final int notSold;
  final int missed;
  final int leaflets;
  final int important;
  final Map<String, int> productCounts;
}

class _FieldProductDefinition {
  const _FieldProductDefinition({
    required this.id,
    required this.slug,
    required this.name,
    required this.iconKey,
    required this.color,
  });

  final String id;
  final String slug;
  final String name;
  final String iconKey;
  final Color color;

  String get legendKey => 'product:$id';
  IconData get icon => _fieldProductIcon(iconKey);

  factory _FieldProductDefinition.fromMap(Map<String, dynamic> data) {
    return _FieldProductDefinition(
      id: data['id']?.toString() ?? '',
      slug: data['slug']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      iconKey: data['icon_key']?.toString() ?? 'product',
      color: _fieldColorFromHex(data['color_hex']?.toString()),
    );
  }
}

class _FieldImportProductPoint {
  const _FieldImportProductPoint({
    required this.id,
    required this.mapAddress,
    required this.latitude,
    required this.longitude,
    required this.productIds,
    required this.visitState,
    required this.note,
    required this.addedAt,
  });

  final String id;
  final String mapAddress;
  final double latitude;
  final double longitude;
  final List<String> productIds;
  final String visitState;
  final String note;
  final DateTime addedAt;

  bool get isLeaflet => visitState == 'karteczka';

  _FieldImportProductPoint copyWith({String? visitState, String? note}) {
    return _FieldImportProductPoint(
      id: id,
      mapAddress: mapAddress,
      latitude: latitude,
      longitude: longitude,
      productIds: productIds,
      visitState: visitState ?? this.visitState,
      note: note ?? this.note,
      addedAt: addedAt,
    );
  }
}

class _FieldAddressProduct {
  const _FieldAddressProduct({
    required this.id,
    required this.productId,
    required this.latitude,
    required this.longitude,
    required this.mapAddress,
    required this.note,
    required this.createdAt,
    required this.product,
  });

  final String id;
  final String productId;
  final double latitude;
  final double longitude;
  final String mapAddress;
  final String note;
  final DateTime? createdAt;
  final _FieldProductDefinition? product;

  _FieldAddressProduct copyWith({String? note}) {
    return _FieldAddressProduct(
      id: id,
      productId: productId,
      latitude: latitude,
      longitude: longitude,
      mapAddress: mapAddress,
      note: note ?? this.note,
      createdAt: createdAt,
      product: product,
    );
  }

  factory _FieldAddressProduct.fromMap(
    Map<String, dynamic> data,
    Map<String, _FieldProductDefinition> products,
  ) {
    final productId = data['product_id']?.toString() ?? '';
    return _FieldAddressProduct(
      id: data['id']?.toString() ?? '',
      productId: productId,
      latitude: _fieldDoubleFromMapValue(data['latitude']) ?? 0,
      longitude: _fieldDoubleFromMapValue(data['longitude']) ?? 0,
      mapAddress: data['map_address']?.toString() ?? '',
      note: data['note']?.toString() ?? '',
      createdAt: DateTime.tryParse(data['created_at']?.toString() ?? ''),
      product: products[productId],
    );
  }
}

double? _fieldDoubleFromMapValue(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

String _fieldLocalityFromAddress(String address) {
  var value = address.trim();
  if (value.isEmpty) return '';
  value = value.replaceAll(RegExp(r'\s+'), ' ');
  final commaParts = value
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (commaParts.length >= 2) {
    final first = commaParts.first;
    final second = commaParts[1];
    if (RegExp(r'^\d+[a-zA-Z]?(?:/\d+)?$').hasMatch(first)) {
      return _fieldStripPostalCode(second);
    }
    return _fieldStripHouseNumber(_fieldStripPostalCode(first));
  }
  return _fieldStripHouseNumber(_fieldStripPostalCode(value));
}

String _fieldPostalCodeFromAddress(String address) {
  return RegExp(r'\b\d{2}-\d{3}\b').firstMatch(address)?.group(0) ?? '';
}

String _fieldStripPostalCode(String value) {
  return value
      .replaceAll(RegExp(r'\b\d{2}-\d{3}\b'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _fieldStripHouseNumber(String value) {
  return value.replaceFirst(RegExp(r'\s+\d+[a-zA-Z]?(?:/\d+)?$'), '').trim();
}

Color _fieldColorFromHex(String? value) {
  if (value == null || value.trim().isEmpty) return appTextSecondary;
  final normalized = value.replaceAll('#', '').trim();
  final hex = normalized.length == 6 ? 'FF$normalized' : normalized;
  return Color(int.tryParse(hex, radix: 16) ?? appTextSecondary.toARGB32());
}

String _fieldProductLabel(String id) {
  return switch (id) {
    'fotowoltaika' => 'Fotowoltaika',
    'magazyn_energii' => 'Magazyn energii',
    'pompa_ciepla' => 'Pompa ciepła',
    'karteczka' => 'Karteczka',
    'zadowolony' => 'Zadowolony',
    'wazne' => 'Ważne',
    _ => id,
  };
}

IconData _fieldProductIcon(String key) {
  switch (key) {
    case 'solar':
      return DoorkaIcons.product_photovoltaics;
    case 'battery':
      return DoorkaIcons.product_energy_storage;
    case 'heat_pump':
      return DoorkaIcons.product_heat_pump;
    case 'roof':
      return DoorkaIcons.product_eternity;
    case 'solar_plus':
      return DoorkaIcons.product_upsell;
    case 'powerline':
      return DoorkaIcons.product_transmission_easement;
    case 'cracked_mountain':
      return DoorkaIcons.product_mining_damage;
    case 'health_document':
      return DoorkaIcons.product_health_benefits;
    case 'leaflet':
      return DoorkaIcons.sticky_note_2_outlined;
    case 'happy':
      return DoorkaIcons.sentiment_satisfied_alt_rounded;
    case 'important':
      return DoorkaIcons.priority_high_rounded;
    default:
      return DoorkaIcons.category;
  }
}

class _FieldLegendItem {
  const _FieldLegendItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final IconData icon;
  final Color color;
}

const _baseLegendItems = [
  _FieldLegendItem(
    key: 'contacts',
    label: 'Kontakty',
    icon: DoorkaIcons.person,
    color: appWarning,
  ),
  _FieldLegendItem(
    key: 'scheduled_meetings',
    label: 'Umówione spotkania',
    icon: DoorkaIcons.event_available,
    color: appBrand,
  ),
  _FieldLegendItem(
    key: 'meeting_done',
    label: 'Spotkania odbyte',
    icon: DoorkaIcons.task_alt,
    color: appBrand,
  ),
  _FieldLegendItem(
    key: 'meeting_unsold',
    label: 'Spotkania niesprzedane',
    icon: DoorkaIcons.sell,
    color: Color(0xFFE3B341),
  ),
  _FieldLegendItem(
    key: 'meeting_missed',
    label: 'Spotkania nieodbyte',
    icon: DoorkaIcons.event_busy,
    color: appDanger,
  ),
  _FieldLegendItem(
    key: 'meeting_postponed',
    label: 'Spotkania przełożone',
    icon: DoorkaIcons.swap_horiz_rounded,
    color: Color(0xFF2374AB),
  ),
  _FieldLegendItem(
    key: 'signed_contract',
    label: 'Spisane umowy',
    icon: DoorkaIcons.workspace_premium,
    color: Color(0xFFE1BD36),
  ),
  _FieldLegendItem(
    key: 'scheduled_contact',
    label: 'Zaplanowany kontakt',
    icon: DoorkaIcons.event_note,
    color: appDanger,
  ),
];

const _defaultFieldProducts = [
  _FieldProductDefinition(
    id: 'fotowoltaika',
    slug: 'fotowoltaika',
    name: 'Fotowoltaika',
    iconKey: 'solar',
    color: Color(0xFF1BAE9F),
  ),
  _FieldProductDefinition(
    id: 'magazyn_energii',
    slug: 'magazyn_energii',
    name: 'Magazyn energii',
    iconKey: 'battery',
    color: Color(0xFF2F9E44),
  ),
  _FieldProductDefinition(
    id: 'pompa_ciepla',
    slug: 'pompa_ciepla',
    name: 'Pompa ciepła',
    iconKey: 'heat_pump',
    color: Color(0xFFF0C44A),
  ),
  _FieldProductDefinition(
    id: 'eternit',
    slug: 'eternit',
    name: 'Eternit',
    iconKey: 'roof',
    color: Color(0xFF3A3A3A),
  ),
  _FieldProductDefinition(
    id: 'upsell',
    slug: 'upsell',
    name: 'UPSELL',
    iconKey: 'solar_plus',
    color: Color(0xFF1BAE9F),
  ),
  _FieldProductDefinition(
    id: 'sluzebnosc_przesylowa',
    slug: 'sluzebnosc_przesylowa',
    name: 'Służebność przesyłowa',
    iconKey: 'powerline',
    color: Color(0xFF6D6A75),
  ),
  _FieldProductDefinition(
    id: 'szkody_gornicze',
    slug: 'szkody_gornicze',
    name: 'Szkody górnicze',
    iconKey: 'cracked_mountain',
    color: Color(0xFF3A3A3A),
  ),
  _FieldProductDefinition(
    id: 'swiadczenia_zdrowotne',
    slug: 'swiadczenia_zdrowotne',
    name: 'Świadczenia zdrowotne',
    iconKey: 'health_document',
    color: Color(0xFF2F8F83),
  ),
  _FieldProductDefinition(
    id: 'karteczka',
    slug: 'karteczka',
    name: 'Karteczka',
    iconKey: 'leaflet',
    color: appWarning,
  ),
  _FieldProductDefinition(
    id: 'zadowolony',
    slug: 'zadowolony',
    name: 'Zadowolony',
    iconKey: 'happy',
    color: Color(0xFF2F9E44),
  ),
  _FieldProductDefinition(
    id: 'wazne',
    slug: 'wazne',
    name: 'Ważne',
    iconKey: 'important',
    color: appDanger,
  ),
];

class _FieldLegendDialog extends StatelessWidget {
  const _FieldLegendDialog({
    required this.items,
    required this.visibleKeys,
    required this.onToggle,
  });

  final List<_FieldLegendItem> items;
  final Set<String> visibleKeys;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              title: const Text(
                'Legenda',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: IconButton(
                tooltip: 'Zamknij',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(DoorkaIcons.close),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final active =
                      visibleKeys.isEmpty || visibleKeys.contains(item.key);
                  return _FieldLegendRow(
                    item: item,
                    active: active,
                    onTap: () => onToggle(item.key),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLegendRow extends StatelessWidget {
  const _FieldLegendRow({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _FieldLegendItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(appRadius),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: active ? 1 : 0.34,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.appColors.surface,
                borderRadius: BorderRadius.circular(appRadius),
                border: Border.all(color: context.appColors.borderStrong),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    if (item.key == 'contacts' ||
                        item.key == 'scheduled_meetings')
                      SizedBox(
                        width: appIconSize,
                        height: appIconSize,
                        child: FieldContactMapDot(
                          isMeeting: item.key == 'scheduled_meetings',
                        ),
                      )
                    else
                      Icon(item.icon, color: item.color, size: appIconSize),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: context.appColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!active)
            Positioned.fill(
              child: Center(
                child: Container(height: 3, color: context.appColors.danger),
              ),
            ),
        ],
      ),
    );
  }
}

class _FieldMapIconPickerDialog extends StatefulWidget {
  const _FieldMapIconPickerDialog({
    required this.address,
    required this.addedAt,
    required this.initialNote,
    required this.baseItems,
    required this.products,
    required this.activeProductIds,
    required this.onAddContact,
    required this.onScheduleMeeting,
    required this.onConfirmProducts,
  });

  final String address;
  final DateTime addedAt;
  final String initialNote;
  final List<_FieldLegendItem> baseItems;
  final List<_FieldProductDefinition> products;
  final Set<String> activeProductIds;
  final VoidCallback onAddContact;
  final VoidCallback onScheduleMeeting;
  final ValueChanged<_FieldIconPickerResult> onConfirmProducts;

  @override
  State<_FieldMapIconPickerDialog> createState() =>
      _FieldMapIconPickerDialogState();
}

class _FieldMapIconPickerDialogState extends State<_FieldMapIconPickerDialog> {
  late Set<String> _selectedProductIds;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _selectedProductIds = widget.activeProductIds.toSet();
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _hasChanged =>
      _selectedProductIds.length != widget.activeProductIds.length ||
      _selectedProductIds.any((id) => !widget.activeProductIds.contains(id)) ||
      _noteController.text.trim() != widget.initialNote.trim();

  void _toggleProduct(_FieldProductDefinition product) {
    setState(() {
      _selectedProductIds = _selectedProductIds.contains(product.id)
          ? (_selectedProductIds..remove(product.id))
          : (_selectedProductIds..add(product.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final actionItems = widget.baseItems
        .where(
          (item) => item.key == 'contacts' || item.key == 'scheduled_meetings',
        )
        .toList();
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;

    return AlertDialog(
      title: const Text('Wybierz ikonę'),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          maxWidth: double.maxFinite,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: keyboardBottom > 0 ? 18 : 0),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(),
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Dodano: ${_shortDate(widget.addedAt)} ${_timeOnly(TimeOfDay.fromDateTime(widget.addedAt))}',
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final item in actionItems)
                      _FieldPickerIconButton(
                        icon: item.icon,
                        color: item.color,
                        label: item.key == 'contacts'
                            ? 'Dodaj kontakt'
                            : 'Umów spotkanie',
                        selected: false,
                        onTap: item.key == 'contacts'
                            ? widget.onAddContact
                            : widget.onScheduleMeeting,
                      ),
                    for (final product in widget.products)
                      _FieldPickerIconButton(
                        icon: product.icon,
                        color: product.color,
                        label: product.name,
                        selected: _selectedProductIds.contains(product.id),
                        onTap: () => _toggleProduct(product),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _noteController,
                  maxLines: 2,
                  maxLength: 120,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Krótka notatka',
                    hintText: 'Opcjonalnie',
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zamknij'),
        ),
        if (_hasChanged)
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onConfirmProducts(
                _FieldIconPickerResult(
                  selectedProductIds: _selectedProductIds,
                  note: _noteController.text.trim(),
                ),
              );
            },
            child: const Text('Zatwierdź'),
          ),
      ],
    );
  }
}

class _FieldIconPickerResult {
  const _FieldIconPickerResult({
    required this.selectedProductIds,
    required this.note,
  });

  final Set<String> selectedProductIds;
  final String note;
}

class _FieldPickerIconButton extends StatelessWidget {
  const _FieldPickerIconButton({
    required this.icon,
    required this.color,
    this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String? label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = label;
    return InkResponse(
      onTap: onTap,
      radius: text == null ? 28 : 34,
      child: SizedBox(
        width: text == null ? 44 : 76,
        height: text == null ? 44 : 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 44,
              height: 38,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: color, size: appIconSize),
                  if (selected)
                    Positioned(
                      right: 1,
                      bottom: 1,
                      child: Icon(
                        DoorkaIcons.check_circle,
                        color: context.appColors.brand,
                        size: appIconSize,
                      ),
                    ),
                ],
              ),
            ),
            if (text != null) ...[
              const SizedBox(height: 4),
              Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
            ],
          ],
        ),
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
        color: context.appColors.surface.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(appRadius),
        border: Border.all(color: context.appColors.borderStrong),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 250),
        child: isLoading && suggestions.isEmpty
            ? Padding(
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
                        color: context.appColors.textSecondary,
                        fontWeight: FontWeight.w700,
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
                    Divider(height: 1, color: context.appColors.border),
                itemBuilder: (context, index) {
                  final suggestion = suggestions[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(DoorkaIcons.place_outlined),
                    title: Text(
                      suggestion.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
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
      color: context.appColors.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(appRadius),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        color: context.appColors.textPrimary,
        icon: Icon(icon),
      ),
    );
  }
}
