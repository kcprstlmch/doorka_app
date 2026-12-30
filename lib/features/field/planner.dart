part of '../../main.dart';

class _Planner extends StatefulWidget {
  const _Planner(this.contacts, this.position);
  final List<Contact> contacts;
  final Position? position;
  @override
  State<_Planner> createState() => _PlannerState();
}

class _PlannerState extends State<_Planner> {
  late final available = widget.contacts.where(hasRouteCoordinates).toList();
  late List<Contact> stops = routeMeetingsForDay(available, DateTime.now());
  DrivingRoute? route;
  bool busy = false, gps = false;
  String message = '';
  LatLng pin(Contact c) => LatLng(c.latitude!, c.longitude!);
  List<LatLng> get locations => [
    if (gps) LatLng(widget.position!.latitude, widget.position!.longitude),
    ...stops.map(pin),
  ];
  void edit(VoidCallback change) => setState(() {
    change();
    route = null;
    message = '';
  });
  Future<void> calculate(bool optimize) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      final points = locations;
      final response = await _supabase.functions.invoke(
        'plan-route',
        body: {
          'points': [
            for (final p in points) [p.longitude, p.latitude],
          ],
          'optimize': optimize,
        },
      );
      final result = parseRoute(response.data as Map, points.length);
      if (!mounted) return;
      setState(() {
        final offset = gps ? 1 : 0;
        stops = [for (final i in result.order.skip(offset)) stops[i - offset]];
        route = result;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => message =
              'Nie udało się obliczyć trasy. Możesz nadal nawigować do pojedynczych punktów.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = locations;
    return Scaffold(
      appBar: AppBar(title: const Text('Zaplanuj trasę')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (points.isNotEmpty)
              SizedBox(
                height: 230,
                child: FlutterMap(
                  key: ValueKey((route, points.join(';'))),
                  options: MapOptions(
                    initialCenter: points.first,
                    initialZoom: 14,
                    initialCameraFit: points.length < 2
                        ? null
                        : CameraFit.coordinates(
                            coordinates: route?.points ?? points,
                            padding: const EdgeInsets.all(28),
                            maxZoom: 15,
                          ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'io.doorka.app',
                    ),
                    if (route != null)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: route!.points,
                            color: Colors.teal,
                            strokeWidth: 5,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        for (final (i, p) in points.indexed)
                          Marker(
                            point: p,
                            child: CircleAvatar(
                              child: Text(
                                gps && i == 0 ? 'S' : '${i + (gps ? 0 : 1)}',
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Align(
                      alignment: Alignment.bottomRight,
                      child: ColoredBox(
                        color: Colors.white,
                        child: Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(color: Colors.black, fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.position != null)
              SwitchListTile(
                title: const Text('Start z mojej lokalizacji'),
                value: gps,
                onChanged: busy ? null : (v) => edit(() => gps = v),
              ),
            const Text(
              'Wybierz kontakty z pinezką. Domyślnie widzisz dzisiejsze spotkania.',
            ),
            DropdownButton<Contact>(
              isExpanded: true,
              hint: const Text('Dodaj przystanek'),
              items: [
                for (final c in available)
                  if (!stops.contains(c))
                    DropdownMenuItem(
                      value: c,
                      child: Text(
                        c.contactName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
              ],
              onChanged: busy
                  ? null
                  : (c) {
                      if (c != null) edit(() => stops.add(c));
                    },
            ),
            for (final (i, c) in stops.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${i + 1}. ${c.contactName}'),
                subtitle: Text(c.address),
                onTap: () => _openMap(context, '${c.latitude},${c.longitude}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Przesuń wyżej',
                      icon: const Icon(DoorkaIcons.arrow_upward),
                      onPressed: busy || i == 0
                          ? null
                          : () => edit(
                              () => stops.insert(i - 1, stops.removeAt(i)),
                            ),
                    ),
                    IconButton(
                      tooltip: 'Usuń przystanek',
                      icon: const Icon(DoorkaIcons.close),
                      onPressed: busy
                          ? null
                          : () => edit(() => stops.removeAt(i)),
                    ),
                  ],
                ),
              ),
            const Text(
              'Dotknij kontaktu, aby nawigować. Obliczenie wysyła współrzędne do Simple Routing. Optymalizacja zachowuje start i pomija godziny spotkań.',
            ),
            if (points.length > 25)
              const Text('Maksymalnie 25 punktów ze startem.'),
            if (points.length >= 2 && points.length <= 25) ...[
              FilledButton(
                onPressed: busy ? null : () => calculate(false),
                child: Text(busy ? 'Obliczanie…' : 'Oblicz trasę'),
              ),
              if (points.length > 2)
                OutlinedButton(
                  onPressed: busy ? null : () => calculate(true),
                  child: const Text('Optymalizuj kolejność'),
                ),
            ],
            if (message.isNotEmpty) Text(message),
            if (route != null)
              Text(
                '${(route!.distanceMeters / 1000).toStringAsFixed(1)} km · ${(route!.durationSeconds / 60).ceil()} min bez korków',
                style: Theme.of(context).textTheme.titleLarge,
              ),
          ],
        ),
      ),
    );
  }
}
