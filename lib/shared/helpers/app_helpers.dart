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

  final raw = preferences.getString(_calendarLayoutPreferenceKeyFor(month));
  if (raw == null || raw.isEmpty) return false;

  try {
    final decoded = Map<String, dynamic>.from(jsonDecode(raw));
    final hasWorkingDay = decoded.values.any((value) {
      final kind = _calendarDayKindFromStoredValue(value?.toString());
      return kind == _CalendarDayKind.lead ||
          kind == _CalendarDayKind.sales ||
          kind == _CalendarDayKind.mixed;
    });
    if (!hasWorkingDay) return false;
    if (!configured) {
      await preferences.setBool(
        _calendarConfiguredPreferenceKeyFor(month),
        true,
      );
    }
    return true;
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

void _ignoreManualRefreshError(Object error) {}
