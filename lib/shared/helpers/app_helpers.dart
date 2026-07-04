part of '../../main.dart';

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
