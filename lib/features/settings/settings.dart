part of '../../main.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, this.profileOnly = false});

  final bool profileOnly;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class ContactImportExportPage extends StatefulWidget {
  const ContactImportExportPage({super.key});

  @override
  State<ContactImportExportPage> createState() =>
      _ContactImportExportPageState();
}

class _ContactImportExportPageState extends State<ContactImportExportPage> {
  bool _busy = false;
  String? _message;

  Future<List<Map<String, dynamic>>> _loadContacts() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return const [];
    final data = await _supabase
        .from('contacts')
        .select()
        .eq('agent_id', user.id)
        .order('created_at', ascending: false);
    return data.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  String _csvValue(dynamic value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }

  Future<void> _shareFile({
    required String name,
    required String content,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$name');
    await file.writeAsString(content, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }

  Future<void> _exportCsv() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final rows = await _loadContacts();
      const fields = [
        'contact_name',
        'phone',
        'address',
        'note',
        'status',
        'contact_type',
        'contact_date',
        'contact_time',
        'contact_notification',
        'contact_follow_up_type',
        'custom_data',
      ];
      final lines = <String>[
        fields.map(_csvValue).join(','),
        for (final row in rows)
          fields
              .map(
                (field) => _csvValue(
                  field == 'custom_data'
                      ? jsonEncode(row[field] ?? const {})
                      : row[field],
                ),
              )
              .join(','),
      ];
      await _shareFile(
        name: 'doorka-kontakty-${DateTime.now().millisecondsSinceEpoch}.csv',
        content: '${lines.join('\n')}\n',
      );
      if (mounted) {
        setState(() => _message = 'Wyeksportowano ${rows.length} kontaktów.');
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _message = 'Nie udało się wyeksportować kontaktów: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<String> _parseCsvLine(String line) {
    final values = <String>[];
    final buffer = StringBuffer();
    var quoted = false;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (quoted && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (char == ',' && !quoted) {
        values.add(buffer.toString().trim());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }
    values.add(buffer.toString().trim());
    return values;
  }

  Future<List<List<String>>> _readImportRows(PlatformFile file) async {
    final bytes = file.bytes;
    if (bytes == null) return const [];
    if (file.extension?.toLowerCase() == 'xlsx') {
      final workbook = excel.Excel.decodeBytes(bytes);
      if (workbook.tables.isEmpty) return const [];
      final sheet = workbook.tables[workbook.tables.keys.first];
      return [
        for (final row in sheet?.rows ?? const <List<excel.Data?>>[])
          row.map((cell) => cell?.value?.toString() ?? '').toList(),
      ];
    }
    final content = utf8.decode(bytes);
    return content
        .replaceAll('\r\n', '\n')
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .map(_parseCsvLine)
        .toList();
  }

  Future<void> _importFile() async {
    if (_busy) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx'],
      withData: true,
    );
    if (result == null) return;
    final rows = await _readImportRows(result.files.single);
    if (rows.length < 2) return;

    final headers = rows.first.map(_canonicalImportHeader).toList();
    const basicHeaders = {'contact_name', 'phone', 'address'};
    final additionalHeaders = [
      for (final header in headers)
        if (header.isNotEmpty && !basicHeaders.contains(header)) header,
    ];
    final selected = <String>{...additionalHeaders};
    if (!mounted) return;
    final shouldImport = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Dodatkowe informacje'),
          content: additionalHeaders.isEmpty
              ? const Text('Plik zawiera podstawowe informacje kontaktów.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Poza podstawowymi informacjami znaleziono również:',
                      ),
                      const SizedBox(height: 10),
                      for (final header in additionalHeaders)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          value: selected.contains(header),
                          title: Text(header),
                          onChanged: (value) => setDialogState(() {
                            if (value == true) {
                              selected.add(header);
                            } else {
                              selected.remove(header);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Anuluj'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Importuj kontakty'),
            ),
          ],
        ),
      ),
    );
    if (shouldImport != true) return;
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final indexByHeader = {
        for (var index = 0; index < headers.length; index++)
          headers[index]: index,
      };
      String cell(List<String> row, String header) {
        final index = indexByHeader[header];
        return index != null && index < row.length ? row[index].trim() : '';
      }

      for (final row in rows.skip(1)) {
        final payload = <String, dynamic>{
          'agent_id': user.id,
          'contact_name': cell(row, 'contact_name'),
          'phone': cell(row, 'phone'),
          'address': cell(row, 'address'),
          'status': 'contact',
        };
        payload['custom_data'] = <String, dynamic>{
          for (final header in selected) header: cell(row, header),
          'contact_icon': ContactAppearance.random().toJson(),
        };
        await _supabase.from('contacts').insert(payload);
      }
      _contactsRefreshNotifier.value++;
      if (mounted) {
        setState(() => _message = 'Kontakty zostały zaimportowane.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Nie udało się zaimportować kontaktów.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _canonicalImportHeader(String value) {
    final header = value.trim().toLowerCase();
    if (const {
      'contact_name',
      'imię i nazwisko',
      'imie i nazwisko',
      'nazwa',
      'kontakt',
    }.contains(header)) {
      return 'contact_name';
    }
    if (const {
      'phone',
      'telefon',
      'nr telefonu',
      'numer telefonu',
    }.contains(header)) {
      return 'phone';
    }
    if (const {'address', 'adres'}.contains(header)) return 'address';
    return value.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _settingsAppBar(
        context,
        AppBar(title: const Text('Import i eksport kontaktów')),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text('Import i eksport kontaktów'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Przenieś kontakty do aplikacji albo zapisz ich kopię na później.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          _SettingsAction(
            icon: Icons.file_upload_outlined,
            label: 'Importuj kontakty',
            onTap: _busy ? () {} : _importFile,
          ),
          const SizedBox(height: 8),
          _SettingsAction(
            icon: Icons.table_view_outlined,
            label: 'Eksportuj kontakty CSV',
            onTap: _busy ? () {} : _exportCsv,
          ),
          const SizedBox(height: 8),
          if (_busy) ...[
            const SizedBox(height: 18),
            const LinearProgressIndicator(),
          ],
          if (_message != null) ...[
            const SizedBox(height: 18),
            Text(
              _message!,
              style: TextStyle(color: context.appColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountPageState extends State<AccountPage> {
  void _pushAccountPage(Widget page) {
    _pushSettingsSubpage(context, page);
  }

  void _openSettingsCategory({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    _pushAccountPage(
      _SettingsDetailPage(title: title, icon: icon, children: children),
    );
  }

  Future<void> _pickBusinessCardImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (image == null) return;

    try {
      final path = await _uploadBusinessCard(image);
      if (!mounted || path == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Wizytówka zapisana.')));
    } on _BusinessCardUploadException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać wizytówki.')),
        );
    }
  }

  Future<void> _signOut() async {
    final signOutFuture = _supabase.auth.signOut(scope: SignOutScope.local);
    _authRefreshNotifier.value++;

    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.isFirst);

    unawaited(
      signOutFuture
          .then<void>((_) {
            _authRefreshNotifier.value++;
          })
          .catchError((Object error) {
            if (!mounted) return;
            final message = error is AuthException
                ? error.message
                : 'Nie udało się wylogować. Spróbuj ponownie.';
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          }),
    );
  }

  void _editNickname(String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Imię i nazwisko'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Imię i nazwisko',
            hintText: 'Np. Jan Kowalski',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () {
              final nickname = controller.text.trim();
              if (nickname.isEmpty) return;
              Navigator.of(context).pop();
              _applyNickname(nickname);
            },
            child: const Text('Zapisz'),
          ),
        ],
      ),
    );
  }

  void _applyNickname(String nickname) {
    _displayNameOverrideNotifier.value = nickname;
    _displayNameRefreshNotifier.value++;
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Zapisano ksywkę.')));
    }
    unawaited(
      Future<void>.delayed(
        const Duration(milliseconds: 250),
        () => _saveNicknameLocally(nickname),
      ),
    );
  }

  Future<void> _saveNicknameLocally(String nickname) async {
    final preferences = await _sharedPreferences();
    await preferences.setString(_displayNamePreferenceKey, nickname);
  }

  Future<String> _loadContactWorkMode(String metadataMode) async {
    if (metadataMode.isNotEmpty) return metadataMode;
    final preferences = await _sharedPreferences();
    return preferences.getString(_contactWorkModePreferenceKey) ??
        'Praca w terenie';
  }

  void _editContactWorkMode(String currentMode) {
    var selectedMode = currentMode == 'Praca na kontaktach'
        ? 'Praca na kontaktach'
        : 'Praca w terenie';
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Rodzaj pracy'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SettingsChoiceOption(
                title: 'Praca w terenie',
                selected: selectedMode == 'Praca w terenie',
                onTap: () =>
                    setDialogState(() => selectedMode = 'Praca w terenie'),
              ),
              const SizedBox(height: 8),
              _SettingsChoiceOption(
                title: 'Praca na kontaktach',
                selected: selectedMode == 'Praca na kontaktach',
                onTap: () =>
                    setDialogState(() => selectedMode = 'Praca na kontaktach'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Anuluj'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyContactWorkMode(selectedMode);
              },
              child: const Text('Zapisz'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applyContactWorkMode(String mode) async {
    final preferences = await _sharedPreferences();
    await preferences.setString(_contactWorkModePreferenceKey, mode);
    _contactWorkModeRefreshNotifier.value++;
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Zapisano rodzaj pracy.')));
    }

    final user = _supabase.auth.currentUser;
    if (user == null) return;
    try {
      await _supabase.auth.updateUser(
        UserAttributes(
          data: {...?user.userMetadata, 'doorka_contact_work_mode': mode},
        ),
      );
      _authRefreshNotifier.value++;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final email = user?.email ?? '';
    final localName = _displayNameOverrideNotifier.value?.trim();
    final name = localName == null || localName.isEmpty
        ? _userDisplayName(user)
        : localName;
    final metadata = user?.userMetadata ?? <String, dynamic>{};
    final workMode = metadata['doorka_work_mode']?.toString() ?? 'Brak';
    final startAddress = metadata['doorka_start_address']?.toString() ?? 'Brak';
    final isOwnerAccount = email.toLowerCase() == _adminEmail;
    final savedPosition = metadata['doorka_position']?.toString().trim() ?? '';
    final savedEmployment =
        metadata['doorka_employment_type']?.toString().trim() ?? '';
    // Temporary owner-only values; saved profile data takes precedence.
    final position = savedPosition.isNotEmpty
        ? savedPosition
        : isOwnerAccount
        ? 'Dyrektor Regionalny'
        : '';
    final employment = savedEmployment.isNotEmpty
        ? savedEmployment
        : isOwnerAccount
        ? 'Samozatrudnienie'
        : '';
    final profileDescription = [
      position,
      employment,
    ].where((value) => value.isNotEmpty).join(' · ');
    final savedOrganization =
        metadata['doorka_organization']?.toString().trim() ?? '';
    final organization = savedOrganization.isNotEmpty
        ? savedOrganization
        : isOwnerAccount
        ? 'PRO-NETWORK'
        : 'Brak';

    if (widget.profileOnly)
      return _AccountHeader(
        name: name,
        description: profileDescription,
        onTap: () => _openSettingsCategory(
          title: 'Konto',
          icon: Icons.person,
          children: [
            ValueListenableBuilder<String?>(
              valueListenable: _displayNameOverrideNotifier,
              builder: (context, overrideName, _) {
                final currentName = (overrideName?.trim().isNotEmpty ?? false)
                    ? overrideName!.trim()
                    : _userDisplayName(_supabase.auth.currentUser);
                return _SettingsRow(
                  icon: Icons.badge,
                  label: 'Imię i nazwisko',
                  value: currentName,
                  onTap: () => _editNickname(currentName),
                );
              },
            ),
            _SettingsRow(
              icon: Icons.email,
              label: 'E-mail',
              value: email.isEmpty ? 'Brak e-maila' : email,
            ),
            _SettingsRow(
              icon: Icons.home_work,
              label: 'Adres startowy',
              value: startAddress,
            ),
            _SettingsRow(
              icon: Icons.badge,
              label: 'Stanowisko',
              value: position.isEmpty ? 'Brak' : position,
            ),
            _SettingsRow(
              icon: Icons.work,
              label: 'Forma zatrudnienia',
              value: employment.isEmpty ? 'Brak' : employment,
            ),
            _SettingsRow(
              icon: Icons.business,
              label: 'Organizacja',
              value: organization,
            ),
            _SettingsRow(icon: Icons.work, label: 'Praca', value: workMode),
            _SettingsRow(
              icon: Icons.contact_page_outlined,
              label: 'Wizytówka',
              value: 'Zmień obraz',
              onTap: _pickBusinessCardImage,
            ),
          ],
        ),
      );

    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              56 + MediaQuery.paddingOf(context).bottom,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const Spacer(),
                            const SizedBox(height: 14),
                            _SettingsCategoryTile(
                              title: 'Ekran główny',
                              icon: Icons.dashboard,
                              subtitle: 'Panel główny aplikacji',
                              onTap: () => _pushAccountPage(
                                const _DashboardLayoutSettingsPage(),
                              ),
                            ),
                            _SettingsCategoryTile(
                              title: 'Konto',
                              icon: Icons.person_outline,
                              subtitle: 'Kontakty, spotkania i dane agenta',
                              onTap: () => _pushAccountPage(
                                const _AccountSettingsPage(),
                              ),
                            ),
                            _SettingsCategoryTile(
                              title: 'Teren',
                              icon: Icons.near_me,
                              subtitle: 'Miejscowości i punkty na mapie',
                              onTap: () =>
                                  _pushAccountPage(const FieldSettingsPage()),
                            ),
                            _SettingsCategoryTile(
                              title: 'Ustawienia',
                              icon: Icons.settings,
                              subtitle: 'Ustawienia aplikacji',
                              showDivider: false,
                              onTap: () => _pushAccountPage(
                                _AppSettingsPage(onSignOut: _signOut),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Spacer(),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _SettingsPanelCloseButton(
            onClose: () => _closeAllSettings(context),
          ),
        ),
      ],
    );
  }
}

class _AccountSettingsPage extends StatelessWidget {
  const _AccountSettingsPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.appColors.background,
    appBar: _settingsAppBar(context, AppBar(title: const Text('Konto'))),
    bottomNavigationBar: _settingsBottomBar(
      context,
      title: const Text('Konto'),
    ),
    body: _PageShell(
      child: _centeredSettingsOptions(
        context,
        children: [
          _SettingsCategoryTile(
            title: 'Kontakty',
            icon: Icons.groups,
            subtitle: 'Realne problemy klientów',
            onTap: () =>
                _pushSettingsSubpage(context, const ContactStatusesPage()),
          ),
          _SettingsCategoryTile(
            title: 'Spotkania',
            icon: Icons.archive,
            subtitle: 'Spotkania i usunięte kontakty',
            onTap: () =>
                _pushSettingsSubpage(context, const ArchiveSettingsPage()),
          ),
          _SettingsCategoryTile(
            title: 'Statystyka',
            icon: Icons.bar_chart,
            subtitle: 'Wyniki i kalendarz pracy',
            onTap: () => _pushSettingsSubpage(
              context,
              Scaffold(
                appBar: _settingsAppBar(
                  context,
                  AppBar(title: const Text('Statystyka')),
                ),
                bottomNavigationBar: _settingsBottomBar(
                  context,
                  title: const Text('Statystyka'),
                ),
                body: const StatisticsPage(),
              ),
            ),
          ),
          _SettingsCategoryTile(
            title: 'Wizytówka',
            icon: Icons.contact_page_outlined,
            subtitle: 'Wgraj lub zmień swoją wizytówkę',
            showDivider: false,
            onTap: () => _pushSettingsSubpage(
              context,
              const _BusinessCardSettingsPage(),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _centeredSettingsOptions(
  BuildContext context, {
  required List<Widget> children,
}) => LayoutBuilder(
  builder: (context, constraints) => SingleChildScrollView(
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: constraints.maxHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    ),
  ),
);

class _BusinessCardSettingsPage extends StatefulWidget {
  const _BusinessCardSettingsPage();

  @override
  State<_BusinessCardSettingsPage> createState() =>
      _BusinessCardSettingsPageState();
}

class _BusinessCardSettingsPageState extends State<_BusinessCardSettingsPage> {
  bool _busy = false;
  String? _message;

  Future<void> _pickBusinessCard() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (image == null || !mounted) return;

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _uploadBusinessCard(image);
      if (mounted) setState(() => _message = 'Wizytówka została zapisana.');
    } on _BusinessCardUploadException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted)
        setState(() => _message = 'Nie udało się zapisać wizytówki.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.appColors.background,
    appBar: _settingsAppBar(context, AppBar(title: const Text('Wizytówka'))),
    bottomNavigationBar: _settingsBottomBar(
      context,
      title: const Text('Wizytówka'),
    ),
    body: _PageShell(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          ValueListenableBuilder<String?>(
            valueListenable: _businessCardPathNotifier,
            builder: (context, path, _) {
              if (path == null || path.isEmpty) {
                return Text(
                  'Brak wgranej wizytówki.',
                  style: TextStyle(color: context.appColors.textSecondary),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.file(
                      File(path),
                      height: 240,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
          _SettingsAction(
            icon: Icons.upload_file,
            label: _busy ? 'Zapisywanie…' : 'Wgraj lub zmień wizytówkę',
            onTap: _busy ? () {} : _pickBusinessCard,
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(
              _message!,
              style: TextStyle(color: context.appColors.textSecondary),
            ),
          ],
        ],
      ),
    ),
  );
}

void _closeAllSettings(BuildContext context) {
  final navigator = Navigator.of(context);
  var foundSettings = false;
  navigator.popUntil((route) {
    foundSettings = route.settings.name == '/settings';
    return foundSettings || route.isFirst;
  });
  if (foundSettings) navigator.pop();
}

AppBar _settingsAppBar(BuildContext context, AppBar original) =>
    AppBar(toolbarHeight: 0, elevation: 0, automaticallyImplyLeading: false);

Widget _settingsBottomBar(BuildContext context, {required Widget title}) =>
    _SettingsPanelCloseButton(
      title: title,
      onClose: () => _closeAllSettings(context),
    );

class _SettingsPanelCloseButton extends StatelessWidget {
  const _SettingsPanelCloseButton({required this.onClose, this.title});

  final VoidCallback onClose;
  final Widget? title;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final controls = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.chevron_left, size: appIconSize),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Zamknij ustawienia',
            onPressed: onClose,
            icon: const Icon(Icons.close, size: appIconSize),
          ),
        ],
      ),
    );

    if (title == null) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
          child: controls,
        ),
      );
    }

    return Container(
      color: context.appColors.surface,
      height: kToolbarHeight + bottomInset,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: SizedBox(height: kToolbarHeight, child: controls),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 64),
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.titleLarge!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                child: title!,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ContactStatusesPage extends StatelessWidget {
  const ContactStatusesPage({super.key, this.closeToContactDetails = false});

  final bool closeToContactDetails;

  void _close(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.pop();
    if (closeToContactDetails && navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          centerTitle: false,
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Kontakty',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              tooltip: 'Zamknij',
              onPressed: () => _close(context),
              icon: const Icon(Icons.close),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text(
          'Kontakty',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: ValueListenableBuilder<List<ContactStatus>>(
            valueListenable: _customContactStatusesNotifier,
            builder: (context, _, child) {
              return ListView(
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  const _StatusStageSection(
                    stage: 'contact_type',
                    title: 'Realny problem',
                  ),
                  const SizedBox(height: 12),
                  _SettingsCategoryTile(
                    title: 'Import i eksport kontaktów',
                    icon: Icons.import_export_outlined,
                    subtitle: 'CSV i XLSX',
                    onTap: () => _pushSettingsSubpage(
                      context,
                      const ContactImportExportPage(),
                    ),
                  ),
                  _SettingsCategoryTile(
                    title: 'Archiwum kontaktów',
                    icon: Icons.archive_outlined,
                    subtitle: 'Zarchiwizowane kontakty',
                    showDivider: false,
                    onTap: () => _pushSettingsSubpage(
                      context,
                      const _ContactArchivePage(),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ContactArchiveEntry {
  const _ContactArchiveEntry({required this.contact, required this.reason});

  final Contact contact;
  final String reason;
}

class _ContactArchivePage extends StatefulWidget {
  const _ContactArchivePage();

  @override
  State<_ContactArchivePage> createState() => _ContactArchivePageState();
}

class _ContactArchivePageState extends State<_ContactArchivePage> {
  late Future<List<_ContactArchiveEntry>> _entriesFuture = _loadEntries();

  Future<List<_ContactArchiveEntry>> _loadEntries() async {
    final userId = _supabase.auth.currentUser?.id;
    final contactsQuery = _supabase
        .from('contacts')
        .select()
        .not('archived_at', 'is', null);
    final eventsQuery = _supabase
        .from('contact_events')
        .select('contact_id,event_type,event_note,metadata,created_at');
    final responses = await Future.wait([
      userId == null ? contactsQuery : contactsQuery.eq('agent_id', userId),
      userId == null ? eventsQuery : eventsQuery.eq('agent_id', userId),
    ]);
    final archiveReasonById = <String, String>{};
    final archiveDateById = <String, DateTime>{};
    for (final raw in responses[1]) {
      final event = Map<String, dynamic>.from(raw as Map);
      if (event['event_type'] != 'contact_archived') continue;
      final id = event['contact_id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final createdAt = DateTime.tryParse(
        event['created_at']?.toString() ?? '',
      );
      if (archiveDateById.containsKey(id) &&
          createdAt != null &&
          !createdAt.isAfter(archiveDateById[id]!)) {
        continue;
      }
      final metadata = Map<String, dynamic>.from(
        event['metadata'] is Map ? event['metadata'] as Map : const {},
      );
      archiveReasonById[id] = metadata['reason']?.toString() ?? '';
      if (createdAt != null) archiveDateById[id] = createdAt;
    }

    final entries = <_ContactArchiveEntry>[];
    for (final raw in responses[0]) {
      final contact = Contact.fromMap(Map<String, dynamic>.from(raw as Map));
      final reason = archiveReasonById[contact.id];
      if (reason == null) continue;
      entries.add(_ContactArchiveEntry(contact: contact, reason: reason));
    }
    entries.sort((a, b) {
      final first = a.contact.archivedAt ?? a.contact.createdAt;
      final second = b.contact.archivedAt ?? b.contact.createdAt;
      if (first == null && second == null) return 0;
      if (first == null) return 1;
      if (second == null) return -1;
      return second.compareTo(first);
    });
    return entries;
  }

  Future<void> _restore(_ContactArchiveEntry entry) async {
    try {
      await _supabase
          .from('contacts')
          .update({'archived_at': null})
          .eq('id', entry.contact.id);
      _contactsRefreshNotifier.value++;
      await _logContactEvent(
        contact: entry.contact,
        eventType: 'contact_restored_from_contact_archive',
        eventNote: 'Przywrócono kontakt z archiwum.',
      );
      if (!mounted) return;
      setState(() => _entriesFuture = _loadEntries());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się przywrócić kontaktu: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text('Archiwum kontaktów'),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text('Archiwum kontaktów'),
      ),
      body: _PageShell(
        child: FutureBuilder<List<_ContactArchiveEntry>>(
          future: _entriesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final entries = snapshot.data ?? const <_ContactArchiveEntry>[];
            if (entries.isEmpty) {
              return const _SettingsInlineEmpty(
                text: 'Brak zarchiwizowanych kontaktów.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final entry = entries[index];
                final name = entry.contact.contactName.trim().isEmpty
                    ? 'Bez nazwy'
                    : entry.contact.contactName;
                return Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                  decoration: BoxDecoration(
                    color: context.appColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.appColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                color: context.appColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (entry.contact.address.trim().isNotEmpty)
                              Text(
                                _displayContactAddress(entry.contact),
                                style: TextStyle(
                                  color: context.appColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            if (entry.reason.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Text(
                                  'Powód: ${entry.reason}',
                                  style: TextStyle(
                                    color: context.appColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Przywróć do kontaktów',
                        onPressed: () => _restore(entry),
                        icon: const Icon(Icons.unarchive_outlined),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StatusStageSection extends StatefulWidget {
  const _StatusStageSection({required this.stage, required this.title});

  final String stage;
  final String title;

  @override
  State<_StatusStageSection> createState() => _StatusStageSectionState();
}

class _StatusStageSectionState extends State<_StatusStageSection> {
  final _inlineController = TextEditingController();
  final _inlineFocusNode = FocusNode();
  ContactStatus? _editingStatus;
  bool _isEditingInline = false;
  bool _isSavingInline = false;

  @override
  void initState() {
    super.initState();
    _inlineFocusNode.addListener(_handleInlineFocusChange);
  }

  @override
  void dispose() {
    _inlineFocusNode.removeListener(_handleInlineFocusChange);
    _inlineFocusNode.dispose();
    _inlineController.dispose();
    super.dispose();
  }

  void _handleInlineFocusChange() {
    if (!_inlineFocusNode.hasFocus && _isEditingInline) {
      _saveInlineStatus();
    }
  }

  Future<void> _deleteStatus(ContactStatus status) async {
    final statuses = [..._customContactStatusesNotifier.value]
      ..removeWhere((item) => item.value == status.value);
    await _saveCustomContactStatuses(statuses);
    if (mounted) setState(() {});
  }

  Future<void> _reorderContactType(int oldIndex, int newIndex) async {
    if (widget.stage != 'contact_type') return;
    final previousStatuses = [..._customContactStatusesNotifier.value];
    final contactTypes = previousStatuses
        .where((status) => status.stage == 'contact_type')
        .toList();
    if (oldIndex < 0 ||
        oldIndex >= contactTypes.length ||
        newIndex < 0 ||
        newIndex > contactTypes.length) {
      return;
    }

    final movedType = contactTypes.removeAt(oldIndex);
    contactTypes.insert(newIndex, movedType);

    var typeIndex = 0;
    final statuses = previousStatuses.map((status) {
      if (status.stage != 'contact_type') return status;
      return contactTypes[typeIndex++];
    }).toList();

    try {
      await _saveCustomContactStatuses(statuses);
      if (mounted) setState(() {});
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

  void _startInlineEdit([ContactStatus? status]) {
    setState(() {
      _editingStatus = status;
      _isEditingInline = true;
      _inlineController.text = status?.label ?? '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _inlineFocusNode.requestFocus();
      _inlineController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _inlineController.text.length,
      );
    });
  }

  Future<void> _saveInlineStatus() async {
    if (_isSavingInline) return;
    final label = _inlineController.text.trim();
    final editingStatus = _editingStatus;

    if (label.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isEditingInline = false;
        _editingStatus = null;
        _inlineController.clear();
      });
      return;
    }

    setState(() => _isSavingInline = true);

    final nextStatus = ContactStatus(
      editingStatus?.value ?? 'custom_${DateTime.now().microsecondsSinceEpoch}',
      label,
      editingStatus?.color ?? _automaticStatusColor(widget.stage),
      stage: widget.stage,
      icon:
          editingStatus?.icon ??
          (widget.stage == 'contact' ? Icons.label_outline_rounded : null),
      isSystem: false,
    );

    final previousStatuses = [..._customContactStatusesNotifier.value];
    final statuses = [...previousStatuses];
    final index = statuses.indexWhere((item) => item.value == nextStatus.value);
    if (index == -1) {
      statuses.add(nextStatus);
    } else {
      statuses[index] = nextStatus;
    }

    try {
      await _saveCustomContactStatuses(statuses);
      if (!mounted) return;
      setState(() {
        _isEditingInline = false;
        _isSavingInline = false;
        _editingStatus = null;
        _inlineController.clear();
      });
    } catch (error) {
      _customContactStatusesNotifier.value = previousStatuses;
      if (!mounted) return;
      setState(() => _isSavingInline = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Nie udało się zapisać: $error')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statuses = _statusesForStage(widget.stage);
    final customStatuses = statuses
        .where((status) => !status.isSystem)
        .toList();
    final statusTiles = widget.stage == 'contact_type'
        ? Column(
            children: [
              for (var index = 0; index < customStatuses.length; index++)
                DragTarget<int>(
                  onWillAcceptWithDetails: (details) => details.data != index,
                  onAcceptWithDetails: (details) {
                    _reorderContactType(details.data, index);
                  },
                  builder: (context, candidateData, rejectedData) {
                    final status = customStatuses[index];
                    return _StatusSettingTile(
                      key: ValueKey('status-${status.value}'),
                      status: status,
                      index: index,
                      stage: widget.stage,
                      isEditing:
                          _isEditingInline &&
                          _editingStatus?.value == status.value,
                      controller: _inlineController,
                      focusNode: _inlineFocusNode,
                      isSaving: _isSavingInline,
                      onSubmitted: _saveInlineStatus,
                      onEdit: () => _startInlineEdit(status),
                      onDelete: () => _deleteStatus(status),
                      canReorder: true,
                    );
                  },
                ),
            ],
          )
        : Column(
            children: [
              for (var index = 0; index < customStatuses.length; index++)
                _StatusSettingTile(
                  key: ValueKey('status-${customStatuses[index].value}'),
                  status: customStatuses[index],
                  index: index,
                  stage: widget.stage,
                  isEditing:
                      _isEditingInline &&
                      _editingStatus?.value == customStatuses[index].value,
                  controller: _inlineController,
                  focusNode: _inlineFocusNode,
                  isSaving: _isSavingInline,
                  onSubmitted: _saveInlineStatus,
                  onEdit: () => _startInlineEdit(customStatuses[index]),
                  onDelete: () => _deleteStatus(customStatuses[index]),
                  canReorder: false,
                ),
            ],
          );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (_inlineFocusNode.hasFocus) {
          _inlineFocusNode.unfocus();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.appColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          statusTiles,
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: _isEditingInline && _editingStatus == null
                ? _InlineStatusEditorTile(
                    controller: _inlineController,
                    focusNode: _inlineFocusNode,
                    isSaving: _isSavingInline,
                    stage: widget.stage,
                    onSubmitted: _saveInlineStatus,
                  )
                : _InlineStatusAddTile(
                    label: 'Dodaj problem',
                    onTap: () => _startInlineEdit(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatusSettingTile extends StatelessWidget {
  const _StatusSettingTile({
    super.key,
    required this.status,
    required this.index,
    required this.stage,
    required this.isEditing,
    required this.controller,
    required this.focusNode,
    required this.isSaving,
    required this.onSubmitted,
    required this.onEdit,
    required this.onDelete,
    required this.canReorder,
  });

  final ContactStatus status;
  final int index;
  final String stage;
  final bool isEditing;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSaving;
  final Future<void> Function() onSubmitted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool canReorder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: isEditing
          ? _InlineStatusEditorTile(
              controller: controller,
              focusNode: focusNode,
              isSaving: isSaving,
              stage: stage,
              onSubmitted: onSubmitted,
            )
          : Dismissible(
              key: ValueKey('status-dismiss-${status.value}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 18),
                decoration: BoxDecoration(
                  color: context.appColors.danger,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.delete_outline, color: Colors.white),
              ),
              onDismissed: (_) => onDelete(),
              child: Material(
                color: context.appColors.surface,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 0,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.appColors.border),
                    ),
                    child: Row(
                      children: [
                        if (canReorder)
                          LongPressDraggable<int>(
                            data: index,
                            feedback: const Material(
                              color: Colors.transparent,
                              child: _ContactTypeDragHandle(),
                            ),
                            childWhenDragging: const Opacity(
                              opacity: 0.35,
                              child: _ContactTypeDragHandle(),
                            ),
                            child: const _ContactTypeDragHandle(),
                          )
                        else
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 2,
                            ),
                            child: Icon(
                              Icons.label_outline_rounded,
                              color: context.appColors.textSecondary,
                              size: appIconSize,
                            ),
                          ),
                        const SizedBox(width: 12),
                        Container(
                          width: 1,
                          height: 26,
                          color: context.appColors.border,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            status.label,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ContactTypeDragHandle extends StatelessWidget {
  const _ContactTypeDragHandle();

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.drag_indicator_rounded,
      size: appIconSize,
      color: context.appColors.textSecondary.withValues(alpha: 0.45),
    );
  }
}

class _InlineStatusAddTile extends StatelessWidget {
  const _InlineStatusAddTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appColors.surfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.appColors.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.add,
                size: appIconSize,
                color: context.appColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineStatusEditorTile extends StatelessWidget {
  const _InlineStatusEditorTile({
    required this.controller,
    required this.focusNode,
    required this.isSaving,
    required this.stage,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSaving;
  final String stage;
  final Future<void> Function() onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: !isSaving,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
                hintText: 'Wpisz nazwę',
              ),
              onTapOutside: (_) => focusNode.unfocus(),
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
          if (isSaving)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }
}

class _AccountHeader extends StatefulWidget {
  const _AccountHeader({
    required this.name,
    required this.description,
    required this.onTap,
  });

  final String name;
  final String description;
  final VoidCallback onTap;

  @override
  State<_AccountHeader> createState() => _AccountHeaderState();
}

class _AccountHeaderState extends State<_AccountHeader> {
  late final Future<_AccountSummary> _summaryFuture = _loadSummary();

  Future<_AccountSummary> _loadSummary() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return const _AccountSummary.empty();
    final rows = await _supabase
        .from('contacts')
        .select('id, status')
        .eq('agent_id', user.id);
    final eventRows = await _fetchContactStatisticsEvents(userId: user.id);
    final countedContactIds = <String>{};
    final seenContactIds = <String>{};
    final meetingIds = <String>{};
    final signedContractIds = <String>{};
    var orphanSignedContracts = 0;
    for (final event in eventRows.where(
      (event) =>
          event.eventType == 'contact_created' ||
          event.eventType == 'meeting_scheduled' ||
          event.eventType == 'meeting_rescheduled' ||
          event.eventType == 'contract_signed',
    )) {
      if (seenContactIds.add(event.contactId) &&
          _contactEventCountsInStats(event)) {
        countedContactIds.add(event.contactId);
      }
      if (event.eventType == 'meeting_scheduled' ||
          event.eventType == 'meeting_rescheduled') {
        meetingIds.add(event.contactId);
      }
      if (event.eventType == 'contract_signed' &&
          _contactEventCountsInStats(event)) {
        if (event.contactId.isEmpty) {
          orphanSignedContracts++;
        } else {
          signedContractIds.add(event.contactId);
        }
      }
    }
    var contacts = 0;
    for (final rawRow in rows) {
      final row = rawRow as Map;
      final id = row['id']?.toString() ?? '';
      final status = row['status']?.toString() ?? '';
      if (!seenContactIds.contains(id) || countedContactIds.contains(id)) {
        contacts++;
      }
      if (status == 'scheduled_meeting' || status == 'meeting_scheduled') {
        meetingIds.add(id);
      }
      if (status == 'signed_contract') signedContractIds.add(id);
    }
    return _AccountSummary(
      contacts: contacts,
      meetings: meetingIds.length,
      signedContracts: signedContractIds.length + orphanSignedContracts,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('settings-profile-surface'),
      type: MaterialType.transparency,
      child: InkWell(
        key: const ValueKey('settings-profile'),
        borderRadius: BorderRadius.circular(8),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(
                      Icons.person,
                      color: context.appColors.brand,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: context.appColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        if (widget.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.description,
                            style: TextStyle(
                              color: context.appColors.textPrimary,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FutureBuilder<_AccountSummary>(
                future: _summaryFuture,
                builder: (context, snapshot) {
                  final summary =
                      snapshot.data ?? const _AccountSummary.empty();
                  return Row(
                    children: [
                      _AccountSummaryItem(
                        label: 'Zebrane kontakty',
                        value: summary.contacts,
                      ),
                      _AccountSummaryItem(
                        label: 'Umówione spotkania',
                        value: summary.meetings,
                      ),
                      _AccountSummaryItem(
                        label: 'Spisane umowy',
                        value: summary.signedContracts,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountSummary {
  const _AccountSummary({
    required this.contacts,
    required this.meetings,
    required this.signedContracts,
  });

  const _AccountSummary.empty()
    : contacts = 0,
      meetings = 0,
      signedContracts = 0;

  final int contacts;
  final int meetings;
  final int signedContracts;
}

class _AccountSummaryItem extends StatelessWidget {
  const _AccountSummaryItem({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _SettingsCategoryTile extends StatelessWidget {
  const _SettingsCategoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: ValueKey('settings-category-$title'),
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppSettingsPage extends StatelessWidget {
  const _AppSettingsPage({required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(context, AppBar(title: const Text('Ustawienia'))),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text('Ustawienia'),
      ),
      body: _PageShell(
        child: _centeredSettingsOptions(
          context,
          children: [
            _SettingsCategoryTile(
              title: 'Wygląd',
              icon: Icons.palette,
              subtitle: 'Tekst i animacje',
              onTap: () => _pushSettingsSubpage(
                context,
                const _AppearanceSettingsPage(),
              ),
            ),
            _SettingsCategoryTile(
              title: 'Dane i synchronizacja',
              icon: Icons.cloud_sync,
              subtitle: 'Zapisy offline',
              onTap: () =>
                  _pushSettingsSubpage(context, const _DataSyncSettingsPage()),
            ),
            _SettingsCategoryTile(
              title: 'Powiadomienia',
              icon: Icons.notifications,
              subtitle: 'Przypomnienia',
              onTap: () => _pushSettingsSubpage(
                context,
                const _NotificationSettingsPage(),
              ),
            ),
            _SettingsCategoryTile(
              title: 'Narzędzia',
              icon: Icons.calculate_outlined,
              subtitle: 'Kalkulatory i symulatory',
              showDivider: false,
              onTap: () =>
                  _pushSettingsSubpage(context, const _ToolsSettingsPage()),
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: context.appColors.danger,
                  textStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                onPressed: onSignOut,
                child: const Text('Wyloguj'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutesSettingsPage extends StatelessWidget {
  const _RoutesSettingsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(context, AppBar(title: const Text('Trasy'))),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text('Trasy'),
      ),
      body: const _PageShell(
        child: _SettingsInlineEmpty(text: 'Brak zapisanych tras.'),
      ),
    );
  }
}

class _DashboardLayoutSettingsPage extends StatefulWidget {
  const _DashboardLayoutSettingsPage();

  @override
  State<_DashboardLayoutSettingsPage> createState() =>
      _DashboardLayoutSettingsPageState();
}

class _DashboardLayoutSettingsPageState
    extends State<_DashboardLayoutSettingsPage> {
  late final String _key;
  _DashboardLayout? _layout;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _key = _dashboardLayoutKey();
    _loadDashboardLayout(_key).then((layout) {
      if (mounted) setState(() => _layout = layout);
    });
  }

  Future<void> _save(_DashboardLayout next) async {
    if (_saving) return;
    final previous = _layout;
    setState(() {
      _layout = next;
      _saving = true;
    });
    try {
      await _saveDashboardLayout(_key, next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _layout = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się zapisać ustawień.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout;
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(title: const Text('Ekran Główny')),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text('Ekran Główny'),
      ),
      body: layout == null
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: layout.order.length,
              itemBuilder: (context, index) {
                final id = layout.order[index];
                return ListTile(
                  key: ValueKey(id),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  title: Text(_dashboardSectionNames[id]!),
                  trailing: _requiredDashboardSections.contains(id)
                      ? const Tooltip(
                          message: 'Sekcja obowiązkowa',
                          child: Icon(Icons.lock),
                        )
                      : Switch(
                          activeThumbColor: context.appColors.brand,
                          value: !layout.hidden.contains(id),
                          onChanged: _saving
                              ? null
                              : (visible) {
                                  final hidden = Set<String>.of(layout.hidden);
                                  if (visible) {
                                    hidden.remove(id);
                                  } else {
                                    hidden.add(id);
                                  }
                                  _save(
                                    _DashboardLayout(
                                      order: List<String>.of(layout.order),
                                      hidden: hidden,
                                      collapsed: Set.of(layout.collapsed),
                                    ),
                                  );
                                },
                        ),
                );
              },
            ),
    );
  }
}

class _SettingsDetailPage extends StatelessWidget {
  const _SettingsDetailPage({
    required this.title,
    required this.icon,
    required this.children,
    this.separateChildren = false,
    this.borderlessChildren = const {},
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool separateChildren;
  final Set<int> borderlessChildren;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          centerTitle: false,
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Row(
            children: [
              Icon(icon, color: context.appColors.brand, size: appIconSize),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: context.appColors.brand, size: appIconSize),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      body: _PageShell(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 22),
          children: separateChildren
              ? [
                  for (var index = 0; index < children.length; index++) ...[
                    if (index > 0) const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: context.appColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: borderlessChildren.contains(index)
                            ? null
                            : Border.all(color: context.appColors.border),
                      ),
                      child: children[index],
                    ),
                  ],
                ]
              : [
                  Container(
                    decoration: BoxDecoration(
                      color: context.appColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.appColors.border),
                    ),
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < children.length;
                          index++
                        ) ...[
                          children[index],
                          if (index != children.length - 1)
                            Divider(height: 1, color: context.appColors.border),
                        ],
                      ],
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}

class _GoalPreviewTile extends StatelessWidget {
  const _GoalPreviewTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class NotSoldSettingsPage extends StatefulWidget {
  const NotSoldSettingsPage({super.key});

  @override
  State<NotSoldSettingsPage> createState() => _NotSoldSettingsPageState();
}

class _NotSoldSettingsPageState extends State<NotSoldSettingsPage> {
  late final Future<List<Contact>> _notSoldMeetingsFuture =
      _loadNotSoldMeetings();

  Future<List<Contact>> _loadNotSoldMeetings() async {
    final userId = _supabase.auth.currentUser?.id;
    final query = _supabase.from('contacts').select();
    final data = userId == null
        ? await query
        : await query.eq('agent_id', userId);
    final contacts = _contactsFromSupabaseData(data);
    return contacts
        .where(
          (contact) =>
              contact.status == 'meeting_done' &&
              contact.meetingResult == 'missed' &&
              contact.notInterestedReason.trim() == 'Nieodbyte',
        )
        .toList()
      ..sort((a, b) => _compareContactsByDateAndTime(a, b, newestFirst: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Nieodbyte',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text(
          'Nieodbyte',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: FutureBuilder<List<Contact>>(
          future: _notSoldMeetingsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final contacts = snapshot.data ?? const <Contact>[];
            if (contacts.isEmpty) {
              return const _SettingsInlineEmpty(
                text: 'Tutaj pojawią się spotkania oznaczone jako nieodbyte.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 28),
              itemCount: contacts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return _NotSoldMeetingTile(contact: contacts[index]);
              },
            );
          },
        ),
      ),
    );
  }
}

class _NotSoldMeetingTile extends StatelessWidget {
  const _NotSoldMeetingTile({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final reason = contact.notInterestedReason.trim().isEmpty
        ? 'Brak powodu'
        : contact.notInterestedReason.trim();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.borderStrong),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.appColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 14, color: context.appColors.border),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              reason,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HistorySettingsPage extends StatelessWidget {
  const HistorySettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          centerTitle: false,
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Historia',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text(
          'Historia',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 22),
          children: [_UnprocessedMeetingsList()],
        ),
      ),
    );
  }
}

class DeletedSettingsPage extends StatefulWidget {
  const DeletedSettingsPage({super.key});

  @override
  State<DeletedSettingsPage> createState() => _DeletedSettingsPageState();
}

class _DeletedSettingsPageState extends State<DeletedSettingsPage> {
  late Future<List<Contact>> _contactsFuture;

  @override
  void initState() {
    super.initState();
    _contactsFuture = _loadDeletedContacts();
  }

  Future<List<Contact>> _loadDeletedContacts() async {
    final userId = _supabase.auth.currentUser?.id;
    final contactsQuery = _supabase.from('contacts').select();
    final eventsQuery = _supabase
        .from('contact_events')
        .select('contact_id,event_type,created_at');
    final contactsData = userId == null
        ? await contactsQuery
        : await contactsQuery.eq('agent_id', userId);
    final eventsData = userId == null
        ? await eventsQuery
        : await eventsQuery.eq('agent_id', userId);
    final deletedIds = <String>{};
    for (final rawEvent in eventsData) {
      final event = Map<String, dynamic>.from(rawEvent);
      if (event['event_type'] == 'contact_hidden') {
        deletedIds.add(event['contact_id']?.toString() ?? '');
      }
    }
    final contacts =
        _contactsFromSupabaseData(
            contactsData,
          ).where((contact) => deletedIds.contains(contact.id)).toList()
          ..sort((a, b) {
            final first = a.archivedAt ?? a.createdAt;
            final second = b.archivedAt ?? b.createdAt;
            if (first == null && second == null) return 0;
            if (first == null) return 1;
            if (second == null) return -1;
            return second.compareTo(first);
          });
    return contacts;
  }

  Future<void> _restore(Contact contact) async {
    final restoreAsMeeting = _isMeetingStatus(contact.status);
    await _supabase
        .from('contacts')
        .update({
          'archived_at': null,
          'status': restoreAsMeeting ? 'scheduled_meeting' : 'contact',
        })
        .eq('id', contact.id);
    if (!mounted) return;
    final contacts = await _loadDeletedContacts();
    if (!mounted) return;
    setState(() {
      _contactsFuture = Future.value(contacts);
    });
  }

  Future<void> _deletePermanently(Contact contact) async {
    await _deleteContactPreservingStatistics(contact.id);
    if (!mounted) return;
    final contacts = await _loadDeletedContacts();
    if (!mounted) return;
    setState(() {
      _contactsFuture = Future.value(contacts);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Usunięte',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text(
          'Usunięte',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: FutureBuilder<List<Contact>>(
          future: _contactsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final contacts = snapshot.data ?? const <Contact>[];
            if (contacts.isEmpty) {
              return const _SettingsInlineEmpty(
                text: 'Brak usuniętych kontaktów.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 28),
              itemCount: contacts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return _ArchiveContactTile(
                  contact: contact,
                  selectionMode: false,
                  selected: false,
                  onToggle: () {},
                  onRestoreAsMeeting: () => _restore(contact),
                  onRestoreAsContact: () => _restore(contact),
                  onDeletePermanently: () => _deletePermanently(contact),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class FieldSettingsPage extends StatefulWidget {
  const FieldSettingsPage({super.key});

  @override
  State<FieldSettingsPage> createState() => _FieldSettingsPageState();
}

class _FieldSettingsPageState extends State<FieldSettingsPage> {
  late Future<List<_FieldSettingsLocality>> _localitiesFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _localitiesFuture = _loadFieldLocalities();
  }

  Future<List<_FieldSettingsLocality>> _loadFieldLocalities() async {
    final userId = _supabase.auth.currentUser?.id;
    final contactsQuery = _supabase.from('contacts').select();
    final productsQuery = _supabase
        .from('product_definitions')
        .select('id, slug, name, icon_key, color_hex')
        .order('sort_order');
    final addressProductsQuery = _supabase
        .from('field_address_products')
        .select(
          'id, product_id, latitude, longitude, map_address, note, created_at',
        );

    final contactsData = userId == null
        ? await contactsQuery
        : await contactsQuery.eq('agent_id', userId);
    final productsData = await productsQuery;
    final addressProductsData = userId == null
        ? await addressProductsQuery.order('created_at')
        : await addressProductsQuery.eq('agent_id', userId).order('created_at');

    final contacts = _contactsFromSupabaseData(contactsData)
        .where(
          (contact) =>
              contact.latitude != null ||
              contact.longitude != null ||
              contact.address.trim().isNotEmpty ||
              contact.mapAddress?.trim().isNotEmpty == true,
        )
        .toList();
    final products = (productsData as List)
        .map(
          (item) =>
              _FieldProductDefinition.fromMap(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.id.isNotEmpty)
        .toList();
    final productById = {
      for (final product in products.isEmpty ? _defaultFieldProducts : products)
        product.id: product,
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

    final localities = <String, _FieldSettingsLocalityBuilder>{};
    _FieldSettingsLocalityBuilder builderFor(String address) {
      final locality = _fieldLocalityFromAddress(address);
      if (locality.isEmpty) {
        return localities.putIfAbsent(
          'Bez miejscowości',
          () => _FieldSettingsLocalityBuilder(
            name: 'Bez miejscowości',
            postalCode: '',
          ),
        );
      }
      final postalCode = _fieldPostalCodeFromAddress(address);
      return localities.putIfAbsent(
        locality,
        () => _FieldSettingsLocalityBuilder(
          name: locality,
          postalCode: postalCode,
        ),
      )..usePostalCode(postalCode);
    }

    for (final contact in contacts) {
      final address = contact.mapAddress?.trim().isNotEmpty == true
          ? contact.mapAddress!.trim()
          : contact.address.trim();
      builderFor(address).contacts.add(contact);
    }
    for (final product in addressProducts) {
      builderFor(product.mapAddress).products.add(product);
    }
    for (final product in _localFieldImportProducts) {
      builderFor(product.mapAddress).importedProducts.add(product);
    }

    final result = localities.values.map((item) => item.build()).toList()
      ..sort((a, b) {
        final first = a.latestActivity ?? DateTime(1900);
        final second = b.latestActivity ?? DateTime(1900);
        final byDate = second.compareTo(first);
        if (byDate != 0) return byDate;
        return a.name.compareTo(b.name);
      });
    return result;
  }

  List<_FieldSettingsLocality> _filteredLocalities(
    List<_FieldSettingsLocality> localities,
  ) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return localities;
    return localities
        .where(
          (locality) =>
              locality.name.toLowerCase().contains(query) ||
              locality.postalCode.contains(query),
        )
        .toList();
  }

  void _openLocality(_FieldSettingsLocality locality) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FieldLocalitySettingsPage(locality: locality),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Teren',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text(
          'Teren',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: FutureBuilder<List<_FieldSettingsLocality>>(
          future: _localitiesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final localities = _filteredLocalities(
              snapshot.data ?? const <_FieldSettingsLocality>[],
            );
            return ListView(
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                _FieldSimpleSettingsTile(
                  key: const ValueKey('field-settings-routes'),
                  icon: Icons.route,
                  title: 'Trasy',
                  subtitle: 'Trasy przejazdu',
                  onTap: () => _pushSettingsSubpage(
                    context,
                    const _RoutesSettingsPage(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Wyszukaj miejscowość',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: context.appColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: context.appColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: context.appColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: context.appColors.brand),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (localities.isEmpty)
                  const _SettingsInlineEmpty(text: 'Brak miejscowości.')
                else
                  for (var index = 0; index < localities.length; index++) ...[
                    if (index > 0) const SizedBox(height: 8),
                    _FieldLocalitySettingsTile(
                      locality: localities[index],
                      onTap: () => _openLocality(localities[index]),
                    ),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FieldLocalitySettingsPage extends StatelessWidget {
  const _FieldLocalitySettingsPage({required this.locality});

  final _FieldSettingsLocality locality;

  @override
  Widget build(BuildContext context) {
    final stats = locality.stats;
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            locality.postalCode.isEmpty
                ? locality.name
                : '${locality.name}, ${locality.postalCode}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: Text(
          locality.postalCode.isEmpty
              ? locality.name
              : '${locality.name}, ${locality.postalCode}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _FieldLocalityStatChip(
                  label: 'Produkty',
                  value: stats.products.toString(),
                  icon: Icons.widgets_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Kontakty',
                  value: stats.contacts.toString(),
                  icon: Icons.person_outline,
                ),
                _FieldLocalityStatChip(
                  label: 'Umówione',
                  value: stats.meetings.toString(),
                  icon: Icons.event_available_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Karteczki',
                  value: stats.leaflets.toString(),
                  icon: Icons.sticky_note_2_outlined,
                ),
                _FieldLocalityStatChip(
                  label: 'Ważne',
                  value: stats.important.toString(),
                  icon: Icons.priority_high_rounded,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _FieldLocalitySettingsSection(
              title: 'Produkty',
              emptyText: 'Brak produktów.',
              children: [
                for (final product in locality.products)
                  _FieldProductSettingsTile(product: product),
                for (final product in locality.importedProducts)
                  _FieldImportedProductSettingsTile(product: product),
              ],
            ),
            const SizedBox(height: 16),
            _FieldLocalitySettingsSection(
              title: 'Kontakty',
              emptyText: 'Brak kontaktów.',
              children: [
                for (final contact in locality.contacts.where(
                  (contact) => !_isMeetingStatus(contact.status),
                ))
                  _FieldContactSettingsTile(contact: contact),
              ],
            ),
            const SizedBox(height: 16),
            _FieldLocalitySettingsSection(
              title: 'Umówione spotkania',
              emptyText: 'Brak umówionych spotkań.',
              children: [
                for (final contact in locality.contacts.where(
                  (contact) => _isMeetingStatus(contact.status),
                ))
                  _FieldContactSettingsTile(contact: contact),
              ],
            ),
            const SizedBox(height: 16),
            _FieldLocalitySettingsSection(
              title: 'Karteczki',
              emptyText: 'Brak karteczek.',
              children: [
                for (final product in locality.importedProducts.where(
                  (product) => product.isLeaflet,
                ))
                  _FieldImportedProductSettingsTile(product: product),
                for (final product in locality.products.where(
                  (product) => product.product?.slug == 'karteczka',
                ))
                  _FieldProductSettingsTile(product: product),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldSettingsLocalityBuilder {
  _FieldSettingsLocalityBuilder({
    required this.name,
    required this._postalCode,
  });

  final String name;
  String _postalCode;
  final List<Contact> contacts = [];
  final List<_FieldAddressProduct> products = [];
  final List<_FieldImportProductPoint> importedProducts = [];

  void usePostalCode(String value) {
    if (_postalCode.isEmpty && value.isNotEmpty) _postalCode = value;
  }

  _FieldSettingsLocality build() {
    return _FieldSettingsLocality(
      name: name,
      postalCode: _postalCode,
      contacts: contacts,
      products: products,
      importedProducts: importedProducts,
    );
  }
}

class _FieldSettingsLocality {
  const _FieldSettingsLocality({
    required this.name,
    required this.postalCode,
    required this.contacts,
    required this.products,
    required this.importedProducts,
  });

  final String name;
  final String postalCode;
  final List<Contact> contacts;
  final List<_FieldAddressProduct> products;
  final List<_FieldImportProductPoint> importedProducts;

  DateTime? get latestActivity {
    final dates = <DateTime>[
      for (final contact in contacts)
        if ((contact.archivedAt ?? contact.createdAt) != null)
          contact.archivedAt ?? contact.createdAt!,
      for (final product in products)
        if (product.createdAt != null) product.createdAt!,
      for (final product in importedProducts) product.addedAt,
    ]..sort();
    return dates.lastOrNull;
  }

  _FieldLocalityStats get stats {
    final group = _FieldLocalityGroup(name, [
      for (final contact in contacts)
        if (contact.latitude != null && contact.longitude != null)
          _FieldLocalityPoint(
            locality: name,
            point: LatLng(contact.latitude!, contact.longitude!),
            kind: _FieldLocalityPointKind.contact,
            contact: contact,
          ),
      for (final product in products)
        _FieldLocalityPoint(
          locality: name,
          point: LatLng(product.latitude, product.longitude),
          kind: _FieldLocalityPointKind.product,
          product: product,
        ),
      for (final product in importedProducts)
        _FieldLocalityPoint(
          locality: name,
          point: LatLng(product.latitude, product.longitude),
          kind: _FieldLocalityPointKind.importedProduct,
          importedProduct: product,
        ),
    ]);
    return group.stats;
  }
}

class _FieldLocalitySettingsTile extends StatelessWidget {
  const _FieldLocalitySettingsTile({
    required this.locality,
    required this.onTap,
  });

  final _FieldSettingsLocality locality;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.appColors.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_city_rounded,
                size: appIconSize,
                color: context.appColors.textSecondary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  locality.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (locality.postalCode.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  locality.postalCode,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLocalitySettingsSection extends StatelessWidget {
  const _FieldLocalitySettingsSection({
    required this.title,
    required this.emptyText,
    required this.children,
  });

  final String title;
  final String emptyText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ContactDetailsSectionTitle(title),
        const SizedBox(height: 8),
        if (children.isEmpty)
          _SettingsInlineEmpty(text: emptyText)
        else
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            children[index],
          ],
      ],
    );
  }
}

class _FieldContactSettingsTile extends StatelessWidget {
  const _FieldContactSettingsTile({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final title = contact.contactName.isEmpty
        ? 'Bez nazwy'
        : contact.contactName;
    final subtitle = _displayContactAddress(contact);
    return _FieldSimpleSettingsTile(
      icon: _isMeetingStatus(contact.status)
          ? Icons.event_available_outlined
          : Icons.person_outline,
      title: title,
      subtitle: subtitle,
      onTap: () => unawaited(
        showContactDetailsSheet(context, contact, allowMeetingActions: false),
      ),
    );
  }
}

class _FieldProductSettingsTile extends StatelessWidget {
  const _FieldProductSettingsTile({required this.product});

  final _FieldAddressProduct product;

  @override
  Widget build(BuildContext context) {
    final definition = product.product;
    return _FieldSimpleSettingsTile(
      icon: definition?.icon ?? Icons.category,
      iconColor: definition?.color ?? context.appColors.textSecondary,
      title: definition?.name ?? 'Produkt',
      subtitle: product.mapAddress,
      onTap: () => _showFieldProductPreview(context, product),
    );
  }
}

class _FieldImportedProductSettingsTile extends StatelessWidget {
  const _FieldImportedProductSettingsTile({required this.product});

  final _FieldImportProductPoint product;

  @override
  Widget build(BuildContext context) {
    return _FieldSimpleSettingsTile(
      icon: product.isLeaflet
          ? Icons.sticky_note_2_outlined
          : Icons.solar_power,
      iconColor: product.isLeaflet
          ? context.appColors.warning
          : context.appColors.brand,
      title: product.productIds.map(_fieldProductLabel).join(', '),
      subtitle: product.mapAddress,
      onTap: () => _showImportedFieldProductPreview(context, product),
    );
  }
}

class _FieldSimpleSettingsTile extends StatelessWidget {
  const _FieldSimpleSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.appColors.border),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: appIconSize,
                color: iconColor ?? context.appColors.textSecondary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showFieldProductPreview(
  BuildContext context,
  _FieldAddressProduct product,
) {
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
              product.product?.name ?? 'Produkt',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(product.mapAddress),
            if (product.note.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(product.note),
            ],
          ],
        ),
      ),
    ),
  );
}

void _showImportedFieldProductPreview(
  BuildContext context,
  _FieldImportProductPoint product,
) {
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
              product.productIds.map(_fieldProductLabel).join(', '),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(product.mapAddress),
            if (product.note.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(product.note),
            ],
          ],
        ),
      ),
    ),
  );
}

class ArchiveSettingsPage extends StatefulWidget {
  const ArchiveSettingsPage({super.key});

  @override
  State<ArchiveSettingsPage> createState() => _ArchiveSettingsPageState();
}

class _ArchiveSettingsData {
  const _ArchiveSettingsData({
    required this.meetings,
    required this.deletedContacts,
  });

  final List<Contact> meetings;
  final List<Contact> deletedContacts;

  List<Contact> get allContacts => [...meetings, ...deletedContacts];
}

class _ArchiveSettingsPageState extends State<ArchiveSettingsPage> {
  late Future<_ArchiveSettingsData> _archiveFuture;
  bool _selectionMode = false;
  final Set<String> _selectedContactIds = {};

  @override
  void initState() {
    super.initState();
    _archiveFuture = _loadArchiveData();
  }

  Future<_ArchiveSettingsData> _loadArchiveData() async {
    final userId = _supabase.auth.currentUser?.id;
    final query = _supabase.from('contacts').select();
    final eventsQuery = _supabase
        .from('contact_events')
        .select('contact_id,event_type,created_at');
    final data = userId == null
        ? await query
        : await query.eq('agent_id', userId);
    final eventsData = userId == null
        ? await eventsQuery
        : await eventsQuery.eq('agent_id', userId);
    final latestEventByContact = <String, Map<String, dynamic>>{};
    for (final rawEvent in eventsData) {
      final event = Map<String, dynamic>.from(rawEvent);
      final contactId = event['contact_id']?.toString() ?? '';
      if (contactId.isEmpty) continue;
      final previous = latestEventByContact[contactId];
      final eventDate = DateTime.tryParse(
        event['created_at']?.toString() ?? '',
      );
      final previousDate = DateTime.tryParse(
        previous?['created_at']?.toString() ?? '',
      );
      if (previous == null ||
          (eventDate != null &&
              (previousDate == null || eventDate.isAfter(previousDate)))) {
        latestEventByContact[contactId] = event;
      }
    }
    final allContacts = _contactsFromSupabaseData(data);
    final meetings = allContacts.where((contact) {
      final latestEvent = latestEventByContact[contact.id];
      final latestEventType = latestEvent?['event_type']?.toString();
      if (latestEventType == 'contact_hidden' ||
          latestEventType == 'meeting_missed' ||
          latestEventType == 'contact_archived') {
        return false;
      }
      return contact.archivedAt != null || contact.status == 'meeting_done';
    }).toList();
    final deletedContacts = allContacts.where((contact) {
      final latestEvent = latestEventByContact[contact.id];
      return latestEvent?['event_type']?.toString() == 'contact_hidden';
    }).toList();

    int compareByArchivedOrCreated(Contact a, Contact b) {
      final first = a.archivedAt ?? a.createdAt;
      final second = b.archivedAt ?? b.createdAt;
      if (first == null && second == null) return 0;
      if (first == null) return 1;
      if (second == null) return -1;
      return second.compareTo(first);
    }

    meetings.sort(compareByArchivedOrCreated);
    deletedContacts.sort(compareByArchivedOrCreated);
    return _ArchiveSettingsData(
      meetings: meetings,
      deletedContacts: deletedContacts,
    );
  }

  void _setSelectionMode(bool value) {
    setState(() {
      _selectionMode = value;
      if (!value) _selectedContactIds.clear();
    });
  }

  void _toggleContactSelection(Contact contact) {
    setState(() {
      if (_selectedContactIds.contains(contact.id)) {
        _selectedContactIds.remove(contact.id);
      } else {
        _selectedContactIds.add(contact.id);
      }
    });
  }

  void _selectAll(List<Contact> contacts) {
    setState(() {
      _selectedContactIds
        ..clear()
        ..addAll(contacts.map((contact) => contact.id));
    });
  }

  Future<void> _deleteSelectedContacts() async {
    if (!_selectionMode) {
      _setSelectionMode(true);
      return;
    }

    if (_selectedContactIds.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Zaznacz kontakty do usunięcia.')),
        );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć na zawsze?'),
        content: Text(
          'Te kontakty zostaną usunięte na zawsze. Tej akcji nie będzie można cofnąć.',
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.dangerFill,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tak'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final idsToDelete = _selectedContactIds.toList();
    try {
      for (final id in idsToDelete) {
        await _deleteContactPreservingStatistics(id);
      }
      if (!mounted) return;
      setState(() {
        _selectionMode = false;
        _selectedContactIds.clear();
        _archiveFuture = _loadArchiveData();
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              idsToDelete.length == 1
                  ? 'Kontakt został usunięty na zawsze.'
                  : 'Kontakty zostały usunięte na zawsze.',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Nie udało się usunąć kontaktów.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: _settingsAppBar(
        context,
        AppBar(
          leading: IconButton(
            tooltip: 'Wróć',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Spotkania',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            FutureBuilder<_ArchiveSettingsData>(
              future: _archiveFuture,
              builder: (context, snapshot) {
                final contacts =
                    snapshot.data?.allContacts ?? const <Contact>[];
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _selectionMode
                      ? TextButton(
                          key: const ValueKey('select_all_archive_contacts'),
                          onPressed: contacts.isEmpty
                              ? null
                              : () => _selectAll(contacts),
                          child: const Text('Zaznacz wszystkie'),
                        )
                      : const SizedBox.shrink(
                          key: ValueKey('archive_no_select_all'),
                        ),
                );
              },
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: _selectionMode
                    ? context.appColors.danger.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: IconButton(
                tooltip: _selectionMode
                    ? 'Usuń zaznaczone'
                    : 'Zaznacz do usunięcia',
                onPressed: _deleteSelectedContacts,
                color: _selectionMode
                    ? context.appColors.danger
                    : context.appColors.textPrimary,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    _selectionMode
                        ? Icons.delete_forever_outlined
                        : Icons.delete_outline,
                    key: ValueKey(_selectionMode),
                  ),
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.appColors.border,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _settingsBottomBar(
        context,
        title: const Text(
          'Spotkania',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _PageShell(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            const _UnprocessedMeetingsList(),
            const SizedBox(height: 18),
            FutureBuilder<_ArchiveSettingsData>(
              future: _archiveFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data =
                    snapshot.data ??
                    const _ArchiveSettingsData(
                      meetings: [],
                      deletedContacts: [],
                    );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _ContactDetailsSectionTitle('Spotkania'),
                    const SizedBox(height: 8),
                    if (data.meetings.isEmpty)
                      const _SettingsInlineEmpty(text: 'Brak spotkań.')
                    else
                      for (
                        var index = 0;
                        index < data.meetings.length;
                        index++
                      ) ...[
                        if (index > 0) const SizedBox(height: 8),
                        _ArchiveContactTile(
                          contact: data.meetings[index],
                          selectionMode: _selectionMode,
                          selected: _selectedContactIds.contains(
                            data.meetings[index].id,
                          ),
                          onToggle: () =>
                              _toggleContactSelection(data.meetings[index]),
                          onRestoreAsMeeting: () =>
                              _confirmAndRestoreArchivedContact(
                                data.meetings[index],
                                asMeeting: true,
                              ),
                          onRestoreAsContact: () =>
                              _confirmAndRestoreArchivedContact(
                                data.meetings[index],
                                asMeeting: false,
                              ),
                          onDeletePermanently: () =>
                              _deleteArchivedContact(data.meetings[index]),
                        ),
                      ],
                    const SizedBox(height: 18),
                    const _ContactDetailsSectionTitle('Kontakty'),
                    const SizedBox(height: 8),
                    if (data.deletedContacts.isEmpty)
                      const _SettingsInlineEmpty(
                        text: 'Brak usuniętych kontaktów.',
                      )
                    else
                      for (
                        var index = 0;
                        index < data.deletedContacts.length;
                        index++
                      ) ...[
                        if (index > 0) const SizedBox(height: 8),
                        _ArchiveContactTile(
                          contact: data.deletedContacts[index],
                          selectionMode: _selectionMode,
                          selected: _selectedContactIds.contains(
                            data.deletedContacts[index].id,
                          ),
                          onToggle: () => _toggleContactSelection(
                            data.deletedContacts[index],
                          ),
                          onRestoreAsMeeting: () =>
                              _confirmAndRestoreArchivedContact(
                                data.deletedContacts[index],
                                asMeeting: true,
                              ),
                          onRestoreAsContact: () =>
                              _confirmAndRestoreArchivedContact(
                                data.deletedContacts[index],
                                asMeeting: false,
                              ),
                          onDeletePermanently: () => _deleteArchivedContact(
                            data.deletedContacts[index],
                          ),
                        ),
                      ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndRestoreArchivedContact(
    Contact contact, {
    required bool asMeeting,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Czy aby na pewno?'),
        content: Text(
          asMeeting
              ? 'Statystyka odbytego spotkania zostanie cofnięta.'
              : 'Statystyka odbytego spotkania zostanie zachowana.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tak'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _restoreArchivedContact(contact, asMeeting: asMeeting);
    }
  }

  Future<void> _restoreArchivedContact(
    Contact contact, {
    required bool asMeeting,
  }) async {
    final restoreMeeting = asMeeting && contact.status == 'meeting_done';
    final restorePayload = <String, dynamic>{
      'archived_at': null,
      'status': restoreMeeting ? 'scheduled_meeting' : 'contact',
      'meeting_result': null,
      'not_interested_reason': null,
    };
    if (!restoreMeeting) {
      restorePayload.addAll({
        'contact_date': null,
        'contact_time': null,
        'meeting_time': null,
      });
    }

    try {
      final updatedData = await _supabase
          .from('contacts')
          .update(restorePayload)
          .eq('id', contact.id)
          .select()
          .single();
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      if (restoreMeeting) {
        await _supabase
            .from('contact_events')
            .delete()
            .eq('contact_id', contact.id)
            .inFilter('event_type', [
              'meeting_not_sold',
              'meeting_missed',
              'contract_signed',
            ]);
      }
      try {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'contact_restored_from_archive',
          eventNote: restoreMeeting
              ? 'Przywrócono spotkanie z archiwum do umówionych spotkań.'
              : 'Przywrócono kontakt z archiwum do kontaktów.',
          metadata: {
            'previous_status': contact.status,
            'next_status': updatedContact.status,
          },
        );
      } catch (_) {
        // Przywrócenie kontaktu nie może być blokowane przez historię zdarzeń.
      }
      if (!mounted) return;
      final archiveData = await _loadArchiveData();
      if (!mounted) return;
      setState(() {
        _archiveFuture = Future.value(archiveData);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kontakt przywrócony z archiwum.')),
        );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Nie udało się przywrócić: $error')),
        );
    }
  }

  Future<void> _deleteArchivedContact(Contact contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć na zawsze?'),
        content: Text(
          'Kontakt zostanie usunięty na zawsze. Tej akcji nie będzie można cofnąć.',
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.dangerFill,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _deleteContactPreservingStatistics(contact.id);
      if (!mounted) return;
      final archiveData = await _loadArchiveData();
      if (!mounted) return;
      setState(() {
        _archiveFuture = Future.value(archiveData);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kontakt usunięty na zawsze.')),
        );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _showArchivedContactHistory(Contact contact) async {
    await showContactDetailsSheet(context, contact, allowMeetingActions: false);
  }
}

class _ArchiveContactTile extends StatelessWidget {
  const _ArchiveContactTile({
    required this.contact,
    required this.selectionMode,
    required this.selected,
    required this.onToggle,
    required this.onRestoreAsMeeting,
    required this.onRestoreAsContact,
    required this.onDeletePermanently,
  });

  final Contact contact;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onRestoreAsMeeting;
  final VoidCallback onRestoreAsContact;
  final VoidCallback onDeletePermanently;

  Future<void> _showArchiveActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.event_available_outlined),
              title: const Text('Przywróć jako spotkanie'),
              onTap: () => Navigator.pop(context, 'restore_meeting'),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Przywróć jako kontakt'),
              onTap: () => Navigator.pop(context, 'restore_contact'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined),
              iconColor: context.appColors.danger,
              textColor: context.appColors.danger,
              title: const Text('Usuń na stałe'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case 'restore_meeting':
        onRestoreAsMeeting();
      case 'restore_contact':
        onRestoreAsContact();
      case 'delete':
        onDeletePermanently();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawReason = contact.notInterestedReason.trim().isNotEmpty
        ? contact.notInterestedReason.trim()
        : contact.status;
    final reason = rawReason.split('|').first.trim();
    final name = contact.contactName.isEmpty
        ? 'Bez nazwy'
        : contact.contactName;
    final address = _displayContactAddress(contact);
    final note = contact.note.trim().isEmpty
        ? 'Brak notatki'
        : _archiveTileNoteLabel(contact.note);
    final meetingDateTime = _archiveMeetingDateTimeLabel(contact);

    return Material(
      color: context.appColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: selectionMode ? onToggle : null,
        onLongPress: selectionMode
            ? onToggle
            : () => _showArchiveActions(context),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? context.appColors.danger.withValues(alpha: 0.06)
                : context.appColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? context.appColors.danger
                  : context.appColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: selectionMode
                        ? Padding(
                            key: const ValueKey('archive_checkbox'),
                            padding: const EdgeInsets.only(right: 8),
                            child: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: appIconSize,
                              color: selected
                                  ? context.appColors.danger
                                  : context.appColors.textSecondary,
                            ),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('archive_no_checkbox'),
                          ),
                  ),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          reason,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: context.appColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 7),
                child: Divider(height: 1, color: context.appColors.border),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (meetingDateTime.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Container(
                      width: 1,
                      height: 18,
                      color: context.appColors.border,
                    ),
                    const SizedBox(width: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 118),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          meetingDateTime,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _archiveMeetingDateTimeLabel(Contact contact) {
  if (contact.contactDate == null) return '';
  if (contact.contactTime.isEmpty) return _shortDate(contact.contactDate!);
  return _displayDateTime(contact.contactDate!, contact.contactTime);
}

String _archiveTileNoteLabel(String note) {
  return note.trim().replaceAll(RegExp(r'\bNotatka:\s*'), '');
}

class _UnprocessedMeetingsList extends StatefulWidget {
  const _UnprocessedMeetingsList();

  @override
  State<_UnprocessedMeetingsList> createState() =>
      _UnprocessedMeetingsListState();
}

class _UnprocessedMeetingsListState extends State<_UnprocessedMeetingsList> {
  late Future<List<Contact>> _meetingsFuture;

  @override
  void initState() {
    super.initState();
    _meetingsFuture = _fetchMeetings().timeout(_manualRefreshTimeout);
    _contactsRefreshNotifier.addListener(_onMeetingsChanged);
    _statsRefreshNotifier.addListener(_onMeetingsChanged);
  }

  @override
  void dispose() {
    _contactsRefreshNotifier.removeListener(_onMeetingsChanged);
    _statsRefreshNotifier.removeListener(_onMeetingsChanged);
    super.dispose();
  }

  void _onMeetingsChanged() => unawaited(_reload());

  Future<List<Contact>> _fetchMeetings() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return [];
    final data = await _supabase
        .from('contacts')
        .select()
        .eq('agent_id', userId)
        .isFilter('archived_at', null);
    final contacts = _contactsFromSupabaseData(data);
    return contacts.where(_isUnprocessedMeeting).toList()
      ..sort((a, b) => _compareContactsByDateAndTime(a, b, newestFirst: true));
  }

  Future<void> _reload() async {
    try {
      final meetings = await _fetchMeetings().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _meetingsFuture = Future.value(meetings));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Contact>>(
      future: _meetingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ContactDetailsSectionTitle('Zaległe spotkania'),
              Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }

        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ContactDetailsSectionTitle('Zaległe spotkania'),
              const SizedBox(height: 8),
              const Text('Nie udało się pobrać zaległych spotkań.'),
              TextButton.icon(
                onPressed: () => setState(() {
                  _meetingsFuture = _fetchMeetings().timeout(
                    _manualRefreshTimeout,
                  );
                }),
                icon: const Icon(Icons.refresh),
                label: const Text('Spróbuj ponownie'),
              ),
            ],
          );
        }

        final meetings = snapshot.data ?? [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ContactDetailsSectionTitle(
              'Zaległe spotkania (${meetings.length})',
            ),
            const SizedBox(height: 8),
            if (meetings.isEmpty)
              const _SettingsInlineEmpty(text: 'Brak zaległych spotkań.')
            else
              _ExpandableMeetingDays(
                meetings: meetings,
                overdueOnly: true,
                scrollable: false,
                onChanged: (_) => unawaited(_reload()),
              ),
          ],
        );
      },
    );
  }
}

class _ExpandableSettingsSection extends StatelessWidget {
  const _ExpandableSettingsSection({
    required this.title,
    required this.text,
    required this.icon,
    required this.isExpanded,
    required this.onTap,
    required this.children,
  });

  final String title;
  final String text;
  final IconData icon;
  final bool isExpanded;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: context.appColors.borderStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: context.appColors.brand, size: appIconSize),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          text,
                          style: TextStyle(
                            color: context.appColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: context.appColors.textSecondary,
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 180),
                sizeCurve: Curves.easeOutCubic,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsInlineEmpty extends StatelessWidget {
  const _SettingsInlineEmpty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: TextStyle(color: context.appColors.textSecondary));
  }
}

class _UnprocessedMeetingsPopup extends StatefulWidget {
  const _UnprocessedMeetingsPopup();

  @override
  State<_UnprocessedMeetingsPopup> createState() =>
      _UnprocessedMeetingsPopupState();
}

class _UnprocessedMeetingsPopupState extends State<_UnprocessedMeetingsPopup> {
  late Future<List<Contact>> _meetingsFuture;

  @override
  void initState() {
    super.initState();
    _meetingsFuture = _fetchMeetings();
  }

  Future<List<Contact>> _fetchMeetings() async {
    final contacts = await _fetchActiveContacts();
    return contacts.where(_isUnprocessedMeeting).toList()
      ..sort((a, b) => _compareContactsByDateAndTime(a, b, newestFirst: true));
  }

  Future<void> _reload() async {
    final meetings = await _fetchMeetings();
    if (!mounted) return;
    setState(() => _meetingsFuture = Future.value(meetings));
    _unprocessedMeetingsNotifier.value = meetings.length;
  }

  Future<void> _postponeAllNextWeek(List<Contact> meetings) async {
    final nextWeek = DateTime.now().add(const Duration(days: 7));
    for (final meeting in meetings) {
      await _postponeUnprocessedMeeting(context, meeting, nextWeek);
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 390,
        maxHeight: MediaQuery.sizeOf(context).height - 100,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.appColors.borderStrong),
        ),
        child: FutureBuilder<List<Contact>>(
          future: _meetingsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(22),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final meetings = snapshot.data ?? [];
            if (meetings.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Do przerobienia',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Zamknij',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Nie masz nierozliczonych spotkań.',
                      style: TextStyle(color: context.appColors.textSecondary),
                    ),
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Nierozliczone spotkania (${meetings.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Zamknij',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _postponeAllNextWeek(meetings),
                    icon: const Icon(Icons.update_outlined),
                    label: const Text('Przenieś wszystkie na przyszły tydzień'),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          for (var index = 0; index < meetings.length; index++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: index == meetings.length - 1 ? 0 : 8,
                              ),
                              child: _UnprocessedMeetingDecisionTile(
                                contact: meetings[index],
                                onChanged: _reload,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _UnprocessedMeetingDecisionTile extends StatelessWidget {
  const _UnprocessedMeetingDecisionTile({
    required this.contact,
    required this.onChanged,
  });

  final Contact contact;
  final Future<void> Function() onChanged;

  String get _timeText {
    if (contact.contactTime.length >= 5) {
      return contact.contactTime.substring(0, 5);
    }
    return contact.contactTime.isEmpty ? '--:--' : contact.contactTime;
  }

  String get _dateText {
    if (contact.contactDate == null) return 'Bez daty';
    return '${_shortDate(contact.contactDate!)} | ${_weekdayNameFull(contact.contactDate!)}';
  }

  Future<void> _run(Future<void> Function() action) async {
    await action();
    await onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: context.appColors.brandSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _timeText,
                  style: TextStyle(
                    color: context.appColors.brand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  contact.contactName.isEmpty
                      ? 'Bez nazwy'
                      : contact.contactName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _dateText,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _DecisionChip(
                label: 'Spisana umowa',
                color: context.appColors.success,
                onTap: () =>
                    _run(() => _sellUnprocessedMeeting(context, contact)),
              ),
              _DecisionChip(
                label: 'Nie sprzedane',
                color: const Color(0xFFF0A202),
                onTap: () => _run(
                  () => _finishNotSoldMeetingFromDashboard(context, contact),
                ),
              ),
              _DecisionChip(
                label: 'Przełóż',
                color: context.appColors.info,
                onTap: () => _run(
                  () => _postponeUnprocessedMeetingWithPicker(context, contact),
                ),
              ),
              _DecisionChip(
                label: 'Do kontaktu',
                color: context.appColors.brand,
                onTap: () => _run(
                  () => _returnUnprocessedMeetingToContact(context, contact),
                ),
              ),
              _DecisionChip(
                label: 'Usuń',
                color: context.appColors.danger,
                onTap: () =>
                    _run(() => _deleteUnprocessedMeeting(context, contact)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DecisionChip extends StatelessWidget {
  const _DecisionChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: color, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _sellUnprocessedMeeting(
  BuildContext context,
  Contact contact,
) async {
  await _recordSignedContract(contact);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text('Umowa została zapisana.')));
}

Future<void> _postponeUnprocessedMeetingWithPicker(
  BuildContext context,
  Contact contact,
) async {
  final selected = await _askPostponedDateTime(context, contact);

  if (selected == null) return;
  if (!context.mounted) return;
  await _postponeUnprocessedMeeting(context, contact, selected);
}

Future<void> _postponeUnprocessedMeeting(
  BuildContext context,
  Contact contact,
  DateTime date,
) async {
  await _supabase
      .from('contacts')
      .update({
        'status': 'scheduled_meeting',
        'contact_date': _dateOnly(date),
        'contact_time': _timeFromDateTime(date),
        'meeting_time': _timeFromDateTime(date),
        'contact_notification': null,
        'note': _mergeContactNote(
          contact.note,
          'Przełożone na ${_shortDate(date)} (${_weekdayName(date)}) o ${_shortTimeFromDateTime(date)}.',
        ),
      })
      .eq('id', contact.id);
  await _logContactEvent(
    contact: contact,
    eventType: 'meeting_rescheduled',
    eventNote: 'Spotkanie przełożone na ${_shortDate(date)}.',
    metadata: {
      'contact_date': _dateOnly(date),
      if (contact.contactDate != null)
        'previous_contact_date': _dateOnly(contact.contactDate!),
      'contact_time': _timeFromDateTime(date),
    },
  );
}

Future<DateTime?> _askPostponedDateTime(
  BuildContext context,
  Contact contact,
) async {
  final initialDate = contact.contactDate ?? DateTime.now();
  final earliest = DateTime.now().subtract(const Duration(days: 365));
  final latest = DateTime.now().add(const Duration(days: 730));
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: initialDate.isBefore(earliest) ? initialDate : earliest,
    lastDate: initialDate.isAfter(latest) ? initialDate : latest,
  );
  if (pickedDate == null || !context.mounted) return null;

  final pickedTime = await showTimePicker(
    context: context,
    initialTime: _timeOfDayFromContact(contact.contactTime),
  );
  if (pickedTime == null) return null;

  return DateTime(
    pickedDate.year,
    pickedDate.month,
    pickedDate.day,
    pickedTime.hour,
    pickedTime.minute,
  );
}

TimeOfDay _timeOfDayFromContact(String value) {
  final parts = value.split(':');
  return TimeOfDay(
    hour: parts.isNotEmpty ? int.tryParse(parts[0]) ?? 18 : 18,
    minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
  );
}

String _timeFromDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute:00';
}

String _shortTimeFromDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

Future<DateTime> _nextSalesDayAfter(
  DateTime date, {
  required int ordinal,
}) async {
  var found = 0;
  for (var offset = 1; offset <= 60; offset++) {
    final candidate = date.add(Duration(days: offset));
    final dayKind = await _calendarDayKindForDate(candidate);
    if (dayKind == _CalendarDayKind.sales ||
        dayKind == _CalendarDayKind.mixed) {
      found++;
      if (found == ordinal) return candidate;
    }
  }
  return date.add(Duration(days: ordinal * 2));
}

class _NotSoldDecision {
  const _NotSoldDecision({
    required this.reason,
    required this.note,
    required this.saveMeetingAsContact,
    this.followUpDate,
  });

  final String reason;
  final String note;
  final bool saveMeetingAsContact;
  final DateTime? followUpDate;
}

Future<_NotSoldDecision?> _askNotSoldDecision(BuildContext context) async {
  String selectedReason = _notSoldReasons.first;
  final noteController = TextEditingController();
  bool scheduleFollowUp = false;
  bool saveMeetingAsContact = false;
  DateTime? followUpDate;

  final result = await showDialog<_NotSoldDecision>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          title: const Center(child: Text('Brak sprzedaży')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Powód'),
                items: [
                  for (final reason in _notSoldReasons)
                    DropdownMenuItem(value: reason, child: Text(reason)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setDialogState(() {
                    selectedReason = value;
                    if (value == 'Przełożone') {
                      scheduleFollowUp = true;
                      final tomorrow = DateTime.now().add(
                        const Duration(days: 1),
                      );
                      followUpDate = DateTime(
                        tomorrow.year,
                        tomorrow.month,
                        tomorrow.day,
                        18,
                      );
                    } else {
                      scheduleFollowUp = false;
                      followUpDate = null;
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                minLines: 8,
                maxLines: 12,
                decoration: const InputDecoration(
                  labelText: 'Wnioski',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () => setDialogState(
                    () => saveMeetingAsContact = !saveMeetingAsContact,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: EdgeInsets.zero,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: saveMeetingAsContact,
                          onChanged: (value) => setDialogState(
                            () => saveMeetingAsContact = value ?? false,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Text(
                          'Zapisz kontakt',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 0),
              if (selectedReason == 'Przełożone') ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final today = DateTime.now();
                          final todayOnly = DateTime(
                            today.year,
                            today.month,
                            today.day,
                          );
                          final picked = await showDatePicker(
                            context: context,
                            initialDate:
                                followUpDate ??
                                todayOnly.add(const Duration(days: 1)),
                            firstDate: todayOnly,
                            lastDate: todayOnly.add(const Duration(days: 730)),
                          );
                          if (picked == null) return;
                          final currentTime =
                              followUpDate ??
                              todayOnly.add(const Duration(days: 1));
                          final nextDate = DateTime(
                            picked.year,
                            picked.month,
                            picked.day,
                            currentTime.hour,
                            currentTime.minute,
                          );
                          setDialogState(() => followUpDate = nextDate);
                        },
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          followUpDate == null
                              ? 'Data'
                              : _shortDate(followUpDate!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: followUpDate == null
                                ? const TimeOfDay(hour: 18, minute: 0)
                                : TimeOfDay.fromDateTime(followUpDate!),
                          );
                          if (picked == null) return;
                          final base =
                              followUpDate ??
                              DateTime.now().add(const Duration(days: 1));
                          setDialogState(
                            () => followUpDate = DateTime(
                              base.year,
                              base.month,
                              base.day,
                              picked.hour,
                              picked.minute,
                            ),
                          );
                        },
                        icon: const Icon(Icons.schedule),
                        label: Text(
                          followUpDate == null
                              ? 'Godzina'
                              : _timeOnly(
                                  TimeOfDay.fromDateTime(followUpDate!),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.appColors.dangerFill,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Anuluj'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: scheduleFollowUp && followUpDate == null
                        ? null
                        : () => Navigator.pop(
                            context,
                            _NotSoldDecision(
                              reason: selectedReason,
                              note: noteController.text.trim(),
                              saveMeetingAsContact: saveMeetingAsContact,
                              followUpDate: followUpDate,
                            ),
                          ),
                    icon: const Icon(Icons.check),
                    label: const Text('Zapisz'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );

  // Let the dialog finish its route transition before disposing the field.
  await Future<void>.delayed(const Duration(milliseconds: 250));
  noteController.dispose();
  return result;
}

Future<Contact?> _finishNotSoldMeetingFromDashboard(
  BuildContext context,
  Contact contact,
) async {
  final decision = await _askNotSoldDecision(context);
  if (decision == null || !context.mounted) return null;

  final noteText = decision.note;
  final noteSummary = _notSoldNoteSummary(noteText);
  final reasonSummary = _meetingReasonSummaryGlobal(decision.reason, noteText);

  final note = noteSummary;
  final followUpDate = decision.followUpDate;
  final isRescheduled = decision.reason == 'Przełożone';
  final isMissedReason = _isMissedMeetingReason(decision.reason);
  final saveMeetingAsContact = decision.saveMeetingAsContact;

  try {
    final updatedData = await _supabase
        .from('contacts')
        .update({
          'status': isRescheduled
              ? 'scheduled_meeting'
              : saveMeetingAsContact || followUpDate == null
              ? 'meeting_done'
              : 'contact',
          'meeting_result': isRescheduled
              ? null
              : isMissedReason
              ? 'missed'
              : 'not_interested',
          'not_interested_reason': reasonSummary.isEmpty
              ? decision.reason
              : reasonSummary,
          'contact_notification':
              isRescheduled || saveMeetingAsContact || followUpDate == null
              ? null
              : _dateOnly(followUpDate),
          'contact_date': isRescheduled ? _dateOnly(followUpDate!) : null,
          'contact_time': isRescheduled
              ? _timeOnly(TimeOfDay.fromDateTime(followUpDate!))
              : null,
          'meeting_time': isRescheduled
              ? _timeOnly(TimeOfDay.fromDateTime(followUpDate!))
              : null,
          'note': note,
          'archived_at': isRescheduled || followUpDate != null
              ? null
              : DateTime.now().toIso8601String(),
        })
        .eq('id', contact.id)
        .select()
        .single()
        .timeout(_manualRefreshTimeout);

    final updatedContact = Contact.fromMap(
      Map<String, dynamic>.from(updatedData),
    );

    await _logContactEvent(
      contact: contact,
      eventType: isRescheduled
          ? 'meeting_rescheduled'
          : isMissedReason
          ? 'meeting_missed'
          : 'meeting_not_sold',
      eventNote: isRescheduled
          ? 'Ponownie umówiono spotkanie.'
          : isMissedReason
          ? 'Spotkanie nieodbyte.'
          : followUpDate == null
          ? 'Spotkanie niesprzedane: ${decision.reason}.'
          : 'Spotkanie niesprzedane: ${decision.reason}. Zaplanowano ponowny kontakt.',
      metadata: {
        'reason': decision.reason,
        'note': noteText,
        if (followUpDate != null) 'follow_up_date': _dateOnly(followUpDate),
        if (contact.contactDate != null)
          'contact_date': _dateOnly(contact.contactDate!),
        'contact_time': contact.contactTime,
      },
    ).timeout(_manualRefreshTimeout);
    if (saveMeetingAsContact && !isRescheduled) {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        final savedData = await _supabase
            .from('contacts')
            .insert({
              'agent_id': user.id,
              'contact_name': contact.contactName,
              'phone': contact.phone,
              'address': contact.address,
              'note': contact.note,
              'status': 'contact',
              'contact_type': contact.contactType,
              'custom_data': {
                ...contact.customData,
                'contact_icon': ContactAppearance.forContact(contact).toJson(),
              },
              'latitude': contact.latitude,
              'longitude': contact.longitude,
              'map_address': contact.mapAddress,
              'meeting_result': null,
              'archived_at': null,
            })
            .select()
            .single()
            .timeout(_manualRefreshTimeout);
        final savedContact = Contact.fromMap(
          Map<String, dynamic>.from(savedData),
        );
        await _logContactEvent(
          contact: savedContact,
          eventType: 'contact_created',
          eventNote: 'Zachowano kontakt po spotkaniu.',
          metadata: {'source_meeting_id': contact.id},
        ).timeout(_manualRefreshTimeout);
      }
    }
    return updatedContact;
  } catch (error) {
    if (!context.mounted) return null;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Nie udało się zapisać wyniku: $error')),
      );
    return null;
  }
}

String _meetingReasonSummaryGlobal(String reason, String note) {
  final trimmedNote = note.trim();
  if (trimmedNote.isEmpty) return reason;
  return '$reason | Notatka: $trimmedNote';
}

String _notSoldNoteSummary(String note) {
  final trimmedNote = note.trim();
  if (trimmedNote.isEmpty) return '';
  return 'Notatka: $trimmedNote';
}

Future<void> _returnUnprocessedMeetingToContact(
  BuildContext context,
  Contact contact,
) async {
  await _supabase
      .from('contacts')
      .update({
        'status': 'contact',
        'contact_status': null,
        'contact_date': null,
        'contact_time': null,
        'meeting_time': null,
        'contact_notification': null,
        'note': _mergeContactNote(
          contact.note,
          'Nierozliczone spotkanie przeniesione do kontaktów.',
        ),
      })
      .eq('id', contact.id);
}

Future<void> _deleteUnprocessedMeeting(
  BuildContext context,
  Contact contact,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Usunąć spotkanie?'),
      content: const Text(
        'Kontakt zniknie z aktywnych list, ale zostanie w historii.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.appColors.dangerFill,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Usuń'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;
  await _deleteContactPreservingStatistics(contact.id);
}

String _mergeContactNote(String currentNote, String addition) {
  final trimmed = currentNote.trim();
  if (trimmed.isEmpty) return addition;
  return '$trimmed\n$addition';
}

class _SettingsInfoCard extends StatelessWidget {
  const _SettingsInfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.appColors.brand, size: appIconSize),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(color: context.appColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnprocessedMeetingTile extends StatelessWidget {
  const _UnprocessedMeetingTile({
    required this.contact,
    required this.onChanged,
  });

  final Contact contact;
  final VoidCallback onChanged;

  String get _dateText {
    if (contact.contactDate == null) return 'Bez daty';
    return '${_shortDate(contact.contactDate!)} | ${_weekdayNameFull(contact.contactDate!)}';
  }

  String get _timeText {
    if (contact.contactTime.length >= 5) {
      return contact.contactTime.substring(0, 5);
    }
    return contact.contactTime.isEmpty ? '--:--' : contact.contactTime;
  }

  @override
  Widget build(BuildContext context) {
    final status = _statusByValue(contact.status);
    final note = contact.note.trim();

    return Material(
      color: context.appColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: context.appColors.borderStrong),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final updatedContact = await showContactDetailsSheet(
            context,
            contact,
          );
          if (updatedContact != null &&
              (updatedContact.status != contact.status ||
                  updatedContact.contactStatus != contact.contactStatus)) {
            await _hideContactFromActiveWork(
              updatedContact,
              'Kontakt przerobiony z poziomu historii.',
            );
            _statsRefreshNotifier.value++;
          }
          onChanged();
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: status.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: status.color.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Text(
                      _timeText,
                      style: TextStyle(
                        color: status.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      contact.contactName.isEmpty
                          ? 'Bez nazwy'
                          : contact.contactName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: status.color),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '$_dateText · ${status.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 6),
                Divider(height: 1, color: context.appColors.border),
                const SizedBox(height: 6),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = _SettingsBaseRow(
      icon: icon,
      label: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.edit,
              size: appIconSize,
              color: context.appColors.textSecondary,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: row,
    );
  }
}

class _SettingsChoiceOption extends StatelessWidget {
  const _SettingsChoiceOption({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(appRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? context.appColors.brandSoft
              : context.appColors.surfaceSoft,
          borderRadius: BorderRadius.circular(appRadius),
          border: Border.all(
            color: selected
                ? context.appColors.brand
                : context.appColors.borderStrong,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected
                  ? context.appColors.brand
                  : context.appColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSwitch extends StatefulWidget {
  const _SettingsSwitch({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<_SettingsSwitch> createState() => _SettingsSwitchState();
}

class _SettingsSwitchState extends State<_SettingsSwitch> {
  late bool _value;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  @override
  void didUpdateWidget(covariant _SettingsSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _value = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsBaseRow(
      icon: widget.icon,
      label: widget.label,
      trailing: Switch(
        value: _value,
        onChanged: (value) {
          setState(() => _value = value);
          widget.onChanged(value);
        },
        activeThumbColor: context.appColors.brand,
      ),
    );
  }
}

class _SettingsAction extends StatelessWidget {
  const _SettingsAction({
    required this.icon,
    required this.label,
    required this.onTap,
  }) : destructive = false;

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? context.appColors.danger
        : context.appColors.textPrimary;
    return InkWell(
      onTap: onTap,
      child: _SettingsBaseRow(
        icon: icon,
        label: label,
        color: color,
        trailing: Icon(Icons.chevron_right, color: color),
      ),
    );
  }
}

class _SettingsBaseRow extends StatelessWidget {
  const _SettingsBaseRow({
    required this.icon,
    required this.label,
    required this.trailing,
    this.color,
  });

  final IconData icon;
  final String label;
  final Widget trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? context.appColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: appIconSize, color: textColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
        ],
      ),
    );
  }
}

class _PageShell extends StatelessWidget {
  const _PageShell({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 0),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.text, this.detail});

  final IconData icon;
  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: appIconSize,
              color: context.appColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.appColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
