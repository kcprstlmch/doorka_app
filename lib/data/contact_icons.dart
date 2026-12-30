part of '../main.dart';

class ContactIconOption {
  const ContactIconOption(this.id, this.name, this.icon);
  final String id;
  final String name;
  final IconData icon;
}

const contactIconOptions = <ContactIconOption>[
  ContactIconOption('gavel', 'Młotek', DoorkaIcons.gavel_outlined),
  ContactIconOption('favorite_border', 'Serce', DoorkaIcons.favorite_border_outlined),
  ContactIconOption('request_quote', 'Wycena', DoorkaIcons.request_quote_outlined),
  ContactIconOption('visibility', 'Oko', DoorkaIcons.visibility_outlined),
  ContactIconOption('task_alt', 'Zatwierdzenie', DoorkaIcons.task_alt_outlined),
  ContactIconOption('home', 'Dom', DoorkaIcons.home_outlined),
  ContactIconOption('phone', 'Telefon', DoorkaIcons.phone_outlined),
  ContactIconOption(
    'solar_power',
    'Panele słoneczne',
    DoorkaIcons.solar_power_outlined,
  ),
  ContactIconOption('build', 'Klucz warsztatowy', DoorkaIcons.build_outlined),
  ContactIconOption('handyman', 'Narzędzia', DoorkaIcons.handyman_outlined),
  ContactIconOption('plumbing', 'Hydraulika', DoorkaIcons.plumbing_outlined),
  ContactIconOption(
    'electrical_services',
    'Elektryka',
    DoorkaIcons.electrical_services_outlined,
  ),
  ContactIconOption('bolt', 'Błyskawica', DoorkaIcons.bolt_outlined),
  ContactIconOption('lightbulb', 'Żarówka', DoorkaIcons.lightbulb_outlined),
  ContactIconOption('battery_full', 'Bateria', DoorkaIcons.battery_full_outlined),
  ContactIconOption('power', 'Wtyczka', DoorkaIcons.power_outlined),
  ContactIconOption('water_drop', 'Kropla', DoorkaIcons.water_drop_outlined),
  ContactIconOption('thermostat', 'Termometr', DoorkaIcons.thermostat_outlined),
  ContactIconOption('heat_pump', 'Pompa ciepła', DoorkaIcons.heat_pump_outlined),
  ContactIconOption('roofing', 'Dach', DoorkaIcons.roofing_outlined),
  ContactIconOption('house', 'Budynek', DoorkaIcons.house_outlined),
  ContactIconOption('apartment', 'Blok', DoorkaIcons.apartment_outlined),
  ContactIconOption('business', 'Biuro', DoorkaIcons.business_outlined),
  ContactIconOption('warehouse', 'Magazyn', DoorkaIcons.warehouse_outlined),
  ContactIconOption('garage', 'Garaż', DoorkaIcons.garage_outlined),
  ContactIconOption('cottage', 'Domek', DoorkaIcons.cottage_outlined),
  ContactIconOption('fence', 'Ogrodzenie', DoorkaIcons.fence_outlined),
  ContactIconOption('grass', 'Trawa', DoorkaIcons.grass_outlined),
  ContactIconOption('yard', 'Ogród', DoorkaIcons.yard_outlined),
  ContactIconOption('park', 'Drzewo', DoorkaIcons.park_outlined),
  ContactIconOption('forest', 'Las', DoorkaIcons.forest_outlined),
  ContactIconOption('pets', 'Łapka', DoorkaIcons.pets_outlined),
  ContactIconOption('agriculture', 'Traktor', DoorkaIcons.agriculture_outlined),
  ContactIconOption('local_florist', 'Kwiat', DoorkaIcons.local_florist_outlined),
  ContactIconOption('eco', 'Liść', DoorkaIcons.eco_outlined),
  ContactIconOption('recycling', 'Recykling', DoorkaIcons.recycling_outlined),
  ContactIconOption('wb_sunny', 'Słońce', DoorkaIcons.wb_sunny_outlined),
  ContactIconOption('cloud', 'Chmura', DoorkaIcons.cloud_outlined),
  ContactIconOption('thunderstorm', 'Burza', DoorkaIcons.thunderstorm_outlined),
  ContactIconOption('umbrella', 'Parasol', DoorkaIcons.umbrella_outlined),
  ContactIconOption('ac_unit', 'Śnieżynka', DoorkaIcons.ac_unit_outlined),
  ContactIconOption('fireplace', 'Kominek', DoorkaIcons.fireplace_outlined),
  ContactIconOption('star', 'Gwiazdka', DoorkaIcons.star_outlined),
  ContactIconOption('flag', 'Flaga', DoorkaIcons.flag_outlined),
  ContactIconOption('bookmark', 'Zakładka', DoorkaIcons.bookmark_outlined),
  ContactIconOption('verified', 'Odznaka', DoorkaIcons.verified_outlined),
  ContactIconOption(
    'priority_high',
    'Wykrzyknik',
    DoorkaIcons.priority_high_outlined,
  ),
  ContactIconOption('warning', 'Ostrzeżenie', DoorkaIcons.warning_outlined),
  ContactIconOption('info', 'Informacja', DoorkaIcons.info_outlined),
  ContactIconOption('help_outline', 'Pytajnik', DoorkaIcons.help_outline_outlined),
  ContactIconOption('check_circle', 'Ptaszek', DoorkaIcons.check_circle_outlined),
  ContactIconOption('cancel', 'Krzyżyk', DoorkaIcons.cancel_outlined),
  ContactIconOption('block', 'Zakaz', DoorkaIcons.block_outlined),
  ContactIconOption('lock', 'Kłódka', DoorkaIcons.lock_outlined),
  ContactIconOption('key', 'Klucz', DoorkaIcons.key_outlined),
  ContactIconOption('shield', 'Tarcza', DoorkaIcons.shield_outlined),
  ContactIconOption('security', 'Ochrona', DoorkaIcons.security_outlined),
  ContactIconOption('person', 'Osoba', DoorkaIcons.person_outlined),
  ContactIconOption('people', 'Osoby', DoorkaIcons.people_outlined),
  ContactIconOption('groups', 'Grupa', DoorkaIcons.groups_outlined),
  ContactIconOption('handshake', 'Uścisk dłoni', DoorkaIcons.handshake_outlined),
  ContactIconOption(
    'support_agent',
    'Konsultant',
    DoorkaIcons.support_agent_outlined,
  ),
  ContactIconOption('engineering', 'Inżynier', DoorkaIcons.engineering_outlined),
  ContactIconOption('work', 'Teczka', DoorkaIcons.work_outlined),
  ContactIconOption('badge', 'Identyfikator', DoorkaIcons.badge_outlined),
  ContactIconOption('school', 'Nauka', DoorkaIcons.school_outlined),
  ContactIconOption('account_balance', 'Bank', DoorkaIcons.account_balance_outlined),
  ContactIconOption('store', 'Sklep', DoorkaIcons.store_outlined),
  ContactIconOption('shopping_cart', 'Koszyk', DoorkaIcons.shopping_cart_outlined),
  ContactIconOption('sell', 'Metka', DoorkaIcons.sell_outlined),
  ContactIconOption('payments', 'Pieniądze', DoorkaIcons.payments_outlined),
  ContactIconOption('savings', 'Skarbonka', DoorkaIcons.savings_outlined),
  ContactIconOption(
    'credit_card',
    'Karta płatnicza',
    DoorkaIcons.credit_card_outlined,
  ),
  ContactIconOption('receipt_long', 'Rachunek', DoorkaIcons.receipt_long_outlined),
  ContactIconOption('trending_up', 'Wzrost', DoorkaIcons.trending_up_outlined),
  ContactIconOption('assessment', 'Wykres', DoorkaIcons.assessment_outlined),
  ContactIconOption('pie_chart', 'Diagram', DoorkaIcons.pie_chart),
  ContactIconOption(
    'calendar_month',
    'Kalendarz',
    DoorkaIcons.calendar_month_outlined,
  ),
  ContactIconOption('event', 'Wydarzenie', DoorkaIcons.event_outlined),
  ContactIconOption('schedule', 'Zegar', DoorkaIcons.schedule_outlined),
  ContactIconOption('alarm', 'Budzik', DoorkaIcons.alarm_outlined),
  ContactIconOption('timer', 'Stoper', DoorkaIcons.timer_outlined),
  ContactIconOption('history', 'Historia', DoorkaIcons.history_outlined),
  ContactIconOption('update', 'Aktualizacja', DoorkaIcons.update_outlined),
  ContactIconOption('notifications', 'Dzwonek', DoorkaIcons.notifications_outlined),
  ContactIconOption('mail', 'Koperta', DoorkaIcons.mail_outlined),
  ContactIconOption('chat', 'Rozmowa', DoorkaIcons.chat_outlined),
  ContactIconOption('sms', 'Wiadomość', DoorkaIcons.sms_outlined),
  ContactIconOption('call', 'Słuchawka', DoorkaIcons.call_outlined),
  ContactIconOption(
    'phone_callback',
    'Oddzwonienie',
    DoorkaIcons.phone_callback_outlined,
  ),
  ContactIconOption('contact_phone', 'Wizytówka', DoorkaIcons.contact_phone_outlined),
  ContactIconOption('location_on', 'Pinezka', DoorkaIcons.location_on_outlined),
  ContactIconOption('map', 'Mapa', DoorkaIcons.map_outlined),
  ContactIconOption('navigation', 'Nawigacja', DoorkaIcons.navigation_outlined),
  ContactIconOption(
    'directions_car',
    'Samochód',
    DoorkaIcons.directions_car_outlined,
  ),
  ContactIconOption('local_shipping', 'Dostawa', DoorkaIcons.local_shipping_outlined),
  ContactIconOption('flight', 'Samolot', DoorkaIcons.flight_outlined),
  ContactIconOption('train', 'Pociąg', DoorkaIcons.train_outlined),
  ContactIconOption('directions_bike', 'Rower', DoorkaIcons.directions_bike_outlined),
  ContactIconOption('public', 'Globus', DoorkaIcons.public_outlined),
];

const contactIconColors = <Color>[
  Color(0xFFB64B3C),
  Color(0xFFE87925),
  Color(0xFFB7791F),
  Color(0xFF74952D),
  Color(0xFF2F5D50),
  Color(0xFF0F766E),
  Color(0xFF16869A),
  Color(0xFF2374AB),
  Color(0xFF4F5EC4),
  Color(0xFF8252B8),
  Color(0xFFB34884),
  Color(0xFF667085),
];

List<Color> contactIconShades(Color base) => [
  Color.lerp(base, Colors.black, 0.30)!,
  Color.lerp(base, Colors.black, 0.15)!,
  base,
  Color.lerp(base, Colors.white, 0.15)!,
  Color.lerp(base, Colors.white, 0.30)!,
].map((color) => Color(color.toARGB32())).toList();

class ContactAppearance {
  const ContactAppearance(this.iconId, this.color, {this.source = 'manual'});
  final String iconId;
  final Color color;
  final String source;

  ContactIconOption get option => contactIconOptions.firstWhere(
    (option) => option.id == iconId,
    orElse: () => contactIconOptions.first,
  );

  Map<String, dynamic> toJson() => {
    'icon': option.id,
    'color': color.toARGB32(),
    'source': source,
  };

  static ContactAppearance? fromJson(dynamic value) {
    if (value is! Map) return null;
    final id = value['icon'];
    final rawColor = value['color'];
    if (!contactIconOptions.any((option) => option.id == id) ||
        rawColor is! int ||
        rawColor.toInt() < 0xFF000000 ||
        rawColor.toInt() > 0xFFFFFFFF) {
      return null;
    }
    return ContactAppearance(
      id as String,
      Color(rawColor.toInt()),
      source: value['source']?.toString() ?? 'manual',
    );
  }

  static ContactAppearance random() {
    final random = math.Random.secure();
    return ContactAppearance(
      contactIconOptions[random.nextInt(contactIconOptions.length)].id,
      contactIconColors[random.nextInt(contactIconColors.length)],
      source: 'random',
    );
  }

  static ContactAppearance forContact(Contact contact) {
    final appearance = _storedForContact(contact);
    final values = _contactTypeStatusesFor(contact).map((type) => type.value);
    final category = _contactProductCategories
        .where(
          (category) => values.any(
            (value) =>
                category.value == value ||
                category.products.any((product) => product.value == value),
          ),
        )
        .firstOrNull;
    return ContactAppearance(
      appearance.iconId,
      category?.color ?? const Color(0xFF6F695C),
      source: appearance.source,
    );
  }

  static ContactAppearance _storedForContact(Contact contact) {
    final saved = fromJson(contact.customData['contact_icon']);
    if (saved != null) return saved;
    // Only converts old records; agents no longer select personality labels.
    final legacy = switch (contact.agentIntuition) {
      'label_decision_maker' || 'decision_maker' => const ContactAppearance(
        'gavel',
        Color(0xFF2F5D50),
        source: 'legacy',
      ),
      'label_relationship' ||
      'relationship' ||
      'likely_will_sell' => const ContactAppearance(
        'favorite_border',
        Color(0xFF2374AB),
        source: 'legacy',
      ),
      'label_offer_hunter' || 'offer_hunter' => const ContactAppearance(
        'request_quote',
        Color(0xFFB7791F),
        source: 'legacy',
      ),
      'label_suspicious' || 'suspicious' => const ContactAppearance(
        'visibility',
        Color(0xFFB64B3C),
        source: 'legacy',
      ),
      'label_specific' || 'specific' || 'will_sell' => const ContactAppearance(
        'task_alt',
        Color(0xFF0F766E),
        source: 'legacy',
      ),
      _ => null,
    };
    if (legacy != null) return legacy;
    // Stable pseudorandom fallback while the one-time database save is pending,
    // including offline use. Never relies on Dart's runtime hashCode.
    var seed = 2166136261;
    for (final unit in contact.id.codeUnits) {
      seed = ((seed ^ unit) * 16777619) & 0x7fffffff;
    }
    final random = math.Random(seed);
    return ContactAppearance(
      contactIconOptions[random.nextInt(contactIconOptions.length)].id,
      contactIconColors[random.nextInt(contactIconColors.length)],
      source: 'random',
    );
  }
}

final _pendingContactIconSaves = <String>{};

Future<void> _ensureContactIcons(List<Contact> contacts) async {
  // Bounded requests, optimistic concurrency and retry on the next fetch.
  final missing = contacts
      .where(
        (contact) =>
            ContactAppearance.fromJson(contact.customData['contact_icon']) ==
                null &&
            _pendingContactIconSaves.add(contact.id),
      )
      .toList();
  for (var start = 0; start < missing.length; start += 6) {
    await Future.wait(
      missing.skip(start).take(6).map((contact) async {
        try {
          await _supabase
              .from('contacts')
              .update({
                'custom_data': {
                  ...contact.customData,
                  'contact_icon': ContactAppearance._storedForContact(
                    contact,
                  ).toJson(),
                },
              })
              .eq('id', contact.id)
              .eq('custom_data', jsonEncode(contact.customData));
        } catch (_) {
          // The stable fallback remains usable; a later fetch retries the save.
        } finally {
          _pendingContactIconSaves.remove(contact.id);
        }
      }),
    );
  }
}

class ContactIconPicker extends StatefulWidget {
  const ContactIconPicker({super.key, required this.initial});
  final ContactAppearance initial;
  @override
  State<ContactIconPicker> createState() => _ContactIconPickerState();
}

class _ContactIconPickerState extends State<ContactIconPicker> {
  late String _iconId = widget.initial.option.id;
  late Color _color = widget.initial.color;
  late Color _baseColor = _nearestBaseColor(_color);
  bool _showShades = false;

  Color _nearestBaseColor(Color color) => contactIconColors.reduce((a, b) {
    double distance(Color c) =>
        math.pow(c.r - color.r, 2).toDouble() +
        math.pow(c.g - color.g, 2).toDouble() +
        math.pow(c.b - color.b, 2).toDouble();
    return distance(a) <= distance(b) ? a : b;
  });

  @override
  Widget build(BuildContext context) {
    final selected = ContactAppearance(_iconId, _color);
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ikona kontaktu',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Anuluj',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(DoorkaIcons.close),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      selected.option.icon,
                      color: _color,
                      size: appIconSize,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        selected.option.name,
                        key: const ValueKey('icon-preview-name'),
                      ),
                    ),
                  ],
                ),
              ),
              const Text('Kolor'),
              Wrap(
                spacing: 2,
                runSpacing: 2,
                children: [
                  for (var i = 0; i < contactIconColors.length; i++)
                    _colorButton(
                      contactIconColors[i],
                      'Kolor ${i + 1}',
                      selected: _baseColor == contactIconColors[i],
                      onTap: () => setState(() {
                        _baseColor = contactIconColors[i];
                        _color = _baseColor;
                      }),
                    ),
                ],
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _showShades = !_showShades),
                  child: Text(
                    _showShades ? 'Ukryj odcienie' : 'Pokaż odcienie',
                  ),
                ),
              ),
              if (_showShades)
                Wrap(
                  spacing: 2,
                  children: [
                    for (var i = 0; i < 5; i++)
                      _colorButton(
                        contactIconShades(_baseColor)[i],
                        'Odcień ${i + 1}',
                        selected: _color == contactIconShades(_baseColor)[i],
                        onTap: () => setState(
                          () => _color = contactIconShades(_baseColor)[i],
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 64,
                    mainAxisExtent: 52,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: contactIconOptions.length,
                  itemBuilder: (context, index) {
                    final option = contactIconOptions[index];
                    return Semantics(
                      selected: option.id == _iconId,
                      child: IconButton(
                        tooltip: option.name,
                        isSelected: option.id == _iconId,
                        style: IconButton.styleFrom(
                          backgroundColor: option.id == _iconId
                              ? _color.withValues(alpha: 0.15)
                              : null,
                          foregroundColor: _color,
                        ),
                        onPressed: () => setState(() => _iconId = option.id),
                        icon: Icon(option.icon),
                        selectedIcon: Icon(option.icon),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => Navigator.pop(context, selected),
                child: const Text('Zapisz ikonę'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorButton(
    Color color,
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) => Semantics(
    selected: selected,
    child: IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: selected
            ? Icon(
                DoorkaIcons.check,
                size: appIconSize,
                color: color.computeLuminance() > 0.45
                    ? Colors.black
                    : Colors.white,
              )
            : null,
      ),
    ),
  );
}
