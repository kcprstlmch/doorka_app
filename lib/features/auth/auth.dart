part of '../../main.dart';

class DoorkaApp extends StatelessWidget {
  const DoorkaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_AppearancePreferences>(
      valueListenable: _appearancePreferences,
      builder: (context, appearance, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Doorka',
        locale: const Locale('pl', 'PL'),
        supportedLocales: const [Locale('pl', 'PL')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(),
        darkTheme: buildAppTheme(brightness: Brightness.dark),
        themeMode: appearance.themeMode,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(
                media.textScaler.scale(1) * appearance.textScale,
              ),
              disableAnimations:
                  media.disableAnimations || appearance.reduceMotion,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final StreamSubscription<AuthState> _authSubscription;
  late final VoidCallback _authRefreshListener;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _session = _supabase.auth.currentSession;
    _authRefreshListener = _refreshAuthState;
    _authRefreshNotifier.addListener(_authRefreshListener);
    _syncCurrentProfile();
    _authSubscription = _supabase.auth.onAuthStateChange.listen(
      (state) {
        if (!mounted) return;
        setState(() {
          _session = state.session;
        });
        _syncCurrentProfile();
      },
      onError: (Object error, StackTrace stackTrace) {
        // The visible AuthScreen reports authentication callback errors.
      },
    );
  }

  @override
  void dispose() {
    _authRefreshNotifier.removeListener(_authRefreshListener);
    _authSubscription.cancel();
    super.dispose();
  }

  void _refreshAuthState() {
    if (!mounted) return;
    setState(() {
      _session = _supabase.auth.currentSession;
    });
    _syncCurrentProfile();
  }

  Future<void> _syncCurrentProfile() async {
    if (_session != null && requiresTotp(_session!)) return;
    unawaited(_loadAppearancePreferences());
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return;
    }

    final email = user.email?.toLowerCase();
    final metadata = user.userMetadata ?? <String, dynamic>{};
    final fullName = metadata['full_name'] ?? metadata['name'] ?? email;
    final avatarUrl = metadata['avatar_url'] ?? metadata['picture'];

    try {
      await _supabase
          .from('profiles')
          .upsert({
            'id': user.id,
            'email': email,
            'full_name': fullName,
            'avatar_path': avatarUrl,
          })
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Profil nie może blokować wejścia do aplikacji.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_session == null) {
      return const AuthScreen();
    }

    if (requiresTotp(_session!)) {
      return TwoFactorPage(key: ValueKey(_session!.user.id), login: true);
    }
    return HomeScreen(key: ValueKey(_session!.user.id));
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static Future<void>? _googleInitialization;
  static const _googleWebClientId =
      '232279485110-74qdrfdg43pagamc1528k75m0v8f2dsv.apps.googleusercontent.com';
  static const _googleIosClientId =
      '232279485110-8mngot2fe9at2nic307t6l0fhfg0opqs.apps.googleusercontent.com';
  late final StreamSubscription<AuthState> _oauthSubscription;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPasswordController = TextEditingController();
  final _signUpConfirmPasswordController = TextEditingController();
  final _resetEmailController = TextEditingController();
  bool _isLoading = false;
  bool _rememberMe = false;
  int _authStep = 0;
  int _previousAuthStep = 0;

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
    _oauthSubscription = _supabase.auth.onAuthStateChange.listen(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        final message = error.toString().toLowerCase();
        _showMessage(
          message.contains('access_denied') || message.contains('cancel')
              ? 'Logowanie Google zostało anulowane.'
              : 'Nie udało się zalogować. Spróbuj ponownie.',
        );
      },
    );
  }

  @override
  void dispose() {
    _oauthSubscription.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    _signUpEmailController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  Future<void> _runAuthAction(
    Future<void> Function() action, {
    bool useTimeout = true,
  }) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      if (useTimeout) {
        await action().timeout(const Duration(seconds: 20));
      } else {
        await action();
      }
    } on apple.SignInWithAppleAuthorizationException catch (error) {
      _showMessage(
        error.code == apple.AuthorizationErrorCode.canceled
            ? 'Logowanie Apple zostało anulowane.'
            : 'Nie udało się zalogować przez Apple. Spróbuj ponownie.',
      );
    } on apple.SignInWithAppleNotSupportedException {
      _showMessage('Logowanie Apple nie jest dostępne na tym urządzeniu.');
    } on GoogleSignInException catch (error) {
      _showMessage(
        error.code == GoogleSignInExceptionCode.canceled
            ? 'Logowanie Google zostało anulowane.'
            : error.code == GoogleSignInExceptionCode.clientConfigurationError
            ? 'Logowanie Google jest nieprawidłowo skonfigurowane.'
            : 'Nie udało się zalogować przez Google. Spróbuj ponownie.',
      );
    } on AuthException catch (error) {
      _showMessage(_friendlyAuthErrorMessage(error));
    } on TimeoutException {
      _showMessage('Połączenie trwa za długo. Spróbuj ponownie.');
    } catch (_) {
      _showMessage('Nie udało się wykonać tej akcji. Spróbuj ponownie.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await _sharedPreferences();
    final shouldRemember = prefs.getBool(_rememberLoginPreferenceKey) ?? false;
    if (!mounted || !shouldRemember) return;

    setState(() {
      _rememberMe = true;
      _emailController.text =
          prefs.getString(_rememberedEmailPreferenceKey) ?? '';
      _passwordController.text =
          prefs.getString(_rememberedPasswordPreferenceKey) ?? '';
    });
  }

  Future<void> _saveRememberedCredentials() async {
    final prefs = await _sharedPreferences();
    await prefs.setBool(_rememberLoginPreferenceKey, _rememberMe);

    if (_rememberMe) {
      await prefs.setString(
        _rememberedEmailPreferenceKey,
        _emailController.text.trim(),
      );
      await prefs.setString(
        _rememberedPasswordPreferenceKey,
        _passwordController.text,
      );
      return;
    }

    await prefs.remove(_rememberedEmailPreferenceKey);
    await prefs.remove(_rememberedPasswordPreferenceKey);
  }

  Future<void> _signInWithGoogle() {
    final native =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (native) {
      return _runAuthAction(() async {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await authenticateGoogleIos(
            signIn: GoogleSignInIOS(),
            clientId: _googleIosClientId,
            serverClientId: _googleWebClientId,
            exchangeToken: (idToken, rawNonce) async {
              if (!mounted) return;
              await _supabase.auth
                  .signInWithIdToken(
                    provider: OAuthProvider.google,
                    idToken: idToken,
                    nonce: rawNonce,
                  )
                  .timeout(const Duration(seconds: 20));
            },
          );
          return;
        }
        final google = GoogleSignIn.instance;
        _googleInitialization ??= google.initialize(
          clientId: defaultTargetPlatform == TargetPlatform.iOS
              ? _googleIosClientId
              : null,
          serverClientId: _googleWebClientId,
        );
        await _googleInitialization;
        final account = await google.authenticate();
        if (!mounted) return;
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          _showMessage(
            'Google nie zwróciło tokenu logowania. Spróbuj ponownie.',
          );
          return;
        }
        await _supabase.auth
            .signInWithIdToken(provider: OAuthProvider.google, idToken: idToken)
            .timeout(const Duration(seconds: 20));
      }, useTimeout: false);
    }
    return _runAuthAction(() async {
      // Completion is handled by AuthGate. Closing the external browser must
      // not leave the form waiting indefinitely for a session.
      final opened = await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : _mobileRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!opened) {
        _showMessage(
          'Nie udało się otworzyć logowania Google. Spróbuj ponownie.',
        );
      }
    });
  }

  Future<void> _signInWithApple() async {
    if (!appleSignInEnabled) {
      _showMessage(
        'Logowanie Apple nie jest jeszcze aktywowane. Użyj Google lub e-maila.',
      );
      return;
    }
    await _runAuthAction(() async {
      if (!await apple.SignInWithApple.isAvailable()) {
        _showMessage('Logowanie Apple nie jest dostępne na tym urządzeniu.');
        return;
      }
      final tokens = await requestAppleTokens();
      if (!mounted) return;
      final response = await _supabase.auth
          .signInWithIdToken(
            provider: OAuthProvider.apple,
            idToken: tokens.idToken,
            nonce: tokens.rawNonce,
          )
          .timeout(const Duration(seconds: 20));
      // Apple only supplies the name on first authorization. Persist it in
      // Auth metadata; later sign-ins must not erase the saved name.
      if (tokens.fullName != null && response.user != null) {
        try {
          await _supabase.auth
              .updateUser(UserAttributes(data: {'full_name': tokens.fullName}))
              .timeout(const Duration(seconds: 20));
        } catch (_) {
          _showMessage(
            'Zalogowano, ale nie udało się zapisać imienia i nazwiska.',
          );
        }
      }
    }, useTimeout: false);
  }

  Widget _buildSocialButton({
    required String label,
    required String asset,
    required double imageSize,
    required VoidCallback onPressed,
  }) => IconButton(
    tooltip: label,
    onPressed: _isLoading ? null : onPressed,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(48),
      padding: EdgeInsets.zero,
      backgroundColor: Colors.white,
      disabledBackgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFDADCE0)),
      shape: const CircleBorder(),
    ),
    icon: ExcludeSemantics(
      child: ClipOval(
        child: Image.asset(
          asset,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.contain,
        ),
      ),
    ),
  );

  Widget _buildSocialButtons() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _buildSocialButton(
        label: 'Kontynuuj z Google',
        asset: 'assets/images/google-signin.png',
        imageSize: 24,
        onPressed: _signInWithGoogle,
      ),
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ...[
        const SizedBox(width: 16),
        _buildSocialButton(
          label: 'Kontynuuj przez Apple',
          asset: 'assets/images/apple-signin.png',
          imageSize: 46,
          onPressed: _signInWithApple,
        ),
      ],
    ],
  );

  Future<void> _signInWithEmail() {
    return _runAuthAction(() async {
      await _supabase.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await _saveRememberedCredentials();
    });
  }

  Future<void> _signUpWithEmail() {
    return _runAuthAction(() async {
      final email = _signUpEmailController.text.trim();
      final password = _signUpPasswordController.text;
      final confirmPassword = _signUpConfirmPasswordController.text;

      if (email.isEmpty || password.isEmpty) {
        _showMessage('Uzupełnij e-mail i hasło.');
        return;
      }

      if (password != confirmPassword) {
        _showMessage('Hasła muszą być takie same.');
        return;
      }

      await _supabase.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: kIsWeb ? null : _mobileRedirectUrl,
        data: {'full_name': email.split('@').first},
      );
      _goToAuthStep(2);
    });
  }

  Future<void> _resetPassword() {
    return _runAuthAction(() async {
      final email = _resetEmailController.text.trim();
      if (email.isEmpty) {
        _showMessage('Wpisz e-mail do resetu hasła.');
        return;
      }

      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: kIsWeb ? null : _mobileRedirectUrl,
      );
      _showMessage('Wysłaliśmy link do zmiany hasła.');
      _goToAuthStep(0);
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _goToAuthStep(int step) {
    if (_authStep == step) return;
    setState(() {
      _previousAuthStep = _authStep;
      _authStep = step;
    });
  }

  Widget _buildAuthStep() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final isForward = _authStep >= _previousAuthStep;
        final begin = Offset(isForward ? 1 : -1, 0);
        final slideAnimation = Tween<Offset>(
          begin: begin,
          end: Offset.zero,
        ).animate(animation);
        return SlideTransition(
          position: slideAnimation,
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(_authStep),
        child: switch (_authStep) {
          1 => _buildSignUpForm(),
          2 => _buildActivationInfo(),
          3 => _buildResetPasswordForm(),
          _ => _buildLoginForm(),
        },
      ),
    );
  }

  int _previousStepForCurrentStep() {
    return switch (_authStep) {
      2 => 1,
      _ => 0,
    };
  }

  Widget _buildLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'E-mail'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwordController,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(labelText: 'Hasło'),
        ),
        CheckboxListTile(
          value: _rememberMe,
          onChanged: _isLoading
              ? null
              : (value) {
                  setState(() => _rememberMe = value ?? false);
                },
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Zapamiętaj mnie'),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _signInWithEmail,
          child: const Text('Zaloguj'),
        ),
        const SizedBox(height: 8),
        _buildSocialButtons(),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _isLoading ? null : () => _goToAuthStep(1),
          child: const Text('Utwórz konto'),
        ),
        TextButton(
          onPressed: _isLoading ? null : () => _goToAuthStep(3),
          child: const Text('Nie pamiętasz hasła?'),
        ),
      ],
    );
  }

  Widget _buildSignUpForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _signUpEmailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'E-mail'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpPasswordController,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: const InputDecoration(labelText: 'Hasło'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpConfirmPasswordController,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: const InputDecoration(labelText: 'Potwierdź hasło'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _isLoading ? null : _signUpWithEmail,
          child: const Text('Zarejestruj się'),
        ),
        const SizedBox(height: 8),
        _buildSocialButtons(),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _isLoading ? null : () => _goToAuthStep(0),
          child: const Text('Zaloguj się'),
        ),
      ],
    );
  }

  Widget _buildActivationInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Aby dokończyć rejestrację konta na Twój adres e-mail został wysłany link aktywacyjny, dokończ rejestrację poprzez wejście na ten link.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.normal,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _isLoading ? null : () => _goToAuthStep(0),
          child: const Text('Wróć do logowania'),
        ),
      ],
    );
  }

  Widget _buildResetPasswordForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _resetEmailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'E-mail'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _isLoading ? null : _resetPassword,
          child: const Text('Przypomnij hasło'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DoorkaLogo(height: 72, semanticsLabel: 'Doorka'),
                      const SizedBox(height: 36),
                      _buildAuthStep(),
                      if (_isLoading) ...[
                        const SizedBox(height: 16),
                        const Center(child: CircularProgressIndicator()),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (_authStep != 0)
              Positioned(
                top: 4,
                left: 4,
                child: IconButton(
                  tooltip: 'Wróć',
                  onPressed: _isLoading
                      ? null
                      : () => _goToAuthStep(_previousStepForCurrentStep()),
                  icon: const Icon(DoorkaIcons.arrow_back),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _BusinessCardDialogAction { upload, settings, send }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _BottomNavController extends InheritedWidget {
  const _BottomNavController({required this.jumpTo, required super.child});

  final ValueChanged<int> jumpTo;

  static _BottomNavController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_BottomNavController>();
  }

  @override
  bool updateShouldNotify(covariant _BottomNavController oldWidget) {
    return jumpTo != oldWidget.jumpTo;
  }
}

class _HomeScreenState extends State<HomeScreen> {
  final _contactsPageKey = GlobalKey<_ContactsPageState>();
  int _currentIndex = 0;
  int _contactsRefresh = 0;
  bool _quickActionsVisible = false;
  bool _returnToQuickActionsFromRoutes = false;
  bool _closingBusinessCardDialogFromBarrier = false;

  void _openQuickActions() {
    setState(() {
      _quickActionsVisible = true;
      _returnToQuickActionsFromRoutes = false;
    });
  }

  void _handleSystemBack(bool didPop) {
    if (didPop) return;
    if (_quickActionsVisible) {
      setState(() => _quickActionsVisible = false);
    } else if (_returnToQuickActionsFromRoutes) {
      setState(() {
        _quickActionsVisible = true;
        _returnToQuickActionsFromRoutes = false;
      });
    }
  }

  void _openRoutesFromQuickActions() {
    setState(() {
      _quickActionsVisible = false;
      _returnToQuickActionsFromRoutes = true;
      _currentIndex = 3;
    });
  }

  void _selectDestination(int index) {
    setState(() {
      _quickActionsVisible = false;
      _returnToQuickActionsFromRoutes = false;
      _currentIndex = index;
    });
  }

  Future<void> _quickAction(QuickAction action) async {
    if (action == QuickAction.contact) {
      final saved = await showAddContactSheet(
        context,
        initialStatus: 'contact',
      );
      if (saved == true && mounted) {
        setState(() => _contactsRefresh++);
        _contactsRefreshNotifier.value++;
      }
    } else if (action == QuickAction.voice) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: const SingleChildScrollView(
            child: DashboardVoiceNotes(autoStart: true),
          ),
        ),
      );
    } else {
      final contacts = _fetchActiveContacts();
      final selected = await showModalBottomSheet<Contact>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) => SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Przypomnienie — wybierz kontakt'),
              ),
              Expanded(
                child: FutureBuilder<List<Contact>>(
                  future: contacts,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Nie udało się pobrać kontaktów.'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snapshot.data!
                        .where((item) => !_isMeetingStatus(item.status))
                        .toList();
                    if (items.isEmpty) {
                      return const Center(
                        child: Text('Brak kontaktów do zaplanowania.'),
                      );
                    }
                    return ListView(
                      children: [
                        for (final contact in items)
                          ListTile(
                            title: Text(
                              contact.contactName.isEmpty
                                  ? 'Bez nazwy'
                                  : contact.contactName,
                            ),
                            subtitle: Text(contact.phone),
                            onTap: () => Navigator.pop(context, contact),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
      if (selected != null && mounted) {
        await showContactDetailsSheet(
          context,
          selected,
          planFollowUpOnOpen: true,
        );
      }
    }
  }

  Future<void> _sendBusinessCardFromQuickActions() async {
    final cardPath = await _loadBusinessCardPath();
    if (!mounted) return;

    final phoneController = TextEditingController();
    String? selectedCardPath = cardPath;
    String? pathToSend;
    var shouldSend = false;

    while (mounted) {
      _closingBusinessCardDialogFromBarrier = false;
      final action = await showDialog<_BusinessCardDialogAction>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  if (_closingBusinessCardDialogFromBarrier) return;
                  _closingBusinessCardDialogFromBarrier = true;
                  FocusManager.instance.primaryFocus?.unfocus();
                  await Future<void>.delayed(const Duration(milliseconds: 250));
                  if (mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              Center(
                child: Dialog(
                  insetPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Wyślij wizytówkę',
                            textAlign: TextAlign.center,
                            style: Theme.of(dialogContext)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: dialogContext.appColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 15),
                          TextField(
                            controller: phoneController,
                            autofocus: true,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Numer telefonu',
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (selectedCardPath == null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(
                                  dialogContext,
                                ).pop(_BusinessCardDialogAction.upload),
                                icon: const Icon(DoorkaIcons.upload_file),
                                label: const Text('Wgraj plik'),
                              ),
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: SizedBox(
                                    width: 112.5,
                                    height: 150,
                                    child: Image.file(
                                      File(selectedCardPath),
                                      fit: BoxFit.contain,
                                      alignment: Alignment.centerLeft,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(
                                    dialogContext,
                                  ).pop(_BusinessCardDialogAction.settings),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.centerLeft,
                                  ),
                                  child: Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        color: context.appColors.textPrimary,
                                      ),
                                      children: [
                                        const TextSpan(
                                          text: 'Chcesz zmienić? Kliknij ',
                                        ),
                                        TextSpan(
                                          text: 'tutaj',
                                          style: TextStyle(
                                            color: context.appColors.brand,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: selectedCardPath == null
                                ? null
                                : () {
                                    if (_normalizePhone(
                                          phoneController.text,
                                        ).length <
                                        7) {
                                      ScaffoldMessenger.of(
                                        dialogContext,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Wpisz poprawny numer telefonu.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    Navigator.of(
                                      dialogContext,
                                    ).pop(_BusinessCardDialogAction.send);
                                  },
                            child: const Text('Wyślij'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
      if (!mounted || action == null) break;
      if (action == _BusinessCardDialogAction.settings) {
        await _pushSettingsSubpage(context, const _BusinessCardSettingsPage());
        break;
      }
      if (action == _BusinessCardDialogAction.send) {
        shouldSend = true;
        pathToSend = selectedCardPath;
        break;
      }

      XFile? image;
      try {
        image = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 100,
        );
      } catch (_) {
        if (!mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się otworzyć wyboru zdjęcia.'),
          ),
        );
        continue;
      }
      if (!mounted) break;
      if (image == null) continue;
      if (!image.path.toLowerCase().endsWith('.png')) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Wybierz plik PNG.')));
        continue;
      }
      try {
        final length = await File(image.path).length();
        if (!mounted) break;
        if (length > 2 * 1024 * 1024) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Wizytówka nie może przekraczać 2 MB.'),
            ),
          );
          continue;
        }
      } catch (_) {
        if (!mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się odczytać grafiki.')),
        );
        continue;
      }
      try {
        selectedCardPath = await _uploadBusinessCard(image);
        if (!mounted) break;
        if (selectedCardPath == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nie udało się zapisać wizytówki.')),
          );
          continue;
        }
      } on _BusinessCardUploadException catch (error) {
        if (!mounted) break;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      } catch (_) {
        if (!mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać wizytówki.')),
        );
      }
    }

    final phone = phoneController.text;
    phoneController.dispose();
    if (shouldSend && mounted && pathToSend != null) {
      await _sendBusinessCard(
        context,
        phone: phone,
        businessCardPath: pathToSend,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSavedAvatarPath();
    _ensureCurrentMonthCalendarExists();
  }

  Future<void> _loadSavedAvatarPath() async {
    final preferences = await _sharedPreferences();
    await preferences.remove(_avatarPathPreferenceKey);
    _avatarPathNotifier.value = null;
    _weeklyScheduledGoalNotifier.value =
        preferences.getInt(_weeklyScheduledGoalPreferenceKey) ?? 18;
    _weeklyCompletedGoalNotifier.value =
        preferences.getInt(_weeklyCompletedGoalPreferenceKey) ?? 8;
    _weeklySignedGoalNotifier.value =
        preferences.getInt(_weeklySignedGoalPreferenceKey) ?? 1;
    _displayNameOverrideNotifier.value = preferences.getString(
      _displayNamePreferenceKey,
    );
    _displayNameRefreshNotifier.value++;
    await _loadCustomContactStatuses();
  }

  Future<void> _openAccountPanel() async {
    final returnToDashboard = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        settings: const RouteSettings(name: '/settings'),
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) {
          return Scaffold(
            backgroundColor: context.appColors.background,
            body: AccountPage(),
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: child,
          );
        },
      ),
    );
    if (returnToDashboard == true && mounted) {
      setState(() => _currentIndex = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardPage(),
      ContactsPage(key: _contactsPageKey, refreshSignal: _contactsRefresh),
      const GlobalSearchPage(),
      const FieldPage(),
    ];

    return _BottomNavController(
      jumpTo: _selectDestination,
      child: PopScope<Object?>(
        canPop: !_quickActionsVisible && !_returnToQuickActionsFromRoutes,
        onPopInvokedWithResult: (didPop, _) => _handleSystemBack(didPop),
        child: Scaffold(
          extendBody: true,
          appBar: AppBar(
            actionsPadding: EdgeInsets.zero,
            actions: [
              if (!_quickActionsVisible && _currentIndex == 1)
                ...[
                  IconButton(
                    tooltip:
                        (_contactsPageKey.currentState?._showCards ?? false)
                        ? 'Widok arkusza'
                        : 'Widok kart kontaktów',
                    icon: Icon(
                      (_contactsPageKey.currentState?._showCards ?? false)
                          ? DoorkaIcons.table_chart_outlined
                          : DoorkaIcons.view_agenda_outlined,
                      size: appIconSize,
                      color: context.appColors.textSecondary,
                    ),
                    onPressed: () {
                      _contactsPageKey.currentState?._toggleView();
                      setState(() {});
                    },
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Sortuj',
                    icon: Icon(
                      DoorkaIcons.swap_vert,
                      size: appIconSize,
                      color: context.appColors.textSecondary,
                    ),
                    constraints: const BoxConstraints(minWidth: 180),
                    onSelected: (value) => _contactsPageKey.currentState
                        ?._setContactSortMode(value),
                    itemBuilder: (context) => [
                      for (final entry in {
                        'latest': 'Najnowsze',
                        'quality': 'Jakość',
                        'important': 'Ulubione',
                      }.entries)
                        CheckedPopupMenuItem(
                          value: entry.key,
                          checked:
                              _contactsPageKey.currentState?._contactSortMode ==
                              entry.key,
                          child: Text(entry.value),
                        ),
                      for (final type in _statusesForStage('contact_type'))
                        CheckedPopupMenuItem(
                          value: 'type:${type.value}',
                          checked:
                              _contactsPageKey.currentState?._contactSortMode ==
                              'type:${type.value}',
                          child: Text(type.label),
                        ),
                    ],
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Filtruj',
                    icon: Icon(
                      DoorkaIcons.filter_alt_outlined,
                      size: appIconSize,
                      color:
                          (_contactsPageKey.currentState?._categoryFilter ?? '')
                                  .isEmpty &&
                              !(_contactsPageKey.currentState?._importantOnly ??
                                  false)
                          ? context.appColors.textSecondary
                          : context.appColors.brand,
                    ),
                    onSelected: (value) {
                      if (value == 'important_only') {
                        _contactsPageKey.currentState?._toggleImportantFilter();
                      } else {
                        _contactsPageKey.currentState?._setCategoryFilter(
                          value,
                        );
                      }
                      setState(() {});
                    },
                    itemBuilder: (context) {
                      final contactsState = _contactsPageKey.currentState;
                      final filters = <String, String>{
                        '': 'Wszystkie',
                        for (final category in _contactProductCategories)
                          category.value: category.label,
                        if (contactsState?._hasUncategorizedContacts ?? false)
                          'none': 'Bez kategorii',
                      };
                      return [
                        CheckedPopupMenuItem(
                          value: 'important_only',
                          checked: contactsState?._importantOnly ?? false,
                          child: const Text('Tylko ważne'),
                        ),
                        const PopupMenuDivider(),
                        for (final entry in filters.entries)
                          CheckedPopupMenuItem(
                            value: entry.key,
                            checked:
                                (contactsState?._categoryFilter ?? '') ==
                                entry.key,
                            child: Text(entry.value),
                          ),
                      ];
                    },
                  ),
                  IconButton(
                    tooltip:
                        (_contactsPageKey.currentState?._showMeetingsView ??
                            false)
                        ? 'Kontakty'
                        : 'Umówione spotkania',
                    icon: Icon(
                      DoorkaIcons.event_available_outlined,
                      size: appIconSize,
                      color:
                          (_contactsPageKey.currentState?._showMeetingsView ??
                              false)
                          ? context.appColors.brand
                          : context.appColors.textSecondary,
                    ),
                    onPressed: () {
                      _contactsPageKey.currentState?._toggleMeetingsView();
                      setState(() {});
                    },
                  ),
                ].reversed,
              IconButton(
                tooltip: 'Ustawienia',
                icon: Icon(
                  DoorkaIcons.menu,
                  size: appIconSize,
                  color: context.appColors.textSecondary,
                ),
                onPressed: _openAccountPanel,
              ),
            ],
            centerTitle: false,
            title: InkWell(
              borderRadius: BorderRadius.circular(appRadius),
              onTap: () => _selectDestination(0),
              child: _DoorkaLogo(
                height: kToolbarHeight * 0.7,
                width: kToolbarHeight * 0.7,
                semanticsLabel: 'Doorka',
              ),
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
          body: _quickActionsVisible
              ? _QuickActionPage(
                  onAddContact: () => _quickAction(QuickAction.contact),
                  onSendBusinessCard: _sendBusinessCardFromQuickActions,
                  onRoutes: _openRoutesFromQuickActions,
                  onAgreements: () =>
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Sekcja umów będzie dostępna później.'),
                        ),
                      ),
                )
              : _currentIndex == 3
              ? pages[_currentIndex]
              : MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [pages[_currentIndex]],
                  ),
                ),
          floatingActionButton: null,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          bottomNavigationBar: BottomNavBar(
            currentIndex: _quickActionsVisible ? -1 : _currentIndex,
            onAddContact: _openQuickActions,
            onDestinationSelected: _selectDestination,
          ),
        ),
      ),
    );
  }
}

class _QuickActionPage extends StatelessWidget {
  const _QuickActionPage({
    required this.onAddContact,
    required this.onSendBusinessCard,
    required this.onRoutes,
    required this.onAgreements,
  });

  final VoidCallback onAddContact;
  final VoidCallback onSendBusinessCard;
  final VoidCallback onRoutes;
  final VoidCallback onAgreements;

  @override
  Widget build(BuildContext context) => GridView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 176,
    ),
    children: [
      _QuickActionTile(
        label: 'Dodaj kontakt',
        icon: DoorkaIcons.person_add,
        color: appWarning,
        onTap: onAddContact,
      ),
      _QuickActionTile(
        label: 'Sprawdź trasy',
        icon: DoorkaIcons.near_me,
        color: const Color(0xFF4DB6AC),
        onTap: onRoutes,
      ),
      _QuickActionTile(
        label: 'Sprawdź realizacje',
        icon: DoorkaIcons.description,
        color: const Color(0xFF7A263A),
        onTap: onAgreements,
      ),
      _QuickActionTile(
        label: 'Wyślij wizytówkę',
        icon: DoorkaIcons.contact_page_outlined,
        color: context.appColors.brand,
        onTap: onSendBusinessCard,
      ),
    ],
  );
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: BorderSide(color: color, width: 1),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: 48, color: color),
          Positioned(
            left: 8,
            right: 8,
            bottom: 16,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
