part of '../../main.dart';

class _AppearanceSettingsPage extends StatefulWidget {
  const _AppearanceSettingsPage();

  @override
  State<_AppearanceSettingsPage> createState() =>
      _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<_AppearanceSettingsPage> {
  bool _saving = false;

  String _themeModeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Jasny',
    ThemeMode.dark => 'Ciemny',
    ThemeMode.system => 'Systemowy',
  };

  Future<void> _chooseTheme(_AppearancePreferences current) async {
    final selected = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Motyw'),
        children: [
          RadioGroup<ThemeMode>(
            groupValue: current.themeMode,
            onChanged: (mode) => Navigator.pop(context, mode),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mode in ThemeMode.values)
                  RadioListTile<ThemeMode>(
                    value: mode,
                    title: Text(_themeModeLabel(mode)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (selected != null && mounted) {
      await _save((
        textScale: current.textScale,
        reduceMotion: current.reduceMotion,
        themeMode: selected,
      ));
    }
  }

  Future<void> _save(_AppearancePreferences value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _saveAppearancePreferences(value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać wyglądu.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseTextScale(_AppearancePreferences current) async {
    final selected = await showDialog<double>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Wielkość tekstu'),
        children: [
          RadioGroup<double>(
            groupValue: current.textScale,
            onChanged: (value) => Navigator.pop(context, value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in const {
                  100: 'Standardowa',
                  110: 'Większa',
                  120: 'Duża',
                }.entries)
                  RadioListTile<double>(
                    title: Text(entry.value),
                    value: entry.key / 100,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (selected != null && mounted) {
      await _save((
        textScale: selected,
        reduceMotion: current.reduceMotion,
        themeMode: current.themeMode,
      ));
    }
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<_AppearancePreferences>(
        valueListenable: _appearancePreferences,
        builder: (context, preferences, _) => _SettingsDetailPage(
          title: 'Wygląd',
          icon: DoorkaIcons.palette,
          children: [
            _SettingsRow(
              icon: preferences.themeMode == ThemeMode.dark
                  ? DoorkaIcons.dark_mode
                  : DoorkaIcons.brightness_6,
              label: 'Motyw',
              value: _themeModeLabel(preferences.themeMode),
              onTap: _saving ? null : () => _chooseTheme(preferences),
            ),
            _SettingsRow(
              icon: DoorkaIcons.text_fields,
              label: 'Wielkość tekstu',
              value: switch (preferences.textScale) {
                1.1 => 'Większa',
                1.2 => 'Duża',
                _ => 'Standardowa',
              },
              onTap: _saving ? null : () => _chooseTextScale(preferences),
            ),
            _SettingsBaseRow(
              icon: DoorkaIcons.animation,
              label: 'Ogranicz animacje',
              trailing: Switch(
                value: preferences.reduceMotion,
                onChanged: _saving
                    ? null
                    : (value) => _save((
                        textScale: preferences.textScale,
                        reduceMotion: value,
                        themeMode: preferences.themeMode,
                      )),
              ),
            ),
          ],
        ),
      );
}

Future<int> _pendingOfflineContactCount() async {
  final userId = _supabase.auth.currentUser?.id;
  if (userId == null) return 0;
  final preferences = await _sharedPreferences();
  var count = 0;
  for (final raw
      in preferences.getStringList(_pendingOfflineContactsKey) ?? <String>[]) {
    try {
      final item = jsonDecode(raw);
      if (item is Map &&
          item['payload'] is Map &&
          item['payload']['agent_id'] == userId) {
        count++;
      }
    } catch (_) {
      // Keep malformed queued data untouched; never clear it from settings.
    }
  }
  return count;
}

class _DataSyncSettingsPage extends StatefulWidget {
  const _DataSyncSettingsPage();

  @override
  State<_DataSyncSettingsPage> createState() => _DataSyncSettingsPageState();
}

class _DataSyncSettingsPageState extends State<_DataSyncSettingsPage> {
  int? _pending;
  bool _syncing = false;
  String? _error;
  DateTime? _lastManualSync;

  String get _lastSyncKey =>
      _userScopedPreferenceKey('last_manual_offline_sync');

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final pending = await _pendingOfflineContactCount();
      final preferences = await _sharedPreferences();
      final lastSync = DateTime.tryParse(
        preferences.getString(_lastSyncKey) ?? '',
      );
      if (mounted) {
        setState(() {
          _pending = pending;
          _lastManualSync = lastSync;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Nie udało się odczytać zapisów offline.');
      }
    }
  }

  Future<void> _synchronize() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final before = await _pendingOfflineContactCount();
      await _syncPendingOfflineContacts();
      final after = await _pendingOfflineContactCount();
      if (before > 0 && after == 0) {
        final preferences = await _sharedPreferences();
        await preferences.setString(
          _lastSyncKey,
          DateTime.now().toIso8601String(),
        );
      }
      if (after < before) {
        _contactsRefreshNotifier.value++;
        _statsRefreshNotifier.value++;
      }
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              after > 0
                  ? 'Pozostało $after zapisów. Spróbuj ponownie po odzyskaniu połączenia.'
                  : before == 0
                  ? 'Brak zapisów offline do wysłania.'
                  : 'Wysłano zapisy offline.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Nie udało się zakończyć synchronizacji.');
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) => _SettingsDetailPage(
    title: 'Dane i synchronizacja',
    icon: DoorkaIcons.cloud_sync,
    children: [
      if ((_pending == null && _error == null) || _syncing)
        const LinearProgressIndicator(),
      _SettingsRow(
        icon: DoorkaIcons.cloud_upload,
        label: 'Zapisy offline do wysłania',
        value: _pending?.toString() ?? '—',
      ),
      _SettingsRow(
        icon: DoorkaIcons.sync,
        label: 'Stan kolejki',
        value: _syncing
            ? 'Wysyłanie…'
            : _pending == null
            ? 'Wczytywanie…'
            : _pending == 0
            ? 'Brak oczekujących'
            : 'Oczekuje na wysłanie',
      ),
      _SettingsRow(
        icon: DoorkaIcons.history,
        label: 'Ostatnia ręczna synchronizacja',
        value: _lastManualSync == null
            ? 'Brak'
            : _displayDateTime(
                _lastManualSync!.toLocal(),
                '${_lastManualSync!.toLocal().hour.toString().padLeft(2, '0')}:${_lastManualSync!.toLocal().minute.toString().padLeft(2, '0')}',
              ),
      ),
      const _SettingsRow(
        icon: DoorkaIcons.info_outline,
        label: 'Wersja aplikacji',
        value: '0.0.1',
      ),
      IgnorePointer(
        ignoring: _syncing,
        child: Opacity(
          opacity: _syncing ? 0.5 : 1,
          child: _SettingsAction(
            icon: DoorkaIcons.sync,
            label: 'Synchronizuj teraz',
            onTap: _synchronize,
          ),
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            _error!,
            style: TextStyle(color: context.appColors.danger),
          ),
        ),
    ],
  );
}

class _ToolsSettingsPage extends StatelessWidget {
  const _ToolsSettingsPage();

  @override
  Widget build(BuildContext context) => _SettingsDetailPage(
    title: 'Narzędzia',
    icon: DoorkaIcons.calculate_outlined,
    children: [
      _SettingsRow(
        icon: DoorkaIcons.trending_up,
        label: 'Kalkulator podwyżek',
        value: 'Ceny energii',
        onTap: () => _pushSettingsSubpage(
          context,
          const _EnergyIncreaseCalculatorPage(),
        ),
      ),
      _SettingsRow(
        icon: DoorkaIcons.account_balance,
        label: 'Symulator rat kredytowych',
        value: 'Rata i koszty',
        onTap: () => _pushSettingsSubpage(
          context,
          const _LoanInstallmentCalculatorPage(),
        ),
      ),
    ],
  );
}

class _EnergyIncreaseCalculatorPage extends StatefulWidget {
  const _EnergyIncreaseCalculatorPage();

  @override
  State<_EnergyIncreaseCalculatorPage> createState() =>
      _EnergyIncreaseCalculatorPageState();
}

class _EnergyIncreaseCalculatorPageState
    extends State<_EnergyIncreaseCalculatorPage> {
  final _monthlyBill = TextEditingController(text: '300');
  final _annualIncrease = TextEditingController(text: '10');
  final _years = TextEditingController(text: '10');

  @override
  void dispose() {
    _monthlyBill.dispose();
    _annualIncrease.dispose();
    _years.dispose();
    super.dispose();
  }

  double? get _bill => _parseCalculatorNumber(_monthlyBill.text);
  double? get _increase => _parseCalculatorNumber(_annualIncrease.text);
  int? get _period => int.tryParse(_years.text.trim());

  @override
  Widget build(BuildContext context) {
    final bill = _bill;
    final increase = _increase;
    final years = _period;
    final valid =
        bill != null &&
        increase != null &&
        years != null &&
        bill >= 0 &&
        increase >= 0 &&
        increase <= 1000 &&
        years > 0 &&
        years <= 50;
    final projection = valid
        ? projectEnergyCosts(
            monthlyBill: bill,
            annualIncreasePercent: increase,
            years: years,
          )
        : null;

    return _SettingsDetailPage(
      title: 'Kalkulator podwyżek',
      icon: DoorkaIcons.trending_up,
      separateChildren: true,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ToolSectionTitle('Dane wejściowe'),
              const SizedBox(height: 14),
              _CalculatorInput(
                label: 'Miesięczny rachunek za prąd',
                suffix: 'zł / mies.',
                controller: _monthlyBill,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _CalculatorInput(
                label: 'Roczna podwyżka',
                suffix: '% / rok',
                controller: _annualIncrease,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _CalculatorInput(
                label: 'Okres',
                suffix: 'lat',
                controller: _years,
                integerOnly: true,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: valid
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ToolSectionTitle('Porównanie po okresie'),
                    const SizedBox(height: 14),
                    _CalculatorResult(
                      label: 'Rachunek miesięczny po $years latach',
                      value: _formatZloty(projection!.monthlyBillAfterPeriod),
                      emphasized: true,
                    ),
                    const SizedBox(height: 12),
                    _CalculatorResult(
                      label: 'Suma rachunków w okresie z podwyżkami',
                      value: _formatZloty(projection.totalWithIncreases),
                    ),
                    const SizedBox(height: 10),
                    _CalculatorResult(
                      label: 'Suma rachunków w okresie bez podwyżek',
                      value: _formatZloty(projection.totalWithoutIncreases),
                    ),
                    const SizedBox(height: 10),
                    _CalculatorResult(
                      label: 'Różnica w całym okresie',
                      value: _formatZloty(
                        projection.totalWithIncreases -
                            projection.totalWithoutIncreases,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Szacunek zakłada jedną podwyżkę rocznie o stały procent, '
                      'naliczaną składanie.',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.appColors.textSecondary,
                      ),
                    ),
                  ],
                )
              : Text(
                  'Wpisz poprawne wartości. Okres może wynosić od 1 do 50 lat.',
                  style: TextStyle(color: context.appColors.textSecondary),
                ),
        ),
      ],
    );
  }
}

class _LoanInstallmentCalculatorPage extends StatefulWidget {
  const _LoanInstallmentCalculatorPage();

  @override
  State<_LoanInstallmentCalculatorPage> createState() =>
      _LoanInstallmentCalculatorPageState();
}

class _LoanInstallmentCalculatorPageState
    extends State<_LoanInstallmentCalculatorPage> {
  final _projectAmount = TextEditingController(text: '30000');
  final _downPayment = TextEditingController(text: '0');
  final _apr = TextEditingController(text: '10');
  final _months = TextEditingController(text: '120');
  final _commission = TextEditingController(text: '5');

  @override
  void dispose() {
    _projectAmount.dispose();
    _downPayment.dispose();
    _apr.dispose();
    _months.dispose();
    _commission.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectAmount = _parseCalculatorNumber(_projectAmount.text);
    final downPayment = _parseCalculatorNumber(_downPayment.text);
    final apr = _parseCalculatorNumber(_apr.text);
    final months = int.tryParse(_months.text.trim());
    final commissionRate = _parseCalculatorNumber(_commission.text);
    final valid =
        projectAmount != null &&
        downPayment != null &&
        apr != null &&
        commissionRate != null &&
        months != null &&
        projectAmount > 0 &&
        downPayment >= 0 &&
        downPayment < projectAmount &&
        apr >= 0 &&
        apr <= 1000 &&
        commissionRate >= 0 &&
        commissionRate <= 100 &&
        months > 0 &&
        months <= 600;
    final estimate = valid
        ? estimateLoan(
            investmentAmount: projectAmount,
            downPayment: downPayment,
            rrsoPercent: apr,
            months: months,
            commissionPercent: commissionRate,
          )
        : null;

    return _SettingsDetailPage(
      title: 'Symulator rat kredytowych',
      icon: DoorkaIcons.account_balance,
      separateChildren: true,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ToolSectionTitle('Parametry finansowania'),
              const SizedBox(height: 14),
              _CalculatorInput(
                label: 'Kwota inwestycji',
                suffix: 'zł',
                controller: _projectAmount,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _CalculatorInput(
                label: 'Wkład własny klienta',
                suffix: 'zł',
                controller: _downPayment,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _CalculatorInput(
                label: 'RRSO',
                suffix: '%',
                controller: _apr,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _CalculatorInput(
                      label: 'Okres finansowania',
                      suffix: 'mies.',
                      controller: _months,
                      integerOnly: true,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CalculatorInput(
                      label: 'Prowizja banku',
                      suffix: '%',
                      controller: _commission,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: valid
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ToolSectionTitle('Szacunkowe wyniki'),
                    const SizedBox(height: 14),
                    _CalculatorResult(
                      label: 'Rata miesięczna',
                      value: _formatZloty(estimate!.monthlyInstallment),
                      emphasized: true,
                    ),
                    const SizedBox(height: 12),
                    _CalculatorResult(
                      label: 'Średnia część kapitałowa',
                      value: _formatZloty(estimate.averageCapital),
                    ),
                    const SizedBox(height: 10),
                    _CalculatorResult(
                      label: 'Średnia część odsetkowa',
                      value: _formatZloty(estimate.averageInterest),
                    ),
                    const SizedBox(height: 10),
                    _CalculatorResult(
                      label: 'Kwota finansowana przed prowizją',
                      value: _formatZloty(estimate.financedAmount),
                    ),
                    const SizedBox(height: 10),
                    _CalculatorResult(
                      label: 'Prowizja banku ($commissionRate%)',
                      value: _formatZloty(estimate.commissionAmount),
                    ),
                    const SizedBox(height: 10),
                    const SizedBox(height: 14),
                    Text(
                      'Symulacja orientacyjna: prowizja jest doliczana do '
                      'finansowanej kwoty, a RRSO służy do przybliżenia raty. '
                      'Warunki i harmonogram banku mogą dać inny wynik.',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.appColors.textSecondary,
                      ),
                    ),
                  ],
                )
              : Text(
                  'Sprawdź kwoty, procenty i okres. Wkład własny musi być '
                  'niższy od kwoty inwestycji, a okres nie może przekraczać '
                  '600 miesięcy.',
                  style: TextStyle(color: context.appColors.textSecondary),
                ),
        ),
      ],
    );
  }
}

class _CalculatorInput extends StatelessWidget {
  const _CalculatorInput({
    required this.label,
    required this.suffix,
    required this.controller,
    required this.onChanged,
    this.integerOnly = false,
  });

  final String label;
  final String suffix;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool integerOnly;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: !integerOnly),
    inputFormatters: [
      FilteringTextInputFormatter.allow(
        integerOnly ? RegExp(r'[0-9]') : RegExp(r'[0-9,.]'),
      ),
    ],
    decoration: InputDecoration(
      labelText: label,
      suffixText: suffix,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: context.appColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: context.appColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: context.appColors.brand, width: 1.5),
      ),
    ),
    onChanged: onChanged,
  );
}

class _ToolSectionTitle extends StatelessWidget {
  const _ToolSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: TextStyle(
      color: context.appColors.textPrimary,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _CalculatorResult extends StatelessWidget {
  const _CalculatorResult({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: emphasized ? 14 : 13,
            fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Text(
        value,
        textAlign: TextAlign.right,
        style: TextStyle(
          color: emphasized
              ? context.appColors.brand
              : context.appColors.textPrimary,
          fontSize: emphasized ? 18 : 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

double? _parseCalculatorNumber(String value) =>
    double.tryParse(value.trim().replaceAll(',', '.'));

String _formatZloty(double value) => '${value.toStringAsFixed(2)} zł';

const _defaultSmsTemplate =
    'Dzień dobry,\n'
    'z tej strony [imię i nazwisko agenta].\n'
    'Przypominam o spotkaniu [data spotkania] o [godzina spotkania].\n'
    'Proszę o potwierdzenie spotkania SMS-em w odpowiedzi na tę wiadomość.\n'
    'Pozdrawiam,\n'
    '[imię i nazwisko agenta].';

const _previousDefaultSmsTemplate =
    'Dzień dobry [imię klienta],\n'
    'z tej strony [imię i nazwisko agenta].\n'
    'Przypominam o spotkaniu [data spotkania] o [godzina spotkania] '
    'pod adresem [adres]. Proszę o potwierdzenie SMS-em.\n'
    'Pozdrawiam,\n'
    '[imię i nazwisko agenta].';

class _SmsTemplateController extends TextEditingController {
  _SmsTemplateController({required super.text});

  static final _placeholderPattern = RegExp(r'\[[^\]]+\]');

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final baseStyle = style ?? Theme.of(context).textTheme.bodyLarge;
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _placeholderPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: (baseStyle ?? const TextStyle()).copyWith(
            fontSize: (baseStyle?.fontSize ?? 14) - 2,
            color: context.appColors.textSecondary,
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length || spans.isEmpty) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(style: baseStyle, children: spans);
  }
}

class _NotificationSettingsPage extends StatefulWidget {
  const _NotificationSettingsPage();

  @override
  State<_NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<_NotificationSettingsPage> {
  static const _templatePreference = 'sms_reminder_template';
  late final _SmsTemplateController _templateController;
  bool _loading = true;

  String get _templateKey => _userScopedPreferenceKey(_templatePreference);

  @override
  void initState() {
    super.initState();
    _templateController = _SmsTemplateController(text: _defaultSmsTemplate);
    unawaited(_loadTemplate());
  }

  @override
  void dispose() {
    _templateController.dispose();
    super.dispose();
  }

  Future<void> _loadTemplate() async {
    final preferences = await _sharedPreferences();
    final saved = preferences.getString(_templateKey);
    if (!mounted) return;
    if (saved != null) {
      final normalized = saved.replaceAll('{', '[').replaceAll('}', ']');
      final template = normalized == _previousDefaultSmsTemplate
          ? _defaultSmsTemplate
          : normalized;
      _templateController.text = template;
      if (template != saved) unawaited(_saveTemplate(template));
    }
    setState(() => _loading = false);
  }

  Future<void> _saveTemplate(String value) async {
    final preferences = await _sharedPreferences();
    await preferences.setString(_templateKey, value);
  }

  @override
  Widget build(BuildContext context) => _SettingsDetailPage(
    title: 'Powiadomienia',
    icon: DoorkaIcons.notifications,
    separateChildren: true,
    borderlessChildren: const {1},
    children: [
      const _SettingsRow(
        icon: DoorkaIcons.notifications_off,
        label: 'Przypomnienia systemowe',
        value: 'Niewłączone',
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: TextField(
          key: const ValueKey('sms-template-field'),
          controller: _templateController,
          minLines: 5,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Szablon tekstowy SMS',
            alignLabelWithHint: true,
          ),
          onChanged: _loading
              ? null
              : (value) => unawaited(_saveTemplate(value)),
        ),
      ),
    ],
  );
}
