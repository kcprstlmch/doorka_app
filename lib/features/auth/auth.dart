part of '../../main.dart';

class DoorkaApp extends StatelessWidget {
  const DoorkaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Doorka',
      locale: const Locale('pl', 'PL'),
      supportedLocales: const [Locale('pl', 'PL')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      home: const AuthGate(),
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
    _authSubscription = _supabase.auth.onAuthStateChange.listen((state) {
      if (!mounted) return;
      setState(() {
        _session = state.session;
      });
      _syncCurrentProfile();
    });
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
            'role': email == _adminEmail ? 'admin' : 'agent',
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

    return const HomeScreen();
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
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
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _signUpEmailController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  Future<void> _runAuthAction(Future<void> Function() action) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      await action().timeout(const Duration(seconds: 20));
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
        const Text(
          'Aby dokończyć rejestrację konta na Twój adres e-mail został wysłany link aktywacyjny, dokończ rejestrację poprzez wejście na ten link.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: appTextPrimary,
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
                      Image.asset(
                        'assets/images/d2d-door-ka-logo.png',
                        height: 72,
                      ),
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
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
  int _currentIndex = 0;
  final int _contactsRefresh = 0;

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

  void _openAccountPanel() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) {
          return const Scaffold(
            backgroundColor: appBackground,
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
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardPage(),
      ContactsPage(refreshSignal: _contactsRefresh),
      const MeetingsPage(),
      const FieldPage(),
      const StatisticsPage(),
    ];

    return _BottomNavController(
      jumpTo: (index) => setState(() => _currentIndex = index),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: false,
          title: InkWell(
            borderRadius: BorderRadius.circular(appRadius),
            onTap: () => setState(() => _currentIndex = 0),
            child: Image.asset(
              'assets/images/app-sidebar-logo.png',
              height: 34,
            ),
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 1, color: appBorder),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Center(child: _TopAccountName()),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                tooltip: 'Konto',
                onPressed: _openAccountPanel,
                icon: const _TopAccountAvatar(),
              ),
            ),
          ],
        ),
        body: pages[_currentIndex],
        floatingActionButton: null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: _BottomNavBar(
          currentIndex: _currentIndex,
          onDestinationSelected: (index) =>
              setState(() => _currentIndex = index),
        ),
      ),
    );
  }
}

class _SalesAgentOnboardingResult {
  const _SalesAgentOnboardingResult({
    required this.nickname,
    required this.experience,
    required this.workMode,
    required this.contactWorkMode,
    required this.serviceTiming,
    required this.workSystem,
    required this.goal,
    required this.dailyScheduledGoal,
    required this.dailyCompletedGoal,
    required this.dailySignedGoal,
    required this.skipped,
  });

  final String nickname;
  final String experience;
  final String workMode;
  final String contactWorkMode;
  final String serviceTiming;
  final String workSystem;
  final String goal;
  final int dailyScheduledGoal;
  final int dailyCompletedGoal;
  final int dailySignedGoal;
  final bool skipped;
}

class _SalesAgentOnboardingStep {
  const _SalesAgentOnboardingStep({
    required this.title,
    required this.message,
    required this.asset,
    this.focusLabel,
  });

  final String title;
  final String message;
  final String asset;
  final String? focusLabel;
}

class _SalesAgentOnboardingPage extends StatefulWidget {
  const _SalesAgentOnboardingPage();

  @override
  State<_SalesAgentOnboardingPage> createState() =>
      _SalesAgentOnboardingPageState();
}

class _SalesAgentOnboardingPageState extends State<_SalesAgentOnboardingPage> {
  bool _saving = false;

  Future<void> _finish(_SalesAgentOnboardingResult result) async {
    if (_saving) return;
    setState(() => _saving = true);

    final user = _supabase.auth.currentUser;
    if (user != null && !result.skipped) {
      final preferences = await _sharedPreferences();
      await _saveSalesAgentOnboardingResult(user, result);
      await preferences.setString(
        _contactWorkModePreferenceKey,
        result.contactWorkMode,
      );
      _contactWorkModeRefreshNotifier.value++;
      _displayNameOverrideNotifier.value = result.nickname.trim();
      await preferences.setBool(_welcomeCompletedPreferenceKeyFor(user), true);
      await preferences.setBool(
        _onboardingSkippedPreferenceKeyFor(user),
        false,
      );
      _authRefreshNotifier.value++;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      body: Stack(
        children: [
          const Positioned.fill(child: _OnboardingDashboardBackground()),
          Positioned.fill(
            child: _SalesAgentOnboardingOverlay(
              onFinish: _finish,
              onClose: _saving ? null : () => Navigator.of(context).pop(),
            ),
          ),
          if (_saving)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.18),
                alignment: Alignment.center,
                child: const CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}

class _SalesAgentOnboardingOverlay extends StatefulWidget {
  const _SalesAgentOnboardingOverlay({
    required this.onFinish,
    required this.onClose,
  });

  final ValueChanged<_SalesAgentOnboardingResult> onFinish;
  final VoidCallback? onClose;

  @override
  State<_SalesAgentOnboardingOverlay> createState() =>
      _SalesAgentOnboardingOverlayState();
}

class _SalesAgentOnboardingOverlayState
    extends State<_SalesAgentOnboardingOverlay> {
  final _nicknameController = TextEditingController();
  final _dailyScheduledGoalController = TextEditingController();
  final _dailyCompletedGoalController = TextEditingController();
  final _dailySignedGoalController = TextEditingController();
  int _step = 0;
  String? _experience;
  String? _workMode;
  String? _contactWorkMode;
  String? _serviceTiming;
  final Map<int, _CalendarDayKind> _weekWorkPlan = {
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++)
      weekday: _CalendarDayKind.off,
  };
  final Set<String> _goals = {};
  bool _showNicknameError = false;

  static const _introAsset = 'assets/images/onboarding/rozmawiajacy_z_toba.png';
  static const _firstAsset = 'assets/images/onboarding/pokazujacy_palcem.png';

  static const _tourSteps = [
    _SalesAgentOnboardingStep(
      title: 'Dashboard',
      message:
          'Tutaj masz ogólny widok wszystkiego: dzień pracy, statystyki, ostatnie kontakty i spotkania. Ustawisz to pod siebie tak, żeby w terenie widzieć najważniejsze rzeczy.',
      asset: 'assets/images/onboarding/pokazujacy_palcem.png',
      focusLabel: 'Główny panel',
    ),
    _SalesAgentOnboardingStep(
      title: 'Dodawanie kontaktu',
      message:
          'Kontakt dodajesz szybko, bez myślenia o całym systemie. Najpierw zapisujesz dane, a potem aplikacja pomaga Ci je poukładać.',
      asset: 'assets/images/onboarding/patrzacy_w_telefon.png',
      focusLabel: 'Dodaj kontakt',
    ),
    _SalesAgentOnboardingStep(
      title: 'Kontakty',
      message:
          'W tej sekcji trzymasz leady, które są jeszcze przed spotkaniem. Możesz je porządkować, oznaczać gwiazdkami i przesuwać dalej.',
      asset: 'assets/images/onboarding/majacy_idee.png',
      focusLabel: 'Lista kontaktów',
    ),
    _SalesAgentOnboardingStep(
      title: 'Umówione spotkania',
      message:
          'Tutaj trafiają spotkania przypisane do konkretnych dni. Pasek u góry pomaga przełączać dni sprzedażowe i zaległe tematy.',
      asset: 'assets/images/onboarding/myslacy.png',
      focusLabel: 'Wybór dnia',
    ),
    _SalesAgentOnboardingStep(
      title: 'Status spotkania',
      message:
          'Po spotkaniu wybierasz wynik: spisana umowa, niesprzedane, przełożone albo nieodbyte. Aplikacja przenosi kontakt tam, gdzie trzeba.',
      asset: 'assets/images/onboarding/cwaniaczek.png',
      focusLabel: 'Akcje spotkania',
    ),
    _SalesAgentOnboardingStep(
      title: 'Teren',
      message:
          'Tutaj widzisz mapę terenu. Na start możesz przybliżyć okolicę i pracować na mapie, a kolejne oznaczenia dodamy później.',
      asset: 'assets/images/onboarding/kciuk_do_gory.png',
      focusLabel: 'Mapa terenu',
    ),
    _SalesAgentOnboardingStep(
      title: 'Ustawienia i archiwum',
      message:
          'W ustawieniach znajdziesz typy kontaktów, archiwum, historię i podstawowe opcje konta.',
      asset: 'assets/images/onboarding/usmiechniety.png',
      focusLabel: 'Ustawienia',
    ),
    _SalesAgentOnboardingStep(
      title: 'Gotowe',
      message: 'Świetnie. Kolejne kroki będą już prostsze.',
      asset: 'assets/images/onboarding/cieszacy_sie.png',
    ),
  ];

  int get _introSteps => _contactWorkMode == 'Praca na kontaktach' ? 8 : 7;
  int get _totalSteps => _introSteps + _tourSteps.length;

  @override
  void dispose() {
    _nicknameController.dispose();
    _dailyScheduledGoalController.dispose();
    _dailyCompletedGoalController.dispose();
    _dailySignedGoalController.dispose();
    super.dispose();
  }

  int _goalValue(TextEditingController controller) {
    return int.tryParse(controller.text.trim()) ?? 0;
  }

  void _previous() {
    if (_step == 0) return;
    setState(() => _step--);
  }

  Future<void> _next() async {
    if (_step == 0 && _nicknameController.text.trim().isEmpty) {
      setState(() => _showNicknameError = true);
      return;
    }
    if (_step < _totalSteps - 1) {
      setState(() {
        _showNicknameError = false;
        _step++;
      });
      return;
    }
    await _saveOnboardingWeekPlan();
    widget.onFinish(
      _SalesAgentOnboardingResult(
        nickname: _nicknameController.text.trim(),
        experience: _experience ?? '',
        workMode: _workMode ?? '',
        contactWorkMode: _contactWorkMode ?? '',
        serviceTiming: _contactWorkMode == 'Praca na kontaktach'
            ? _serviceTiming ?? ''
            : '',
        workSystem: _workSystemFromWeekPlan(),
        goal: _goals.join(', '),
        dailyScheduledGoal: _goalValue(_dailyScheduledGoalController),
        dailyCompletedGoal: _goalValue(_dailyCompletedGoalController),
        dailySignedGoal: _goalValue(_dailySignedGoalController),
        skipped: false,
      ),
    );
  }

  Future<void> _saveOnboardingWeekPlan() async {
    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - DateTime.monday));
    final preferences = await _sharedPreferences();
    final monthData = <String, Map<String, String>>{};

    for (var offset = 0; offset < 7; offset++) {
      final date = weekStart.add(Duration(days: offset));
      final month = DateTime(date.year, date.month);
      final key = _calendarLayoutPreferenceKeyFor(month);
      final raw = preferences.getString(key);
      final data = monthData.putIfAbsent(key, () {
        if (raw == null || raw.isEmpty) return <String, String>{};
        try {
          return Map<String, dynamic>.from(
            jsonDecode(raw),
          ).map((key, value) => MapEntry(key, value.toString()));
        } catch (_) {
          return <String, String>{};
        }
      });
      data[date.day.toString()] =
          (_weekWorkPlan[date.weekday] ?? _CalendarDayKind.off).name;
    }

    for (final entry in monthData.entries) {
      await preferences.setString(entry.key, jsonEncode(entry.value));
    }

    final months = <DateTime>{
      for (var offset = 0; offset < 7; offset++)
        DateTime(
          weekStart.add(Duration(days: offset)).year,
          weekStart.add(Duration(days: offset)).month,
        ),
    };
    final hasWorkingDay = _weekWorkPlan.values.any(
      (kind) =>
          kind == _CalendarDayKind.lead ||
          kind == _CalendarDayKind.sales ||
          kind == _CalendarDayKind.mixed,
    );
    for (final month in months) {
      if (hasWorkingDay) {
        await _setCalendarMonthConfigured(month);
      } else {
        await _setCalendarMonthUnconfigured(month);
      }
    }
    _calendarLayoutRefreshNotifier.value++;
  }

  String _workSystemFromWeekPlan() {
    final hasLead = _weekWorkPlan.values.contains(_CalendarDayKind.lead);
    final hasSales = _weekWorkPlan.values.contains(_CalendarDayKind.sales);
    final hasMixed = _weekWorkPlan.values.contains(_CalendarDayKind.mixed);
    if (hasMixed) return 'Mieszany';
    if (hasLead && hasSales) return 'Cyklami';
    if (hasLead) return 'Umawianie spotkań';
    if (hasSales) return 'Odbywanie spotkań';
    return '';
  }

  void _toggleWeekDay(DateTime date) {
    setState(() {
      final current = _weekWorkPlan[date.weekday] ?? _CalendarDayKind.off;
      _weekWorkPlan[date.weekday] = switch (current) {
        _CalendarDayKind.empty => _CalendarDayKind.off,
        _CalendarDayKind.off => _CalendarDayKind.lead,
        _CalendarDayKind.lead => _CalendarDayKind.sales,
        _CalendarDayKind.sales => _CalendarDayKind.mixed,
        _CalendarDayKind.mixed => _CalendarDayKind.off,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final isIntroStep = _step < _introSteps;
    final isDashboardStep = _step == _introSteps;
    final stepAsset = _assetForStep();
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: isIntroStep ? 0.78 : 0.34),
            ),
          ),
          if (!isDashboardStep)
            Align(
              alignment: Alignment.bottomCenter,
              child: IgnorePointer(
                child: Image.asset(
                  stepAsset,
                  width: MediaQuery.sizeOf(context).width * 0.42,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          Positioned.fill(
            child: SafeArea(
              child: isDashboardStep
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 58, 18, 0),
                        child: _OnboardingSpeechBubble(
                          canGoBack: _step > 0,
                          onPrevious: _previous,
                          onNext: _next,
                          footerLeading: _footerLeadingForStep(),
                          showTail: false,
                          child: _contentForStep(),
                        ),
                      ),
                    )
                  : Transform.translate(
                      offset: Offset(0, isIntroStep ? -54 : -100),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: _OnboardingSpeechBubble(
                            canGoBack: _step > 0,
                            onPrevious: _previous,
                            onNext: _next,
                            footerLeading: _footerLeadingForStep(),
                            tailPointsToCenter: true,
                            child: _contentForStep(),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 10,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_step + 1}/$_totalSteps',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                _OnboardingCloseButton(onTap: widget.onClose),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _assetForStep() {
    if (_step == 0) return _firstAsset;
    if (_step < _introSteps) return _introAsset;
    return _tourSteps[_step - _introSteps].asset;
  }

  Widget _contentForStep() {
    return switch (_step) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _OnboardingTextStep(
            title: 'Hej, jestem Twoim Agentem Sprzedaży D2D!',
            message:
                'Dobrze, że tutaj jesteś. Przeprowadzę Ciebie przez cały proces, jak aplikacja ma Ci pomóc w codziennej pracy. Jak mam się do Ciebie zwracać?',
          ),
          if (_showNicknameError) ...[
            const SizedBox(height: 8),
            const Text(
              'Wpisz ksywkę.',
              style: TextStyle(
                color: appDanger,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
      1 => _OnboardingChoiceStep(
        title: 'Ile już tutaj pracujesz?',
        selected: _experience,
        onSelected: (value) {
          setState(() => _experience = value);
          _next();
        },
        options: const [
          ('Zaczynam', '0-2 miesiące'),
          ('Już co nieco wiem', '2-6 miesięcy'),
          ('Ogarniam to', '6 miesięcy - 2 lata'),
          ('Stary wyjadacz', '2 lata i więcej'),
        ],
      ),
      2 => _OnboardingDailyGoalStep(
        scheduledController: _dailyScheduledGoalController,
        completedController: _dailyCompletedGoalController,
        signedController: _dailySignedGoalController,
      ),
      3 => _OnboardingChoiceStep(
        title: 'Pracujesz solo czy z kimś?',
        selected: _workMode,
        onSelected: (value) {
          setState(() => _workMode = value);
          _next();
        },
        options: const [
          ('Solo', 'Pracuję na swój wynik'),
          ('Z kimś', 'Pracuję razem z drugą osobą lub zespołem'),
        ],
      ),
      4 => _OnboardingChoiceStep(
        title: 'Jaki rodzaj pracy robisz?',
        selected: _contactWorkMode,
        onSelected: (value) {
          setState(() {
            _contactWorkMode = value;
            if (value != 'Praca na kontaktach') _serviceTiming = null;
          });
          _next();
        },
        options: const [
          ('Praca w terenie', 'Jeżdżę po miejscowościach i dodaję punkty'),
          ('Praca na kontaktach', 'Obrabiam gotową bazę telefonicznie'),
        ],
      ),
      5 when _contactWorkMode == 'Praca na kontaktach' => _OnboardingChoiceStep(
        title: 'Jak odbywają się serwisy?',
        selected: _serviceTiming,
        onSelected: (value) {
          setState(() => _serviceTiming = value);
          _next();
        },
        options: const [
          ('Ten sam dzień', 'Serwis umawiany jest na dzień kontaktu'),
          ('Wcześniej', 'Serwis jest umawiany z wyprzedzeniem'),
        ],
      ),
      5 || 6 => _OnboardingWeekPlanStep(
        dayKinds: _weekWorkPlan,
        onDayTap: _toggleWeekDay,
      ),
      6 || 7 => _OnboardingMultiChoiceStep(
        title: 'Co Cię tutaj przyprowadziło?',
        selected: _goals,
        onSelected: (value) {
          setState(() {
            if (_goals.contains(value)) {
              _goals.remove(value);
            } else {
              _goals.add(value);
            }
          });
        },
        options: const [
          ('Skuteczność', 'Chcę zwiększyć sprzedaż'),
          ('Organizacja czasu', 'Chcę lepiej ogarniać cykle pracy'),
          ('Zrozumienie pracy', 'Chcę lepiej widzieć logikę procesu'),
          ('Arkusz aktywności', 'Chcę mieć porządek w działaniach'),
          ('Mniejsze spady', 'Chcę zabezpieczać sprzedaż'),
        ],
      ),
      _ => _OnboardingTextStep(
        title: _tourSteps[_step - _introSteps].title,
        message: _tourSteps[_step - _introSteps].message,
      ),
    };
  }

  Widget? _footerLeadingForStep() {
    if (_step != 0) return null;
    return TextField(
      controller: _nicknameController,
      autofocus: true,
      textInputAction: TextInputAction.done,
      onChanged: (_) {
        if (_showNicknameError) setState(() => _showNicknameError = false);
      },
      onSubmitted: (_) => _next(),
      decoration: const InputDecoration(
        hintText: 'Wpisz ksywkę',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }
}

class _OnboardingDashboardBackground extends StatelessWidget {
  const _OnboardingDashboardBackground();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const BoxDecoration(
                color: appBackground,
                border: Border(bottom: BorderSide(color: appBorder)),
              ),
              child: Row(
                children: [
                  Image.asset('assets/images/app-sidebar-logo.png', height: 34),
                  const Spacer(),
                  const _TopAccountName(),
                  const SizedBox(width: 8),
                  const _TopAccountAvatar(),
                ],
              ),
            ),
          ),
          const Expanded(child: DashboardPage()),
          _BottomNavBar(currentIndex: 0, onDestinationSelected: (_) {}),
        ],
      ),
    );
  }
}

class _OnboardingSpeechBubble extends StatelessWidget {
  const _OnboardingSpeechBubble({
    required this.canGoBack,
    required this.onPrevious,
    required this.onNext,
    required this.child,
    this.footerLeading,
    this.tailPointsToCenter = false,
    this.showTail = true,
  });

  final bool canGoBack;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Widget child;
  final Widget? footerLeading;
  final bool tailPointsToCenter;
  final bool showTail;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 430),
          padding: const EdgeInsets.fromLTRB(16, 18, 14, 12),
          decoration: appPixelPanelDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              child,
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (footerLeading != null) ...[
                    Expanded(child: footerLeading!),
                    const SizedBox(width: 8),
                  ],
                  _OnboardingPixelArrowButton(
                    icon: Icons.chevron_left,
                    enabled: canGoBack,
                    onTap: onPrevious,
                  ),
                  const SizedBox(width: 6),
                  _OnboardingPixelArrowButton(
                    icon: Icons.chevron_right,
                    enabled: true,
                    onTap: onNext,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showTail && tailPointsToCenter)
          const Positioned(
            left: 0,
            right: 0,
            bottom: -24,
            child: Center(child: _OnboardingSpeechTail(centered: true)),
          )
        else if (showTail)
          const Positioned(
            right: 18,
            bottom: -48,
            child: _OnboardingSpeechTail(),
          ),
      ],
    );
  }
}

class _OnboardingPixelArrowButton extends StatelessWidget {
  const _OnboardingPixelArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.38,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 38,
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: const Offset(2, 2),
                child: Icon(
                  icon,
                  size: 32,
                  color: appTextPrimary.withValues(alpha: 0.18),
                ),
              ),
              Icon(icon, size: 32, color: appTextPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingCloseButton extends StatelessWidget {
  const _OnboardingCloseButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox(
        width: 38,
        height: 38,
        child: Icon(Icons.close, color: Colors.white, size: 28),
      ),
    );
  }
}

class _OnboardingSpeechTail extends StatelessWidget {
  const _OnboardingSpeechTail({this.centered = false});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    if (centered) {
      return CustomPaint(
        size: const Size(48, 24),
        painter: _OnboardingCenteredSpeechTailPainter(),
      );
    }

    Widget bubble(double size) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: appSurface,
          shape: BoxShape.circle,
          border: Border.all(color: appBorderStrong, width: 1),
          boxShadow: const [
            BoxShadow(
              color: appPressedShadow,
              offset: Offset(2, 2),
              blurRadius: 0,
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: 82,
      height: 58,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: bubble(18)),
          Positioned(left: 28, top: 18, child: bubble(13)),
          Positioned(left: 56, top: 34, child: bubble(9)),
        ],
      ),
    );
  }
}

class _OnboardingCenteredSpeechTailPainter extends CustomPainter {
  const _OnboardingCenteredSpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = appSurface
      ..style = PaintingStyle.fill;
    final border = Paint()
      ..color = appBorderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, border);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OnboardingTextStep extends StatelessWidget {
  const _OnboardingTextStep({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.12,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          message,
          style: const TextStyle(
            color: appTextSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _OnboardingDailyGoalStep extends StatelessWidget {
  const _OnboardingDailyGoalStep({
    required this.scheduledController,
    required this.completedController,
    required this.signedController,
  });

  final TextEditingController scheduledController;
  final TextEditingController completedController;
  final TextEditingController signedController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Jaki jest Twój dzienny cel?',
          style: TextStyle(
            color: appTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Wpisz liczby, do których chcesz dążyć w zwykły dzień pracy.',
          style: TextStyle(
            color: appTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 12),
        _OnboardingGoalInputRow(
          label: 'Umówione spotkania',
          controller: scheduledController,
        ),
        const SizedBox(height: 8),
        _OnboardingGoalInputRow(
          label: 'Odbyte spotkania',
          controller: completedController,
        ),
        const SizedBox(height: 8),
        _OnboardingGoalInputRow(
          label: 'Spisane umowy',
          controller: signedController,
        ),
      ],
    );
  }
}

class _OnboardingWeekPlanStep extends StatelessWidget {
  const _OnboardingWeekPlanStep({
    required this.dayKinds,
    required this.onDayTap,
  });

  final Map<int, _CalendarDayKind> dayKinds;
  final ValueChanged<DateTime> onDayTap;

  List<DateTime> get _currentWeekDates {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var index = 0; index < 7; index++) monday.add(Duration(days: index)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dates = _currentWeekDates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Jak pracujesz w tym tygodniu?',
          style: TextStyle(
            color: appTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Kliknij dni i ustaw, kiedy umawiasz spotkania, kiedy je odbywasz, a kiedy robisz jedno i drugie.',
          style: TextStyle(
            color: appTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 12),
        const _CalendarLegend(),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final label in const [
              'Pn',
              'Wt',
              'Śr',
              'Cz',
              'Pt',
              'Sb',
              'Nd',
            ])
              Expanded(child: _CalendarWeekdayLabel(label)),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            for (var index = 0; index < dates.length; index++) ...[
              Expanded(
                child: _GoalCalendarDay(
                  day: dates[index].day,
                  kind: dayKinds[dates[index].weekday] ?? _CalendarDayKind.off,
                  contactGoal: null,
                  scheduledGoal: null,
                  completedGoal: null,
                  signedGoal: null,
                  selected: false,
                  anyDaySelected: false,
                  today: _isToday(dates[index]),
                  editing: true,
                  historical: false,
                  editable: true,
                  onTap: () => onDayTap(dates[index]),
                ),
              ),
              if (index + 1 < dates.length) const SizedBox(width: 5),
            ],
          ],
        ),
      ],
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return now.year == date.year &&
        now.month == date.month &&
        now.day == date.day;
  }
}

class _OnboardingGoalInputRow extends StatelessWidget {
  const _OnboardingGoalInputRow({
    required this.label,
    required this.controller,
  });

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(
          width: 64,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            textAlign: TextAlign.center,
            decoration: const InputDecoration(
              hintText: '0',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            ),
          ),
        ),
      ],
    );
  }
}

class _OnboardingChoiceStep extends StatelessWidget {
  const _OnboardingChoiceStep({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<(String, String)> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: appTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        for (final option in options) ...[
          _OnboardingChoiceTile(
            title: option.$1,
            subtitle: option.$2,
            selected: selected == option.$1,
            onTap: () => onSelected(option.$1),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _OnboardingMultiChoiceStep extends StatelessWidget {
  const _OnboardingMultiChoiceStep({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<(String, String)> options;
  final Set<String> selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: appTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        for (final option in options) ...[
          _OnboardingChoiceTile(
            title: option.$1,
            subtitle: option.$2,
            selected: selected.contains(option.$1),
            onTap: () => onSelected(option.$1),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _OnboardingChoiceTile extends StatelessWidget {
  const _OnboardingChoiceTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? appBrandSoft : appSurfaceSoft,
          borderRadius: BorderRadius.circular(appRadius),
          border: Border.all(color: selected ? appBrand : appBorderStrong),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: appTextSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? appBrand : appTextSecondary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
