import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_design.dart';
import 'app_models.dart';

const _supabaseUrl = 'https://xcroireqjttpofihfnql.supabase.co';
const _supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inhjcm9pcmVxanR0cG9maWhmbnFsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODAxNjAzODQsImV4cCI6MjA5NTczNjM4NH0.oqZ8J2BiT8A2tw3rvGfXOlF5ZaHY_EQk7S0dF5cridw';
const _adminEmail = 'kcprstlmch@gmail.com';
const _mobileRedirectUrl = 'io.doorka.app://login-callback';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabaseAnonKey,
  );

  runApp(const DoorkaApp());
}

SupabaseClient get _supabase => Supabase.instance.client;

final Future<SharedPreferences> _sharedPreferencesInstance =
    SharedPreferences.getInstance();

Future<SharedPreferences> _sharedPreferences() => _sharedPreferencesInstance;

final List<Map<String, dynamic>> _localLeadSessions = [];
final ValueNotifier<String?> _avatarPathNotifier = ValueNotifier<String?>(null);
final ValueNotifier<int> _weeklyScheduledGoalNotifier = ValueNotifier<int>(18);
final ValueNotifier<int> _weeklyCompletedGoalNotifier = ValueNotifier<int>(8);
final ValueNotifier<int> _weeklySignedGoalNotifier = ValueNotifier<int>(1);
final ValueNotifier<int> _authRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<String?> _displayNameOverrideNotifier =
    ValueNotifier<String?>(null);
final ValueNotifier<int> _unprocessedMeetingsNotifier = ValueNotifier<int>(0);
final ValueNotifier<int> _statsRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<int> _calendarLayoutRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<Set<String>> _dashboardPinnedClientIdsNotifier =
    ValueNotifier<Set<String>>({});
final ValueNotifier<List<ContactStatus>> _customContactStatusesNotifier =
    ValueNotifier<List<ContactStatus>>([]);
const _avatarPathPreferenceKey = 'doorka.avatar_path';
const _weeklyScheduledGoalPreferenceKey = 'doorka.weekly_scheduled_goal';
const _weeklyCompletedGoalPreferenceKey = 'doorka.weekly_completed_goal';
const _weeklySignedGoalPreferenceKey = 'doorka.weekly_signed_goal';
const _customContactStatusesPreferenceKey = 'doorka.custom_contact_statuses';
const _calendarLayoutPreferencePrefix = 'doorka.calendar_layout';
const _calendarConfiguredPreferencePrefix = 'doorka.calendar_configured.v2';
const _contactSortModePreferenceKey = 'doorka.contact_sort_mode';
const _clientOrderPreferenceKey = 'doorka.client_order';
const _contactOrderPreferenceKey = 'doorka.contact_order';
const _waitingContactOrderPreferenceKey = 'doorka.waiting_contact_order';
const _meetingOrderPreferenceKey = 'doorka.meeting_order';
const _dashboardMeetingOrderPreferenceKey = 'doorka.dashboard_meeting_order';
const _dashboardContactOrderPreferenceKey = 'doorka.dashboard_contact_order';
const _dashboardPinnedClientsPreferenceKey = 'doorka.dashboard_pinned_clients';
const _businessCardSmsPreferenceKey = 'doorka.business_card_sms';
const _defaultBusinessCardSms = 'PRO-NETWORK Kacper S';
const _rememberLoginPreferenceKey = 'doorka.remember_login';
const _rememberedEmailPreferenceKey = 'doorka.remembered_email';
const _rememberedPasswordPreferenceKey = 'doorka.remembered_password';
const _welcomeCompletedPreferencePrefix = 'doorka.welcome_completed';
const _onboardingSkippedPreferencePrefix = 'doorka.onboarding_skipped';
const _manualRefreshTimeout = Duration(seconds: 20);

String _calendarLayoutPreferenceKeyFor(DateTime month) {
  final userId = _supabase.auth.currentUser?.id ?? 'local';
  final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';
  return '$_calendarLayoutPreferencePrefix.$userId.$monthKey';
}

String _calendarConfiguredPreferenceKeyFor(DateTime month) {
  final userId = _supabase.auth.currentUser?.id ?? 'local';
  final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';
  return '$_calendarConfiguredPreferencePrefix.$userId.$monthKey';
}

_CalendarDayKind _calendarDayKindFromStoredValue(String? value) {
  return switch (value) {
    'lead' => _CalendarDayKind.lead,
    'sales' => _CalendarDayKind.sales,
    'mixed' => _CalendarDayKind.mixed,
    'off' || 'empty' => _CalendarDayKind.off,
    _ => _CalendarDayKind.off,
  };
}

Future<_CalendarDayKind> _calendarDayKindForDate(DateTime date) async {
  final month = DateTime(date.year, date.month);
  final preferences = await _sharedPreferences();
  final raw = preferences.getString(_calendarLayoutPreferenceKeyFor(month));
  if (raw != null && raw.isNotEmpty) {
    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw));
      final stored = decoded[date.day.toString()]?.toString();
      if (stored != null) return _calendarDayKindFromStoredValue(stored);
    } catch (_) {}
  }
  return _CalendarDayKind.off;
}

Future<Set<String>> _loadDashboardPinnedClientIds() async {
  final preferences = await _sharedPreferences();
  return preferences
          .getStringList(_dashboardPinnedClientsPreferenceKey)
          ?.toSet() ??
      <String>{};
}

Future<void> _saveDashboardPinnedClientIds(Set<String> ids) async {
  final preferences = await _sharedPreferences();
  await preferences.setStringList(
    _dashboardPinnedClientsPreferenceKey,
    ids.toList(),
  );
  _dashboardPinnedClientIdsNotifier.value = {...ids};
}

Future<List<String>> _loadSavedOrderIds(String preferenceKey) async {
  final preferences = await _sharedPreferences();
  final raw = preferences.getString(preferenceKey);
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.map((item) => item.toString()).toList();
    }
  } catch (_) {
    return const [];
  }
  return const [];
}

Future<void> _saveSavedOrderIds(String preferenceKey, List<String> ids) async {
  final preferences = await _sharedPreferences();
  await preferences.setString(preferenceKey, jsonEncode(ids));
}

String _friendlyAuthErrorMessage(AuthException error) {
  final message = error.message.trim();
  if (message.toLowerCase().contains('invalid login credentials')) {
    return 'Błędne dane logowania';
  }
  return message;
}

bool _isAdminUser(User? user) {
  return (user?.email ?? '').toLowerCase() == _adminEmail;
}

String _welcomeCompletedPreferenceKeyFor(User user) {
  return '$_welcomeCompletedPreferencePrefix.${user.id}';
}

String _onboardingSkippedPreferenceKeyFor(User user) {
  return '$_onboardingSkippedPreferencePrefix.${user.id}';
}

String _userScopedPreferenceKey(String baseKey) {
  final user = _supabase.auth.currentUser;
  if (_isAdminUser(user)) return baseKey;
  final userId = user?.id;
  if (userId == null || userId.isEmpty) return baseKey;
  return '$baseKey.$userId';
}

Future<void> _ensureCurrentMonthCalendarExists() async {
  final now = DateTime.now();
  final month = DateTime(now.year, now.month);
  final preferences = await _sharedPreferences();
  final key = _calendarLayoutPreferenceKeyFor(month);
  final existing = preferences.getString(key);
  if (existing != null && existing.isNotEmpty) return;

  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final data = {
    for (var day = 1; day <= daysInMonth; day++)
      day.toString(): _CalendarDayKind.off.name,
  };
  await preferences.setString(key, jsonEncode(data));
  _calendarLayoutRefreshNotifier.value++;
}

Future<bool> _isCalendarMonthConfigured(DateTime month) async {
  final preferences = await _sharedPreferences();
  final configured =
      preferences.getBool(_calendarConfiguredPreferenceKeyFor(month)) ?? false;
  if (!configured) return false;

  final raw = preferences.getString(_calendarLayoutPreferenceKeyFor(month));
  if (raw == null || raw.isEmpty) return false;

  try {
    final decoded = Map<String, dynamic>.from(jsonDecode(raw));
    return decoded.values.any((value) {
      final kind = _calendarDayKindFromStoredValue(value?.toString());
      return kind == _CalendarDayKind.lead ||
          kind == _CalendarDayKind.sales ||
          kind == _CalendarDayKind.mixed;
    });
  } catch (_) {
    return false;
  }
}

Future<void> _setCalendarMonthConfigured(DateTime month) async {
  final preferences = await _sharedPreferences();
  await preferences.setBool(_calendarConfiguredPreferenceKeyFor(month), true);
}

Future<void> _setCalendarMonthUnconfigured(DateTime month) async {
  final preferences = await _sharedPreferences();
  await preferences.setBool(_calendarConfiguredPreferenceKeyFor(month), false);
}

Future<bool> _isCurrentMonthCalendarConfigured() {
  final now = DateTime.now();
  return _isCalendarMonthConfigured(DateTime(now.year, now.month));
}

Future<void> _saveSalesAgentOnboardingResult(
  User user,
  _SalesAgentOnboardingResult result,
) async {
  final email = user.email?.toLowerCase();
  final nickname = result.nickname.trim();
  try {
    await _supabase.auth.updateUser(
      UserAttributes(
        data: {
          ...?user.userMetadata,
          'full_name': nickname,
          'doorka_experience': result.experience,
          'doorka_work_mode': result.workMode,
          'doorka_work_system': result.workSystem,
          'doorka_main_goal': result.goal,
          'doorka_daily_scheduled_goal': result.dailyScheduledGoal,
          'doorka_daily_completed_goal': result.dailyCompletedGoal,
          'doorka_daily_signed_goal': result.dailySignedGoal,
          'doorka_welcome_completed': true,
        },
      ),
    );
  } catch (_) {
    // Metadane auth są pomocnicze; profil jest głównym zapisem dla aplikacji.
  }

  try {
    await _supabase
        .from('profiles')
        .upsert({
          'id': user.id,
          'email': email,
          'full_name': nickname,
          'role': email == _adminEmail ? 'admin' : 'agent',
        })
        .timeout(const Duration(seconds: 5));
  } catch (_) {
    // Brak zapisu profilu nie może blokować wejścia do aplikacji.
  }
}

List<T> _sortItemsBySavedOrder<T>(
  List<T> items,
  List<String> savedOrder,
  String Function(T item) idOf,
) {
  if (savedOrder.isEmpty) return items;
  final orderIndex = {
    for (var index = 0; index < savedOrder.length; index++)
      savedOrder[index]: index,
  };
  final sorted = [...items];
  sorted.sort((a, b) {
    final aIndex = orderIndex[idOf(a)];
    final bIndex = orderIndex[idOf(b)];
    if (aIndex == null && bIndex == null) return 0;
    if (aIndex == null) return 1;
    if (bIndex == null) return -1;
    return aIndex.compareTo(bIndex);
  });
  return sorted;
}

Widget _reorderProxyDecorator(
  Widget child,
  int index,
  Animation<double> animation,
) {
  return ScaleTransition(
    scale: Tween<double>(begin: 1, end: 1.02).animate(animation),
    child: Material(
      elevation: 8,
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: child,
    ),
  );
}

class _ReorderDragHandle extends StatelessWidget {
  const _ReorderDragHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: appSurface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorderStrong),
      ),
      child: Icon(
        Icons.drag_indicator_rounded,
        size: 20,
        color: appTextPrimary.withValues(alpha: 0.5),
      ),
    );
  }
}

void _ignoreManualRefreshError(Object error) {}

class DoorkaApp extends StatelessWidget {
  const DoorkaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Doorka',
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

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _contactsRefresh = 0;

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
      ClientsPage(onContactRestored: () => setState(() => _contactsRefresh++)),
      const StatisticsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: InkWell(
          borderRadius: BorderRadius.circular(appRadius),
          onTap: () => setState(() => _currentIndex = 0),
          child: Image.asset('assets/images/app-sidebar-logo.png', height: 34),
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
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

class _SalesAgentOnboardingResult {
  const _SalesAgentOnboardingResult({
    required this.nickname,
    required this.experience,
    required this.workMode,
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
  String? _workSystem;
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
      title: 'W realizacji',
      message:
          'Po podpisaniu umowy kontakt przechodzi do realizacji. Tam widzisz etap inwestycji i możesz pilnować dalszego procesu.',
      asset: 'assets/images/onboarding/kciuk_do_gory.png',
      focusLabel: 'Kolejka realizacji',
    ),
    _SalesAgentOnboardingStep(
      title: 'Ustawienia i archiwum',
      message:
          'W ustawieniach znajdziesz typy kontaktów, archiwum, historię i docelowo rozmowę z Agentem Sprzedaży D2D.',
      asset: 'assets/images/onboarding/usmiechniety.png',
      focusLabel: 'Ustawienia',
    ),
    _SalesAgentOnboardingStep(
      title: 'Gotowe',
      message:
          'Świetnie. Kolejne kroki będą już prostsze. Gdy będziesz potrzebować wskazówki, wrócisz do mnie przez Agent Sprzedaży D2D.',
      asset: 'assets/images/onboarding/cieszacy_sie.png',
    ),
  ];

  int get _introSteps => 6;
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

  void _next() {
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
    widget.onFinish(
      _SalesAgentOnboardingResult(
        nickname: _nicknameController.text.trim(),
        experience: _experience ?? '',
        workMode: _workMode ?? '',
        workSystem: _workSystem ?? '',
        goal: _goals.join(', '),
        dailyScheduledGoal: _goalValue(_dailyScheduledGoalController),
        dailyCompletedGoal: _goalValue(_dailyCompletedGoalController),
        dailySignedGoal: _goalValue(_dailySignedGoalController),
        skipped: false,
      ),
    );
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
        title: 'Tryb pracy',
        selected: _workSystem,
        onSelected: (value) {
          setState(() => _workSystem = value);
          _next();
        },
        options: const [
          (
            'Cyklami',
            'Osobno dzień umawiania spotkań i dzień odbywania spotkań',
          ),
          ('Mieszany', 'Umawiam i odbywam spotkania w tym samym dniu'),
        ],
      ),
      5 => _OnboardingMultiChoiceStep(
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

class _TopAccountName extends StatelessWidget {
  const _TopAccountName();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _authRefreshNotifier,
      builder: (context, _, child) {
        return ValueListenableBuilder<String?>(
          valueListenable: _displayNameOverrideNotifier,
          builder: (context, overrideName, child) {
            final user = _supabase.auth.currentUser;
            if (user == null) return const SizedBox.shrink();
            final name = (overrideName?.trim().isNotEmpty ?? false)
                ? overrideName!.trim()
                : _userDisplayName(user).trim();
            if (name.isEmpty) return const SizedBox.shrink();
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                'hej, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: appBrand,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TopAccountAvatar extends StatelessWidget {
  const _TopAccountAvatar();

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    return ValueListenableBuilder<String?>(
      valueListenable: _avatarPathNotifier,
      builder: (context, avatarPath, _) {
        return Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: appSurfaceSoft,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: appBorderStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: avatarPath == null || avatarPath.isEmpty
              ? Text(
                  _userInitials(user),
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                )
              : _AvatarImage(path: avatarPath),
        );
      },
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _items = [
    _BottomNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      label: 'Dashboard',
    ),
    _BottomNavItem(
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups,
      label: 'Kontakty',
    ),
    _BottomNavItem(
      icon: Icons.event_available_outlined,
      selectedIcon: Icons.event_available,
      label: 'Umówione',
    ),
    _BottomNavItem(
      icon: Icons.add,
      selectedIcon: Icons.add,
      label: 'W realizacji',
    ),
    _BottomNavItem(
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart,
      label: 'Statystyka',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: appSurface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 2, thickness: 2, color: appBorderStrong),
            Padding(
              padding: EdgeInsets.fromLTRB(6, 6, 6, bottomInset > 0 ? 2 : 6),
              child: Row(
                children: [
                  for (var index = 0; index < _items.length; index++) ...[
                    Expanded(
                      child: _BottomNavButton(
                        item: _items[index],
                        selected: currentIndex == index,
                        onTap: () => onDestinationSelected(index),
                      ),
                    ),
                    if (index != _items.length - 1)
                      Container(width: 1, height: 34, color: appBorder),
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

class _BottomNavItem {
  const _BottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _BottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? appBrand : appTextSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(appRadius),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 58,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(appRadius),
          border: null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (item.label == 'Konto')
                _BottomAccountInitials(selected: selected)
              else
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: color,
                ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomAccountInitials extends StatelessWidget {
  const _BottomAccountInitials({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    return ValueListenableBuilder<String?>(
      valueListenable: _avatarPathNotifier,
      builder: (context, avatarPath, _) {
        return Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE7EFE8) : const Color(0xFFF2F0EA),
            shape: BoxShape.circle,
            border: Border.all(color: selected ? appBrand : appBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: avatarPath == null || avatarPath.isEmpty
              ? Text(
                  _userInitials(user),
                  style: TextStyle(
                    color: selected ? appBrand : appTextSecondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : _AvatarImage(path: avatarPath),
        );
      },
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Image.network(
        path,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    }

    return Image.file(
      File(path),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }
}

class ContactStatus {
  const ContactStatus(
    this.value,
    this.label,
    this.color, {
    required this.stage,
    this.icon,
    this.isSystem = true,
  });

  final String value;
  final String label;
  final Color color;
  final String stage;
  final IconData? icon;
  final bool isSystem;

  Map<String, dynamic> toJson() {
    return {
      'value': value,
      'label': label,
      'color': color.toARGB32(),
      'stage': stage,
      'icon': icon?.codePoint,
    };
  }

  static ContactStatus fromJson(Map<String, dynamic> json) {
    return ContactStatus(
      json['value']?.toString() ?? '',
      json['label']?.toString() ?? '',
      Color((json['color'] as num?)?.toInt() ?? 0xFF6D6A75),
      stage: json['stage']?.toString() ?? 'contact',
      icon: _contactStatusIconFromCodePoint((json['icon'] as num?)?.toInt()),
      isSystem: false,
    );
  }
}

const _contactStatuses = [
  ContactStatus(
    'scheduled_meeting',
    'Umówione spotkanie',
    Color(0xFF2F5D50),
    stage: 'meeting',
  ),
  ContactStatus(
    'meeting_active',
    'Spotkanie trwa',
    Color(0xFF0F766E),
    stage: 'meeting',
  ),
  ContactStatus(
    'meeting_done',
    'Spotkanie odbyte',
    Color(0xFF2374AB),
    stage: 'meeting',
  ),
  ContactStatus(
    'signed_contract',
    'Spisana umowa',
    Color(0xFF1E8E3E),
    stage: 'meeting',
  ),
  ContactStatus(
    'interested',
    'Zainteresowany',
    Color(0xFF5B7CFA),
    stage: 'contact',
  ),
  ContactStatus('contact', 'Kontakt', Color(0xFF6D6A75), stage: 'contact'),
  ContactStatus('postponed', 'Przełożone', Color(0xFFB7791F), stage: 'meeting'),
  ContactStatus(
    'not_interested',
    'Niezainteresowany',
    Color(0xFFD64545),
    stage: 'contact',
  ),
  ContactStatus(
    'no_contact',
    'Brak kontaktu',
    Color(0xFF8A8F98),
    stage: 'contact',
  ),
];

const _defaultEditableContactStatuses = <ContactStatus>[];

const _defaultEditableContactTypes = [
  ContactStatus(
    'contact_type_subsidy',
    'Dofinansowanie',
    Color(0xFF2374AB),
    stage: 'contact_type',
  ),
  ContactStatus(
    'contact_type_installation_expansion',
    'Rozbudowa instalacji',
    Color(0xFFB7791F),
    stage: 'contact_type',
  ),
];

const _statusPalette = [
  Color(0xFF2F5D50),
  Color(0xFF0F766E),
  Color(0xFF2374AB),
  Color(0xFF5B7CFA),
  Color(0xFF7B61FF),
  Color(0xFFB7791F),
  Color(0xFFF0A202),
  Color(0xFFD64545),
  Color(0xFF6D6A75),
  Color(0xFF2E2D2A),
];

IconData? _contactStatusIconFromCodePoint(int? codePoint) => null;

Color _automaticStatusColor(String stage) {
  final customCount = _customContactStatusesNotifier.value
      .where((status) => status.stage == stage && !status.isSystem)
      .length;
  return _statusPalette[customCount % _statusPalette.length];
}

const _maxContactQualityStars = 3;

const _meetingStatuses = {
  'scheduled_meeting',
  'meeting_active',
  'meeting_done',
  'signed_contract',
  'postponed',
};

bool _isMeetingStatus(String status) {
  return _meetingStatuses.contains(status) ||
      _customContactStatusesNotifier.value.any(
        (item) => item.value == status && item.stage == 'meeting',
      );
}

bool _isUnprocessedMeeting(Contact contact) {
  if (contact.status != 'scheduled_meeting' || contact.contactDate == null) {
    return false;
  }
  final today = DateTime.now();
  final todayOnly = DateTime(today.year, today.month, today.day);
  final contactDay = DateTime(
    contact.contactDate!.year,
    contact.contactDate!.month,
    contact.contactDate!.day,
  );
  return contactDay.isBefore(todayOnly);
}

bool _isCurrentOrUpcomingMeeting(Contact contact) {
  if (!_isMeetingStatus(contact.status) ||
      contact.status == 'signed_contract') {
    return false;
  }
  return !_isUnprocessedMeeting(contact);
}

int _compareContactsByDateAndTime(
  Contact a,
  Contact b, {
  required bool newestFirst,
}) {
  final fallback = newestFirst ? DateTime(1900) : DateTime(9999);
  final aDate = a.contactDate ?? fallback;
  final bDate = b.contactDate ?? fallback;
  final dateCompare = newestFirst
      ? bDate.compareTo(aDate)
      : aDate.compareTo(bDate);
  if (dateCompare != 0) return dateCompare;
  return newestFirst
      ? b.contactTime.compareTo(a.contactTime)
      : a.contactTime.compareTo(b.contactTime);
}

List<Contact> _contactsFromSupabaseData(Object? data) {
  return (data as List)
      .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
      .toList();
}

List<ContactEvent> _contactEventsFromSupabaseData(Object? data) {
  return (data as List)
      .map((item) => ContactEvent.fromMap(Map<String, dynamic>.from(item)))
      .toList();
}

bool _contactEventCountsInStats(ContactEvent event) {
  return event.metadata['count_in_stats'] != false;
}

Future<void> _logContactEvent({
  required Contact contact,
  required String eventType,
  required String eventNote,
  Map<String, dynamic> metadata = const {},
}) async {
  final user = _supabase.auth.currentUser;
  if (user == null || contact.id.isEmpty) return;

  try {
    await _supabase.from('contact_events').insert({
      'agent_id': user.id,
      'contact_id': contact.id,
      'event_type': eventType,
      'event_note': eventNote,
      'metadata': metadata,
    });
  } catch (_) {
    // Dziennik nie moze blokowac pracy agenta, szczegolnie przed wgraniem migracji.
  }
}

Future<List<ContactEvent>> _fetchContactEvents(String contactId) async {
  try {
    final data = await _supabase
        .from('contact_events')
        .select()
        .eq('contact_id', contactId)
        .order('created_at', ascending: false);
    return _contactEventsFromSupabaseData(data);
  } catch (_) {
    return const [];
  }
}

Future<void> _hideContactFromActiveWork(Contact contact, String note) async {
  final archivedAt = DateTime.now().toIso8601String();
  await _supabase
      .from('contacts')
      .update({'archived_at': archivedAt})
      .eq('id', contact.id);
  await _logContactEvent(
    contact: contact,
    eventType: 'contact_hidden',
    eventNote: note,
    metadata: {'archived_at': archivedAt},
  );
}

Future<List<Contact>> _fetchActiveContacts() async {
  final data = await _supabase
      .from('contacts')
      .select()
      .isFilter('archived_at', null)
      .isFilter('moved_to_client_at', null);

  final contacts = _contactsFromSupabaseData(data);
  return _movePostponedMeetingsToTomorrow(contacts);
}

Future<List<Contact>> _movePostponedMeetingsToTomorrow(
  List<Contact> contacts,
) async {
  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final targetDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  final updatedContacts = <Contact>[];

  for (final contact in contacts) {
    if (contact.status != 'postponed') {
      updatedContacts.add(contact);
      continue;
    }

    final targetTime = contact.contactTime.trim().isEmpty
        ? '10:00:00'
        : contact.contactTime;
    final note = _mergeContactNote(
      contact.note,
      'Przełożone bez terminu przeniesione na ${_shortDate(targetDate)} (${_weekdayName(targetDate)}).',
    );

    try {
      await _supabase
          .from('contacts')
          .update({
            'status': 'scheduled_meeting',
            'contact_date': _dateOnly(targetDate),
            'contact_time': targetTime,
            'meeting_time': targetTime,
            'contact_notification': null,
            'note': note,
          })
          .eq('id', contact.id);
      await _logContactEvent(
        contact: contact,
        eventType: 'meeting_rescheduled',
        eventNote:
            'Przełożone bez terminu przeniesione na ${_shortDate(targetDate)}.',
        metadata: {
          'contact_date': _dateOnly(targetDate),
          if (contact.contactDate != null)
            'previous_contact_date': _dateOnly(contact.contactDate!),
          'contact_time': targetTime,
          'source': 'postponed_without_term_cleanup',
        },
      );
      updatedContacts.add(
        contact.copyWith(
          status: 'scheduled_meeting',
          contactDate: targetDate,
          contactTime: targetTime,
          note: note,
        ),
      );
    } catch (_) {
      updatedContacts.add(contact);
    }
  }

  return updatedContacts;
}

const _notSoldReasons = [
  'Cena',
  'Brak osoby decyzyjnej',
  'Nie teraz',
  'Czeka na decyzję',
  'Inne',
];

ContactStatus _statusByValue(String value) {
  return [
    ..._contactStatuses,
    ..._customContactStatusesNotifier.value,
    ..._defaultEditableContactStatuses,
  ].firstWhere(
    (status) => status.value == value,
    orElse: () => _contactStatuses.first,
  );
}

List<ContactStatus> _statusesForStage(String stage) {
  if (stage == 'contact') {
    return _customContactStatusesNotifier.value
        .where((status) => status.stage == stage)
        .toList();
  }

  final statuses = [
    ..._contactStatuses.where((status) => status.stage == stage),
    ..._customContactStatusesNotifier.value.where(
      (status) => status.stage == stage,
    ),
  ];
  if (stage == 'contact_type') {
    return statuses
        .where((status) => !_isRemovedDefaultContactType(status))
        .toList();
  }
  return statuses;
}

String _stageForContactStatus(String status) {
  return _statusByValue(status).stage;
}

List<String> _contactTypeValuesFromRaw(String raw) {
  return raw
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .take(1)
      .toList();
}

String _contactTypeValuesToRaw(List<String> values) {
  return values
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .take(1)
      .join(',');
}

List<ContactStatus> _contactTypeStatusesFor(Contact contact) {
  final rawTypes = contact.contactType.isNotEmpty
      ? contact.contactType
      : contact.contactQuality;
  final values = _contactTypeValuesFromRaw(rawTypes);
  final types = _statusesForStage('contact_type');
  final statuses = <ContactStatus>[];

  for (final value in values) {
    for (final type in types) {
      if (type.value == value) {
        statuses.add(type);
        break;
      }
    }
  }

  if (statuses.isEmpty) return [];
  return statuses.take(1).toList();
}

int _contactQualityStarsFromRaw(String rawQuality) {
  var stars = 0;
  for (final value
      in rawQuality
          .split(RegExp(r'[,;/\s]+'))
          .map((value) => value.trim().toLowerCase())) {
    if (value == 'stars_3' || value == 'top' || value == 'favorite') {
      stars = stars < 3 ? 3 : stars;
    } else if (value == 'stars_2' || value == 'strong') {
      stars = stars < 2 ? 2 : stars;
    } else if (value == 'stars_1' || value == 'relation') {
      stars = stars < 1 ? 1 : stars;
    }
  }
  return stars.clamp(0, _maxContactQualityStars);
}

String? _contactQualityRawFromStars(int stars) {
  final safeStars = stars.clamp(0, _maxContactQualityStars);
  return safeStars == 0 ? null : 'stars_$safeStars';
}

int _compareContactsByFavorite(Contact a, Contact b) {
  final qualityCompare = _contactQualityStarsFromRaw(
    b.contactQuality,
  ).compareTo(_contactQualityStarsFromRaw(a.contactQuality));
  if (qualityCompare != 0) return qualityCompare;

  final createdCompare = (b.createdAt ?? DateTime(1900)).compareTo(
    a.createdAt ?? DateTime(1900),
  );
  if (createdCompare != 0) return createdCompare;

  return a.contactName.toLowerCase().compareTo(b.contactName.toLowerCase());
}

Future<void> _loadCustomContactStatuses() async {
  final preferences = await _sharedPreferences();
  final raw = preferences.getString(
    _userScopedPreferenceKey(_customContactStatusesPreferenceKey),
  );
  if (raw == null || raw.isEmpty) {
    final seededStatuses = _seedDefaultEditableStatuses(const []);
    await _saveCustomContactStatuses(seededStatuses);
    return;
  }

  try {
    final decoded = jsonDecode(raw) as List;
    final loadedStatuses = decoded
        .map((item) => ContactStatus.fromJson(Map<String, dynamic>.from(item)))
        .where((status) => status.value.isNotEmpty && status.label.isNotEmpty)
        .toList();
    final seededStatuses = _seedDefaultEditableStatuses(loadedStatuses);
    await _saveCustomContactStatuses(seededStatuses);
  } catch (_) {
    final seededStatuses = _seedDefaultEditableStatuses(const []);
    await _saveCustomContactStatuses(seededStatuses);
  }
}

List<ContactStatus> _seedDefaultEditableStatuses(List<ContactStatus> statuses) {
  final normalizedStatuses = statuses
      .map(_normalizeEditableStatus)
      .where((status) => !_isRemovedDefaultContactType(status))
      .toList();
  final nextStatuses = [...normalizedStatuses];

  void addDefault(ContactStatus defaultStatus) {
    final hasValue = nextStatuses.any(
      (status) => status.value == defaultStatus.value,
    );
    final hasLabel = nextStatuses.any(
      (status) =>
          status.stage == defaultStatus.stage &&
          _normalizedStatusLabel(status.label) ==
              _normalizedStatusLabel(defaultStatus.label),
    );
    if (!hasValue && !hasLabel) nextStatuses.add(defaultStatus);
  }

  for (final status in _defaultEditableContactStatuses) {
    addDefault(status);
  }
  for (final type in _defaultEditableContactTypes) {
    addDefault(type);
  }

  return nextStatuses;
}

bool _isRemovedDefaultContactType(ContactStatus status) {
  if (status.stage != 'contact_type') return false;
  return status.value == 'contact_type_panels_storage' ||
      _normalizedStatusLabel(status.label) == 'panele z magazynem energii';
}

ContactStatus _normalizeEditableStatus(ContactStatus status) {
  ContactStatus? matchingDefault;
  for (final defaultStatus in [
    ..._defaultEditableContactStatuses,
    ..._defaultEditableContactTypes,
  ]) {
    if (defaultStatus.value == status.value) {
      matchingDefault = defaultStatus;
      break;
    }
  }

  final normalizedLabel =
      status.stage == 'contact_type' &&
          _normalizedStatusLabel(status.label) == 'dotacja'
      ? 'Dofinansowanie'
      : status.label;

  if (matchingDefault == null &&
      normalizedLabel == status.label &&
      status.icon != null) {
    return status;
  }

  return ContactStatus(
    status.value,
    normalizedLabel,
    status.color,
    stage: status.stage,
    icon: status.icon ?? matchingDefault?.icon,
    isSystem: status.isSystem,
  );
}

String _normalizedStatusLabel(String label) {
  return label.trim().toLowerCase();
}

Future<void> _saveCustomContactStatuses(List<ContactStatus> statuses) async {
  _customContactStatusesNotifier.value = statuses;
  final preferences = await _sharedPreferences();
  await preferences.setString(
    _userScopedPreferenceKey(_customContactStatusesPreferenceKey),
    jsonEncode(statuses.map((status) => status.toJson()).toList()),
  );
}

Future<void> _renameContactType(ContactStatus status, String label) async {
  final nextLabel = label.trim();
  if (nextLabel.isEmpty || nextLabel == status.label) return;

  final previousStatuses = [..._customContactStatusesNotifier.value];
  final statuses = [
    for (final item in previousStatuses)
      if (item.value == status.value)
        ContactStatus(
          item.value,
          nextLabel,
          item.color,
          stage: item.stage,
          icon: item.icon,
          isSystem: item.isSystem,
        )
      else
        item,
  ];

  try {
    await _saveCustomContactStatuses(statuses);
  } catch (_) {
    _customContactStatusesNotifier.value = previousStatuses;
    rethrow;
  }
}

Future<void> _pushSettingsSubpage(BuildContext context, Widget page) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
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
          child: FadeTransition(opacity: curvedAnimation, child: child),
        );
      },
    ),
  );
}

String _dateOnly(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String _timeOnly(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _shortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month';
}

String _weekdayName(DateTime date) {
  return const [
    'pon.',
    'wt.',
    'śr.',
    'czw.',
    'pt.',
    'sob.',
    'nd.',
  ][date.weekday - 1];
}

String _weekdayNameFull(DateTime date) {
  return const [
    'Poniedziałek',
    'Wtorek',
    'Środa',
    'Czwartek',
    'Piątek',
    'Sobota',
    'Niedziela',
  ][date.weekday - 1];
}

String _displayDateTime(DateTime date, String time) {
  final shortTime = time.length >= 5 ? time.substring(0, 5) : time;
  return '${_shortDate(date)} (${_weekdayName(date)}), $shortTime';
}

String _addressCity(String address) {
  final trimmedAddress = address.trim();
  if (trimmedAddress.isEmpty) return '';
  final parts = trimmedAddress
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length >= 2) return parts.last;
  return parts.first;
}

bool _isSameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final letters = parts
      .take(2)
      .map((part) => part.characters.first.toUpperCase());
  final result = letters.join();
  return result.isEmpty ? '?' : result;
}

String _userDisplayName(User? user) {
  final metadata = user?.userMetadata ?? <String, dynamic>{};
  final name =
      (metadata['full_name'] ?? metadata['name'] ?? metadata['display_name'])
          ?.toString()
          .trim();
  if (name != null && name.isNotEmpty) return name;

  final email = user?.email ?? '';
  final localPart = email.split('@').first;
  if (localPart.isEmpty) return 'Agent';

  return localPart.replaceAll(RegExp(r'[._-]+'), ' ');
}

String _userInitials(User? user) {
  final displayName = _userDisplayName(user);
  final initials = _initials(displayName);
  if (initials != '?') return initials;

  final email = user?.email ?? '';
  return email.isEmpty ? 'A' : email.characters.first.toUpperCase();
}

Future<void> _callPhone(BuildContext context, String phone) async {
  final uri = Uri(scheme: 'tel', path: _normalizePhone(phone));
  final launched = await launchUrl(uri);
  if (launched || !context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Nie udało się wykonać połączenia.')),
    );
}

String _normalizePhone(String phone) {
  return phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
}

Future<String> _businessCardSmsText() async {
  final preferences = await _sharedPreferences();
  final saved = preferences.getString(_businessCardSmsPreferenceKey)?.trim();
  return saved == null || saved.isEmpty ? _defaultBusinessCardSms : saved;
}

Future<void> _openSmsComposer(
  BuildContext context, {
  required String phone,
  required String message,
}) async {
  if (phone.trim().isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Ten kontakt nie ma numeru telefonu.')),
      );
    return;
  }

  final uri = Uri(
    scheme: 'sms',
    path: _normalizePhone(phone),
    queryParameters: {'body': message},
  );
  final launched = await launchUrl(uri);
  if (launched || !context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Nie udało się otworzyć wiadomości SMS.')),
    );
}

Future<void> _openMap(BuildContext context, String address) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': address,
  });
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (launched || !context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Nie udało się otworzyć mapy.')),
    );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardData {
  const _DashboardData({
    required this.contacts,
    required this.statsContacts,
    required this.clients,
    required this.contactEvents,
    required this.leadSessions,
  });

  final List<Contact> contacts;
  final List<Contact> statsContacts;
  final List<Client> clients;
  final List<ContactEvent> contactEvents;
  final List<Map<String, dynamic>> leadSessions;
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<_DashboardData> _dashboardFuture;
  _CalendarDayKind _todayCalendarKind = _CalendarDayKind.off;
  bool _isCalendarConfigured = false;
  String? _activeDashboardMeetingId;
  List<String> _dashboardMeetingOrderIds = [];
  List<String> _dashboardContactOrderIds = [];

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboardData();
    _loadCalendarState();
    _loadDashboardPinnedClientIds().then((ids) {
      _dashboardPinnedClientIdsNotifier.value = ids;
    });
    _loadDashboardOrderIds();
    _calendarLayoutRefreshNotifier.addListener(_loadCalendarState);
  }

  @override
  void dispose() {
    _calendarLayoutRefreshNotifier.removeListener(_loadCalendarState);
    super.dispose();
  }

  Future<void> _loadCalendarState() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final kind = await _calendarDayKindForDate(today);
    final configured = await _isCurrentMonthCalendarConfigured();
    if (!mounted) return;
    setState(() {
      _todayCalendarKind = kind;
      _isCalendarConfigured = configured;
    });
  }

  Future<void> _loadDashboardOrderIds() async {
    final meetingIds = await _loadSavedOrderIds(
      _dashboardMeetingOrderPreferenceKey,
    );
    final contactIds = await _loadSavedOrderIds(
      _dashboardContactOrderPreferenceKey,
    );
    if (!mounted) return;
    setState(() {
      _dashboardMeetingOrderIds = meetingIds;
      _dashboardContactOrderIds = contactIds;
    });
  }

  Future<_DashboardData> _fetchDashboardData() async {
    final userId = _supabase.auth.currentUser?.id;
    final contacts = await _fetchActiveContacts();
    final statsContactsQuery = _supabase.from('contacts').select();
    final clientsQuery = _supabase
        .from('clients')
        .select()
        .isFilter('archived_at', null);
    final contactEventsQuery = _supabase.from('contact_events').select();
    final statsContactsData = userId == null
        ? await statsContactsQuery
        : await statsContactsQuery.eq('agent_id', userId);
    final clientsData = userId == null
        ? await clientsQuery
        : await clientsQuery.eq('agent_id', userId);
    final contactEventsData = userId == null
        ? await contactEventsQuery
        : await contactEventsQuery.eq('agent_id', userId);
    final leadSessions = await _fetchLeadSessionsForDashboard();

    final statsContacts = _contactsFromSupabaseData(statsContactsData);
    final clients = clientsData
        .map((item) => Client.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    final contactEvents = contactEventsData
        .map((item) => ContactEvent.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    return _DashboardData(
      contacts: contacts,
      statsContacts: statsContacts,
      clients: clients,
      contactEvents: contactEvents,
      leadSessions: leadSessions
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
    );
  }

  Future<List<dynamic>> _fetchLeadSessionsForDashboard() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      final query = _supabase.from('lead_sessions').select();
      final remoteSessions = userId == null
          ? await query
          : await query.eq('agent_id', userId);
      return [...remoteSessions, ..._localLeadSessions];
    } catch (_) {
      return List<Map<String, dynamic>>.from(_localLeadSessions);
    }
  }

  Future<void> _reload() async {
    try {
      final data = await _fetchDashboardData().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _dashboardFuture = Future.value(data));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  void _updateDashboardContact(Contact updatedContact) {
    final currentData = _dashboardFuture;
    currentData.then((data) {
      if (!mounted) return;
      final nextContacts = data.contacts
          .map(
            (contact) =>
                contact.id == updatedContact.id ? updatedContact : contact,
          )
          .where((contact) => contact.status != 'signed_contract')
          .toList();
      setState(() {
        _dashboardFuture = Future.value(
          _DashboardData(
            contacts: nextContacts,
            statsContacts: [
              for (final contact in data.statsContacts)
                if (contact.id == updatedContact.id)
                  updatedContact
                else
                  contact,
            ],
            clients: data.clients,
            contactEvents: data.contactEvents,
            leadSessions: data.leadSessions,
          ),
        );
      });
    });
  }

  bool _isDashboardMeetingOnDay(Contact contact, DateTime day) {
    if (!_isCurrentOrUpcomingMeeting(contact) || contact.contactDate == null) {
      return false;
    }
    return _isSameDay(contact.contactDate!, day);
  }

  bool _isDashboardWeeklyFollowUp(
    Contact contact,
    DateTime weekStart,
    DateTime nextWeekStart,
  ) {
    if (_isMeetingStatus(contact.status) ||
        contact.contactNotification == null) {
      return false;
    }
    final reminder = contact.contactNotification!;
    return !reminder.isBefore(weekStart) && reminder.isBefore(nextWeekStart);
  }

  Future<void> _runDashboardMeetingAction(
    Future<void> Function() action,
  ) async {
    await action();
    if (!mounted) return;
    setState(() => _activeDashboardMeetingId = null);
    await _reload();
  }

  Future<void> _handleDashboardSold(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _sellUnprocessedMeeting(context, meeting),
    );
  }

  Future<void> _handleDashboardNotSold(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _finishNotSoldMeetingFromDashboard(context, meeting),
    );
  }

  Future<void> _handleDashboardPostponed(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _postponeUnprocessedMeetingWithPicker(context, meeting),
    );
  }

  Future<void> _handleDashboardLost(Contact meeting) async {
    await _runDashboardMeetingAction(
      () => _deleteUnprocessedMeeting(context, meeting),
    );
  }

  Future<void> _deleteDashboardContact(Contact contact) async {
    await _hideContactFromActiveWork(contact, 'Kontakt usunięty z dashboardu.');
    _reload();
  }

  Future<void> _addDashboardContact() async {
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'contact',
      addToMeetingDefault: true,
    );
    if (saved == true) _reload();
  }

  Future<void> _reorderDashboardMeetings(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    final nextVisible = [...visibleContacts];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedContact = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedContact);
    final nextIds = nextVisible.map((contact) => contact.id).toList();
    setState(() => _dashboardMeetingOrderIds = nextIds);
    await _saveSavedOrderIds(_dashboardMeetingOrderPreferenceKey, nextIds);
  }

  Future<void> _reorderDashboardContacts(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    final nextVisible = [...visibleContacts];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedContact = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedContact);
    final nextIds = nextVisible.map((contact) => contact.id).toList();
    setState(() => _dashboardContactOrderIds = nextIds);
    await _saveSavedOrderIds(_dashboardContactOrderPreferenceKey, nextIds);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: FutureBuilder<_DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać danych startowych.',
              detail: snapshot.error.toString(),
            );
          }

          final data =
              snapshot.data ??
              const _DashboardData(
                contacts: [],
                statsContacts: [],
                clients: [],
                contactEvents: [],
                leadSessions: [],
              );
          final today = DateTime.now();
          final todayOnly = DateTime(today.year, today.month, today.day);
          final tomorrowOnly = todayOnly.add(const Duration(days: 1));
          final weekStart = _weekStart(today);
          final nextWeekStart = weekStart.add(const Duration(days: 7));
          final todayMeetings =
              data.contacts
                  .where(
                    (contact) => _isDashboardMeetingOnDay(contact, todayOnly),
                  )
                  .toList()
                ..sort(
                  (a, b) =>
                      _compareContactsByDateAndTime(a, b, newestFirst: false),
                );
          final tomorrowMeetings =
              data.contacts
                  .where(
                    (contact) =>
                        _isDashboardMeetingOnDay(contact, tomorrowOnly),
                  )
                  .toList()
                ..sort(
                  (a, b) =>
                      _compareContactsByDateAndTime(a, b, newestFirst: false),
                );
          final collectedContacts = data.contacts
              .where(
                (contact) => _isDashboardWeeklyFollowUp(
                  contact,
                  weekStart,
                  nextWeekStart,
                ),
              )
              .toList();
          final overdueMeetings = data.contacts.where((contact) {
            return _isUnprocessedMeeting(contact);
          }).toList();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _unprocessedMeetingsNotifier.value = overdueMeetings.length;
          });
          final pulseStats = _buildDashboardPulseStats(data);
          final showTodayMeetings =
              _todayCalendarKind == _CalendarDayKind.sales;
          final dashboardMeetings = showTodayMeetings
              ? _sortItemsBySavedOrder(
                  todayMeetings,
                  _dashboardMeetingOrderIds,
                  (contact) => contact.id,
                )
              : _sortItemsBySavedOrder(
                  tomorrowMeetings,
                  _dashboardMeetingOrderIds,
                  (contact) => contact.id,
                );
          final dashboardMeetingsTitle = showTodayMeetings
              ? 'Umówione na dzisiaj'
              : 'Umówione na jutro';
          final dashboardMeetingsEmptyText = showTodayMeetings
              ? 'Brak umówionych spotkań na dzisiaj.'
              : 'Brak umówionych spotkań na jutro.';
          Contact? activeMeeting;
          for (final meeting in todayMeetings) {
            if (meeting.id == _activeDashboardMeetingId) {
              activeMeeting = meeting;
              break;
            }
          }
          final dashboardContacts = _sortItemsBySavedOrder(
            collectedContacts,
            _dashboardContactOrderIds,
            (contact) => contact.id,
          );
          final activeRealizationsCount = data.clients
              .where(_isActiveRealization)
              .length;

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _DashboardBodyPadding(
                  child: _DashboardQuickActionsTile(
                    dayKind: _todayCalendarKind,
                    calendarConfigured: _isCalendarConfigured,
                    activeMeeting: activeMeeting,
                    nextMeeting: todayMeetings.isEmpty
                        ? null
                        : todayMeetings.first,
                    todayMeetingCount: todayMeetings.length,
                    todayScheduledCount: pulseStats.today.value,
                    todaySecondaryCount: pulseStats.today.secondaryValue,
                    onAddContact: _addDashboardContact,
                    onSold: activeMeeting == null
                        ? null
                        : () => _handleDashboardSold(activeMeeting!),
                    onNotSold: activeMeeting == null
                        ? null
                        : () => _handleDashboardNotSold(activeMeeting!),
                    onPostpone: activeMeeting == null
                        ? null
                        : () => _handleDashboardPostponed(activeMeeting!),
                    onLost: activeMeeting == null
                        ? null
                        : () => _handleDashboardLost(activeMeeting!),
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showTodayMeetings) ...[
                        _DashboardSectionTitle(dashboardMeetingsTitle),
                        const SizedBox(height: 6),
                      ],
                      _DashboardList(
                        title: dashboardMeetingsTitle,
                        emptyText: dashboardMeetingsEmptyText,
                        contacts: dashboardMeetings,
                        activeMeetingId: _activeDashboardMeetingId,
                        onToggleActiveMeeting: (meeting) {
                          setState(() {
                            _activeDashboardMeetingId =
                                _activeDashboardMeetingId == meeting.id
                                ? null
                                : meeting.id;
                          });
                        },
                        onDelete: _deleteDashboardContact,
                        onContactChanged: _updateDashboardContact,
                        onReorder: (oldIndex, newIndex) =>
                            _reorderDashboardMeetings(
                              dashboardMeetings,
                              oldIndex,
                              newIndex,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _isCalendarConfigured
                      ? _DashboardPulseTile(stats: pulseStats)
                      : const _DashboardCalendarNotConfiguredTile(),
                ),
                ValueListenableBuilder<Set<String>>(
                  valueListenable: _dashboardPinnedClientIdsNotifier,
                  builder: (context, pinnedClientIds, _) {
                    final pinnedClients = data.clients
                        .where(
                          (client) =>
                              pinnedClientIds.contains(client.id) &&
                              _isActiveRealization(client),
                        )
                        .toList();
                    if (pinnedClients.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      children: [
                        const SizedBox(height: 16),
                        _DashboardBodyPadding(
                          child: Column(
                            children: [
                              for (final client in pinnedClients)
                                _ClientTile(
                                  key: ValueKey(
                                    'dashboard-pinned-${client.id}',
                                  ),
                                  client: client,
                                  onClientChanged: (_) => unawaited(_reload()),
                                  onClientRemoved: (_) => unawaited(_reload()),
                                  onRestoredToMeeting: () =>
                                      unawaited(_reload()),
                                  pinnedToDashboard: true,
                                  onToggleDashboardPin: () async {
                                    final nextIds = {
                                      ..._dashboardPinnedClientIdsNotifier
                                          .value,
                                    }..remove(client.id);
                                    await _saveDashboardPinnedClientIds(
                                      nextIds,
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _DashboardList(
                    title: 'Kontakty na ten tydzień',
                    emptyText: 'Brak ostatnio dodanych kontaktów',
                    contacts: dashboardContacts,
                    leadingIcon: Icons.groups_outlined,
                    onDelete: _deleteDashboardContact,
                    onContactChanged: _updateDashboardContact,
                    onReorder: (oldIndex, newIndex) =>
                        _reorderDashboardContacts(
                          dashboardContacts,
                          oldIndex,
                          newIndex,
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                _DashboardBodyPadding(
                  child: _DashboardRealizationsTile(
                    count: activeRealizationsCount,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  _DashboardPulseStats _buildDashboardPulseStats(_DashboardData data) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final thisWeekStart = _weekStart(now);
    final nextWeekStart = thisWeekStart.add(const Duration(days: 7));
    final thisMonthStart = DateTime(now.year, now.month);
    final nextMonthStart = DateTime(now.year, now.month + 1);
    final dayType = switch (_todayCalendarKind) {
      _CalendarDayKind.lead => 'Dzień leadowy',
      _CalendarDayKind.sales => 'Dzień sprzedażowy',
      _CalendarDayKind.mixed => 'Dzień mieszany',
      _ => 'Dzień wolny',
    };

    return _DashboardPulseStats(
      dayType: dayType,
      primaryLabel:
          (_todayCalendarKind == _CalendarDayKind.sales ||
              _todayCalendarKind == _CalendarDayKind.mixed)
          ? 'Odbyte spotkania'
          : 'Umówione spotkania',
      secondaryLabel:
          (_todayCalendarKind == _CalendarDayKind.sales ||
              _todayCalendarKind == _CalendarDayKind.mixed)
          ? 'Spisane umowy'
          : 'Zebrane kontakty',
      today: _pulseMetricForPeriod(data, todayStart, tomorrowStart),
      week: _pulseMetricForPeriod(data, thisWeekStart, nextWeekStart),
      month: _pulseMetricForPeriod(data, thisMonthStart, nextMonthStart),
    );
  }

  _DashboardPulseMetric _pulseMetricForPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
  ) {
    if (_todayCalendarKind == _CalendarDayKind.sales ||
        _todayCalendarKind == _CalendarDayKind.mixed) {
      return _DashboardPulseMetric(
        value: _eventsInPeriod(data, start, end, {
          'meeting_not_sold',
          'meeting_missed',
          'contract_signed',
        }),
        secondaryValue: _eventsInPeriod(data, start, end, {'contract_signed'}),
      );
    }

    return _DashboardPulseMetric(
      value: _scheduledMeetingsInPeriod(data, start, end),
      secondaryValue: _eventsInPeriod(data, start, end, {'contact_created'}),
    );
  }

  int _scheduledMeetingsInPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
  ) {
    final scheduled = _eventsInPeriod(data, start, end, {
      'meeting_scheduled',
      'meeting_rescheduled',
    });
    final removed = _eventsInPeriod(data, start, end, {
      'meeting_returned_to_contact',
    });
    return (scheduled - removed).clamp(0, scheduled);
  }

  int _eventsInPeriod(
    _DashboardData data,
    DateTime start,
    DateTime end,
    Set<String> eventTypes,
  ) {
    return data.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              eventTypes.contains(event.eventType) &&
              _isDateInPeriod(event.createdAt, start, end),
        )
        .length;
  }

  bool _isDateInPeriod(DateTime? date, DateTime start, DateTime end) {
    if (date == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && day.isBefore(end);
  }

  DateTime _weekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }
}

class _DashboardBodyPadding extends StatelessWidget {
  const _DashboardBodyPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: child,
    );
  }
}

class _DashboardSectionTitle extends StatelessWidget {
  const _DashboardSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: appTextPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _DashboardQuickActionsTile extends StatelessWidget {
  const _DashboardQuickActionsTile({
    required this.dayKind,
    required this.calendarConfigured,
    required this.activeMeeting,
    required this.nextMeeting,
    required this.todayMeetingCount,
    required this.todayScheduledCount,
    required this.todaySecondaryCount,
    required this.onAddContact,
    required this.onSold,
    required this.onNotSold,
    required this.onPostpone,
    required this.onLost,
  });

  final _CalendarDayKind dayKind;
  final bool calendarConfigured;
  final Contact? activeMeeting;
  final Contact? nextMeeting;
  final int todayMeetingCount;
  final int todayScheduledCount;
  final int todaySecondaryCount;
  final VoidCallback onAddContact;
  final VoidCallback? onSold;
  final VoidCallback? onNotSold;
  final VoidCallback? onPostpone;
  final VoidCallback? onLost;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 245,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black,
            border: Border.all(color: appBorderStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/active-lead-session-bg.webp',
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(color: Colors.black.withValues(alpha: 0.74)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 60, 10, 40),
                child: _DashboardDayTileContent(
                  dayKind: dayKind,
                  calendarConfigured: calendarConfigured,
                  activeMeeting: activeMeeting,
                  nextMeeting: nextMeeting,
                  todayMeetingCount: todayMeetingCount,
                  todayScheduledCount: todayScheduledCount,
                  todaySecondaryCount: todaySecondaryCount,
                  onAddContact: onAddContact,
                  onSold: onSold,
                  onNotSold: onNotSold,
                  onPostpone: onPostpone,
                  onLost: onLost,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardDayTileContent extends StatelessWidget {
  const _DashboardDayTileContent({
    required this.dayKind,
    required this.calendarConfigured,
    required this.activeMeeting,
    required this.nextMeeting,
    required this.todayMeetingCount,
    required this.todayScheduledCount,
    required this.todaySecondaryCount,
    required this.onAddContact,
    required this.onSold,
    required this.onNotSold,
    required this.onPostpone,
    required this.onLost,
  });

  final _CalendarDayKind dayKind;
  final bool calendarConfigured;
  final Contact? activeMeeting;
  final Contact? nextMeeting;
  final int todayMeetingCount;
  final int todayScheduledCount;
  final int todaySecondaryCount;
  final VoidCallback onAddContact;
  final VoidCallback? onSold;
  final VoidCallback? onNotSold;
  final VoidCallback? onPostpone;
  final VoidCallback? onLost;

  String _meetingTime(Contact meeting) {
    final time = meeting.contactTime.trim();
    if (time.length >= 5) return time.substring(0, 5);
    return time.isEmpty ? '--:--' : time;
  }

  @override
  Widget build(BuildContext context) {
    if (!calendarConfigured) {
      return const _DashboardDayMessage(
        title: 'Skonfiguruj kalendarz pracy',
        subtitle:
            'Ustaw kalendarz, żeby Dashboard wiedział, co robisz dzisiaj.',
      );
    }

    if (dayKind == _CalendarDayKind.off || dayKind == _CalendarDayKind.empty) {
      return const _DashboardDayMessage(
        title: 'Dzisiaj dzień wolny',
        subtitle: 'Odpocznij spokojnie. Praca wróci w kolejnym dniu roboczym.',
      );
    }

    if (dayKind == _CalendarDayKind.lead) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Dzisiaj leadowanie',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$todayScheduledCount umówionych • $todaySecondaryCount kontaktów',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 190,
                child: _DashboardQuickActionButton(
                  label: 'Dodaj kontakt',
                  icon: Icons.person_add_alt_1_outlined,
                  onPressed: onAddContact,
                  backgroundColor: const Color(0xFFCFE9D6),
                  foregroundColor: const Color(0xFF1E6B36),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (activeMeeting != null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 330),
          child: Row(
            children: [
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Spisana umowa',
                  icon: Icons.check_circle_outline,
                  onPressed: onSold,
                  backgroundColor: const Color(0xFFCFE9D6),
                  foregroundColor: const Color(0xFF1E6B36),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Nie sprzedane',
                  icon: Icons.warning_amber_rounded,
                  onPressed: onNotSold,
                  backgroundColor: const Color(0xFFF7E7AE),
                  foregroundColor: const Color(0xFF755400),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Przełożone',
                  icon: Icons.redo_rounded,
                  onPressed: onPostpone,
                  backgroundColor: const Color(0xFFCFE0F4),
                  foregroundColor: const Color(0xFF1D5E9D),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DashboardQuickActionButton(
                  label: 'Spad',
                  icon: Icons.close_rounded,
                  onPressed: onLost,
                  backgroundColor: const Color(0xFFF1CACA),
                  foregroundColor: const Color(0xFF9E2B2B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final meeting = nextMeeting;
    if (meeting == null) {
      return const _DashboardDayMessage(
        title: 'Dzisiaj spotkania',
        subtitle: 'Nie masz jeszcze spotkania na dzisiaj.',
      );
    }

    return _DashboardDayMessage(
      title: 'Dzisiaj spotkania',
      subtitle:
          'Najbliższe: ${_meetingTime(meeting)} • ${meeting.contactName.isEmpty ? 'Bez nazwy' : meeting.contactName}',
      footer: '$todayMeetingCount spotkań na dzisiaj',
    );
  }
}

class _DashboardDayMessage extends StatelessWidget {
  const _DashboardDayMessage({
    required this.title,
    required this.subtitle,
    this.footer,
  });

  final String title;
  final String subtitle;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.18,
              ),
            ),
            if (footer != null) ...[
              const SizedBox(height: 8),
              Text(
                footer!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardQuickActionButton extends StatelessWidget {
  const _DashboardQuickActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(58),
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: foregroundColor),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardPulseStats {
  const _DashboardPulseStats({
    required this.dayType,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.today,
    required this.week,
    required this.month,
  });

  final String dayType;
  final String primaryLabel;
  final String secondaryLabel;
  final _DashboardPulseMetric today;
  final _DashboardPulseMetric week;
  final _DashboardPulseMetric month;
}

class _DashboardPulseMetric {
  const _DashboardPulseMetric({
    required this.value,
    required this.secondaryValue,
  });

  final int value;
  final int secondaryValue;
}

class _DashboardRealizationsTile extends StatelessWidget {
  const _DashboardRealizationsTile({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final hasRealizations = count > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(5),
      decoration: appPixelPanelDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              hasRealizations ? 'Realizacji' : 'Nie ma realizacji w tym czasie',
              style: const TextStyle(color: appTextSecondary, fontSize: 13),
            ),
          ),
          if (hasRealizations)
            Text(
              count.toString(),
              style: const TextStyle(color: appTextSecondary, fontSize: 13),
            ),
        ],
      ),
    );
  }
}

class _DashboardCalendarNotConfiguredTile extends StatelessWidget {
  const _DashboardCalendarNotConfiguredTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(),
      child: const Text(
        'Najpierw skonfiguruj kalendarz, żeby wyświetlić statystyki.',
        style: TextStyle(color: appTextSecondary, fontSize: 13, height: 1.35),
      ),
    );
  }
}

class _DashboardPulseTile extends StatelessWidget {
  const _DashboardPulseTile({required this.stats});

  final _DashboardPulseStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: appPixelPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DashboardPulsePrimary(
            label: stats.primaryLabel,
            value: stats.today.value,
            secondaryLabel: stats.secondaryLabel,
            secondaryValue: stats.today.secondaryValue,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DashboardPulseMini(
                  label: 'Tydzień',
                  value: stats.week.value,
                  secondaryValue: stats.week.secondaryValue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DashboardPulseMini(
                  label: 'Miesiąc',
                  value: stats.month.value,
                  secondaryValue: stats.month.secondaryValue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardPulsePrimary extends StatelessWidget {
  const _DashboardPulsePrimary({
    required this.label,
    required this.value,
    required this.secondaryLabel,
    required this.secondaryValue,
  });

  final String label;
  final int value;
  final String secondaryLabel;
  final int secondaryValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: appInsetPanelDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.toString(),
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 42, color: appBorderStrong),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                secondaryValue.toString(),
                style: const TextStyle(
                  color: appTextPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                secondaryLabel,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: appTextSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardPulseMini extends StatelessWidget {
  const _DashboardPulseMini({
    required this.label,
    required this.value,
    required this.secondaryValue,
  });

  final String label;
  final int value;
  final int secondaryValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: appInsetPanelDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            '$value / $secondaryValue',
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardList extends StatelessWidget {
  const _DashboardList({
    required this.title,
    required this.emptyText,
    required this.contacts,
    required this.onDelete,
    this.onContactChanged,
    this.activeMeetingId,
    this.onToggleActiveMeeting,
    this.leadingIcon,
    this.onReorder,
  });

  final String title;
  final String emptyText;
  final List<Contact> contacts;
  final ValueChanged<Contact> onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final String? activeMeetingId;
  final ValueChanged<Contact>? onToggleActiveMeeting;
  final IconData? leadingIcon;
  final ReorderCallback? onReorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: appPixelPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (contacts.isEmpty)
            SizedBox(
              width: double.infinity,
              child: Text(
                emptyText,
                style: const TextStyle(color: appTextSecondary),
              ),
            )
          else if (onReorder == null)
            for (var index = 0; index < contacts.length; index++) ...[
              if (index > 0)
                const Divider(height: 10, thickness: 1, color: appBorder),
              _RecentContactTile(
                contact: contacts[index],
                onDelete: () => onDelete(contacts[index]),
                onContactChanged: onContactChanged,
                canDelete: true,
                meetingActive: contacts[index].id == activeMeetingId,
                onToggleMeetingActive: onToggleActiveMeeting == null
                    ? null
                    : () => onToggleActiveMeeting!(contacts[index]),
              ),
            ]
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: onReorder!,
              proxyDecorator: _reorderProxyDecorator,
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return Stack(
                  key: ValueKey('dashboard-reorder-${contact.id}'),
                  children: [
                    _RecentContactTile(
                      contact: contact,
                      onDelete: () => onDelete(contact),
                      onContactChanged: onContactChanged,
                      canDelete: true,
                      meetingActive: contact.id == activeMeetingId,
                      onToggleMeetingActive: onToggleActiveMeeting == null
                          ? null
                          : () => onToggleActiveMeeting!(contact),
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
      ),
    );
  }
}

class _RecentContactTile extends StatefulWidget {
  const _RecentContactTile({
    required this.contact,
    required this.onDelete,
    this.onContactChanged,
    this.canDelete = true,
    this.meetingActive = false,
    this.onToggleMeetingActive,
  });

  final Contact contact;
  final VoidCallback onDelete;
  final ValueChanged<Contact>? onContactChanged;
  final bool canDelete;
  final bool meetingActive;
  final VoidCallback? onToggleMeetingActive;

  @override
  State<_RecentContactTile> createState() => _RecentContactTileState();
}

class _RecentContactTileState extends State<_RecentContactTile> {
  double _dragOffset = 0;
  late Contact _displayContact;

  @override
  void initState() {
    super.initState();
    _displayContact = widget.contact;
  }

  @override
  void didUpdateWidget(covariant _RecentContactTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contact != widget.contact) {
      _displayContact = widget.contact;
    }
  }

  void _closeActions() {
    setState(() {
      _dragOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final contact = _displayContact;
    final isMeeting = _isMeetingStatus(contact.status);
    final trailingText = isMeeting
        ? (contact.contactTime.length >= 5
              ? contact.contactTime.substring(0, 5)
              : contact.contactTime)
        : '';
    final tile = _ContactDashboardTileContent(
      contact: contact,
      trailingText: trailingText,
      trailingActionIcon: isMeeting && widget.onToggleMeetingActive != null
          ? (widget.meetingActive
                ? Icons.stop_rounded
                : Icons.play_arrow_rounded)
          : null,
      trailingActionTooltip: widget.meetingActive
          ? 'Zakończ rozliczanie'
          : 'Rozlicz spotkanie',
      onTrailingAction: widget.onToggleMeetingActive,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final actionsWidth = constraints.maxWidth * 0.3;
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            if (!widget.canDelete) return;
            setState(() {
              final nextOffset = _dragOffset + details.delta.dx;
              _dragOffset = nextOffset.clamp(-actionsWidth, 0);
            });
          },
          onHorizontalDragEnd: (details) async {
            if (!widget.canDelete) return;
            final velocity = details.primaryVelocity ?? 0;
            if (_dragOffset <= -actionsWidth || velocity < -1100) {
              _closeActions();
              await _confirmDelete(context);
            } else {
              _closeActions();
            }
          },
          onHorizontalDragCancel: () {
            if (!widget.canDelete) return;
            _closeActions();
          },
          child: Stack(
            children: [
              if (widget.canDelete)
                Positioned.fill(
                  right: 0,
                  child: _SwipeDeleteActionPane(
                    onPressed: () => _confirmDelete(context),
                  ),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(_dragOffset, 0, 0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    final updatedContact = await showContactDetailsSheet(
                      context,
                      contact,
                    );
                    if (updatedContact == null || !mounted) return;
                    setState(() => _displayContact = updatedContact);
                    widget.onContactChanged?.call(updatedContact);
                  },
                  child: tile,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (!widget.canDelete) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 18, 12, 8),
        title: _DialogTitleWithClose(
          title: 'Usunąć kontakt na stałe?',
          onClose: () => Navigator.of(context).pop(false),
        ),
        content: const Text('Kontakt zostanie usunięty z aplikacji.'),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: appDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      widget.onDelete();
    } else if (mounted) {
      _closeActions();
    }
  }
}

class _ContactDashboardTileContent extends StatelessWidget {
  const _ContactDashboardTileContent({
    required this.contact,
    required this.trailingText,
    this.trailingActionIcon,
    this.trailingActionTooltip,
    this.onTrailingAction,
  });

  final Contact contact;
  final String trailingText;
  final IconData? trailingActionIcon;
  final String? trailingActionTooltip;
  final VoidCallback? onTrailingAction;

  @override
  Widget build(BuildContext context) {
    final isMeeting = _isMeetingStatus(contact.status);
    return Material(
      color: appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            if (isMeeting && trailingText.isNotEmpty) ...[
              Expanded(
                flex: 15,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    trailingText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ] else ...[
              CircleAvatar(
                radius: 18,
                backgroundColor: appBrandSoft,
                foregroundColor: appBrand,
                child: Text(
                  _initials(contact.contactName),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            Expanded(
              flex: isMeeting ? 70 : 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _DashboardContactText(contact: contact),
              ),
            ),
            if (isMeeting &&
                trailingActionIcon != null &&
                onTrailingAction != null) ...[
              const SizedBox(width: 8),
              Expanded(
                flex: 15,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: IconButton(
                      tooltip: trailingActionTooltip,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      onPressed: onTrailingAction,
                      icon: Icon(
                        trailingActionIcon,
                        color: const Color(0xFF1E6B36),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (!isMeeting && trailingText.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                trailingText,
                style: const TextStyle(
                  color: appBrand,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            if (!isMeeting &&
                trailingActionIcon != null &&
                onTrailingAction != null) ...[
              const SizedBox(width: 4),
              SizedBox(
                width: 34,
                height: 34,
                child: IconButton(
                  tooltip: trailingActionTooltip,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  onPressed: onTrailingAction,
                  icon: Icon(
                    trailingActionIcon,
                    color: appTextPrimary,
                    size: 24,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardContactText extends StatelessWidget {
  const _DashboardContactText({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final subtitle = _dashboardContactSubtitle(context, contact);
    final isMeeting = _isMeetingStatus(contact.status);
    final city = isMeeting ? _addressCity(contact.address) : '';

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: appTextPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (city.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(width: 1, height: 14, color: appBorderStrong),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: appTextSecondary, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

String _dashboardContactSubtitle(BuildContext context, Contact contact) {
  if (_isMeetingStatus(contact.status)) {
    return contact.note;
  }

  final parts = <String>[];
  if (contact.contactDate != null && contact.contactTime.isNotEmpty) {
    parts.add(_displayDateTime(contact.contactDate!, contact.contactTime));
  } else if (contact.contactNotification != null) {
    parts.add(
      _displayDateTime(
        contact.contactNotification!,
        TimeOfDay.fromDateTime(contact.contactNotification!).format(context),
      ),
    );
  }
  if (contact.address.isNotEmpty) parts.add(contact.address);
  if (contact.note.isNotEmpty) parts.add(contact.note);
  return parts.join(' | ');
}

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

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key, required this.refreshSignal});

  final int refreshSignal;

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  late Future<List<Contact>> _contactsFuture;
  List<Contact> _contactsCache = [];
  final Set<String> _selectedContactIds = {};
  int _contactTilesResetSignal = 0;
  bool _sortContactsByQuality = true;
  List<String> _contactOrderIds = [];
  List<String> _waitingContactOrderIds = [];

  @override
  void initState() {
    super.initState();
    _loadContactSortPreference();
    _loadContactOrderIds();
    _contactsFuture = _fetchContacts();
  }

  Future<void> _loadContactSortPreference() async {
    final preferences = await _sharedPreferences();
    if (!mounted) return;
    final mode = preferences.getString(_contactSortModePreferenceKey);
    setState(() => _sortContactsByQuality = mode != 'latest');
  }

  Future<void> _setContactSortMode(bool sortByQuality) async {
    final preferences = await _sharedPreferences();
    await preferences.setString(
      _contactSortModePreferenceKey,
      sortByQuality ? 'quality' : 'latest',
    );
    if (!mounted) return;
    setState(() => _sortContactsByQuality = sortByQuality);
  }

  Future<void> _loadContactOrderIds() async {
    final contactIds = await _loadSavedOrderIds(_contactOrderPreferenceKey);
    final waitingIds = await _loadSavedOrderIds(
      _waitingContactOrderPreferenceKey,
    );
    if (!mounted) return;
    setState(() {
      _contactOrderIds = contactIds;
      _waitingContactOrderIds = waitingIds;
    });
  }

  @override
  void didUpdateWidget(covariant ContactsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      _reload();
    }
  }

  Future<List<Contact>> _fetchContacts() async {
    final contacts = await _fetchActiveContacts();
    final visibleContacts = contacts
        .where((contact) => !_isMeetingStatus(contact.status))
        .toList();
    visibleContacts.sort(_compareContactsByFavorite);
    _contactsCache = visibleContacts;
    return visibleContacts;
  }

  bool _isWaitingContact(Contact contact) =>
      contact.contactNotification != null;

  Future<void> _reload() async {
    if (!mounted) return;
    try {
      final contacts = await _fetchContacts().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _contactsFuture = Future.value(contacts));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  Future<void> _addContact() async {
    final saved = await showAddContactSheet(context, initialStatus: 'contact');
    if (saved == true) {
      _reload();
    }
  }

  void _resetOpenContactTiles() {
    if (!mounted) return;
    setState(() => _contactTilesResetSignal++);
  }

  Future<void> _deleteContact(Contact contact) async {
    await _hideContactFromActiveWork(
      contact,
      'Kontakt usunięty z aktywnej listy.',
    );
    final nextContacts = _contactsCache
        .where((item) => item.id != contact.id)
        .toList();
    nextContacts.sort(_compareContactsByFavorite);
    setState(() => _contactsCache = nextContacts);
  }

  Future<void> _moveContactToMeeting(Contact contact) async {
    final updatedData = await _supabase
        .from('contacts')
        .update({
          'status': 'scheduled_meeting',
          'contact_date': _dateOnly(
            DateTime.now().add(const Duration(days: 1)),
          ),
          'contact_time': '18:00:00',
          'meeting_time': '18:00:00',
        })
        .eq('id', contact.id)
        .select()
        .single();
    final updatedContact = Contact.fromMap(
      Map<String, dynamic>.from(updatedData),
    );
    await _logContactEvent(
      contact: updatedContact,
      eventType: 'meeting_scheduled',
      eventNote: 'Kontakt przeniesiony do umówionych spotkań.',
      metadata: {
        'previous_status': contact.status,
        'next_status': updatedContact.status,
        'contact_date': updatedContact.contactDate?.toIso8601String(),
        'contact_time': updatedContact.contactTime,
      },
    );
    _updateContactInList(updatedContact);
  }

  void _toggleContactSelection(Contact contact) {
    if (!mounted) return;
    setState(() {
      if (_selectedContactIds.contains(contact.id)) {
        _selectedContactIds.remove(contact.id);
      } else {
        _selectedContactIds.add(contact.id);
      }
    });
  }

  void _updateContactInList(Contact updatedContact) {
    if (_isMeetingStatus(updatedContact.status)) {
      final nextContacts = _contactsCache
          .where((contact) => contact.id != updatedContact.id)
          .toList();
      nextContacts.sort(_compareContactsByFavorite);
      setState(() => _contactsCache = nextContacts);
      return;
    }

    final hadContact = _contactsCache.any(
      (contact) => contact.id == updatedContact.id,
    );
    final nextContacts = hadContact
        ? [
            for (final contact in _contactsCache)
              if (contact.id == updatedContact.id) updatedContact else contact,
          ]
        : [..._contactsCache, updatedContact];

    nextContacts.sort(_compareContactsByFavorite);
    setState(() => _contactsCache = nextContacts);
  }

  List<Contact> _sortedContacts(List<Contact> contacts) {
    final sortedContacts = [...contacts];
    final contactTypes = _statusesForStage('contact_type');
    sortedContacts.sort((a, b) {
      final typeCompare = _contactTypeOrderIndex(
        a,
        contactTypes,
      ).compareTo(_contactTypeOrderIndex(b, contactTypes));
      if (typeCompare != 0) return typeCompare;

      return _sortContactsByQuality
          ? _compareContactsByFavorite(a, b)
          : (b.createdAt ?? DateTime(1900)).compareTo(
              a.createdAt ?? DateTime(1900),
            );
    });
    return sortedContacts;
  }

  List<Contact> _sortedActiveContacts(List<Contact> contacts) {
    return _sortItemsBySavedOrder(
      _sortedContacts(contacts),
      _contactOrderIds,
      (contact) => contact.id,
    );
  }

  List<Contact> _sortedWaitingContacts(List<Contact> contacts) {
    return _sortItemsBySavedOrder(
      _sortedContacts(contacts),
      _waitingContactOrderIds,
      (contact) => contact.id,
    );
  }

  Future<void> _reorderVisibleContacts(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    await _reorderContactsWithPreference(
      visibleContacts,
      oldIndex,
      newIndex,
      _contactOrderPreferenceKey,
      (ids) => _contactOrderIds = ids,
    );
  }

  Future<void> _reorderWaitingContacts(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
  ) async {
    await _reorderContactsWithPreference(
      visibleContacts,
      oldIndex,
      newIndex,
      _waitingContactOrderPreferenceKey,
      (ids) => _waitingContactOrderIds = ids,
    );
  }

  Future<void> _reorderContactsWithPreference(
    List<Contact> visibleContacts,
    int oldIndex,
    int newIndex,
    String preferenceKey,
    void Function(List<String> ids) updateOrderIds,
  ) async {
    final nextVisible = [...visibleContacts];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedContact = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedContact);
    final nextIds = nextVisible.map((contact) => contact.id).toList();
    setState(() => updateOrderIds(nextIds));
    await _saveSavedOrderIds(preferenceKey, nextIds);
  }

  int _contactTypeOrderIndex(
    Contact contact,
    List<ContactStatus> contactTypes,
  ) {
    final values = _contactTypeValuesFromRaw(contact.contactType);
    if (values.isEmpty) return contactTypes.length + 1;
    final index = contactTypes.indexWhere((type) => type.value == values.first);
    return index == -1 ? contactTypes.length + 1 : index;
  }

  Future<void> _reorderContactTypePriority(int oldIndex, int newIndex) async {
    final types = _statusesForStage('contact_type');
    if (oldIndex < 0 ||
        oldIndex >= types.length ||
        newIndex < 0 ||
        newIndex >= types.length ||
        oldIndex == newIndex) {
      return;
    }

    final movedValue = types[oldIndex].value;
    final targetValue = types[newIndex].value;
    final previousStatuses = [..._customContactStatusesNotifier.value];
    final contactTypes = previousStatuses
        .where((status) => status.stage == 'contact_type')
        .toList();
    final movedIndex = contactTypes.indexWhere(
      (status) => status.value == movedValue,
    );
    final targetIndex = contactTypes.indexWhere(
      (status) => status.value == targetValue,
    );
    if (movedIndex == -1 || targetIndex == -1) return;

    final movedType = contactTypes.removeAt(movedIndex);
    contactTypes.insert(targetIndex, movedType);

    var typeIndex = 0;
    final nextStatuses = previousStatuses.map((status) {
      if (status.stage != 'contact_type') return status;
      return contactTypes[typeIndex++];
    }).toList();

    try {
      await _saveCustomContactStatuses(nextStatuses);
      if (!mounted) return;
      setState(() {});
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

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<List<Contact>>(
        future: _contactsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać kontaktów.',
              detail: snapshot.error.toString(),
            );
          }

          final contacts = _contactsCache;
          final activeContacts = _sortedActiveContacts(
            contacts.where((contact) => !_isWaitingContact(contact)).toList(),
          );
          final waitingContacts = _sortedWaitingContacts(
            contacts.where(_isWaitingContact).toList(),
          );

          if (contacts.isEmpty) {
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
                                  icon: Icons.contacts_outlined,
                                  text: 'Nie masz jeszcze kontaktów.',
                                  detail: 'Dodaj pierwszy kontakt.',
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
                    child: _AddContactHorizontalButton(onPressed: _addContact),
                  ),
                ),
              ],
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: RefreshIndicator(
                  onRefresh: _reload,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _resetOpenContactTiles,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 96),
                      children: [
                        _ContactSortBar(
                          sortByQuality: _sortContactsByQuality,
                          contactCount: contacts.length,
                          onSelectQuality: () => _setContactSortMode(true),
                          onSelectLatest: () => _setContactSortMode(false),
                        ),
                        _ContactTypeOrderTabs(
                          onReorder: _reorderContactTypePriority,
                        ),
                        _ReorderableContactTileList(
                          contacts: activeContacts,
                          onReorder: (oldIndex, newIndex) =>
                              _reorderVisibleContacts(
                                activeContacts,
                                oldIndex,
                                newIndex,
                              ),
                          itemBuilder: (contact) => _ContactTile(
                            key: ValueKey(contact.id),
                            contact: contact,
                            isSelected: _selectedContactIds.contains(
                              contact.id,
                            ),
                            isSelectionMode: _selectedContactIds.isNotEmpty,
                            primaryActionIcon: Icons.event_available_outlined,
                            primaryActionLabel: 'Umów',
                            onPrimaryAction: () =>
                                _moveContactToMeeting(contact),
                            onDelete: () => _deleteContact(contact),
                            onContactChanged: _updateContactInList,
                            onToggleSelection: () =>
                                _toggleContactSelection(contact),
                            resetSignal: _contactTilesResetSignal,
                          ),
                        ),
                        if (waitingContacts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const _ContactDetailsSectionTitle('Do przeczekania'),
                          const SizedBox(height: 8),
                          _ReorderableContactTileList(
                            contacts: waitingContacts,
                            onReorder: (oldIndex, newIndex) =>
                                _reorderWaitingContacts(
                                  waitingContacts,
                                  oldIndex,
                                  newIndex,
                                ),
                            itemBuilder: (contact) => _ContactTile(
                              key: ValueKey('waiting-${contact.id}'),
                              contact: contact,
                              isSelected: _selectedContactIds.contains(
                                contact.id,
                              ),
                              isSelectionMode: _selectedContactIds.isNotEmpty,
                              primaryActionIcon: Icons.event_available_outlined,
                              primaryActionLabel: 'Umów',
                              onPrimaryAction: () =>
                                  _moveContactToMeeting(contact),
                              onDelete: () => _deleteContact(contact),
                              onContactChanged: _updateContactInList,
                              onToggleSelection: () =>
                                  _toggleContactSelection(contact),
                              resetSignal: _contactTilesResetSignal,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: _AddContactHorizontalButton(onPressed: _addContact),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReorderableContactTileList extends StatelessWidget {
  const _ReorderableContactTileList({
    required this.contacts,
    required this.onReorder,
    required this.itemBuilder,
  });

  final List<Contact> contacts;
  final ReorderCallback onReorder;
  final Widget Function(Contact contact) itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) return const SizedBox.shrink();

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      proxyDecorator: _reorderProxyDecorator,
      onReorderItem: onReorder,
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return Stack(
          key: ValueKey('contact-reorder-${contact.id}'),
          children: [
            itemBuilder(contact),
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
    );
  }
}

class MeetingsPage extends StatefulWidget {
  const MeetingsPage({super.key});

  @override
  State<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends State<MeetingsPage> {
  late Future<List<Contact>> _meetingsFuture;
  List<Contact> _meetingsCache = [];
  int _meetingTilesResetSignal = 0;
  DateTime? _selectedMeetingDay;
  _CalendarDayKind _todayCalendarKind = _CalendarDayKind.off;
  List<String> _meetingOrderIds = [];

  @override
  void initState() {
    super.initState();
    _meetingsFuture = _fetchMeetings();
    _loadMeetingOrderIds();
    _loadTodayCalendarKind();
    _calendarLayoutRefreshNotifier.addListener(_loadTodayCalendarKind);
  }

  @override
  void dispose() {
    _calendarLayoutRefreshNotifier.removeListener(_loadTodayCalendarKind);
    super.dispose();
  }

  Future<void> _loadTodayCalendarKind() async {
    final now = DateTime.now();
    final kind = await _calendarDayKindForDate(
      DateTime(now.year, now.month, now.day),
    );
    if (!mounted) return;
    setState(() => _todayCalendarKind = kind);
  }

  Future<void> _loadMeetingOrderIds() async {
    final ids = await _loadSavedOrderIds(_meetingOrderPreferenceKey);
    if (!mounted) return;
    setState(() {
      _meetingOrderIds = ids;
      _meetingsCache = _sortItemsBySavedOrder(
        _meetingsCache,
        ids,
        (meeting) => meeting.id,
      );
      _meetingsFuture = Future.value(_meetingsCache);
    });
  }

  Future<List<Contact>> _fetchMeetings() async {
    final contacts = await _fetchActiveContacts();
    final meetings = _deduplicateMeetings(
      contacts
          .where(
            (contact) =>
                _isCurrentOrUpcomingMeeting(contact) ||
                _isUnprocessedMeeting(contact),
          )
          .toList(),
    )..sort((a, b) => _compareContactsByDateAndTime(a, b, newestFirst: false));
    _meetingsCache = _sortItemsBySavedOrder(
      meetings,
      _meetingOrderIds,
      (meeting) => meeting.id,
    );
    _selectedMeetingDay = _normalizedSelectedMeetingDay(meetings);
    return _meetingsCache;
  }

  Future<void> _reload() async {
    if (!mounted) return;
    try {
      final meetings = await _fetchMeetings().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _meetingsFuture = Future.value(meetings));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  Future<void> _addMeeting() async {
    final saved = await showAddContactSheet(
      context,
      initialStatus: 'scheduled_meeting',
    );
    if (saved == true) _reload();
  }

  void _resetOpenMeetingTiles() {
    if (!mounted) return;
    setState(() => _meetingTilesResetSignal++);
  }

  void _updateMeetingInList(Contact updatedContact) {
    if (updatedContact.status == 'signed_contract') {
      final nextMeetings = _meetingsCache
          .where((contact) => contact.id != updatedContact.id)
          .toList();
      setState(() {
        _meetingsCache = nextMeetings;
        _meetingsFuture = Future.value(nextMeetings);
      });
      return;
    }

    if (!_isMeetingStatus(updatedContact.status)) {
      _reload();
      return;
    }

    final hadMeeting = _meetingsCache.any(
      (contact) => contact.id == updatedContact.id,
    );
    final nextMeetings = hadMeeting
        ? [
            for (final contact in _meetingsCache)
              if (contact.id == updatedContact.id) updatedContact else contact,
          ]
        : [..._meetingsCache, updatedContact];
    nextMeetings.sort(
      (a, b) => _compareContactsByDateAndTime(a, b, newestFirst: false),
    );
    final orderedMeetings = _sortItemsBySavedOrder(
      nextMeetings,
      _meetingOrderIds,
      (meeting) => meeting.id,
    );

    setState(() {
      _meetingsCache = orderedMeetings;
      _selectedMeetingDay = _normalizedSelectedMeetingDay(orderedMeetings);
      _meetingsFuture = Future.value(orderedMeetings);
    });
  }

  DateTime? _normalizedSelectedMeetingDay(List<Contact> meetings) {
    final days = _meetingDaysFor(meetings);
    if (days.isEmpty) return null;
    final selected = _selectedMeetingDay;
    if (selected != null && days.any((day) => _isSameDay(day, selected))) {
      return DateTime(selected.year, selected.month, selected.day);
    }
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    return days.firstWhere(
      (day) => !day.isBefore(todayOnly),
      orElse: () => days.first,
    );
  }

  List<DateTime> _meetingDaysFor(List<Contact> meetings) {
    final days = <DateTime>[];
    for (final meeting in meetings) {
      final date = meeting.contactDate;
      if (date == null) continue;
      final day = DateTime(date.year, date.month, date.day);
      if (!days.any((item) => _isSameDay(item, day))) {
        days.add(day);
      }
    }
    days.sort();
    return days;
  }

  Map<DateTime, int> _meetingCountsByDay(List<Contact> meetings) {
    final counts = <DateTime, int>{};
    for (final meeting in meetings) {
      final date = meeting.contactDate;
      if (date == null) continue;
      final day = DateTime(date.year, date.month, date.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return counts;
  }

  List<Contact> _deduplicateMeetings(List<Contact> meetings) {
    final seen = <String>{};
    final unique = <Contact>[];
    for (final meeting in meetings) {
      final date = meeting.contactDate;
      final key = [
        meeting.contactName.trim().toLowerCase(),
        meeting.phone.trim(),
        meeting.address.trim().toLowerCase(),
        date == null ? '' : _dateOnly(date),
        meeting.contactTime.trim(),
      ].join('|');
      if (seen.add(key)) unique.add(meeting);
    }
    return unique;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _moveMeetingToClients(Contact contact) async {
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

    final updatedData = await _supabase
        .from('contacts')
        .update({
          'status': 'signed_contract',
          'moved_to_client_at': DateTime.now().toIso8601String(),
        })
        .eq('id', contact.id)
        .select()
        .single();
    final updatedContact = Contact.fromMap(
      Map<String, dynamic>.from(updatedData),
    );
    await _logContactEvent(
      contact: updatedContact,
      eventType: 'contract_signed',
      eventNote: 'Spisano umowę i przeniesiono kontakt do realizacji.',
      metadata: {
        'previous_status': contact.status,
        'contact_date': updatedContact.contactDate?.toIso8601String(),
        'contact_time': updatedContact.contactTime,
      },
    );

    _updateMeetingInList(updatedContact);
  }

  Future<void> _deleteMeetingFromSchedule(Contact contact) async {
    await _hideContactFromActiveWork(
      contact,
      'Umówione spotkanie usunięte z aktywnej listy.',
    );
    final nextMeetings = _meetingsCache
        .where((item) => item.id != contact.id)
        .toList();
    if (!mounted) return;
    setState(() {
      _meetingsCache = nextMeetings;
      _selectedMeetingDay = _normalizedSelectedMeetingDay(nextMeetings);
      _meetingsFuture = Future.value(nextMeetings);
    });
  }

  Future<void> _reorderVisibleMeetings(
    List<Contact> visibleMeetings,
    int oldIndex,
    int newIndex,
  ) async {
    final nextVisible = [...visibleMeetings];
    if (oldIndex < 0 || oldIndex >= nextVisible.length) return;
    final targetIndex = newIndex.clamp(0, nextVisible.length - 1).toInt();
    final movedMeeting = nextVisible.removeAt(oldIndex);
    nextVisible.insert(targetIndex, movedMeeting);
    final nextIds = nextVisible.map((meeting) => meeting.id).toList();
    final visibleIds = nextIds.toSet();
    final nextMeetings = [
      for (final meeting in nextVisible) meeting,
      for (final meeting in _meetingsCache)
        if (!visibleIds.contains(meeting.id)) meeting,
    ];

    setState(() {
      _meetingOrderIds = nextMeetings.map((meeting) => meeting.id).toList();
      _meetingsCache = nextMeetings;
      _meetingsFuture = Future.value(nextMeetings);
    });
    await _saveSavedOrderIds(_meetingOrderPreferenceKey, _meetingOrderIds);
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<List<Contact>>(
        future: _meetingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać spotkań.',
              detail: snapshot.error.toString(),
            );
          }

          final meetings = _meetingsCache;
          final meetingDays = _meetingDaysFor(meetings);
          final meetingCountsByDay = _meetingCountsByDay(meetings);
          final selectedDay = _normalizedSelectedMeetingDay(meetings);
          final visibleMeetings = _sortItemsBySavedOrder(
            (selectedDay == null
                  ? [...meetings]
                  : meetings
                        .where(
                          (meeting) =>
                              meeting.contactDate != null &&
                              _isSameDay(meeting.contactDate!, selectedDay),
                        )
                        .toList())
              ..sort(
                (a, b) =>
                    _compareContactsByDateAndTime(a, b, newestFirst: false),
              ),
            _meetingOrderIds,
            (meeting) => meeting.id,
          );
          final selectedDayMeetingCount = visibleMeetings.length;
          final showMeetingActions =
              _todayCalendarKind == _CalendarDayKind.sales;

          if (meetings.isEmpty) {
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
                                  icon: Icons.event_available_outlined,
                                  text: 'Nie masz umówionych spotkań.',
                                  detail:
                                      'Dodaj spotkanie albo przenieś kontakt dalej.',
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
                      onPressed: _addMeeting,
                      label: 'Dodaj spotkanie',
                      icon: Icons.event_available_outlined,
                    ),
                  ),
                ),
              ],
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: RefreshIndicator(
                  onRefresh: _reload,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _resetOpenMeetingTiles,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 96),
                      children: [
                        _MeetingDayFilterHeader(
                          days: meetingDays,
                          selectedDay: selectedDay,
                          meetingCount: selectedDayMeetingCount,
                          meetingCountsByDay: meetingCountsByDay,
                          onChanged: (day) {
                            if (day == null) return;
                            setState(() => _selectedMeetingDay = day);
                          },
                        ),
                        const SizedBox(height: 10),
                        if (visibleMeetings.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: _EmptyState(
                              icon: Icons.event_available_outlined,
                              text: 'Brak spotkań w wybranym dniu.',
                              detail: 'Wybierz inny dzień z listy.',
                            ),
                          )
                        else
                          _ReorderableContactTileList(
                            contacts: visibleMeetings,
                            onReorder: (oldIndex, newIndex) =>
                                _reorderVisibleMeetings(
                                  visibleMeetings,
                                  oldIndex,
                                  newIndex,
                                ),
                            itemBuilder: (meeting) => _ContactTile(
                              key: ValueKey(meeting.id),
                              contact: meeting,
                              isSelected: false,
                              isSelectionMode: false,
                              showContactTypePill: false,
                              showMeetingHeader: true,
                              showMeetingActions: showMeetingActions,
                              primaryActionIcon:
                                  Icons.precision_manufacturing_outlined,
                              primaryActionLabel: 'Realizacja',
                              onPrimaryAction: () =>
                                  _moveMeetingToClients(meeting),
                              secondaryActionIcon: Icons.delete_outline,
                              secondaryActionLabel: 'Usuń',
                              secondaryConfirmationTitle: 'Usunąć spotkanie?',
                              secondaryConfirmationMessage:
                                  'Spotkanie zniknie z aktywnej listy, ale zostanie w historii i statystykach.',
                              secondaryActionColor: appDanger,
                              onDelete: () =>
                                  _deleteMeetingFromSchedule(meeting),
                              onContactChanged: _updateMeetingInList,
                              onToggleSelection: () {},
                              resetSignal: _meetingTilesResetSignal,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: _AddContactHorizontalButton(
                    onPressed: _addMeeting,
                    label: 'Umów spotkanie',
                    icon: Icons.event_available_outlined,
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

class _MeetingDayFilterHeader extends StatefulWidget {
  const _MeetingDayFilterHeader({
    required this.days,
    required this.selectedDay,
    required this.meetingCount,
    required this.meetingCountsByDay,
    required this.onChanged,
  });

  final List<DateTime> days;
  final DateTime? selectedDay;
  final int meetingCount;
  final Map<DateTime, int> meetingCountsByDay;
  final ValueChanged<DateTime?> onChanged;

  @override
  State<_MeetingDayFilterHeader> createState() =>
      _MeetingDayFilterHeaderState();
}

class _MeetingDayFilterHeaderState extends State<_MeetingDayFilterHeader> {
  final _anchorKey = GlobalKey();

  Future<void> _showDayMenu(List<DateTime> menuDays) async {
    final anchorContext = _anchorKey.currentContext;
    if (anchorContext == null) return;
    final anchorBox = anchorContext.findRenderObject() as RenderBox?;
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (anchorBox == null || overlayBox == null) return;

    final anchorTopLeft = anchorBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    final anchorBottomRight = anchorBox.localToGlobal(
      anchorBox.size.bottomRight(Offset.zero),
      ancestor: overlayBox,
    );
    final selected = await showMenu<DateTime>(
      context: context,
      color: appSurfaceSoft,
      elevation: 0,
      menuPadding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: anchorBox.size.width),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: appBorderStrong),
      ),
      position: RelativeRect.fromLTRB(
        anchorTopLeft.dx,
        anchorBottomRight.dy,
        overlayBox.size.width - anchorBottomRight.dx,
        overlayBox.size.height - anchorBottomRight.dy,
      ),
      items: [
        for (var index = 0; index < menuDays.length; index++) ...[
          PopupMenuItem<DateTime>(
            value: menuDays[index],
            height: 42,
            padding: EdgeInsets.zero,
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              color: appSurfaceSoft,
              child: Center(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        '${_shortDate(menuDays[index])} | ${_weekdayNameFull(menuDays[index])}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: appTextPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _MeetingCountBadge(
                      count: widget.meetingCountsByDay[menuDays[index]] ?? 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (index + 1 < menuDays.length)
            const PopupMenuItem<DateTime>(
              enabled: false,
              height: 1,
              padding: EdgeInsets.zero,
              child: Divider(height: 1, thickness: 1, color: appBorder),
            ),
        ],
      ],
    );
    if (selected != null) widget.onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final visibleDays = [...widget.days]..sort((a, b) => b.compareTo(a));
    final menuDays = visibleDays.take(5).toList();
    return Padding(
      padding: EdgeInsets.zero,
      child: Material(
        key: _anchorKey,
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _showDayMenu(menuDays),
          child: Container(
            width: double.infinity,
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appBorderStrong),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: appTextSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.selectedDay == null
                        ? 'Wybierz dzień'
                        : '${_shortDate(widget.selectedDay!)} | ${_weekdayNameFull(widget.selectedDay!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: appTextPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _MeetingCountBadge(count: widget.meetingCount),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down, color: appTextSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MeetingCountBadge extends StatelessWidget {
  const _MeetingCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: appSurface,
        shape: BoxShape.circle,
        border: Border.all(color: appBorderStrong),
      ),
      child: Text(
        count.toString(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: appTextPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

class _AddContactHorizontalButton extends StatelessWidget {
  const _AddContactHorizontalButton({
    required this.onPressed,
    this.label = 'Dodaj kontakt',
    this.icon = Icons.person_add_alt_1_rounded,
  });

  final VoidCallback onPressed;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: appBrand,
          foregroundColor: appSurface,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

class _ContactTile extends StatefulWidget {
  const _ContactTile({
    super.key,
    required this.contact,
    required this.isSelected,
    required this.isSelectionMode,
    required this.primaryActionIcon,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    required this.onDelete,
    required this.onContactChanged,
    required this.onToggleSelection,
    required this.resetSignal,
    this.showContactTypePill = true,
    this.showMeetingHeader = false,
    this.showMeetingActions = true,
    this.secondaryActionIcon = Icons.delete_outline,
    this.secondaryActionLabel = 'Usuń',
    this.secondaryActionColor = appDanger,
    this.secondaryConfirmationTitle = 'Usunąć kontakt na stałe?',
    this.secondaryConfirmationMessage =
        'Kontakt zostanie usunięty z aplikacji.',
  });

  final Contact contact;
  final bool isSelected;
  final bool isSelectionMode;
  final IconData primaryActionIcon;
  final String primaryActionLabel;
  final Future<void> Function() onPrimaryAction;
  final Future<void> Function() onDelete;
  final ValueChanged<Contact> onContactChanged;
  final VoidCallback onToggleSelection;
  final int resetSignal;
  final bool showContactTypePill;
  final bool showMeetingHeader;
  final bool showMeetingActions;
  final IconData secondaryActionIcon;
  final String secondaryActionLabel;
  final Color secondaryActionColor;
  final String secondaryConfirmationTitle;
  final String secondaryConfirmationMessage;

  @override
  State<_ContactTile> createState() => _ContactTileState();
}

class _ContactSortBar extends StatelessWidget {
  const _ContactSortBar({
    required this.sortByQuality,
    required this.contactCount,
    required this.onSelectQuality,
    required this.onSelectLatest,
  });

  final bool sortByQuality;
  final int contactCount;
  final VoidCallback onSelectQuality;
  final VoidCallback onSelectLatest;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          _ContactSortButton(
            selected: sortByQuality,
            icon: Icons.star_rounded,
            label: 'Jakość',
            onTap: onSelectQuality,
          ),
          const SizedBox(width: 6),
          _ContactSortButton(
            selected: !sortByQuality,
            icon: Icons.schedule_outlined,
            label: 'Ostatnie',
            onTap: onSelectLatest,
          ),
          const Spacer(),
          _ContactCountBadge(count: contactCount),
        ],
      ),
    );
  }
}

class _ContactCountBadge extends StatelessWidget {
  const _ContactCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Zebrane kontakty',
            style: TextStyle(
              color: appTextSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            count.toString(),
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTypeOrderTabs extends StatelessWidget {
  const _ContactTypeOrderTabs({required this.onReorder});

  final Future<void> Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ContactStatus>>(
      valueListenable: _customContactStatusesNotifier,
      builder: (context, _, child) {
        final types = _statusesForStage('contact_type');
        if (types.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: types.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final type = types[index];
                return DragTarget<int>(
                  onWillAcceptWithDetails: (details) => details.data != index,
                  onAcceptWithDetails: (details) {
                    onReorder(details.data, index);
                  },
                  builder: (context, candidateData, rejectedData) {
                    return LongPressDraggable<int>(
                      data: index,
                      feedback: Material(
                        color: Colors.transparent,
                        child: _ContactTypeOrderTab(
                          label: type.label,
                          dragging: true,
                          highlighted: true,
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.35,
                        child: _ContactTypeOrderTab(label: type.label),
                      ),
                      child: _ContactTypeOrderTab(
                        label: type.label,
                        highlighted: candidateData.isNotEmpty,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _ContactTypeOrderTab extends StatelessWidget {
  const _ContactTypeOrderTab({
    required this.label,
    this.dragging = false,
    this.highlighted = false,
  });

  final String label;
  final bool dragging;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? appTextPrimary : appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      elevation: dragging ? 6 : 0,
      child: Container(
        height: 34,
        constraints: const BoxConstraints(minWidth: 54, maxWidth: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: highlighted ? appTextPrimary : appBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: highlighted ? Colors.white : appTextSecondary,
            fontSize: 11,
            fontWeight: highlighted ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ContactSortButton extends StatelessWidget {
  const _ContactSortButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? appTextPrimary : appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 34,
          constraints: const BoxConstraints(minWidth: 76),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? appTextPrimary : appBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : appTextSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : appTextSecondary,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactTileState extends State<_ContactTile> {
  late Contact _displayContact;
  bool _leftActionsOpen = false;
  bool _rightActionsOpen = false;
  double _dragOffset = 0;

  @override
  void initState() {
    super.initState();
    _displayContact = widget.contact;
  }

  @override
  void didUpdateWidget(covariant _ContactTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contact != widget.contact) {
      _displayContact = widget.contact;
    }
    if (oldWidget.resetSignal != widget.resetSignal) {
      setState(() {
        _leftActionsOpen = false;
        _rightActionsOpen = false;
        _dragOffset = 0;
      });
    }
    if (oldWidget.showMeetingActions && !widget.showMeetingActions) {
      setState(() {
        _leftActionsOpen = false;
        _rightActionsOpen = false;
        _dragOffset = 0;
      });
    }
  }

  Future<void> _pickAndSaveContactTypes(
    BuildContext context,
    Contact contact,
  ) async {
    final currentTypes = _contactTypeValuesFromRaw(contact.contactType);
    final selected = await _showContactTypesPicker(
      context,
      selectedValue: currentTypes.isEmpty ? null : currentTypes.first,
      onOpenSettings: () =>
          _pushSettingsSubpage(context, const ContactStatusesPage()),
    );
    if (!mounted) return;
    final nextRaw = selected;
    if (nextRaw == contact.contactType) return;

    try {
      final updatedData = await _supabase
          .from('contacts')
          .update({'contact_type': nextRaw})
          .eq('id', contact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_type_changed',
        eventNote: 'Zmieniono typ kontaktu.',
        metadata: {
          'previous_contact_type': contact.contactType,
          'next_contact_type': nextRaw,
        },
      );
      setState(() => _displayContact = updatedContact);
      widget.onContactChanged(updatedContact);
    } on PostgrestException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<Contact?> _fetchFreshContact(Contact contact) async {
    try {
      final data = await _supabase
          .from('contacts')
          .select()
          .eq('id', contact.id)
          .maybeSingle();
      if (data == null) return null;
      return Contact.fromMap(Map<String, dynamic>.from(data));
    } on PostgrestException {
      return null;
    }
  }

  Future<void> _openContactDetails(
    BuildContext context,
    Contact contact,
  ) async {
    final updatedContact = await showContactDetailsSheet(
      context,
      contact,
      allowMeetingActions: widget.showMeetingActions,
    );
    if (!mounted) return;

    final nextContact = updatedContact ?? await _fetchFreshContact(contact);
    if (!mounted || nextContact == null) return;

    setState(() => _displayContact = nextContact);
    widget.onContactChanged(nextContact);
  }

  Future<void> _toggleWaitingContactFromTile(Contact contact) async {
    final isWaiting = contact.contactNotification != null;
    final waitingDate = isWaiting ? null : DateTime.now();
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update({'contact_notification': waitingDate?.toIso8601String()})
          .eq('id', contact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_waiting_changed',
        eventNote: isWaiting
            ? 'Przywrócono kontakt do aktywnej rotacji.'
            : 'Oznaczono kontakt jako do przeczekania.',
        metadata: {'is_waiting': !isWaiting},
      );
      if (!mounted) return;
      setState(() => _displayContact = updatedContact);
      widget.onContactChanged(updatedContact);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = _displayContact;
    final status = _statusByValue(contact.status);
    final contactTypeStatuses = _contactTypeStatusesFor(contact);
    final subtitle = _contactSubtitle(contact);
    final isMeetingTile =
        widget.showMeetingHeader &&
        _stageForContactStatus(contact.status) == 'meeting';
    final showContactHeader = !isMeetingTile && widget.showContactTypePill;
    final qualityStars = _contactQualityStarsFromRaw(contact.contactQuality);
    final isWaitingContact = contact.contactNotification != null;
    final swipeEnabled = !widget.isSelectionMode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final deleteActionWidth = constraints.maxWidth * 0.3;
          final primaryActionWidth = widget.showMeetingActions ? 86.0 : 0.0;
          return GestureDetector(
            onHorizontalDragUpdate: (details) {
              if (!swipeEnabled) return;
              setState(() {
                final nextOffset = _dragOffset + details.delta.dx;
                _dragOffset = nextOffset.clamp(
                  -deleteActionWidth,
                  primaryActionWidth,
                );
                _leftActionsOpen = _dragOffset > 42;
                _rightActionsOpen = false;
              });
            },
            onHorizontalDragEnd: (details) async {
              if (!swipeEnabled) return;
              final velocity = details.primaryVelocity ?? 0;
              if (widget.showMeetingActions &&
                  (_dragOffset > 72 || velocity > 1100)) {
                setState(() {
                  _dragOffset = primaryActionWidth;
                  _leftActionsOpen = true;
                  _rightActionsOpen = false;
                });
              } else if (_dragOffset <= -deleteActionWidth ||
                  velocity < -1100) {
                setState(() {
                  _dragOffset = 0;
                  _leftActionsOpen = false;
                  _rightActionsOpen = false;
                });
                await _confirmDelete(context);
              } else {
                setState(() {
                  _dragOffset = 0;
                  _leftActionsOpen = false;
                  _rightActionsOpen = false;
                });
              }
            },
            onHorizontalDragCancel: () {
              if (!swipeEnabled) return;
              setState(() {
                _dragOffset = _leftActionsOpen ? primaryActionWidth : 0;
                _rightActionsOpen = false;
              });
            },
            child: Stack(
              children: [
                if (widget.showMeetingActions)
                  Positioned.fill(
                    left: 0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _SwipeActionButton(
                        color: appBrand,
                        icon: widget.primaryActionIcon,
                        label: widget.primaryActionLabel,
                        onPressed: () => _confirmPrimaryAction(context),
                      ),
                    ),
                  ),
                if (swipeEnabled)
                  Positioned.fill(
                    right: 0,
                    child: _SwipeDeleteActionPane(
                      onPressed: () => _confirmDelete(context),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.translationValues(_dragOffset, 0, 0),
                  child: Material(
                    color: widget.isSelected ? appBrandSoft : appSurfaceSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: widget.isSelected ? appBrand : appBorderStrong,
                        width: widget.isSelected ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: widget.isSelectionMode
                          ? widget.onToggleSelection
                          : (_leftActionsOpen || _rightActionsOpen)
                          ? () => setState(() {
                              _leftActionsOpen = false;
                              _rightActionsOpen = false;
                              _dragOffset = 0;
                            })
                          : () => _openContactDetails(context, contact),
                      onLongPress: widget.onToggleSelection,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isMeetingTile || showContactHeader) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: isMeetingTile
                                        ? Text(
                                            _meetingDateTimeText(contact),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: appTextPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          )
                                        : InkWell(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            onTap: () =>
                                                _pickAndSaveContactTypes(
                                                  context,
                                                  contact,
                                                ),
                                            child: _ContactTypeDots(
                                              statuses: contactTypeStatuses,
                                              onAddTap: () =>
                                                  _pickAndSaveContactTypes(
                                                    context,
                                                    contact,
                                                  ),
                                            ),
                                          ),
                                  ),
                                  if (isMeetingTile) ...[
                                    const SizedBox(width: 10),
                                    Text(
                                      _meetingCity(contact.address),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: appTextSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                  if (!isMeetingTile && isWaitingContact) ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () =>
                                          _toggleWaitingContactFromTile(
                                            contact,
                                          ),
                                      child: const Padding(
                                        padding: EdgeInsets.all(2),
                                        child: Icon(
                                          Icons.schedule_outlined,
                                          size: 19,
                                          color: appTextPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: appBorder,
                              ),
                              const SizedBox(height: 4),
                            ],
                            Row(
                              children: [
                                if (widget.isSelectionMode) ...[
                                  Icon(
                                    widget.isSelected
                                        ? Icons.check_circle
                                        : Icons.radio_button_unchecked,
                                    color: appBrand,
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                if (!isMeetingTile) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: CircleAvatar(
                                      backgroundColor: status.color.withValues(
                                        alpha: 0.14,
                                      ),
                                      foregroundColor: status.color,
                                      child: Text(
                                        _initials(contact.contactName),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          contact.contactName.isEmpty
                                              ? 'Bez nazwy'
                                              : contact.contactName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: appTextPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (!isMeetingTile) ...[
                                        const SizedBox(width: 5),
                                        _ContactQualityStars(
                                          value: qualityStars,
                                          size: 16,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!widget.isSelectionMode) ...[
                                  const SizedBox(width: 10),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Nawiguj',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: contact.address.isEmpty
                                            ? null
                                            : () => _openMap(
                                                context,
                                                contact.address,
                                              ),
                                        icon: const Icon(Icons.home_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Zadzwoń',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: contact.phone.isEmpty
                                            ? null
                                            : () => _callPhone(
                                                context,
                                                contact.phone,
                                              ),
                                        icon: const Icon(Icons.phone_outlined),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: appBorder,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: appTextSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await _confirmContactAction(
      context: context,
      title: widget.secondaryConfirmationTitle,
      message: widget.secondaryConfirmationMessage,
      actionLabel: widget.secondaryActionLabel,
      actionColor: widget.secondaryActionColor,
    );

    if (confirmed == true) {
      await widget.onDelete();
    }
  }

  Future<void> _confirmPrimaryAction(BuildContext context) async {
    final confirmed = await _confirmContactAction(
      context: context,
      title: 'Umówić spotkanie?',
      message: 'Kontakt zostanie przeniesiony do sekcji Umówione spotkania.',
      actionLabel: widget.primaryActionLabel,
      actionColor: appBrand,
    );

    if (confirmed == true) {
      await widget.onPrimaryAction();
    }
  }

  Future<bool?> _confirmContactAction({
    required BuildContext context,
    required String title,
    required String message,
    required String actionLabel,
    required Color actionColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 18, 12, 8),
        title: _DialogTitleWithClose(
          title: title,
          onClose: () => Navigator.of(context).pop(false),
        ),
        content: Text(message),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: actionColor),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  String _contactSubtitle(Contact contact) {
    if (_stageForContactStatus(contact.status) == 'meeting') {
      return contact.note;
    }

    if (contact.status == 'contact') {
      return contact.note;
    }

    if (contact.status == 'interested') {
      return contact.note.isEmpty
          ? 'Klient chce, ale nie teraz. Wrócić z sugestią.'
          : contact.note;
    }

    if (contact.status == 'meeting_active') {
      return 'Spotkanie trwa... zakończ je wynikiem.';
    }

    return contact.note;
  }

  String _meetingCity(String address) {
    final trimmedAddress = address.trim();
    if (trimmedAddress.isEmpty) return 'Brak miejscowości';
    final parts = trimmedAddress
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) return parts.last;
    return parts.first;
  }

  String _meetingDateTimeText(Contact contact) {
    if (contact.contactDate == null) {
      return contact.contactTime.isEmpty ? 'Brak terminu' : contact.contactTime;
    }
    if (contact.contactTime.isEmpty) return _shortDate(contact.contactDate!);
    return _displayDateTime(contact.contactDate!, contact.contactTime);
  }
}

class _DialogTitleWithClose extends StatelessWidget {
  const _DialogTitleWithClose({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            height: 36,
            child: IconButton(
              tooltip: 'Zamknij',
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactQualityStars extends StatelessWidget {
  const _ContactQualityStars({
    required this.value,
    this.onChanged,
    this.size = 18,
    this.showEmptyStars = false,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  final bool showEmptyStars;

  @override
  Widget build(BuildContext context) {
    final safeValue = value.clamp(0, _maxContactQualityStars);
    final visibleStars = showEmptyStars ? _maxContactQualityStars : safeValue;
    if (visibleStars == 0) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var index = 1; index <= visibleStars; index++)
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onChanged == null
                ? null
                : () => onChanged!(safeValue == index ? 0 : index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Icon(
                index <= safeValue
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: index <= safeValue
                    ? const Color(0xFFF0B429)
                    : appTextSecondary,
                size: size,
              ),
            ),
          ),
      ],
    );
  }
}

class _ContactDetailsSectionTitle extends StatelessWidget {
  const _ContactDetailsSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Container(height: 1, color: appTextSecondary),
            ),
          ),
          Container(
            padding: const EdgeInsets.only(right: 8),
            color: appBackground,
            child: Text(
              text,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTypeDots extends StatelessWidget {
  const _ContactTypeDots({required this.statuses, required this.onAddTap});

  final List<ContactStatus> statuses;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    if (statuses.isEmpty) {
      return _ContactTypeAddButton(label: 'Dodaj typ', onTap: onAddTap);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          for (var index = 0; index < statuses.length; index++) ...[
            if (index > 0) const SizedBox(width: 6),
            _ContactTypeChoice(type: statuses[index], selected: true),
          ],
        ],
      ),
    );
  }
}

Future<String?> _showContactTypesPicker(
  BuildContext context, {
  required String? selectedValue,
  VoidCallback? onOpenSettings,
}) {
  final types = _statusesForStage('contact_type');
  if (types.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Dodaj najpierw typ kontaktu w ustawieniach.'),
        ),
      );
    return Future.value(null);
  }

  return showModalBottomSheet<String?>(
    context: context,
    useSafeArea: true,
    builder: (context) {
      return ValueListenableBuilder<List<ContactStatus>>(
        valueListenable: _customContactStatusesNotifier,
        builder: (context, _, child) {
          final types = _statusesForStage('contact_type');
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.72,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Typy kontaktu',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (onOpenSettings != null)
                          IconButton(
                            tooltip: 'Dodaj typ',
                            onPressed: () {
                              Navigator.of(context).pop(selectedValue);
                              onOpenSettings();
                            },
                            icon: const Icon(Icons.add),
                          ),
                        IconButton(
                          tooltip: 'Zamknij',
                          onPressed: () =>
                              Navigator.of(context).pop(selectedValue),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: types.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final type = types[index];
                          return _EditableContactTypeListTile(
                            type: type,
                            selected: selectedValue == type.value,
                            onSelect: () {
                              Navigator.of(context).pop(
                                selectedValue == type.value ? null : type.value,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _ContactTypeSelector extends StatelessWidget {
  const _ContactTypeSelector({
    required this.selectedValues,
    required this.onToggle,
    required this.onOpenSettings,
  });

  final List<String> selectedValues;
  final ValueChanged<ContactStatus> onToggle;
  final VoidCallback onOpenSettings;

  void _showTypePicker(BuildContext context) {
    var sheetSelectedValue = selectedValues.isEmpty
        ? null
        : selectedValues.first;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return ValueListenableBuilder<List<ContactStatus>>(
          valueListenable: _customContactStatusesNotifier,
          builder: (context, _, child) {
            final types = _statusesForStage('contact_type');

            return StatefulBuilder(
              builder: (context, setSheetState) {
                return SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Typy kontaktu',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Dodaj typ',
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  onOpenSettings();
                                },
                                icon: const Icon(Icons.add),
                              ),
                              IconButton(
                                tooltip: 'Zamknij',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (types.isEmpty)
                            const Text(
                              'Dodaj typy kontaktów w ustawieniach.',
                              style: TextStyle(color: appTextSecondary),
                            )
                          else
                            Flexible(
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: types.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final type = types[index];
                                  return _EditableContactTypeListTile(
                                    type: type,
                                    selected: sheetSelectedValue == type.value,
                                    onSelect: () {
                                      setSheetState(() {
                                        sheetSelectedValue =
                                            sheetSelectedValue == type.value
                                            ? null
                                            : type.value;
                                      });
                                      onToggle(type);
                                    },
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final types = _statusesForStage('contact_type');
    final selectedTypes = [
      for (final value in selectedValues)
        for (final type in types)
          if (type.value == value) type,
    ];
    final selectedTypeCount = selectedTypes.length;

    if (types.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: appSurfaceSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: appBorder),
              ),
              child: const Text(
                'Dodaj typy kontaktów w ustawieniach.',
                style: TextStyle(color: appTextSecondary, fontSize: 12),
              ),
            ),
          ),
          if (selectedTypeCount == 0) ...[
            const SizedBox(width: 8),
            _ContactTypeAddButton(
              label: 'Dodaj typ',
              onTap: () => _showTypePicker(context),
            ),
          ],
        ],
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final type in selectedTypes)
          _ContactTypeChoice(
            type: type,
            selected: true,
            onTap: () => _showTypePicker(context),
            onLongPress: () => _showTypePicker(context),
          ),
        if (selectedTypeCount == 0)
          _ContactTypeAddButton(
            label: 'Dodaj typ',
            onTap: () => _showTypePicker(context),
          ),
      ],
    );
  }
}

class _EditableContactTypeListTile extends StatefulWidget {
  const _EditableContactTypeListTile({
    required this.type,
    required this.selected,
    required this.onSelect,
  });

  final ContactStatus type;
  final bool selected;
  final VoidCallback onSelect;

  @override
  State<_EditableContactTypeListTile> createState() =>
      _EditableContactTypeListTileState();
}

class _EditableContactTypeListTileState
    extends State<_EditableContactTypeListTile> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.type.label);
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _EditableContactTypeListTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing && oldWidget.type.label != widget.type.label) {
      _controller.text = widget.type.label;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
      _controller.text = widget.type.label;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final nextLabel = _controller.text.trim();
    if (nextLabel.isEmpty) {
      setState(() {
        _isEditing = false;
        _controller.text = widget.type.label;
      });
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _renameContactType(widget.type, nextLabel);
      if (!mounted) return;
      setState(() {
        _isEditing = false;
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Nie udało się zapisać typu: $error')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _isEditing ? null : widget.onSelect,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.selected ? appTextPrimary : appBorderStrong,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _isEditing
                    ? TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration.collapsed(
                          hintText: '',
                          filled: false,
                          fillColor: Colors.transparent,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                        onSubmitted: (_) => _save(),
                      )
                    : Text(
                        widget.type.label,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
              IconButton(
                tooltip: _isEditing ? 'Zapisz' : 'Edytuj nazwę',
                visualDensity: VisualDensity.compact,
                onPressed: _isSaving
                    ? null
                    : (_isEditing ? _save : _startEditing),
                icon: Icon(
                  _isEditing ? Icons.check : Icons.edit,
                  size: 20,
                  color: _isEditing ? appTextPrimary : appTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactTypeAddButton extends StatelessWidget {
  const _ContactTypeAddButton({required this.onTap, this.label});

  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final label = this.label;

    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: label == null ? 32 : 70,
          height: label == null ? 30 : null,
          padding: label == null
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: appSurfaceSoft,
            shape: label == null ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: label == null ? null : BorderRadius.circular(999),
            border: Border.all(color: appBorderStrong),
          ),
          child: label == null
              ? const Icon(Icons.add, size: 18, color: appTextSecondary)
              : Text(
                  label,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }
}

class _ContactTypeChoice extends StatelessWidget {
  const _ContactTypeChoice({
    required this.type,
    required this.selected,
    this.onTap,
    this.onLongPress,
  });

  final ContactStatus type;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: appSurfaceSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? appTextPrimary : appBorderStrong,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              type.label,
              style: TextStyle(
                color: selected ? appTextPrimary : appTextSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<ContactStatus?> showContactStatusEditor(
  BuildContext context, {
  required String stage,
  ContactStatus? status,
}) async {
  final nameController = TextEditingController(text: status?.label ?? '');
  final itemName = stage == 'contact_type' ? 'typ' : 'status';
  final rootContext = context;
  var isSaving = false;

  final savedStatus = await showModalBottomSheet<ContactStatus>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setDialogState) {
          final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
          Future<void> saveAndClose() async {
            if (isSaving) return;
            FocusScope.of(modalContext).unfocus();
            final label = nameController.text.trim();
            if (label.isEmpty) {
              ScaffoldMessenger.of(rootContext)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text('Wpisz nazwę ${itemName}u.')),
                );
              return;
            }

            setDialogState(() => isSaving = true);
            final nextStatus = ContactStatus(
              status?.value ??
                  'custom_${DateTime.now().microsecondsSinceEpoch}',
              label,
              status?.color ?? _automaticStatusColor(stage),
              stage: stage,
              isSystem: false,
            );

            final previousStatuses = [..._customContactStatusesNotifier.value];
            final statuses = [...previousStatuses];
            final index = statuses.indexWhere(
              (item) => item.value == nextStatus.value,
            );
            if (index == -1) {
              statuses.add(nextStatus);
            } else {
              statuses[index] = nextStatus;
            }

            try {
              await _saveCustomContactStatuses(statuses);
              if (!modalContext.mounted) return;
              Navigator.of(modalContext).pop(nextStatus);
              return;
            } catch (error) {
              _customContactStatusesNotifier.value = previousStatuses;
              if (rootContext.mounted) {
                ScaffoldMessenger.of(rootContext)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text('Nie udało się zapisać: $error')),
                  );
              }
            }
            if (modalContext.mounted) {
              setDialogState(() => isSaving = false);
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        status == null ? 'Dodaj $itemName' : 'Edytuj $itemName',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () => Navigator.pop(modalContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: 'Nazwa ${itemName}u'),
                  onSubmitted: (_) => saveAndClose(),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: isSaving ? null : saveAndClose,
                  child: Text(isSaving ? 'Zapisuję...' : 'Zapisz'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  nameController.dispose();
  if (savedStatus != null && rootContext.mounted) {
    ScaffoldMessenger.of(rootContext)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Zapisano $itemName.')));
  }

  return savedStatus;
}

class _SwipeActionButton extends StatelessWidget {
  const _SwipeActionButton({
    required this.color,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: appSurface, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: appSurface,
                  fontSize: 11,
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

class _SwipeDeleteActionPane extends StatelessWidget {
  const _SwipeDeleteActionPane({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.3,
        heightFactor: 1,
        child: Material(
          color: appDanger,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onPressed,
            child: const Center(
              child: Icon(Icons.close, color: Colors.white, size: 30),
            ),
          ),
        ),
      ),
    );
  }
}

Future<Contact?> showContactDetailsSheet(
  BuildContext context,
  Contact contact, {
  bool allowMeetingActions = true,
}) {
  return showModalBottomSheet<Contact>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ContactDetailsSheet(
      contact: contact,
      allowMeetingActions: allowMeetingActions,
    ),
  );
}

class ContactDetailsSheet extends StatefulWidget {
  const ContactDetailsSheet({
    super.key,
    required this.contact,
    this.allowMeetingActions = true,
  });

  final Contact contact;
  final bool allowMeetingActions;

  @override
  State<ContactDetailsSheet> createState() => _ContactDetailsSheetState();
}

class _ContactDetailsSheetState extends State<ContactDetailsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _noteController;
  late String _status;
  late List<String> _contactTypes;
  late DateTime _contactDate;
  late TimeOfDay _contactTime;
  int _contactQualityStars = 0;
  bool _isWaitingContact = false;
  bool _isEditingDetails = false;
  bool _isSaving = false;
  Timer? _autosaveTimer;
  bool _isAutosaving = false;
  bool _isContactHistoryExpanded = false;
  Contact? _latestSavedContact;

  Contact get contact => _latestSavedContact ?? widget.contact;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: contact.contactName);
    _phoneController = TextEditingController(text: contact.phone);
    _addressController = TextEditingController(text: contact.address);
    _noteController = TextEditingController(text: contact.note);
    final initialStatus = contact.status == 'signed_contract'
        ? 'scheduled_meeting'
        : contact.status;
    final initialStage = _stageForContactStatus(initialStatus);
    final stageStatuses = _statusesForStage(initialStage);
    _status = initialStage == 'contact'
        ? 'contact'
        : stageStatuses.any((status) => status.value == initialStatus)
        ? initialStatus
        : stageStatuses.first.value;
    _contactDate =
        contact.contactDate ?? DateTime.now().add(const Duration(days: 1));
    _contactTime = _timeOfDayFromText(contact.contactTime);
    _contactQualityStars = _contactQualityStarsFromRaw(contact.contactQuality);
    _isWaitingContact = contact.contactNotification != null;
    _contactTypes = _contactTypeValuesFromRaw(
      contact.contactType.isNotEmpty
          ? contact.contactType
          : contact.contactQuality,
    );
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _contactDetailsPayload() {
    final payload = <String, dynamic>{
      'contact_name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'status': _stageForContactStatus(_status) == 'contact'
          ? 'contact'
          : _status,
      'note': _noteController.text.trim(),
      'contact_date': null,
      'contact_time': null,
      'meeting_time': null,
      'contact_notification': _isWaitingContact
          ? (contact.contactNotification ?? DateTime.now()).toIso8601String()
          : null,
      'contact_type': _contactTypes.isEmpty
          ? null
          : _contactTypeValuesToRaw(_contactTypes),
      'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
    };

    if (_stageForContactStatus(_status) == 'meeting') {
      payload.addAll({
        'contact_date': _dateOnly(_contactDate),
        'contact_time': _timeOnly(_contactTime),
        'meeting_time': _timeOnly(_contactTime),
      });
    }

    return payload;
  }

  void _queueContactDetailsAutosave() {
    if (!_isEditingDetails) return;
    _autosaveTimer?.cancel();
  }

  Future<void> _saveContactDetailsInline() async {
    if (_isAutosaving || _isSaving) return;

    final currentContact = contact;
    final payload = _contactDetailsPayload();

    setState(() {
      _isAutosaving = true;
      _isSaving = true;
    });
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update(payload)
          .eq('id', currentContact.id)
          .select()
          .single();
      if (!mounted) return;

      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: 'Autozapis zmian w kontakcie.',
        metadata: {
          'previous_status': currentContact.status,
          'next_status': updatedContact.status,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
        },
      );
      if (currentContact.status != 'signed_contract' &&
          updatedContact.status == 'signed_contract') {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'contract_signed',
          eventNote: 'Spisano umowę.',
          metadata: {
            'previous_status': currentContact.status,
            'contact_date': updatedContact.contactDate?.toIso8601String(),
            'contact_time': updatedContact.contactTime,
          },
        );
        _statsRefreshNotifier.value++;
      }
      if (!mounted) return;
      setState(() {
        _latestSavedContact = updatedContact;
        _isEditingDetails = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() {
          _isAutosaving = false;
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _updateContact(
    Map<String, dynamic> payload, {
    String eventType = 'contact_updated',
    String eventNote = 'Zaktualizowano kontakt.',
    Map<String, dynamic> eventMetadata = const {},
  }) async {
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update(payload)
          .eq('id', contact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: eventType,
        eventNote: eventNote,
        metadata: {
          'previous_status': contact.status,
          'next_status': updatedContact.status,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
          ...eventMetadata,
        },
      );
      if (eventType != 'contract_signed' &&
          contact.status != 'signed_contract' &&
          updatedContact.status == 'signed_contract') {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'contract_signed',
          eventNote: 'Spisano umowę.',
          metadata: {
            'previous_status': contact.status,
            'contact_date': updatedContact.contactDate?.toIso8601String(),
            'contact_time': updatedContact.contactTime,
          },
        );
        _statsRefreshNotifier.value++;
      }
      if (!mounted) return;
      Navigator.of(context).pop(updatedContact);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kontakt został zaktualizowany.')),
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

  Future<void> _changeContactQualityStars(int value) async {
    if (!_isEditingDetails) return;
    final safeValue = value.clamp(0, _maxContactQualityStars);
    setState(() => _contactQualityStars = safeValue);
  }

  Future<void> _changeWaitingContact(bool value) async {
    if (!_isEditingDetails) return;
    setState(() => _isWaitingContact = value);
  }

  Future<void> _postponeMeeting() async {
    final date = await _askPostponedDate(contact);
    if (!mounted) return;

    if (date == null) {
      await _updateContact(
        {
          'status': 'postponed',
          'contact_notification': DateTime.now()
              .add(const Duration(hours: 4))
              .toIso8601String(),
          'note': _mergeNote(
            'Przełożone: ustalić nowy termin przed zamknięciem cyklu.',
          ),
        },
        eventType: 'meeting_postponed',
        eventNote: 'Spotkanie przełożone bez nowego terminu.',
        eventMetadata: {
          if (contact.contactDate != null)
            'previous_contact_date': _dateOnly(contact.contactDate!),
          'contact_time': _timeOnly(_contactTime),
        },
      );
      return;
    }

    await _updateContact(
      {
        'status': 'scheduled_meeting',
        'contact_date': _dateOnly(date),
        'contact_time': _timeOnly(_contactTime),
        'meeting_time': _timeOnly(_contactTime),
        'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
        'contact_notification': null,
        'note': _mergeNote(
          'Przełożone na ${_shortDate(date)} (${_weekdayName(date)}).',
        ),
      },
      eventType: 'meeting_rescheduled',
      eventNote: 'Spotkanie przełożone na ${_shortDate(date)}.',
      eventMetadata: {
        'contact_date': _dateOnly(date),
        if (contact.contactDate != null)
          'previous_contact_date': _dateOnly(contact.contactDate!),
        'contact_time': _timeOnly(_contactTime),
      },
    );
  }

  Future<DateTime?> _askPostponedDate(Contact contact) {
    return _askPostponedDateFromPreset(context, contact);
  }

  Future<void> _finishNotSold() async {
    await _finishNotSoldMeetingFromDashboard(context, contact);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _finishMissedMeeting() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Czy aby na pewno?'),
        content: const Text(
          'Kontakt można przywrócić z zakładki Ustawienia → Archiwum w ciągu 30 dni od zmiany statusu.',
          style: TextStyle(
            color: appTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tak'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _updateContact(
      {
        'status': 'meeting_done',
        'meeting_result': 'missed',
        'not_interested_reason': 'Nieodbyte',
        'contact_notification': null,
        'archived_at': DateTime.now().toIso8601String(),
        'note': _mergeNote('Wynik spotkania: nieodbyte.'),
      },
      eventType: 'meeting_missed',
      eventNote: 'Spotkanie nieodbyte przeniesione do archiwum.',
    );
    if (!mounted) return;
    Navigator.of(context).pop(_latestSavedContact);
  }

  Future<void> _finishSignedContract() async {
    await _moveContactToClients();
  }

  Future<void> _moveContactToClients() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    final intake = await _showRealizationIntakeDialog(
      context,
      contactName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      meetingAddress: _addressController.text.trim(),
    );
    if (intake == null) return;

    setState(() => _isSaving = true);
    try {
      await _supabase.from('clients').insert({
        'agent_id': user.id,
        'source_contact_id': contact.id,
        'client_name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'correspondence_address': _addressController.text.trim(),
        'installation_address': intake.installationAddress,
        'product_name': intake.productName,
        'contract_signed_at': _dateOnly(DateTime.now()),
        'execution_method': intake.executionMethod,
        'gross_amount': intake.amount,
        'status': intake.status,
      });

      final updatedData = await _supabase
          .from('contacts')
          .update({
            'status': 'signed_contract',
            'moved_to_client_at': DateTime.now().toIso8601String(),
            'note': _mergeNote(
              'Wynik spotkania: spisana umowa. Przeniesiono do W realizacji.',
            ),
          })
          .eq('id', contact.id)
          .select()
          .single();

      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contract_signed',
        eventNote: 'Spisano umowę i przeniesiono kontakt do realizacji.',
        metadata: {
          'previous_status': contact.status,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(updatedContact);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kontakt przeniesiony do W realizacji.')),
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

  String _mergeNote(String _) {
    return _noteController.text.trim();
  }

  TimeOfDay _timeOfDayFromText(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return const TimeOfDay(hour: 18, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 18,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  Future<void> _pickContactDate() async {
    if (!_isEditingDetails) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _contactDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _contactDate = picked);
  }

  Future<void> _pickContactTime() async {
    if (!_isEditingDetails) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: _contactTime,
    );
    if (picked == null) return;
    setState(() => _contactTime = picked);
  }

  Future<void> _toggleContactType(ContactStatus type) async {
    if (!_isEditingDetails) return;
    final nextTypes = _contactTypes.contains(type.value)
        ? <String>[]
        : <String>[type.value];

    setState(() => _contactTypes = nextTypes);
  }

  @override
  Widget build(BuildContext context) {
    final status = _statusByValue(_status);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isMeeting = _stageForContactStatus(_status) == 'meeting';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: status.color.withValues(alpha: 0.14),
                  foregroundColor: status.color,
                  child: Text(_initials(contact.contactName)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _nameController.text.trim().isEmpty
                                  ? 'Bez nazwy'
                                  : _nameController.text.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: _ContactQualityStars(
                              value: _contactQualityStars,
                              onChanged: _changeContactQualityStars,
                              size: 22,
                              showEmptyStars: true,
                            ),
                          ),
                        ],
                      ),
                      if (isMeeting &&
                          contact.contactDate != null &&
                          contact.contactTime.isNotEmpty)
                        const SizedBox(height: 4),
                      if (isMeeting &&
                          contact.contactDate != null &&
                          contact.contactTime.isNotEmpty)
                        Text(
                          _displayDateTime(
                            contact.contactDate!,
                            contact.contactTime,
                          ),
                          style: const TextStyle(
                            color: appTextSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Do przeczekania',
                      onPressed: _isEditingDetails
                          ? () => _changeWaitingContact(!_isWaitingContact)
                          : null,
                      icon: Icon(
                        Icons.schedule_outlined,
                        color: _isWaitingContact
                            ? appTextPrimary
                            : appTextSecondary.withValues(alpha: 0.45),
                      ),
                    ),
                    IconButton(
                      tooltip: _isEditingDetails ? 'Zapisz' : 'Edytuj',
                      onPressed: _isSaving
                          ? null
                          : () {
                              if (_isEditingDetails) {
                                unawaited(_saveContactDetailsInline());
                              } else {
                                setState(() => _isEditingDetails = true);
                              }
                            },
                      icon: Icon(
                        _isEditingDetails ? Icons.check : Icons.edit,
                        color: appTextPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () async {
                        if (!context.mounted) return;
                        Navigator.of(context).pop(_latestSavedContact);
                      },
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
                    _addressController.text.trim().isNotEmpty)
                  const SizedBox(width: 10),
                if (_addressController.text.trim().isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openMap(context, _addressController.text.trim()),
                      icon: const Icon(Icons.home),
                      label: const Text('Nawiguj'),
                    ),
                  ),
              ],
            ),
            if (!isMeeting) ...[
              const SizedBox(height: 10),
              const _ContactDetailsSectionTitle('Typ kontaktu'),
              const SizedBox(height: 6),
              _ContactTypeSelector(
                selectedValues: _contactTypes,
                onToggle: _toggleContactType,
                onOpenSettings: () => _pushSettingsSubpage(
                  context,
                  const ContactStatusesPage(closeToContactDetails: true),
                ),
              ),
            ],
            if (widget.allowMeetingActions) ...[
              const SizedBox(height: 12),
              _MeetingActionPanel(
                onSold: _finishSignedContract,
                onNotSold: _finishNotSold,
                onPostpone: _postponeMeeting,
                onMissed: _finishMissedMeeting,
              ),
            ],
            const SizedBox(height: 18),
            const _ContactDetailsSectionTitle('Dane kontaktu'),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              readOnly: !_isEditingDetails,
              decoration: const InputDecoration(hintText: 'Imię i nazwisko'),
              onChanged: (_) {
                setState(() {});
                _queueContactDetailsAutosave();
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              readOnly: !_isEditingDetails,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Nr telefonu'),
              onChanged: (_) {
                setState(() {});
                _queueContactDetailsAutosave();
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressController,
              readOnly: !_isEditingDetails,
              decoration: const InputDecoration(hintText: 'Adres'),
              onChanged: (_) {
                setState(() {});
                _queueContactDetailsAutosave();
              },
            ),
            if (isMeeting) ...[
              const SizedBox(height: 12),
              _MeetingFields(
                date: _contactDate,
                time: _contactTime,
                onPickDate: _isEditingDetails ? _pickContactDate : null,
                onPickTime: _isEditingDetails ? _pickContactTime : null,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              readOnly: !_isEditingDetails,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(hintText: 'Uwagi / notatki'),
              onChanged: (_) => _queueContactDetailsAutosave(),
            ),
            if (_isAutosaving) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(minHeight: 2),
            ],
            const SizedBox(height: 18),
            _ContactHistoryToggle(
              expanded: _isContactHistoryExpanded,
              onTap: () {
                setState(() {
                  _isContactHistoryExpanded = !_isContactHistoryExpanded;
                });
              },
            ),
            if (_isContactHistoryExpanded) ...[
              const SizedBox(height: 6),
              _ContactEventsTimeline(contactId: contact.id),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContactHistoryToggle extends StatelessWidget {
  const _ContactHistoryToggle({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Row(
        children: [
          const Expanded(
            child: _ContactDetailsSectionTitle('Historia zdarzeń kontaktu'),
          ),
          const SizedBox(width: 8),
          Icon(
            expanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: appTextSecondary,
          ),
        ],
      ),
    );
  }
}

class _ContactEventsTimeline extends StatelessWidget {
  const _ContactEventsTimeline({required this.contactId});

  final String contactId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ContactEvent>>(
      future: _fetchContactEvents(contactId),
      builder: (context, snapshot) {
        final events = snapshot.data ?? const <ContactEvent>[];

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: appSurfaceSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (events.isEmpty)
                const Text(
                  'Historia zacznie się zapisywać od kolejnych akcji.',
                  style: TextStyle(color: appTextSecondary, fontSize: 12),
                )
              else
                for (final event in events) _ContactEventRow(event: event),
            ],
          ),
        );
      },
    );
  }
}

class _ClientRealizationEventsTimeline extends StatelessWidget {
  const _ClientRealizationEventsTimeline({required this.client});

  final Client client;

  @override
  Widget build(BuildContext context) {
    if (client.sourceContactId.isEmpty) {
      return const _ClientEventsEmptyTimeline();
    }

    return FutureBuilder<List<ContactEvent>>(
      future: _fetchContactEvents(client.sourceContactId),
      builder: (context, snapshot) {
        final events = snapshot.data ?? const <ContactEvent>[];

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: appSurfaceSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Historia zdarzeń realizacji',
                style: TextStyle(
                  color: appTextPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (events.isEmpty)
                const Text(
                  'Historia zacznie się zapisywać od kolejnych akcji.',
                  style: TextStyle(color: appTextSecondary, fontSize: 12),
                )
              else
                for (final event in events) _ContactEventRow(event: event),
            ],
          ),
        );
      },
    );
  }
}

class _ClientEventsEmptyTimeline extends StatelessWidget {
  const _ClientEventsEmptyTimeline();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Historia zdarzeń realizacji',
            style: TextStyle(
              color: appTextPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Historia zacznie się zapisywać od kolejnych akcji.',
            style: TextStyle(color: appTextSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ContactEventRow extends StatelessWidget {
  const _ContactEventRow({required this.event});

  final ContactEvent event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(top: 5),
            decoration: const BoxDecoration(
              color: appBrand,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _contactEventTimeText(event.createdAt),
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  event.eventNote.isEmpty
                      ? _contactEventFallbackLabel(event.eventType)
                      : event.eventNote,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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

String _contactEventTimeText(DateTime? date) {
  if (date == null) return 'Bez daty';
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${_shortDate(local)} $hour:$minute';
}

String _contactEventFallbackLabel(String eventType) {
  return switch (eventType) {
    'contact_created' => 'Utworzono kontakt.',
    'contact_updated' => 'Zaktualizowano kontakt.',
    'contact_type_changed' => 'Zmieniono typ kontaktu.',
    'contact_status_changed' => 'Zmieniono historyczny opis kontaktu.',
    'meeting_scheduled' => 'Umówiono spotkanie.',
    'meeting_rescheduled' => 'Przełożono spotkanie.',
    'meeting_not_sold' => 'Spotkanie niesprzedane.',
    'meeting_missed' => 'Spotkanie nieodbyte.',
    'contract_signed' => 'Spisano umowę.',
    'realization_stage_changed' => 'Zmieniono etap realizacji.',
    'contact_hidden' => 'Kontakt usunięty z aktywnego widoku.',
    _ => 'Zdarzenie kontaktu.',
  };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: appTextSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _MeetingActionPanel extends StatelessWidget {
  const _MeetingActionPanel({
    required this.onSold,
    required this.onNotSold,
    required this.onPostpone,
    required this.onMissed,
  });

  final VoidCallback onSold;
  final VoidCallback onNotSold;
  final VoidCallback onPostpone;
  final VoidCallback onMissed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Sprzedane',
            icon: Icons.check_circle_outline,
            color: appSuccess,
            onTap: onSold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Nie sprzedane',
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFF0A202),
            onTap: onNotSold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Przełożone',
            icon: Icons.redo_rounded,
            color: appInfo,
            onTap: onPostpone,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Nieodbyte',
            icon: Icons.cancel_outlined,
            color: appDanger,
            onTap: onMissed,
          ),
        ),
      ],
    );
  }
}

class _MeetingQuickActionTile extends StatelessWidget {
  const _MeetingQuickActionTile({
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
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Tooltip(
        message: label,
        child: Material(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Center(child: Icon(icon, color: color, size: 25)),
            ),
          ),
        ),
      ),
    );
  }
}

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatsData {
  const _StatsData({
    required this.contacts,
    required this.clients,
    required this.contactEvents,
    required this.leadSessions,
  });

  final List<Contact> contacts;
  final List<Client> clients;
  final List<ContactEvent> contactEvents;
  final List<Map<String, dynamic>> leadSessions;
}

class _StatsTileData {
  const _StatsTileData({
    required this.id,
    required this.displayTitle,
    required this.value,
  });

  final String id;
  final String displayTitle;
  final String value;
}

class _StatsRange {
  const _StatsRange(this.value, this.label);

  final String value;
  final String label;
}

enum _CalendarDayKind { empty, lead, sales, mixed, off }

const _statsRanges = [
  _StatsRange('all', 'Łącznie'),
  _StatsRange('year', 'Rok'),
  _StatsRange('month', 'Miesiąc'),
  _StatsRange('week', 'Tydzień'),
  _StatsRange('day', 'Dzień'),
];

class _StatisticsPageState extends State<StatisticsPage> {
  late Future<_StatsData> _statsFuture;
  late final VoidCallback _statsRefreshListener;
  String _range = 'all';

  @override
  void initState() {
    super.initState();
    _statsFuture = _fetchStatsData();
    _statsRefreshListener = () {
      if (!mounted) return;
      setState(() => _statsFuture = _fetchStatsData());
    };
    _statsRefreshNotifier.addListener(_statsRefreshListener);
  }

  @override
  void dispose() {
    _statsRefreshNotifier.removeListener(_statsRefreshListener);
    super.dispose();
  }

  Future<_StatsData> _fetchStatsData() async {
    final userId = _supabase.auth.currentUser?.id;
    final contactsQuery = _supabase.from('contacts').select();
    final clientsQuery = _supabase.from('clients').select();
    final contactEventsQuery = _supabase.from('contact_events').select();
    final results = await Future.wait([
      userId == null ? contactsQuery : contactsQuery.eq('agent_id', userId),
      userId == null ? clientsQuery : clientsQuery.eq('agent_id', userId),
      userId == null
          ? contactEventsQuery
          : contactEventsQuery.eq('agent_id', userId),
      _fetchLeadSessionsForStats(),
    ]);

    final contacts = results[0]
        .map((item) => Contact.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    final clients = results[1]
        .map((item) => Client.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    final contactEvents = results[2]
        .map((item) => ContactEvent.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    return _StatsData(
      contacts: contacts,
      clients: clients,
      contactEvents: contactEvents,
      leadSessions: results[3]
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
    );
  }

  Future<List<dynamic>> _fetchLeadSessionsForStats() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      final query = _supabase.from('lead_sessions').select();
      final remoteSessions = userId == null
          ? await query
          : await query.eq('agent_id', userId);
      return [...remoteSessions, ..._localLeadSessions];
    } catch (_) {
      return List<Map<String, dynamic>>.from(_localLeadSessions);
    }
  }

  Future<void> _reload() async {
    try {
      final data = await _fetchStatsData().timeout(_manualRefreshTimeout);
      if (!mounted) return;
      setState(() => _statsFuture = Future.value(data));
    } catch (error) {
      if (!mounted) return;
      _ignoreManualRefreshError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: FutureBuilder<_StatsData>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.error_outline,
              text: 'Nie udało się pobrać statystyk.',
              detail: snapshot.error.toString(),
            );
          }

          final data =
              snapshot.data ??
              const _StatsData(
                contacts: [],
                clients: [],
                contactEvents: [],
                leadSessions: [],
              );
          final excludedContactIds = data.contactEvents
              .where(
                (event) =>
                    !_contactEventCountsInStats(event) &&
                    {
                      'contact_created',
                      'meeting_scheduled',
                    }.contains(event.eventType),
              )
              .map((event) => event.contactId)
              .toSet();
          final contacts = data.contacts
              .where(
                (contact) =>
                    !excludedContactIds.contains(contact.id) &&
                    _isContactInRange(contact, _range),
              )
              .toList();
          final clients = data.clients
              .where((client) => _isClientInRange(client, _range))
              .toList();
          final signedClients = clients
              .where((client) => client.status == 'signed_contract')
              .length;
          final scheduledMeetings = _scheduledMeetingsInRange(
            contacts,
            clients,
          );
          final completedMeetings = _completedMeetingsInRange(
            contacts,
            clients,
          );
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _MonthlyGoalCalendar(
                  contacts: data.contacts,
                  clients: data.clients,
                  contactEvents: data.contactEvents,
                ),
                const SizedBox(height: 14),
                _StatsRangeSelector(
                  currentRange: _range,
                  onChanged: (range) => setState(() => _range = range),
                ),
                const SizedBox(height: 14),
                _StatsGrid(
                  tiles: [
                    _StatsTileData(
                      id: 'contacts',
                      displayTitle: 'Ilość dodanych kontaktów',
                      value: contacts.length.toString(),
                    ),
                    _StatsTileData(
                      id: 'scheduled_meetings',
                      displayTitle: 'Umówione spotkania',
                      value: scheduledMeetings.toString(),
                    ),
                    _StatsTileData(
                      id: 'completed_meetings',
                      displayTitle: 'Odbyte spotkania',
                      value: completedMeetings.toString(),
                    ),
                    _StatsTileData(
                      id: 'signed_contracts',
                      displayTitle: 'Spisane umowy',
                      value: signedClients.toString(),
                    ),
                    _StatsTileData(
                      id: 'clients',
                      displayTitle: 'W realizacji',
                      value: clients.length.toString(),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _isContactInRange(Contact contact, String range) {
    final date = contact.contactDate ?? contact.contactNotification;
    if (range == 'all' || date == null) return range == 'all';
    return _isDateInRange(date, range);
  }

  bool _isClientInRange(Client client, String range) {
    final date = client.contractSignedAt;
    if (range == 'all' || date == null) return range == 'all';
    return _isDateInRange(date, range);
  }

  bool _isDateInRange(DateTime date, String range) {
    final now = DateTime.now();
    return switch (range) {
      'day' => _isSameDay(date, now),
      'week' => _weekStart(date).isAtSameMomentAs(_weekStart(now)),
      'month' => date.year == now.year && date.month == now.month,
      'year' => date.year == now.year,
      _ => true,
    };
  }

  DateTime _weekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  int _scheduledMeetingsInRange(List<Contact> contacts, List<Client> clients) {
    final meetingContacts = contacts
        .where((contact) => _isStatsScheduledMeetingRecord(contact))
        .toList();
    final meetingContactIds = meetingContacts
        .map((contact) => contact.id)
        .toSet();
    final signedMeetingClients = clients
        .where((client) => !meetingContactIds.contains(client.sourceContactId))
        .length;
    return meetingContacts.length + signedMeetingClients;
  }

  int _completedMeetingsInRange(List<Contact> contacts, List<Client> clients) {
    final completedContacts = contacts
        .where(
          (contact) =>
              contact.status == 'meeting_done' ||
              contact.status == 'signed_contract' ||
              _isStatsScheduledMeetingInPast(contact),
        )
        .toList();
    final completedContactIds = completedContacts
        .map((contact) => contact.id)
        .toSet();
    final signedClients = clients
        .where(
          (client) =>
              client.sourceContactId.isEmpty ||
              !completedContactIds.contains(client.sourceContactId),
        )
        .length;
    return completedContacts.length + signedClients;
  }

  bool _isStatsScheduledMeetingRecord(Contact contact) {
    if (contact.contactDate == null) return false;
    if (_isMeetingStatus(contact.status)) return true;
    return contact.contactTime.trim().isNotEmpty ||
        contact.contactQuality.trim().isNotEmpty;
  }

  bool _isStatsScheduledMeetingInPast(Contact contact) {
    if (!_isStatsScheduledMeetingRecord(contact) ||
        contact.status == 'signed_contract') {
      return false;
    }

    final date = contact.contactDate;
    if (date == null) return false;
    final time = _statsTimePartsFromText(contact.contactTime);
    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.$1,
      time.$2,
    );

    return scheduledAt.isBefore(DateTime.now());
  }

  (int, int) _statsTimePartsFromText(String value) {
    final parts = value.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return (hour, minute);
  }
}

class _MonthlyGoalCalendar extends StatefulWidget {
  const _MonthlyGoalCalendar({
    required this.contacts,
    required this.clients,
    required this.contactEvents,
  });

  final List<Contact> contacts;
  final List<Client> clients;
  final List<ContactEvent> contactEvents;

  @override
  State<_MonthlyGoalCalendar> createState() => _MonthlyGoalCalendarState();
}

class _MonthlyGoalCalendarState extends State<_MonthlyGoalCalendar> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  final Map<int, _CalendarDayKind> _dayKinds = {};
  int? _selectedDay;
  bool _isEditingCalendar = false;

  @override
  void initState() {
    super.initState();
    _loadMonthPattern();
  }

  int get _daysInMonth {
    return DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
  }

  Map<int, int> get _scheduledDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day: _manualScheduledMeetingsOnDay(day) ?? _scheduledMeetingsOnDay(day),
    };
  }

  Map<int, int> get _completedDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day:
            _manualCompletedMeetingsOnDay(day) ??
            (_eventsOnDay(day, {'meeting_not_sold'}) +
                _rescheduledMeetingsFromOriginalDateOnDay(day) +
                _signedContractsOnDay(day)),
    };
  }

  Map<int, int> get _signedDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day: _usesManualSignedContractsForVisibleMonth
            ? (_manualSignedContractsOnDay(day) ?? 0)
            : (_manualSignedContractsOnDay(day) ?? _signedContractsOnDay(day)),
    };
  }

  Map<int, int> get _contactDayGoals {
    return {
      for (var day = 1; day <= _daysInMonth; day++)
        day: _manualContactsCreatedOnDay(day) ?? _contactsCreatedOnDay(day),
    };
  }

  String get _monthLabel {
    const months = [
      'Styczeń',
      'Luty',
      'Marzec',
      'Kwiecień',
      'Maj',
      'Czerwiec',
      'Lipiec',
      'Sierpień',
      'Wrzesień',
      'Październik',
      'Listopad',
      'Grudzień',
    ];
    return '${months[_visibleMonth.month - 1]} ${_visibleMonth.year}';
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _dayKinds.clear();
      _selectedDay = null;
      _applyDefaultMonthPattern();
    });
    _loadSavedMonthPattern(_visibleMonth);
  }

  void _toggleDay(int day) {
    setState(() {
      _selectedDay = day;
      final current = _dayKinds[day] ?? _CalendarDayKind.off;
      _dayKinds[day] = switch (current) {
        _CalendarDayKind.empty => _CalendarDayKind.off,
        _CalendarDayKind.off => _CalendarDayKind.lead,
        _CalendarDayKind.lead => _CalendarDayKind.sales,
        _CalendarDayKind.sales => _CalendarDayKind.mixed,
        _CalendarDayKind.mixed => _CalendarDayKind.off,
      };
    });
  }

  void _selectCalendarDay(int day) {
    if (_selectedDay == day) return;
    setState(() => _selectedDay = day);
  }

  bool _isHistoricalDay(int day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    return date.isBefore(today);
  }

  void _startCalendarEditing() {
    setState(() => _isEditingCalendar = true);
  }

  void _showCalendarInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Center(child: Text('Kalendarz pracy')),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kalendarz jest źródłem prawdy dla organizacji pracy. Agent oznacza w nim dni umawiania spotkań, dni sprzedażowe, dni mieszane albo wolne.',
            ),
            SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.edit, size: 16, color: appTextSecondary),
                SizedBox(width: 6),
                Expanded(
                  child: Text('Kliknij ołówek, aby edytować plan pracy.'),
                ),
              ],
            ),
            SizedBox(height: 14),
            _CalendarLegend(),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmCalendarLayout() async {
    await _saveMonthPattern();
    final hasWorkingDay = _dayKinds.values.any(
      (kind) =>
          kind == _CalendarDayKind.lead ||
          kind == _CalendarDayKind.sales ||
          kind == _CalendarDayKind.mixed,
    );
    if (hasWorkingDay) {
      await _setCalendarMonthConfigured(_visibleMonth);
    } else {
      await _setCalendarMonthUnconfigured(_visibleMonth);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Ustaw przynajmniej jeden dzień pracy w kalendarzu.',
              ),
            ),
          );
      }
    }
    _calendarLayoutRefreshNotifier.value++;
    if (!mounted) return;
    setState(() => _isEditingCalendar = false);
  }

  String _calendarLayoutPreferenceKey(DateTime month) {
    return _calendarLayoutPreferenceKeyFor(month);
  }

  Future<void> _loadMonthPattern() async {
    setState(() {
      _dayKinds.clear();
      _selectedDay = null;
      _applyDefaultMonthPattern();
    });
    await _loadSavedMonthPattern(_visibleMonth);
  }

  Future<void> _loadSavedMonthPattern(DateTime month) async {
    final preferences = await _sharedPreferences();
    final raw = preferences.getString(_calendarLayoutPreferenceKey(month));
    if (raw == null || raw.isEmpty || !mounted) return;

    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw));
      final loadedKinds = <int, _CalendarDayKind>{};
      for (final entry in decoded.entries) {
        final day = int.tryParse(entry.key);
        final kind = _calendarDayKindFromStorage(entry.value?.toString());
        if (day == null || day < 1 || day > _daysInMonth || kind == null) {
          continue;
        }
        loadedKinds[day] = kind;
      }
      if (!mounted ||
          month.year != _visibleMonth.year ||
          month.month != _visibleMonth.month) {
        return;
      }
      setState(() {
        _dayKinds
          ..clear()
          ..addAll(loadedKinds);
        for (var day = 1; day <= _daysInMonth; day++) {
          _dayKinds.putIfAbsent(day, () => _CalendarDayKind.off);
        }
      });
    } catch (_) {
      return;
    }
  }

  Future<void> _saveMonthPattern() async {
    final preferences = await _sharedPreferences();
    final data = {
      for (final entry in _dayKinds.entries)
        entry.key.toString(): entry.value.name,
    };
    await preferences.setString(
      _calendarLayoutPreferenceKey(_visibleMonth),
      jsonEncode(data),
    );
    _calendarLayoutRefreshNotifier.value++;
  }

  _CalendarDayKind? _calendarDayKindFromStorage(String? value) {
    return switch (value) {
      'lead' => _CalendarDayKind.lead,
      'sales' => _CalendarDayKind.sales,
      'mixed' => _CalendarDayKind.mixed,
      'off' => _CalendarDayKind.off,
      'empty' => _CalendarDayKind.off,
      _ => null,
    };
  }

  void _applyDefaultMonthPattern() {
    for (var day = 1; day <= _daysInMonth; day++) {
      _dayKinds[day] = _CalendarDayKind.off;
    }
  }

  int _contactsCreatedOnDay(int day) {
    return widget.contacts
        .where(
          (contact) =>
              !_isStatsScheduledMeetingRecord(contact) &&
              _isDateOnVisibleDay(contact.createdAt, day),
        )
        .length;
  }

  int? _manualContactsCreatedOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month == 7) return null;
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      22 => 2,
      24 => 4,
      26 => 1,
      30 => 0,
      _ => null,
    };
  }

  int? _manualScheduledMeetingsOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month == 7) {
      return switch (day) {
        1 => 7,
        _ => null,
      };
    }
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      22 => 7,
      24 => 7,
      26 => 1,
      30 => 7,
      _ => null,
    };
  }

  int _monthlyScheduledMeetings(Map<int, int> scheduledDayGoals) {
    final hasManualMonthValues = scheduledDayGoals.keys.any(
      (day) => _manualScheduledMeetingsOnDay(day) != null,
    );
    if (hasManualMonthValues) {
      return scheduledDayGoals.keys.fold<int>(
        0,
        (sum, day) => sum + (_manualScheduledMeetingsOnDay(day) ?? 0),
      );
    }

    final scheduledContactIds = widget.contacts
        .where((contact) {
          if (_isContactExcludedFromStats(contact)) return false;
          if (!_isStatsScheduledMeetingRecord(contact)) return false;
          return _isDateInVisibleMonth(contact.createdAt) ||
              _isDateInVisibleMonth(contact.contactDate);
        })
        .map((contact) => contact.id)
        .toSet();
    final scheduledEventIds = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              {
                'meeting_scheduled',
                'meeting_rescheduled',
              }.contains(event.eventType) &&
              !scheduledContactIds.contains(event.contactId) &&
              (_isDateInVisibleMonth(event.createdAt) ||
                  _isDateInVisibleMonth(
                    _eventDateForStats(event, preferContactDate: true),
                  )),
        )
        .map((event) => event.contactId)
        .toSet();
    final returnedIds = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_returned_to_contact' &&
              _isDateInVisibleMonth(event.createdAt),
        )
        .map((event) => event.contactId)
        .toSet();
    final scheduled = {...scheduledContactIds, ...scheduledEventIds};
    scheduled.removeAll(returnedIds);
    return scheduled.length;
  }

  int? _manualCompletedMeetingsOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month == 7) {
      return switch (day) {
        1 => 4,
        _ => null,
      };
    }
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      23 => 4,
      25 => 4,
      27 => 1,
      _ => null,
    };
  }

  int? _manualSignedContractsOnDay(int day) {
    if (!_isAdminUser(_supabase.auth.currentUser)) return null;
    if (_visibleMonth.year != 2026) return null;
    if (_visibleMonth.month == 7) {
      return switch (day) {
        1 => 1,
        _ => null,
      };
    }
    if (_visibleMonth.month != 6) return null;
    return switch (day) {
      23 => 0,
      25 => 1,
      26 => 0,
      27 => 0,
      _ => null,
    };
  }

  bool _isContactExcludedFromStats(Contact contact) {
    return widget.contactEvents.any(
      (event) =>
          event.contactId == contact.id &&
          !_contactEventCountsInStats(event) &&
          {'contact_created', 'meeting_scheduled'}.contains(event.eventType),
    );
  }

  bool get _usesManualSignedContractsForVisibleMonth {
    return _isAdminUser(_supabase.auth.currentUser) &&
        _visibleMonth.year == 2026 &&
        _visibleMonth.month == 6;
  }

  int _eventsOnDay(int day, Set<String> eventTypes) {
    return widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              eventTypes.contains(event.eventType) &&
              _isDateOnVisibleDay(
                _eventDateForStats(
                  event,
                  preferContactDate: _isMeetingOutcomeEvent(event.eventType),
                ),
                day,
              ),
        )
        .length;
  }

  int _signedContractsOnDay(int day) {
    final contactsById = {
      for (final contact in widget.contacts) contact.id: contact,
    };
    final signedContacts = widget.contacts
        .where(
          (contact) =>
              !_isContactExcludedFromStats(contact) &&
              contact.status == 'signed_contract' &&
              _isDateOnVisibleDay(contact.contactDate, day),
        )
        .toList();
    final signedContactIds = signedContacts
        .map((contact) => contact.id)
        .toSet();
    final signedClients = widget.clients.where((client) {
      if (client.status != 'signed_contract') return false;
      if (signedContactIds.contains(client.sourceContactId)) return false;
      final sourceContact = contactsById[client.sourceContactId];
      final statDate = sourceContact?.contactDate ?? client.contractSignedAt;
      return _isDateOnVisibleDay(statDate, day);
    }).toList();
    final signedClientSourceIds = signedClients
        .map((client) => client.sourceContactId)
        .where((id) => id.isNotEmpty)
        .toSet();
    final signedEvents = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'contract_signed' &&
              !signedContactIds.contains(event.contactId) &&
              !signedClientSourceIds.contains(event.contactId) &&
              _isDateOnVisibleDay(
                _eventDateForStats(event, preferContactDate: true),
                day,
              ),
        )
        .length;
    return signedContacts.length + signedClients.length + signedEvents;
  }

  int _rescheduledMeetingsFromOriginalDateOnDay(int day) {
    return widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              event.eventType == 'meeting_rescheduled' &&
              _isDateOnVisibleDay(_eventPreviousContactDate(event), day),
        )
        .length;
  }

  bool _isMeetingOutcomeEvent(String eventType) {
    return {
      'contract_signed',
      'meeting_not_sold',
      'meeting_missed',
    }.contains(eventType);
  }

  DateTime? _eventDateForStats(
    ContactEvent event, {
    bool preferContactDate = false,
  }) {
    final rawContactDate = event.metadata['contact_date']?.toString();
    final contactDate = DateTime.tryParse(rawContactDate ?? '');
    if (contactDate != null) return contactDate;
    if (preferContactDate) {
      for (final contact in widget.contacts) {
        if (contact.id == event.contactId && contact.contactDate != null) {
          return contact.contactDate;
        }
      }
    }
    return event.createdAt;
  }

  DateTime? _eventPreviousContactDate(ContactEvent event) {
    final rawContactDate = event.metadata['previous_contact_date']?.toString();
    return DateTime.tryParse(rawContactDate ?? '');
  }

  int _scheduledMeetingsOnDay(int day) {
    final kind = _dayKinds[day] ?? _CalendarDayKind.off;
    final useMeetingDate = kind == _CalendarDayKind.sales;
    final meetingContacts = widget.contacts
        .where(
          (contact) =>
              !_isContactExcludedFromStats(contact) &&
              _isStatsScheduledMeetingRecord(contact) &&
              _isDateOnVisibleDay(
                useMeetingDate ? contact.contactDate : contact.createdAt,
                day,
              ),
        )
        .toList();
    final meetingContactIds = meetingContacts
        .map((contact) => contact.id)
        .toSet();
    final scheduledEvents = widget.contactEvents
        .where(
          (event) =>
              _contactEventCountsInStats(event) &&
              (useMeetingDate
                  ? {
                      'meeting_scheduled',
                      'meeting_rescheduled',
                    }.contains(event.eventType)
                  : event.eventType == 'meeting_scheduled') &&
              !meetingContactIds.contains(event.contactId) &&
              _isDateOnVisibleDay(
                useMeetingDate
                    ? _eventDateForStats(event, preferContactDate: true)
                    : event.createdAt,
                day,
              ),
        )
        .length;
    final removed = _eventsOnDay(day, {'meeting_returned_to_contact'});
    final scheduled = meetingContacts.length + scheduledEvents;
    return (scheduled - removed).clamp(0, scheduled);
  }

  bool _isDateInVisibleMonth(DateTime? date) {
    if (date == null) return false;
    final local = date.toLocal();
    return local.year == _visibleMonth.year &&
        local.month == _visibleMonth.month;
  }

  bool _isStatsScheduledMeetingRecord(Contact contact) {
    if (contact.contactDate == null) return false;
    if (_isMeetingStatus(contact.status)) return true;
    return contact.contactTime.trim().isNotEmpty ||
        contact.contactQuality.trim().isNotEmpty;
  }

  bool _isDateOnVisibleDay(DateTime? date, int day) {
    if (date == null) return false;
    final local = date.toLocal();
    return local.year == _visibleMonth.year &&
        local.month == _visibleMonth.month &&
        local.day == day;
  }

  List<_StatDrilldownItem> _monthlyScheduledMeetingItems() {
    return widget.contacts
        .where((contact) {
          if (!_isStatsScheduledMeetingRecord(contact)) return false;
          return _isDateInVisibleMonth(contact.createdAt) ||
              _isDateInVisibleMonth(contact.contactDate);
        })
        .map(
          (contact) => _StatDrilldownItem(
            title: contact.contactName.isEmpty
                ? 'Bez nazwy'
                : contact.contactName,
            middle: contact.address,
            detail: contact.contactDate == null
                ? 'Brak daty spotkania'
                : _statDrilldownDate(contact.contactDate!, contact.contactTime),
            sortDate: _dateWithContactTime(
              contact.contactDate ?? contact.createdAt,
              contact.contactTime,
            ),
          ),
        )
        .toList()
      ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
  }

  List<_StatDrilldownItem> _monthlyCompletedMeetingItems() {
    return widget.contacts
        .where(
          (contact) =>
              contact.status == 'meeting_done' &&
              contact.meetingResult.trim().isNotEmpty &&
              _isDateInVisibleMonth(contact.contactDate),
        )
        .map(
          (contact) => _StatDrilldownItem(
            title: contact.contactName.isEmpty
                ? 'Bez nazwy'
                : contact.contactName,
            middle: contact.address,
            detail: contact.contactDate == null
                ? 'Brak daty'
                : _statDrilldownDate(contact.contactDate!, contact.contactTime),
            sortDate: _dateWithContactTime(
              contact.contactDate,
              contact.contactTime,
            ),
          ),
        )
        .toList()
      ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
  }

  List<_StatDrilldownItem> _monthlySignedContractItems() {
    if (_usesManualSignedContractsForVisibleMonth) {
      return [
        for (var day = 1; day <= _daysInMonth; day++)
          for (
            var index = 0;
            index < (_manualSignedContractsOnDay(day) ?? 0);
            index++
          )
            _StatDrilldownItem(
              title: 'Spisana umowa',
              middle: '',
              detail: _statDrilldownDate(
                DateTime(_visibleMonth.year, _visibleMonth.month, day),
                '',
              ),
              sortDate: DateTime(_visibleMonth.year, _visibleMonth.month, day),
            ),
      ]..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
    }
    final contactItems = widget.contacts
        .where(
          (contact) =>
              contact.status == 'signed_contract' &&
              _isDateInVisibleMonth(contact.contactDate),
        )
        .map(
          (contact) => _StatDrilldownItem(
            title: contact.contactName.isEmpty
                ? 'Bez nazwy'
                : contact.contactName,
            middle: contact.address,
            detail: contact.contactDate == null
                ? 'Brak daty'
                : _statDrilldownDate(contact.contactDate!, contact.contactTime),
            sortDate: _dateWithContactTime(
              contact.contactDate,
              contact.contactTime,
            ),
          ),
        );
    final clientItems = widget.clients
        .where(
          (client) =>
              client.status == 'signed_contract' &&
              _isDateInVisibleMonth(client.contractSignedAt),
        )
        .map(
          (client) => _StatDrilldownItem(
            title: client.clientName.isEmpty ? 'Bez nazwy' : client.clientName,
            middle: client.installationAddress.isNotEmpty
                ? client.installationAddress
                : client.correspondenceAddress,
            detail: client.contractSignedAt == null
                ? 'Brak daty'
                : _statDrilldownDate(client.contractSignedAt!, ''),
            sortDate: client.contractSignedAt,
          ),
        );
    return [...contactItems, ...clientItems]
      ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
  }

  List<_StatDrilldownItem> _statItemsForDay({
    required List<_StatDrilldownItem> monthlyItems,
    required int day,
    required int value,
    required String fallbackTitle,
  }) {
    final items =
        monthlyItems
            .where((item) => _isDateOnVisibleDay(item.sortDate, day))
            .toList()
          ..sort((a, b) => _compareNullableDates(b.sortDate, a.sortDate));
    if (items.isNotEmpty || value == 0) return items;

    final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    return [
      for (var index = 0; index < value; index++)
        _StatDrilldownItem(
          title: fallbackTitle,
          middle: '',
          detail: _statDrilldownDate(date, ''),
          sortDate: date,
        ),
    ];
  }

  DateTime? _dateWithContactTime(DateTime? date, String time) {
    if (date == null) return null;
    final parts = time.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  String _statDrilldownDate(DateTime date, String time) {
    final shortTime = time.length >= 5 ? time.substring(0, 5) : time;
    final dateText = '${_shortDate(date)}, ${_weekdayName(date)}';
    return shortTime.isEmpty ? dateText : '$dateText $shortTime';
  }

  int _compareNullableDates(DateTime? first, DateTime? second) {
    if (first == null && second == null) return 0;
    if (first == null) return 1;
    if (second == null) return -1;
    return first.compareTo(second);
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    ).weekday;
    final leadingEmptyDays = firstWeekday - 1;
    final itemCount = leadingEmptyDays + _daysInMonth;
    final contactDayGoals = _contactDayGoals;
    final scheduledDayGoals = _scheduledDayGoals;
    final completedDayGoals = _completedDayGoals;
    final signedDayGoals = _signedDayGoals;
    final monthlyScheduled = _monthlyScheduledMeetings(scheduledDayGoals);
    final monthlyCompleted = completedDayGoals.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final monthlySigned = signedDayGoals.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final selectedDay = _selectedDay;
    final scheduledItems = _monthlyScheduledMeetingItems();
    final completedItems = _monthlyCompletedMeetingItems();
    final signedItems = _monthlySignedContractItems();
    final summaryScheduled = selectedDay == null
        ? monthlyScheduled
        : (scheduledDayGoals[selectedDay] ?? 0);
    final summaryCompleted = selectedDay == null
        ? monthlyCompleted
        : (completedDayGoals[selectedDay] ?? 0);
    final summarySigned = selectedDay == null
        ? monthlySigned
        : (signedDayGoals[selectedDay] ?? 0);
    final summaryScheduledItems = selectedDay == null
        ? scheduledItems
        : _statItemsForDay(
            monthlyItems: scheduledItems,
            day: selectedDay,
            value: summaryScheduled,
            fallbackTitle: 'Umówione spotkanie',
          );
    final summaryCompletedItems = selectedDay == null
        ? completedItems
        : _statItemsForDay(
            monthlyItems: completedItems,
            day: selectedDay,
            value: summaryCompleted,
            fallbackTitle: 'Odbyte spotkanie',
          );
    final summarySignedItems = selectedDay == null
        ? signedItems
        : _statItemsForDay(
            monthlyItems: signedItems,
            day: selectedDay,
            value: summarySigned,
            fallbackTitle: 'Spisana umowa',
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Poprzedni miesiąc',
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _monthLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Następny miesiąc',
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _CalendarWeekdayHeader(editing: _isEditingCalendar),
          const SizedBox(height: 8),
          if (_isEditingCalendar)
            GridView.builder(
              itemCount: itemCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 0.82,
              ),
              itemBuilder: (context, index) {
                if (index < leadingEmptyDays) {
                  return const SizedBox.shrink();
                }
                final day = index - leadingEmptyDays + 1;
                final kind = _dayKinds[day] ?? _CalendarDayKind.empty;
                return _GoalCalendarDay(
                  day: day,
                  kind: kind,
                  contactGoal: contactDayGoals[day],
                  scheduledGoal: scheduledDayGoals[day],
                  completedGoal: completedDayGoals[day],
                  signedGoal: signedDayGoals[day],
                  selected: _selectedDay == day,
                  anyDaySelected: _selectedDay != null,
                  today: _isToday(day),
                  editing: _isEditingCalendar,
                  historical: _isHistoricalDay(day),
                  editable: true,
                  onTap: () => _toggleDay(day),
                );
              },
            )
          else
            _CycleCalendarGrid(
              visibleMonth: _visibleMonth,
              days: [
                for (var day = 1; day <= _daysInMonth; day++)
                  if ((_dayKinds[day] ?? _CalendarDayKind.off) !=
                          _CalendarDayKind.off &&
                      DateTime(
                            _visibleMonth.year,
                            _visibleMonth.month,
                            day,
                          ).weekday !=
                          DateTime.sunday)
                    day,
              ],
              dayKinds: _dayKinds,
              contactGoals: contactDayGoals,
              scheduledGoals: scheduledDayGoals,
              completedGoals: completedDayGoals,
              signedGoals: signedDayGoals,
              selectedDay: _selectedDay,
              isHistoricalDay: _isHistoricalDay,
              onDayTap: _selectCalendarDay,
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Informacje o kalendarzu',
                visualDensity: VisualDensity.compact,
                onPressed: _showCalendarInfo,
                icon: const Icon(Icons.info_outline),
                color: appTextSecondary,
              ),
              IconButton(
                tooltip: _isEditingCalendar
                    ? 'Zapisz układ dni'
                    : 'Edytuj układ dni',
                visualDensity: VisualDensity.compact,
                onPressed: _isEditingCalendar
                    ? _confirmCalendarLayout
                    : _startCalendarEditing,
                icon: Icon(
                  _isEditingCalendar ? Icons.check : Icons.edit,
                  size: 20,
                  color: _isEditingCalendar ? appTextPrimary : appTextSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Łącznie',
            style: TextStyle(
              color: appTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          _MonthlyCalendarSummary(
            scheduled: summaryScheduled,
            completed: summaryCompleted,
            signed: summarySigned,
            scheduledItems: summaryScheduledItems,
            completedItems: summaryCompletedItems,
            signedItems: summarySignedItems,
          ),
        ],
      ),
    );
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    return now.year == _visibleMonth.year &&
        now.month == _visibleMonth.month &&
        now.day == day;
  }
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CalendarLegendItem(color: appSuccess, label: 'Dzień leadowania'),
        SizedBox(height: 6),
        _CalendarLegendItem(
          color: Color(0xFF2374AB),
          label: 'Dzień sprzedażowy',
        ),
        SizedBox(height: 6),
        _CalendarLegendItem(color: appTextPrimary, label: 'Dzień mieszany'),
        SizedBox(height: 6),
        _CalendarLegendItem(color: Color(0xFFD4A017), label: 'Spisane umowy'),
      ],
    );
  }
}

class _CalendarLegendItem extends StatelessWidget {
  const _CalendarLegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: appTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CycleCalendarGrid extends StatelessWidget {
  const _CycleCalendarGrid({
    required this.visibleMonth,
    required this.days,
    required this.dayKinds,
    required this.contactGoals,
    required this.scheduledGoals,
    required this.completedGoals,
    required this.signedGoals,
    required this.selectedDay,
    required this.isHistoricalDay,
    required this.onDayTap,
  });

  final DateTime visibleMonth;
  final List<int> days;
  final Map<int, _CalendarDayKind> dayKinds;
  final Map<int, int> contactGoals;
  final Map<int, int> scheduledGoals;
  final Map<int, int> completedGoals;
  final Map<int, int> signedGoals;
  final int? selectedDay;
  final bool Function(int day) isHistoricalDay;
  final ValueChanged<int> onDayTap;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          color: appSurfaceSoft,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: appBorder),
        ),
        child: const Text(
          'Aby zobaczyć zawartość, pierw zaznacz, które dni są pracujące.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: appTextSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
      );
    }

    final weekRows = _weekRows();
    return Column(
      children: [
        for (var rowIndex = 0; rowIndex < weekRows.length; rowIndex++) ...[
          _buildWeekRow(weekRows[rowIndex]),
          if (rowIndex + 1 < weekRows.length) const SizedBox(height: 10),
        ],
      ],
    );
  }

  List<List<int?>> _weekRows() {
    final rows = <List<int?>>[];
    var currentWeekStart = -1;
    var currentRow = List<int?>.filled(6, null);

    for (final day in days) {
      final date = DateTime(visibleMonth.year, visibleMonth.month, day);
      if (date.weekday == DateTime.sunday) continue;
      final weekStartDay = date.subtract(Duration(days: date.weekday - 1)).day;
      if (currentWeekStart != weekStartDay && currentWeekStart != -1) {
        rows.add(currentRow);
        currentRow = List<int?>.filled(6, null);
      }
      currentWeekStart = weekStartDay;
      currentRow[date.weekday - 1] = day;
    }

    if (currentWeekStart != -1) rows.add(currentRow);
    return rows;
  }

  Widget _buildWeekRow(List<int?> rowDays) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const columnGap = 6.0;
        const fullWeekGapWidth = columnGap * 5;
        final tileWidth = (constraints.maxWidth - fullWeekGapWidth) / 6;

        return Row(
          children: [
            for (var index = 0; index < rowDays.length; index++) ...[
              SizedBox(
                width: tileWidth,
                child: rowDays[index] == null
                    ? const AspectRatio(
                        aspectRatio: 0.82,
                        child: SizedBox.shrink(),
                      )
                    : _buildDay(rowDays[index]!),
              ),
              if (index + 1 < rowDays.length) const SizedBox(width: columnGap),
            ],
          ],
        );
      },
    );
  }

  Widget _buildDay(int day) {
    return AspectRatio(
      aspectRatio: 0.82,
      child: _GoalCalendarDay(
        day: day,
        kind: dayKinds[day] ?? _CalendarDayKind.off,
        contactGoal: contactGoals[day],
        scheduledGoal: scheduledGoals[day],
        completedGoal: completedGoals[day],
        signedGoal: signedGoals[day],
        selected: selectedDay == day,
        anyDaySelected: selectedDay != null,
        today: _isToday(day),
        editing: false,
        historical: isHistoricalDay(day),
        editable: true,
        onTap: () => onDayTap(day),
      ),
    );
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    return now.year == visibleMonth.year &&
        now.month == visibleMonth.month &&
        now.day == day;
  }
}

class _CalendarWeekdayHeader extends StatelessWidget {
  const _CalendarWeekdayHeader({required this.editing});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    if (editing) {
      return Row(
        children: [
          for (final day in ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'Sb', 'Nd'])
            Expanded(child: _CalendarWeekdayLabel(day)),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const columnGap = 6.0;
        const fullWeekGapWidth = columnGap * 5;
        final tileWidth = (constraints.maxWidth - fullWeekGapWidth) / 6;
        final days = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'Sb'];

        return Row(
          children: [
            for (var index = 0; index < days.length; index++) ...[
              SizedBox(
                width: tileWidth,
                child: _CalendarWeekdayLabel(days[index]),
              ),
              if (index + 1 < days.length) const SizedBox(width: columnGap),
            ],
          ],
        );
      },
    );
  }
}

class _CalendarWeekdayLabel extends StatelessWidget {
  const _CalendarWeekdayLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: const TextStyle(
          color: appTextSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _GoalCalendarDay extends StatelessWidget {
  const _GoalCalendarDay({
    required this.day,
    required this.kind,
    required this.contactGoal,
    required this.scheduledGoal,
    required this.completedGoal,
    required this.signedGoal,
    required this.selected,
    required this.anyDaySelected,
    required this.today,
    required this.editing,
    required this.historical,
    required this.editable,
    required this.onTap,
  });

  final int day;
  final _CalendarDayKind kind;
  final int? contactGoal;
  final int? scheduledGoal;
  final int? completedGoal;
  final int? signedGoal;
  final bool selected;
  final bool anyDaySelected;
  final bool today;
  final bool editing;
  final bool historical;
  final bool editable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLeadDay = kind == _CalendarDayKind.lead;
    final isSalesDay = kind == _CalendarDayKind.sales;
    final isMixedDay = kind == _CalendarDayKind.mixed;
    final isOffDay = kind == _CalendarDayKind.off;
    final hasSignedContract = (signedGoal ?? 0) > 0;
    final activeColor = isLeadDay
        ? appSuccess
        : isSalesDay
        ? const Color(0xFF2374AB)
        : isMixedDay
        ? appTextPrimary
        : appTextPrimary;
    final activeWorkDay =
        isLeadDay || isSalesDay || isMixedDay || hasSignedContract;
    final showTodayState = today && !anyDaySelected;
    final backgroundColor = selected && activeWorkDay
        ? activeColor.withValues(alpha: 0.28)
        : showTodayState && activeWorkDay
        ? activeColor.withValues(alpha: 0.24)
        : editing && activeWorkDay
        ? activeColor.withValues(alpha: 0.18)
        : historical
        ? Colors.transparent
        : isLeadDay
        ? appSuccess.withValues(alpha: 0.14)
        : isSalesDay
        ? const Color(0xFF2374AB).withValues(alpha: 0.14)
        : isMixedDay
        ? appTextPrimary.withValues(alpha: 0.12)
        : isOffDay
        ? appTextPrimary.withValues(alpha: 0.12)
        : appSurfaceSoft;
    final borderColor = selected && activeWorkDay
        ? activeColor.withValues(alpha: 0.9)
        : showTodayState && activeWorkDay
        ? activeColor.withValues(alpha: 0.92)
        : editing && activeWorkDay && editable
        ? activeColor.withValues(alpha: 0.72)
        : editing && editable
        ? appTextPrimary.withValues(alpha: 0.38)
        : historical && isLeadDay
        ? appSuccess.withValues(alpha: 0.48)
        : historical && isSalesDay
        ? const Color(0xFF2374AB).withValues(alpha: 0.48)
        : historical && isMixedDay
        ? appTextPrimary.withValues(alpha: 0.44)
        : historical
        ? appTextPrimary.withValues(alpha: 0.18)
        : isLeadDay
        ? appSuccess.withValues(alpha: 0.48)
        : isSalesDay
        ? const Color(0xFF2374AB).withValues(alpha: 0.48)
        : isMixedDay
        ? appTextPrimary.withValues(alpha: 0.5)
        : isOffDay
        ? appTextPrimary.withValues(alpha: 0.18)
        : appBorder;
    final visibleValue = isSalesDay ? completedGoal : scheduledGoal;
    final visibleColor = hasSignedContract
        ? const Color(0xFFD4A017)
        : isSalesDay
        ? const Color(0xFF2374AB)
        : appBrand;
    final showVisibleValue = visibleValue != null;
    return Opacity(
      opacity: editing && !editable ? 0.56 : 1,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: AnimatedScale(
            scale: isOffDay
                ? 0.9
                : selected || showTodayState
                ? 1.03
                : 1,
            duration: const Duration(milliseconds: 160),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: borderColor,
                  width: selected || showTodayState || (editing && editable)
                      ? 2
                      : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        day.toString(),
                        style: TextStyle(
                          color: isOffDay ? appTextSecondary : appTextPrimary,
                          fontSize: 13,
                          fontWeight: selected || showTodayState
                              ? FontWeight.w900
                              : FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedOpacity(
                        opacity: isOffDay ? 0.18 : 1,
                        duration: const Duration(milliseconds: 160),
                        child: showVisibleValue
                            ? _GoalDayBadge(
                                value: visibleValue,
                                color: visibleColor,
                              )
                            : const SizedBox(height: 16),
                      ),
                    ],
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

class _GoalDayBadge extends StatelessWidget {
  const _GoalDayBadge({required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      child: Text(
        value.toString(),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: appSurface.withValues(alpha: 0.82),
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MonthlyCalendarSummary extends StatelessWidget {
  const _MonthlyCalendarSummary({
    required this.scheduled,
    required this.completed,
    required this.signed,
    required this.scheduledItems,
    required this.completedItems,
    required this.signedItems,
  });

  final int scheduled;
  final int completed;
  final int signed;
  final List<_StatDrilldownItem> scheduledItems;
  final List<_StatDrilldownItem> completedItems;
  final List<_StatDrilldownItem> signedItems;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DayStatTile(
            label: 'Umówione spotkania',
            value: scheduled,
            color: appBrand,
            items: scheduledItems,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _DayStatTile(
            label: 'Odbyte spotkania',
            value: completed,
            color: const Color(0xFF2374AB),
            items: completedItems,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _DayStatTile(
            label: 'Spisane umowy',
            value: signed,
            color: const Color(0xFFD4A017),
            items: signedItems,
          ),
        ),
      ],
    );
  }
}

class _StatDrilldownItem {
  const _StatDrilldownItem({
    required this.title,
    required this.middle,
    required this.detail,
    required this.sortDate,
  });

  final String title;
  final String middle;
  final String detail;
  final DateTime? sortDate;
}

class _DayStatTile extends StatelessWidget {
  const _DayStatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.items,
  });

  final String label;
  final int value;
  final Color color;
  final List<_StatDrilldownItem> items;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openStatDrilldown(context),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                value.toString(),
                style: const TextStyle(
                  color: appTextPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openStatDrilldown(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _StatDrilldownPage(title: label, items: items),
      ),
    );
  }
}

class _StatDrilldownPage extends StatelessWidget {
  const _StatDrilldownPage({required this.title, required this.items});

  final String title;
  final List<_StatDrilldownItem> items;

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
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: appBorder),
        ),
      ),
      body: _PageShell(
        child: items.isEmpty
            ? const _SettingsInlineEmpty(text: 'Brak pozycji do wyświetlenia.')
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 28),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  return _StatDrilldownRow(item: items[index]);
                },
              ),
      ),
    );
  }
}

class _StatDrilldownRow extends StatelessWidget {
  const _StatDrilldownRow({required this.item});

  final _StatDrilldownItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 36,
            child: Text(
              item.title,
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
          Container(width: 1, height: 14, color: appBorder),
          const SizedBox(width: 8),
          Expanded(
            flex: 34,
            child: Text(
              item.middle.trim().isEmpty ? 'Brak adresu' : item.middle.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 30,
            child: Text(
              item.detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsTile extends StatelessWidget {
  const _StatsTile({required this.tile, required this.onTap});

  final _StatsTileData tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: appSurface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tile.displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tile.value,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1,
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

class _StatsRangeSelector extends StatelessWidget {
  const _StatsRangeSelector({
    required this.currentRange,
    required this.onChanged,
  });

  final String currentRange;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final range in _statsRanges)
          Expanded(
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: appTextPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => onChanged(range.value),
              child: Text(
                range.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: currentRange == range.value
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.tiles});

  final List<_StatsTileData> tiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final aspectRatio = constraints.maxWidth < 380
            ? 0.78
            : constraints.maxWidth < 520
            ? 0.9
            : 1.05;

        return GridView.count(
          crossAxisCount: 2,
          childAspectRatio: aspectRatio,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final tile in tiles) _StatsTile(tile: tile, onTap: () {}),
          ],
        );
      },
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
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

  void _openSalesAgent() {
    _pushAccountPage(const _SalesAgentOnboardingPage());
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final email = user?.email ?? '';
    final name = _userDisplayName(user);
    final metadata = user?.userMetadata ?? <String, dynamic>{};
    final experience = metadata['doorka_experience']?.toString() ?? 'Brak';
    final workMode = metadata['doorka_work_mode']?.toString() ?? 'Brak';
    final goal = metadata['doorka_main_goal']?.toString() ?? 'Brak';
    final isAdmin = email.toLowerCase() == _adminEmail;

    return Stack(
      children: [
        Positioned.fill(
          top: 72,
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
                                  _SettingsRow(
                                    icon: Icons.badge_outlined,
                                    label: 'Imię i nazwisko',
                                    value: name,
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
                              icon: Icons.report_problem_outlined,
                              title: 'Niesprzedane',
                              subtitle: 'Powody i wnioski ze spotkań',
                              onTap: () =>
                                  _pushAccountPage(const NotSoldSettingsPage()),
                            ),
                            _SettingsCategoryTile(
                              icon: Icons.sell_outlined,
                              title: 'Kontakty',
                              subtitle: 'Typy kontaktów',
                              onTap: () =>
                                  _pushAccountPage(const ContactStatusesPage()),
                            ),
                            _SettingsCategoryTile(
                              icon: Icons.support_agent_outlined,
                              title: 'Agent Sprzedaży D2D',
                              subtitle: 'Chat i szybkie wskazówki',
                              onTap: _openSalesAgent,
                            ),
                            _SettingsCategoryTile(
                              icon: Icons.archive_outlined,
                              title: 'Archiwum',
                              subtitle: 'Usunięte kontakty i spotkania',
                              onTap: () =>
                                  _pushAccountPage(const ArchiveSettingsPage()),
                            ),
                            if (isAdmin)
                              _SettingsCategoryTile(
                                icon: Icons.admin_panel_settings_outlined,
                                title: 'Admin',
                                subtitle: 'Dodawanie kont agentów',
                                onTap: () =>
                                    _pushAccountPage(const AdminUsersPage()),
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
                  SizedBox(height: 18),
                  _BusinessCardSmsSettingsTile(),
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

class _BusinessCardSmsSettingsTile extends StatefulWidget {
  const _BusinessCardSmsSettingsTile();

  @override
  State<_BusinessCardSmsSettingsTile> createState() =>
      _BusinessCardSmsSettingsTileState();
}

class _BusinessCardSmsSettingsTileState
    extends State<_BusinessCardSmsSettingsTile> {
  late final TextEditingController _controller;
  bool _isLoaded = false;
  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _defaultBusinessCardSms);
    _load();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final text = await _businessCardSmsText();
    if (!mounted) return;
    setState(() {
      _controller.text = text;
      _isLoaded = true;
    });
  }

  void _scheduleSave(String value) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 450), () async {
      final preferences = await _sharedPreferences();
      await preferences.setString(
        _businessCardSmsPreferenceKey,
        value.trim().isEmpty ? _defaultBusinessCardSms : value.trim(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Wizytówka SMS',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: appTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: appSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: TextField(
            controller: _controller,
            enabled: _isLoaded,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: _defaultBusinessCardSms,
            ),
            onChanged: _scheduleSave,
          ),
        ),
      ],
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
              contact.notInterestedReason.trim().isNotEmpty,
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
          'Niesprzedane',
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
                text:
                    'Tutaj pojawią się spotkania oznaczone jako niesprzedane.',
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
    final data = userId == null
        ? await query
        : await query.eq('agent_id', userId);
    final contacts = _contactsFromSupabaseData(
      data,
    ).where((contact) => contact.archivedAt != null).toList();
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
          'Archiwum',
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
              return const _SettingsInlineEmpty(text: 'Archiwum jest puste.');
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
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ArchiveContactTile extends StatelessWidget {
  const _ArchiveContactTile({
    required this.contact,
    required this.selectionMode,
    required this.selected,
    required this.onToggle,
  });

  final Contact contact;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final archived = contact.archivedAt == null
        ? 'Brak daty'
        : _statArchiveDate(contact.archivedAt!);
    final reason = contact.notInterestedReason.trim().isNotEmpty
        ? contact.notInterestedReason.trim()
        : contact.status;

    return Material(
      color: appSurface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: selectionMode ? onToggle : null,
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
                child: Text(
                  contact.contactName.isEmpty
                      ? 'Bez nazwy'
                      : contact.contactName,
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
              Container(width: 1, height: 14, color: appBorder),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$reason · $archived',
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
        ),
      ),
    );
  }
}

String _statArchiveDate(DateTime date) {
  return '${_shortDate(date)}, ${_weekdayName(date)}';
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
  final selected = await _askPostponedDateFromPreset(context, contact);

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
        'contact_time': contact.contactTime.isEmpty
            ? '18:00:00'
            : contact.contactTime,
        'meeting_time': contact.contactTime.isEmpty
            ? '18:00:00'
            : contact.contactTime,
        'contact_notification': null,
        'note': _mergeContactNote(
          contact.note,
          'Przełożone na ${_shortDate(date)} (${_weekdayName(date)}).',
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
      'contact_time': contact.contactTime.isEmpty
          ? '18:00:00'
          : contact.contactTime,
    },
  );
}

Future<DateTime?> _askPostponedDateFromPreset(
  BuildContext context,
  Contact contact,
) async {
  final selected = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Na kiedy przełożyć?'),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'tomorrow'),
          child: const Text('Jutro'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'next_sales_day'),
          child: const Text('Najbliższy dzień sprzedażowy'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'second_sales_day'),
          child: const Text('Drugi dzień sprzedażowy'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'next_week'),
          child: const Text('W przyszłym tygodniu'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'two_weeks'),
          child: const Text('Za 2 tygodnie'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'next_month'),
          child: const Text('W przyszłym miesiącu'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'next_year'),
          child: const Text('Kolejny rok'),
        ),
      ],
    ),
  );
  if (selected == null || !context.mounted) return null;
  return _postponedDateForPreset(selected, contact);
}

Future<DateTime> _postponedDateForPreset(String preset, Contact contact) async {
  final base = contact.contactDate ?? DateTime.now();
  final day = DateTime(base.year, base.month, base.day);
  return switch (preset) {
    'tomorrow' => day.add(const Duration(days: 1)),
    'next_sales_day' => _nextSalesDayAfter(day, ordinal: 1),
    'second_sales_day' => _nextSalesDayAfter(day, ordinal: 2),
    'next_week' => day.add(const Duration(days: 7)),
    'two_weeks' => day.add(const Duration(days: 14)),
    'next_month' => DateTime(day.year, day.month + 1, day.day),
    'next_year' => DateTime(day.year + 1, day.month, day.day),
    _ => day.add(const Duration(days: 1)),
  };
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
    required this.wantsInsight,
    required this.wantsBusinessCard,
  });

  final String reason;
  final bool wantsInsight;
  final bool wantsBusinessCard;
}

Future<_NotSoldDecision?> _askNotSoldDecision(BuildContext context) {
  String selectedReason = _notSoldReasons.first;
  var wantsInsight = false;
  var wantsBusinessCard = false;

  return showDialog<_NotSoldDecision>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          title: const Text('Dlaczego nie sprzedane?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                decoration: const InputDecoration(labelText: 'Powód'),
                items: [
                  for (final reason in _notSoldReasons)
                    DropdownMenuItem(value: reason, child: Text(reason)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setDialogState(() => selectedReason = value);
                },
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Chcę dopisać wnioski'),
                value: wantsInsight,
                onChanged: (value) {
                  setDialogState(() => wantsInsight = value ?? false);
                },
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Wyślij wizytówkę SMS'),
                value: wantsBusinessCard,
                onChanged: (value) {
                  setDialogState(() => wantsBusinessCard = value ?? false);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Anuluj'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _NotSoldDecision(
                  reason: selectedReason,
                  wantsInsight: wantsInsight,
                  wantsBusinessCard: wantsBusinessCard,
                ),
              ),
              child: const Text('Dalej'),
            ),
          ],
        );
      },
    ),
  );
}

Future<String?> _askNotSoldInsight(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Wnioski na przyszłość'),
      content: TextField(
        controller: controller,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: 'Co następnym razem zrobić lepiej?',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Zapisz'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

Future<void> _finishNotSoldMeetingFromDashboard(
  BuildContext context,
  Contact contact,
) async {
  final decision = await _askNotSoldDecision(context);
  if (decision == null || !context.mounted) return;

  final insight = decision.wantsInsight
      ? await _askNotSoldInsight(context)
      : '';
  if (decision.wantsInsight && insight == null) return;

  final note = _mergeContactNote(
    contact.note,
    _meetingReasonSummaryGlobal(decision.reason, insight ?? ''),
  );

  await _supabase
      .from('contacts')
      .update({
        'status': 'meeting_done',
        'meeting_result': 'missed',
        'not_interested_reason': _meetingReasonSummaryGlobal(
          decision.reason,
          insight ?? '',
        ),
        'contact_notification': null,
        'note': note,
        'archived_at': DateTime.now().toIso8601String(),
      })
      .eq('id', contact.id);

  await _logContactEvent(
    contact: contact,
    eventType: 'meeting_not_sold',
    eventNote: 'Spotkanie niesprzedane: ${decision.reason}.',
    metadata: {
      'reason': decision.reason,
      'insight': insight ?? '',
      'business_card_sms': decision.wantsBusinessCard,
      if (contact.contactDate != null)
        'contact_date': _dateOnly(contact.contactDate!),
      'contact_time': contact.contactTime,
    },
  );

  if (decision.wantsBusinessCard && context.mounted) {
    final message = await _businessCardSmsText();
    if (context.mounted) {
      await _openSmsComposer(context, phone: contact.phone, message: message);
    }
  }
}

String _meetingReasonSummaryGlobal(String reason, String insight) {
  final trimmedInsight = insight.trim();
  if (trimmedInsight.isEmpty) return reason;
  return '$reason | Wnioski: $trimmedInsight';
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
  await _hideContactFromActiveWork(
    contact,
    'Nierozliczone spotkanie usunięte z aktywnej pracy.',
  );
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
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return _SettingsBaseRow(
      icon: icon,
      label: label,
      trailing: Text(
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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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

Future<bool?> showAddContactSheet(
  BuildContext context, {
  String initialStatus = 'scheduled_meeting',
  bool addToMeetingDefault = false,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddContactSheet(
      initialStatus: initialStatus,
      addToMeetingDefault: addToMeetingDefault,
    ),
  );
}

class AddContactSheet extends StatefulWidget {
  const AddContactSheet({
    super.key,
    required this.initialStatus,
    required this.addToMeetingDefault,
  });

  final String initialStatus;
  final bool addToMeetingDefault;

  @override
  State<AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<AddContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();
  late String _status;
  DateTime _contactDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _contactTime = const TimeOfDay(hour: 10, minute: 0);
  String? _contactType;
  int _contactQualityStars = 0;
  late bool _addToMeeting;
  bool _countInStats = true;
  bool _meetingDateTouched = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initialStage = _stageForContactStatus(widget.initialStatus);
    final stageStatuses = _statusesForStage(initialStage);
    _status = initialStage == 'contact'
        ? 'contact'
        : stageStatuses.any((status) => status.value == widget.initialStatus)
        ? widget.initialStatus
        : stageStatuses.first.value;
    _addToMeeting = initialStage == 'meeting' || widget.addToMeetingDefault;
    if (_addToMeeting) {
      unawaited(_setDefaultMeetingDateFromCalendar());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final phone = _phoneController.text.trim();
      final duplicateContact = phone.isEmpty
          ? null
          : await _findDuplicateContactByPhone(user.id, phone);
      final isMeeting = _addToMeeting;

      final payload = <String, dynamic>{
        'agent_id': user.id,
        'contact_name': _nameController.text.trim(),
        'phone': phone,
        'address': _addressController.text.trim(),
        'status': isMeeting ? 'scheduled_meeting' : 'contact',
        'note': _noteController.text.trim(),
        'contact_type': _contactType,
        'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
      };

      if (isMeeting) {
        payload.addAll({
          'contact_date': _dateOnly(_contactDate),
          'contact_time': _timeOnly(_contactTime),
          'meeting_time': _timeOnly(_contactTime),
        });
      }

      if (duplicateContact != null) {
        if (!mounted) return;
        final action = await _showContactPhoneConflictDialog(duplicateContact);
        if (action == null || action == 'keep_existing') return;
        if (action == 'replace_existing') {
          final savedContact = await _updateContactPayload(
            duplicateContact.id,
            payload,
          );
          await _logContactEvent(
            contact: savedContact,
            eventType: 'contact_updated',
            eventNote:
                'Zamieniono dane po wykryciu tego samego numeru telefonu.',
            metadata: {'phone': savedContact.phone},
          );
          _statsRefreshNotifier.value++;

          if (!mounted) return;
          Navigator.of(context).pop(true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Istniejący kontakt został zaktualizowany.'),
            ),
          );
          return;
        }
      }

      final savedContact = await _insertContactPayload(payload);
      await _logContactEvent(
        contact: savedContact,
        eventType: isMeeting ? 'meeting_scheduled' : 'contact_created',
        eventNote: isMeeting ? 'Umówiono spotkanie.' : 'Utworzono kontakt.',
        metadata: {
          'status': savedContact.status,
          'contact_date': savedContact.contactDate?.toIso8601String(),
          'contact_time': savedContact.contactTime,
          'count_in_stats': _countInStats,
        },
      );
      _statsRefreshNotifier.value++;

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kontakt został dodany.')));
    } on PostgrestException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Nie udało się dodać kontaktu.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<Contact> _insertContactPayload(Map<String, dynamic> payload) async {
    final data = await _supabase
        .from('contacts')
        .insert(payload)
        .select()
        .single();
    return Contact.fromMap(Map<String, dynamic>.from(data));
  }

  Future<Contact> _updateContactPayload(
    String contactId,
    Map<String, dynamic> payload,
  ) async {
    final data = await _supabase
        .from('contacts')
        .update(payload)
        .eq('id', contactId)
        .select()
        .single();
    return Contact.fromMap(Map<String, dynamic>.from(data));
  }

  Future<Contact?> _findDuplicateContactByPhone(
    String agentId,
    String phone,
  ) async {
    final normalizedPhone = _normalizePhone(phone);
    if (normalizedPhone.isEmpty) return null;

    final data = await _supabase
        .from('contacts')
        .select()
        .eq('agent_id', agentId)
        .isFilter('moved_to_client_at', null);

    for (final item in data as List) {
      final candidate = Contact.fromMap(Map<String, dynamic>.from(item));
      if (_normalizePhone(candidate.phone) == normalizedPhone) {
        return candidate;
      }
    }
    return null;
  }

  Future<String?> _showContactPhoneConflictDialog(Contact duplicateContact) {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ten numer już istnieje'),
        content: Text(
          'Numer telefonu jest już przypisany do: ${duplicateContact.contactName.isEmpty ? 'innego kontaktu' : duplicateContact.contactName}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep_duplicate'),
            child: const Text('Zostaw duplikat'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep_existing'),
            child: const Text('Zostaw istniejący'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('replace_existing'),
            child: const Text('Zamień dane'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickContactDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _contactDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _contactDate = picked;
      _meetingDateTouched = true;
    });
  }

  Future<void> _setDefaultMeetingDateFromCalendar() async {
    if (_meetingDateTouched) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final nextSalesDay = await _nextSalesDayAfter(today, ordinal: 1);
    if (!mounted || !_addToMeeting || _meetingDateTouched) return;
    setState(() => _contactDate = nextSalesDay);
  }

  void _setAddToMeeting(bool value) {
    setState(() => _addToMeeting = value);
    if (value) {
      unawaited(_setDefaultMeetingDateFromCalendar());
    }
  }

  Future<void> _pickContactTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _contactTime,
    );
    if (picked == null) return;
    setState(() => _contactTime = picked);
  }

  Future<void> _pickContactType() async {
    final selected = await _showContactTypesPicker(
      context,
      selectedValue: _contactType,
      onOpenSettings: () =>
          _pushSettingsSubpage(context, const ContactStatusesPage()),
    );
    if (!mounted) return;
    setState(() => _contactType = selected);
  }

  Future<void> _pickContactQuality() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Jakość kontaktu',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'TOP kontakt',
                  stars: 3,
                  selected: _contactQualityStars == 3,
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'Mocny kontakt',
                  stars: 2,
                  selected: _contactQualityStars == 2,
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'Średni kontakt',
                  stars: 1,
                  selected: _contactQualityStars == 1,
                ),
                const SizedBox(height: 8),
                _ContactQualityOptionTile(
                  label: 'Bez jakości',
                  stars: 0,
                  selected: _contactQualityStars == 0,
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _contactQualityStars = selected);
  }

  String get _formTitle {
    return 'Dodaj kontakt';
  }

  String get _contactTypeLabel {
    final selectedType = _contactType;
    if (selectedType == null || selectedType.isEmpty) return 'Typ';
    for (final type in _statusesForStage('contact_type')) {
      if (type.value == selectedType) return type.label;
    }
    return 'Typ';
  }

  String get _contactQualityLabel {
    return switch (_contactQualityStars) {
      3 => 'TOP',
      2 => 'Mocny',
      1 => 'Średni',
      _ => 'Jakość',
    };
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isMeetingForm = _addToMeeting;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _formTitle,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(hintText: 'Dane kontaktu'),
                validator: (value) {
                  if (_status == 'scheduled_meeting' &&
                      (value ?? '').trim().isEmpty) {
                    return 'Wpisz dane kontaktu.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'Nr telefonu'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(hintText: 'Adres'),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _addToMeeting,
                onChanged: (value) => _setAddToMeeting(value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -4),
                title: const Text(
                  'Dodaj do umówionych spotkań',
                  style: TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              CheckboxListTile(
                value: _countInStats,
                onChanged: (value) =>
                    setState(() => _countInStats = value ?? true),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -4),
                title: const Text(
                  'Dolicz do statystyk',
                  style: TextStyle(
                    color: appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _AddContactMetaButton(
                      label: _contactTypeLabel,
                      icon: Icons.sell_outlined,
                      onTap: _pickContactType,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AddContactMetaButton(
                      label: _contactQualityLabel,
                      icon: Icons.star_rounded,
                      onTap: _pickContactQuality,
                    ),
                  ),
                ],
              ),
              if (isMeetingForm) ...[
                const SizedBox(height: 12),
                _MeetingFields(
                  date: _contactDate,
                  time: _contactTime,
                  onPickDate: _pickContactDate,
                  onPickTime: _pickContactTime,
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(hintText: 'Uwagi / notatki'),
                validator: (value) {
                  final phone = _phoneController.text.trim();
                  final address = _addressController.text.trim();
                  final note = (value ?? '').trim();
                  final name = _nameController.text.trim();
                  if (_addToMeeting && address.isEmpty) {
                    return 'Umówione spotkanie musi mieć adres.';
                  }
                  if (!_addToMeeting &&
                      name.isEmpty &&
                      phone.isEmpty &&
                      address.isEmpty &&
                      note.isEmpty) {
                    return 'Dodaj dane kontaktu, telefon, adres albo notatkę.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(
                  _isSaving
                      ? (_addToMeeting ? 'Umawiam...' : 'Zapisuję...')
                      : (_addToMeeting
                            ? 'Dodaj i umów spotkanie'
                            : 'Dodaj kontakt'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddContactMetaButton extends StatelessWidget {
  const _AddContactMetaButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: appTextSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactQualityOptionTile extends StatelessWidget {
  const _ContactQualityOptionTile({
    required this.label,
    required this.stars,
    required this.selected,
  });

  final String label;
  final int stars;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? appTextPrimary : appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).pop(stars),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? appTextPrimary : appBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : appTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _ContactQualityStars(
                value: stars,
                size: 18,
                showEmptyStars: stars == 0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeetingFields extends StatelessWidget {
  const _MeetingFields({
    required this.date,
    required this.time,
    required this.onPickDate,
    required this.onPickTime,
  });

  final DateTime date;
  final TimeOfDay time;
  final VoidCallback? onPickDate;
  final VoidCallback? onPickTime;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('${_shortDate(date)} (${_weekdayName(date)})'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickTime,
                icon: const Icon(Icons.schedule),
                label: Text(_timeOnly(time)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
