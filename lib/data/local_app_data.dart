part of '../main.dart';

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
