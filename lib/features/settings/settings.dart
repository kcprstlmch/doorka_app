part of '../../main.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  void _pushAccountPage(Widget page) {
    _pushSettingsSubpage(context, page);
  }

  void _openOnboarding() {
    _pushAccountPage(const _SalesAgentOnboardingPage());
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

  void _showAvatarOptions() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Zdjęcie profilowe',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await _pickAvatarImage();
                },
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Dodaj zdjęcie'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickAvatarImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 85,
    );
    if (image == null) return;

    final preferences = await _sharedPreferences();
    await preferences.setString(_avatarPathPreferenceKey, image.path);
    _avatarPathNotifier.value = image.path;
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
        title: const Text('Ksywka'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Ksywka',
            hintText: 'Np. Kacper',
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

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final email = user?.email ?? '';
    final localName = _displayNameOverrideNotifier.value?.trim();
    final name = localName == null || localName.isEmpty
        ? _userDisplayName(user)
        : localName;
    final metadata = user?.userMetadata ?? <String, dynamic>{};
    final experience = metadata['doorka_experience']?.toString() ?? 'Brak';
    final workMode = metadata['doorka_work_mode']?.toString() ?? 'Brak';
    final goal = metadata['doorka_main_goal']?.toString() ?? 'Brak';
    final isAdmin = email.toLowerCase() == _adminEmail;

    return Stack(
      children: [
        Positioned.fill(
          top: 96,
          child: _PageShell(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: Column(
                          children: [
                            ValueListenableBuilder<String?>(
                              valueListenable: _avatarPathNotifier,
                              builder: (context, avatarPath, _) {
                                return _AccountHeader(
                                  name: name,
                                  email: email,
                                  initials: _userInitials(user),
                                  avatarPath: avatarPath,
                                  onAvatarTap: _showAvatarOptions,
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            _SettingsCategoryTile(
                              icon: Icons.person_outline,
                              title: 'Konto',
                              subtitle: 'Dane agenta i wylogowanie',
                              onTap: () => _openSettingsCategory(
                                title: 'Konto',
                                icon: Icons.person_outline,
                                children: [
                                  ValueListenableBuilder<String?>(
                                    valueListenable:
                                        _displayNameOverrideNotifier,
                                    builder: (context, overrideName, _) {
                                      final currentName =
                                          (overrideName?.trim().isNotEmpty ??
                                              false)
                                          ? overrideName!.trim()
                                          : _userDisplayName(
                                              _supabase.auth.currentUser,
                                            );
                                      return _SettingsRow(
                                        icon: Icons.badge_outlined,
                                        label: 'Ksywka',
                                        value: currentName,
                                        onTap: () => _editNickname(currentName),
                                      );
                                    },
                                  ),
                                  _SettingsRow(
                                    icon: Icons.alternate_email_outlined,
                                    label: 'Adres e-mail',
                                    value: email.isEmpty
                                        ? 'Brak e-maila'
                                        : email,
                                  ),
                                  const _SettingsRow(
                                    icon: Icons.phone_outlined,
                                    label: 'Numer telefonu',
                                    value: 'Opcjonalny',
                                  ),
                                  const _SettingsRow(
                                    icon: Icons.confirmation_number_outlined,
                                    label: 'Numer agenta',
                                    value: 'Do uzupełnienia',
                                  ),
                                  ValueListenableBuilder<String?>(
                                    valueListenable: _businessCardPathNotifier,
                                    builder: (context, path, _) {
                                      return FutureBuilder<String?>(
                                        future: path == null
                                            ? _loadBusinessCardPath()
                                            : Future.value(path),
                                        builder: (context, snapshot) {
                                          final activePath =
                                              path ?? snapshot.data;
                                          if (activePath == null ||
                                              activePath.isEmpty) {
                                            return _SettingsRow(
                                              icon: Icons.badge_outlined,
                                              label: 'Wizytówka',
                                              value: 'Dodaj PNG',
                                              onTap: _pickBusinessCardImage,
                                            );
                                          }
                                          return FutureBuilder<String>(
                                            future: _businessCardDisplayName(
                                              activePath,
                                            ),
                                            builder: (context, nameSnapshot) {
                                              return _SettingsRow(
                                                icon: Icons.badge_outlined,
                                                label: 'Wizytówka',
                                                value:
                                                    nameSnapshot.data ??
                                                    _fileNameFromPath(
                                                      activePath,
                                                    ),
                                                onTap: _pickBusinessCardImage,
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  _SettingsRow(
                                    icon: Icons.school_outlined,
                                    label: 'Doświadczenie',
                                    value: experience,
                                  ),
                                  _SettingsRow(
                                    icon: Icons.groups_outlined,
                                    label: 'Tryb pracy',
                                    value: workMode,
                                  ),
                                  _SettingsRow(
                                    icon: Icons.flag_outlined,
                                    label: 'Cel w aplikacji',
                                    value: goal,
                                  ),
                                  _SettingsCategoryTile(
                                    icon: Icons.sell_outlined,
                                    title: 'Kontakty',
                                    subtitle: 'Typy kontaktów',
                                    onTap: () => _pushAccountPage(
                                      const ContactStatusesPage(),
                                    ),
                                  ),
                                  _SettingsCategoryTile(
                                    icon: Icons.waving_hand_outlined,
                                    title: 'Onboarding',
                                    subtitle: 'Uruchom ponownie powitanie',
                                    onTap: _openOnboarding,
                                  ),
                                  if (isAdmin)
                                    _SettingsCategoryTile(
                                      icon: Icons.admin_panel_settings_outlined,
                                      title: 'Admin',
                                      subtitle: 'Dodawanie kont agentów',
                                      onTap: () => _pushAccountPage(
                                        const AdminUsersPage(),
                                      ),
                                    ),
                                  _SettingsAction(
                                    icon: Icons.delete_forever_outlined,
                                    label: 'Usuń konto',
                                    destructive: true,
                                    onTap: () {},
                                  ),
                                ],
                              ),
                            ),
                            _SettingsCategoryTile(
                              icon: Icons.archive_outlined,
                              title: 'Lekcje',
                              subtitle: 'Niesprzedane spotkania i wnioski',
                              onTap: () =>
                                  _pushAccountPage(const ArchiveSettingsPage()),
                            ),
                            const _SettingsCategoryTile(
                              icon: Icons.info_outline,
                              title: 'Wersja aplikacji: 0.0.1',
                              subtitle: '0.0.1',
                              onTap: null,
                            ),
                            const Spacer(),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: appDanger,
                                textStyle: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              onPressed: _signOut,
                              child: const Text('Wyloguj'),
                            ),
                            const SizedBox(height: 20),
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
          top: 0,
          left: 0,
          right: 0,
          child: _SettingsPanelCloseButton(
            onClose: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }
}

class _SettingsPanelCloseButton extends StatelessWidget {
  const _SettingsPanelCloseButton({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
        child: Align(
          alignment: Alignment.topRight,
          child: IconButton(
            tooltip: 'Zamknij',
            onPressed: onClose,
            icon: const Icon(Icons.close),
          ),
        ),
      ),
    );
  }
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController(text: 'Test123456!');
  bool _isSaving = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createUser() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Podaj e-mail i hasło min. 6 znaków.')),
        );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _supabase.functions.invoke(
        'admin-create-user',
        body: {'email': email, 'password': password},
      );
      if (!mounted) return;
      _emailController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Utworzono konto: $email')));
    } on FunctionException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.details.toString())));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Nie udało się utworzyć konta: $error')),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        centerTitle: false,
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Admin',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
        ),
      ),
      body: _PageShell(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            const _SettingsInfoCard(
              icon: Icons.verified_user_outlined,
              title: 'Nowe konto bez potwierdzania maila',
              text:
                  'Konto utworzone tutaj będzie od razu aktywne, o ile funkcja admin-create-user jest wdrożona w Supabase.',
            ),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-mail agenta'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Hasło tymczasowe'),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _isSaving ? null : _createUser,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Utwórz konto'),
            ),
          ],
        ),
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
      backgroundColor: appBackground,
      appBar: AppBar(
        centerTitle: false,
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Kontakty',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Zamknij',
            onPressed: () => _close(context),
            icon: const Icon(Icons.close),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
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
                children: const [
                  _StatusStageSection(
                    stage: 'contact_type',
                    title: 'Typy kontaktów',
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
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: appTextPrimary,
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
                    label: 'Dodaj typ',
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
                  color: appDanger,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.delete_outline, color: Colors.white),
              ),
              onDismissed: (_) => onDelete(),
              child: Material(
                color: appSurface,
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
                      border: Border.all(color: appBorder),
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
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 2,
                            ),
                            child: Icon(
                              Icons.label_outline_rounded,
                              color: appTextSecondary,
                              size: 18,
                            ),
                          ),
                        const SizedBox(width: 12),
                        Container(width: 1, height: 26, color: appBorder),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            status.label,
                            style: const TextStyle(fontWeight: FontWeight.w800),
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
      size: 18,
      color: appTextSecondary.withValues(alpha: 0.45),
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
      color: appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.add, size: 18, color: appTextSecondary),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(
                  color: appTextSecondary,
                  fontWeight: FontWeight.w800,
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
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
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

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({
    required this.name,
    required this.email,
    required this.initials,
    required this.avatarPath,
    required this.onAvatarTap,
  });

  final String name;
  final String email;
  final String initials;
  final String? avatarPath;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onAvatarTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: appBrandSoft,
                  foregroundColor: appBrand,
                  child: avatarPath == null || avatarPath!.isEmpty
                      ? Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : ClipOval(child: _AvatarImage(path: avatarPath!)),
                ),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: appTextPrimary.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.photo_camera_outlined,
                    color: appSurface,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email.isEmpty ? 'Brak adresu e-mail' : email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCategoryTile extends StatelessWidget {
  const _SettingsCategoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 10),
                  const Icon(Icons.chevron_right, color: appTextSecondary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsDetailPage extends StatelessWidget {
  const _SettingsDetailPage({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        centerTitle: false,
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Row(
          children: [
            Icon(icon, color: appBrand, size: 22),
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
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
        ),
      ),
      body: _PageShell(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 22),
          children: [
            Container(
              decoration: BoxDecoration(
                color: appSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: appBorder),
              ),
              child: Column(
                children: [
                  for (var index = 0; index < children.length; index++) ...[
                    children[index],
                    if (index != children.length - 1)
                      const Divider(height: 1, color: appBorder),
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

class _OnboardingPreviewDialog extends StatefulWidget {
  const _OnboardingPreviewDialog();

  @override
  State<_OnboardingPreviewDialog> createState() =>
      _OnboardingPreviewDialogState();
}

class _OnboardingPreviewDialogState extends State<_OnboardingPreviewDialog> {
  int _step = 0;

  static const _titles = [
    'Ustaw rytm pracy',
    'Wybierz dni leadowania',
    'Ustaw cel leadowania',
  ];

  void _next() {
    if (_step == _titles.length - 1) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step++);
  }

  void _previous() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: screenWidth > 520 ? 460 : 420),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Material(
            color: appBackground,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                  color: appTextPrimary,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pierwsza konfiguracja',
                              style: TextStyle(
                                color: appBrandSoft,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                _titles[_step],
                                key: ValueKey(_step),
                                style: const TextStyle(
                                  color: appSurface,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Zamknij',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: appSurface),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _OnboardingProgress(step: _step, total: _titles.length),
                      const SizedBox(height: 18),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        transitionBuilder: (child, animation) {
                          final offset =
                              Tween<Offset>(
                                begin: const Offset(0.08, 0),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutCubic,
                                ),
                              );
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: offset,
                              child: child,
                            ),
                          );
                        },
                        child: _OnboardingStepContent(
                          key: ValueKey(_step),
                          step: _step,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _previous,
                              child: Text(_step == 0 ? 'Zamknij' : 'Wstecz'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: _next,
                              child: Text(
                                _step == _titles.length - 1
                                    ? 'Zobacz aplikację'
                                    : 'Dalej',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _OnboardingProgress extends StatelessWidget {
  const _OnboardingProgress({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < total; index++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 5,
              decoration: BoxDecoration(
                color: index <= step ? appSuccess : appBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          if (index != total - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _OnboardingStepContent extends StatelessWidget {
  const _OnboardingStepContent({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    switch (step) {
      case 0:
        return const _OnboardingChoiceGrid(
          title: 'Jaki typ dnia chcesz skonfigurować jako pierwszy?',
          choices: [
            _OnboardingChoice(Icons.directions_walk, 'Umawianie spotkań'),
            _OnboardingChoice(Icons.handshake_outlined, 'Spotkania'),
            _OnboardingChoice(Icons.event_note_outlined, 'Organizacja'),
            _OnboardingChoice(Icons.self_improvement_outlined, 'Odpoczynek'),
          ],
        );
      case 1:
        return const _OnboardingChoiceGrid(
          title: 'W które dni aplikacja ma domyślnie pokazywać leadowanie?',
          choices: [
            _OnboardingChoice(Icons.looks_one_outlined, 'Poniedziałek'),
            _OnboardingChoice(Icons.looks_two_outlined, 'Wtorek'),
            _OnboardingChoice(Icons.looks_3_outlined, 'Środa'),
            _OnboardingChoice(Icons.more_horiz, 'Więcej później'),
          ],
        );
      default:
        return Column(
          key: const ValueKey('goal'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jaki cel ma podpowiadać Dashboard przed startem leadowania?',
              style: TextStyle(
                color: appTextPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: const [
                Expanded(
                  child: _GoalPreviewTile(value: '5', label: 'spokojnie'),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _GoalPreviewTile(value: '9', label: 'mocny dzień'),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _GoalPreviewTile(value: '+', label: 'własny'),
                ),
              ],
            ),
          ],
        );
    }
  }
}

class _OnboardingChoice {
  const _OnboardingChoice(this.icon, this.label);

  final IconData icon;
  final String label;
}

class _OnboardingChoiceGrid extends StatelessWidget {
  const _OnboardingChoiceGrid({required this.title, required this.choices});

  final String title;
  final List<_OnboardingChoice> choices;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: appTextPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: choices.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.9,
          ),
          itemBuilder: (context, index) {
            final choice = choices[index];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: appSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: index == 0 ? appSuccess : appBorder,
                  width: index == 0 ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(choice.icon, color: appBrand, size: 22),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      choice.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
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
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: appTextSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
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
      backgroundColor: appBackground,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Nieodbyte',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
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
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorderStrong),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: appTextPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 14, color: appBorder),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              reason,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: appTextSecondary,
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
      backgroundColor: appBackground,
      appBar: AppBar(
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
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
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
    await _supabase.from('contacts').delete().eq('id', contact.id);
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
      backgroundColor: appBackground,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Usunięte',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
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

class ArchiveSettingsPage extends StatefulWidget {
  const ArchiveSettingsPage({super.key});

  @override
  State<ArchiveSettingsPage> createState() => _ArchiveSettingsPageState();
}

class _ArchiveSettingsPageState extends State<ArchiveSettingsPage> {
  late Future<List<Contact>> _contactsFuture;
  bool _selectionMode = false;
  final Set<String> _selectedContactIds = {};

  @override
  void initState() {
    super.initState();
    _contactsFuture = _loadArchivedContacts();
  }

  Future<List<Contact>> _loadArchivedContacts() async {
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
    final contacts = _contactsFromSupabaseData(data).where((contact) {
      final latestEvent = latestEventByContact[contact.id];
      final latestEventType = latestEvent?['event_type']?.toString();
      if (latestEventType == 'contact_hidden' ||
          latestEventType == 'meeting_missed') {
        return false;
      }
      return contact.archivedAt != null || contact.status == 'meeting_done';
    }).toList();
    contacts.sort((a, b) {
      final first = a.archivedAt ?? a.createdAt;
      final second = b.archivedAt ?? b.createdAt;
      if (first == null && second == null) return 0;
      if (first == null) return 1;
      if (second == null) return -1;
      return second.compareTo(first);
    });
    return contacts;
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
        content: const Text(
          'Te kontakty zostaną usunięte na zawsze. Tej akcji nie będzie można cofnąć.',
          style: TextStyle(
            color: appTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: appDanger),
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
        await _supabase.from('contacts').delete().eq('id', id);
      }
      if (!mounted) return;
      setState(() {
        _selectionMode = false;
        _selectedContactIds.clear();
        _contactsFuture = _loadArchivedContacts();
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
      backgroundColor: appBackground,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Lekcje',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          FutureBuilder<List<Contact>>(
            future: _contactsFuture,
            builder: (context, snapshot) {
              final contacts = snapshot.data ?? const <Contact>[];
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
                  ? appDanger.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: IconButton(
              tooltip: _selectionMode
                  ? 'Usuń zaznaczone'
                  : 'Zaznacz do usunięcia',
              onPressed: _deleteSelectedContacts,
              color: _selectionMode ? appDanger : appTextPrimary,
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
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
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
              return const _SettingsInlineEmpty(text: 'Lekcje są puste.');
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 28),
              itemCount: contacts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return _ArchiveContactTile(
                  contact: contact,
                  selectionMode: _selectionMode,
                  selected: _selectedContactIds.contains(contact.id),
                  onToggle: () => _toggleContactSelection(contact),
                  onRestoreAsMeeting: () => _confirmAndRestoreArchivedContact(
                    contact,
                    asMeeting: true,
                  ),
                  onRestoreAsContact: () => _confirmAndRestoreArchivedContact(
                    contact,
                    asMeeting: false,
                  ),
                  onDeletePermanently: () => _deleteArchivedContact(contact),
                );
              },
            );
          },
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
              ? 'Przywrócono spotkanie z lekcji do umówionych spotkań.'
              : 'Przywrócono kontakt z lekcji do kontaktów.',
          metadata: {
            'previous_status': contact.status,
            'next_status': updatedContact.status,
          },
        );
      } catch (_) {
        // Przywrócenie kontaktu nie może być blokowane przez historię zdarzeń.
      }
      if (!mounted) return;
      final archivedContacts = await _loadArchivedContacts();
      if (!mounted) return;
      setState(() {
        _contactsFuture = Future.value(archivedContacts);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kontakt przywrócony z lekcji.')),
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
        content: const Text(
          'Kontakt zostanie usunięty na zawsze. Tej akcji nie będzie można cofnąć.',
          style: TextStyle(
            color: appTextSecondary,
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
            style: FilledButton.styleFrom(backgroundColor: appDanger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _supabase.from('contacts').delete().eq('id', contact.id);
      if (!mounted) return;
      final archivedContacts = await _loadArchivedContacts();
      if (!mounted) return;
      setState(() {
        _contactsFuture = Future.value(archivedContacts);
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
              iconColor: appDanger,
              textColor: appDanger,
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
        : contact.note.trim();

    return Material(
      color: appSurface,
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
            color: selected ? appDanger.withValues(alpha: 0.06) : appSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? appDanger : appBorder),
          ),
          child: Row(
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
                          size: 18,
                          color: selected ? appDanger : appTextSecondary,
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('archive_no_checkbox'),
                      ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: appTextPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(width: 1, height: 28, color: appBorder),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: appTextSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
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
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: appTextSecondary,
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
        ),
      ),
    );
  }
}

class _UnprocessedMeetingsList extends StatefulWidget {
  const _UnprocessedMeetingsList();

  @override
  State<_UnprocessedMeetingsList> createState() =>
      _UnprocessedMeetingsListState();
}

class _UnprocessedMeetingsListState extends State<_UnprocessedMeetingsList> {
  late Future<List<Contact>> _meetingsFuture;
  bool _isExpanded = false;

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
          return const Padding(
            padding: EdgeInsets.all(18),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return _SettingsInfoCard(
            icon: Icons.error_outline,
            title: 'Nie udało się pobrać spotkań',
            text: snapshot.error.toString(),
          );
        }

        final meetings = snapshot.data ?? [];
        return _ExpandableSettingsSection(
          title: 'Do przerobienia',
          text: meetings.isEmpty
              ? 'Brak spotkań wymagających decyzji.'
              : 'Masz ${meetings.length} spotkań, które wymagają rozliczenia albo decyzji.',
          icon: Icons.pending_actions_outlined,
          isExpanded: _isExpanded,
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          children: [
            if (meetings.isEmpty)
              const _SettingsInlineEmpty(
                text:
                    'Wszystkie zapisane spotkania są domknięte albo aktualne.',
              )
            else
              for (var index = 0; index < meetings.length; index++) ...[
                if (index > 0) const SizedBox(height: 8),
                _UnprocessedMeetingTile(
                  contact: meetings[index],
                  onChanged: _reload,
                ),
              ],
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
      color: appSurface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: appBorderStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: appBrand, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: appTextPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          text,
                          style: const TextStyle(color: appTextSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: appTextSecondary,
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
    return Text(text, style: const TextStyle(color: appTextSecondary));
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
          color: appBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: appBorderStrong),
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
                              fontWeight: FontWeight.w900,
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
                    const Text(
                      'Nie masz nierozliczonych spotkań.',
                      style: TextStyle(color: appTextSecondary),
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
                            fontWeight: FontWeight.w900,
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
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: appBrandSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _timeText,
                  style: const TextStyle(
                    color: appBrand,
                    fontWeight: FontWeight.w900,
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
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _dateText,
            style: const TextStyle(
              color: appTextSecondary,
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
                label: 'Sprzedane',
                color: appSuccess,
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
                color: appInfo,
                onTap: () => _run(
                  () => _postponeUnprocessedMeetingWithPicker(context, contact),
                ),
              ),
              _DecisionChip(
                label: 'Do kontaktu',
                color: appBrand,
                onTap: () => _run(
                  () => _returnUnprocessedMeetingToContact(context, contact),
                ),
              ),
              _DecisionChip(
                label: 'Usuń',
                color: appDanger,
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
              fontWeight: FontWeight.w900,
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
  final user = _supabase.auth.currentUser;
  if (user == null) return;
  final intake = await _showRealizationIntakeDialog(
    context,
    contactName: contact.contactName,
    phone: contact.phone,
    meetingAddress: contact.address,
  );
  if (intake == null) return;

  await _supabase.from('clients').insert({
    'agent_id': user.id,
    'source_contact_id': contact.id,
    'client_name': contact.contactName,
    'phone': contact.phone,
    'correspondence_address': contact.address,
    'installation_address': intake.installationAddress,
    'product_name': intake.productName,
    'contract_signed_at': _dateOnly(DateTime.now()),
    'execution_method': intake.executionMethod,
    'gross_amount': intake.amount,
    'status': intake.status,
  });

  await _supabase
      .from('contacts')
      .update({
        'status': 'signed_contract',
        'moved_to_client_at': DateTime.now().toIso8601String(),
        'note': _mergeContactNote(
          contact.note,
          'Wynik spotkania: spisana umowa. Przeniesiono do W realizacji.',
        ),
      })
      .eq('id', contact.id);

  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Przeniesiono do W realizacji.')),
    );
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
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: DateTime.now().subtract(const Duration(days: 365)),
    lastDate: DateTime.now().add(const Duration(days: 730)),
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
                          style: TextStyle(fontWeight: FontWeight.w800),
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
                      backgroundColor: appDanger,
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
              : (decision.reason == 'Brak kontaktu' ||
                    decision.reason == 'Spotkanie się nie odbyło')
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
          : (decision.reason == 'Brak kontaktu' ||
                decision.reason == 'Spotkanie się nie odbyło')
          ? 'meeting_missed'
          : 'meeting_not_sold',
      eventNote: isRescheduled
          ? 'Ponownie umówiono spotkanie.'
          : decision.reason == 'Spotkanie się nie odbyło'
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
              'agent_intuition': contact.agentIntuition,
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
          style: FilledButton.styleFrom(backgroundColor: appDanger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Usuń'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;
  await _supabase.from('contacts').delete().eq('id', contact.id);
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
      decoration: appPixelPanelDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: appBrand, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(color: appTextSecondary)),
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
      color: appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: appBorderStrong),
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
                        fontWeight: FontWeight.w900,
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
                      style: const TextStyle(
                        color: appTextPrimary,
                        fontWeight: FontWeight.w900,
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
                style: const TextStyle(
                  color: appTextSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 6),
                const Divider(height: 1, color: appBorder),
                const SizedBox(height: 6),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: appTextSecondary, fontSize: 12),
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
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(Icons.edit_outlined, size: 16, color: appTextSecondary),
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
        activeThumbColor: appBrand,
      ),
    );
  }
}

class _SettingsAction extends StatelessWidget {
  const _SettingsAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? appDanger : appTextPrimary;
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
    this.color = appTextPrimary,
  });

  final IconData icon;
  final String label;
  final Widget trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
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
  const _PageShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: child,
      ),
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
            Icon(icon, size: 44, color: appTextSecondary),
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
                style: const TextStyle(color: appTextSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
