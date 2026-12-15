part of '../main.dart';

typedef _AppearancePreferences = ({
  double textScale,
  bool reduceMotion,
  ThemeMode themeMode,
});
final _appearancePreferences = ValueNotifier<_AppearancePreferences>((
  textScale: 1,
  reduceMotion: false,
  themeMode: ThemeMode.light,
));

String _appearancePreferenceKey() =>
    'doorka.appearance.${_supabase.auth.currentUser?.id ?? 'local'}';

Future<void> _loadAppearancePreferences() async {
  final key = _appearancePreferenceKey();
  final preferences = await _sharedPreferences();
  if (key != _appearancePreferenceKey()) return;
  final scale = preferences.getDouble('$key.text_scale') ?? 1;
  _appearancePreferences.value = (
    textScale: [1.0, 1.1, 1.2].contains(scale) ? scale : 1,
    reduceMotion: preferences.getBool('$key.reduce_motion') ?? false,
    themeMode:
        ThemeMode.values
            .where(
              (mode) => mode.name == preferences.getString('$key.theme_mode'),
            )
            .firstOrNull ??
        ThemeMode.light,
  );
}

Future<void> _saveAppearancePreferences(_AppearancePreferences value) async {
  final key = _appearancePreferenceKey();
  final preferences = await _sharedPreferences();
  final scaleSaved = await preferences.setDouble(
    '$key.text_scale',
    value.textScale,
  );
  final motionSaved = await preferences.setBool(
    '$key.reduce_motion',
    value.reduceMotion,
  );
  final themeSaved = await preferences.setString(
    '$key.theme_mode',
    value.themeMode.name,
  );
  if (!scaleSaved || !motionSaved || !themeSaved) {
    throw StateError('Nie udało się zapisać ustawień.');
  }
  if (key == _appearancePreferenceKey()) _appearancePreferences.value = value;
}

const _dashboardSectionNames = <String, String>{
  'field': 'Praca w terenie',
  'voice_notes': 'Głosówki',
  'text_notes': 'Notatki',
  'search': 'Wyszukaj',
  'route_plan': 'Zaplanuj trasę',
  'stats': 'Statystyki',
};
const _requiredDashboardSections = {'voice_notes'};
final _dashboardLayoutRefreshNotifier = ValueNotifier<int>(0);

class _DashboardLayout {
  _DashboardLayout({
    List<String>? order,
    Set<String>? hidden,
    Set<String>? collapsed,
  }) : order = order ?? _dashboardSectionNames.keys.toList(),
       hidden = hidden ?? <String>{},
       collapsed = collapsed ?? <String>{};

  final List<String> order;
  final Set<String> hidden;
  final Set<String> collapsed;
}

String _dashboardLayoutKey() =>
    'doorka.dashboard_layout.${_supabase.auth.currentUser?.id ?? 'local'}';

Future<_DashboardLayout> _loadDashboardLayout(String key) async {
  final preferences = await _sharedPreferences();
  try {
    final raw = preferences.getString(key);
    if (raw == null) return _DashboardLayout();
    final data = Map<String, dynamic>.from(jsonDecode(raw));
    final order = (data['order'] as List)
        .cast<String>()
        .where(_dashboardSectionNames.containsKey)
        .toSet()
        .toList();
    if (!order.contains('search')) order.insert(0, 'search');
    if (!order.contains('voice_notes')) order.insert(0, 'voice_notes');
    if (!order.contains('route_plan')) {
      order.insert(order.indexOf('search') + 1, 'route_plan');
    }
    order.addAll(
      _dashboardSectionNames.keys.where((id) => !order.contains(id)),
    );
    order.remove('realizations');
    order.remove('field');
    order.insert(0, 'field');
    final hidden = (data['hidden'] as List)
        .cast<String>()
        .where(_dashboardSectionNames.containsKey)
        .toSet();
    hidden.removeAll(_requiredDashboardSections);
    final collapsed = ((data['collapsed'] as List?) ?? const [])
        .cast<String>()
        .where(_dashboardSectionNames.containsKey)
        .toSet();
    return _DashboardLayout(order: order, hidden: hidden, collapsed: collapsed);
  } catch (_) {
    return _DashboardLayout();
  }
}

Future<void> _saveDashboardLayout(String key, _DashboardLayout layout) async {
  final preferences = await _sharedPreferences();
  final saved = await preferences.setString(
    key,
    jsonEncode({
      'order': layout.order,
      'hidden': layout.hidden.difference(_requiredDashboardSections).toList(),
      'collapsed': layout.collapsed.toList(),
    }),
  );
  if (!saved) throw StateError('Nie udało się zapisać ustawień.');
  _dashboardLayoutRefreshNotifier.value++;
}

final List<Map<String, dynamic>> _localLeadSessions = [];
final ValueNotifier<String?> _avatarPathNotifier = ValueNotifier<String?>(null);
final ValueNotifier<int> _weeklyScheduledGoalNotifier = ValueNotifier<int>(18);
final ValueNotifier<int> _weeklyCompletedGoalNotifier = ValueNotifier<int>(8);
final ValueNotifier<int> _weeklySignedGoalNotifier = ValueNotifier<int>(1);
final ValueNotifier<int> _authRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<int> _displayNameRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<String?> _displayNameOverrideNotifier =
    ValueNotifier<String?>(null);
final ValueNotifier<int> _contactWorkModeRefreshNotifier = ValueNotifier<int>(
  0,
);
final ValueNotifier<int> _unprocessedMeetingsNotifier = ValueNotifier<int>(0);
final ValueNotifier<int> _statsRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<int> _contactsRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<({String id, int revision})?> _contactDeletedNotifier =
    ValueNotifier(null);
var _contactDeletedRevision = 0;
void _notifyContactDeleted(String id) {
  _contactDeletedRevision++;
  _contactDeletedNotifier.value = (id: id, revision: _contactDeletedRevision);
}

final ValueNotifier<String?> _businessCardPathNotifier = ValueNotifier<String?>(
  null,
);
final ValueNotifier<int> _calendarLayoutRefreshNotifier = ValueNotifier<int>(0);
final ValueNotifier<DateTime?> _meetingsRequestedDayNotifier =
    ValueNotifier<DateTime?>(null);
final ValueNotifier<List<ContactStatus>> _customContactStatusesNotifier =
    ValueNotifier<List<ContactStatus>>([]);
const _avatarPathPreferenceKey = 'doorka.avatar_path';
const _displayNamePreferenceKey = 'doorka.display_name';
const _contactWorkModePreferenceKey = 'doorka.contact_work_mode';
const _weeklyScheduledGoalPreferenceKey = 'doorka.weekly_scheduled_goal';
const _weeklyCompletedGoalPreferenceKey = 'doorka.weekly_completed_goal';
const _weeklySignedGoalPreferenceKey = 'doorka.weekly_signed_goal';
const _customContactStatusesPreferenceKey = 'doorka.custom_contact_statuses';
const _calendarLayoutPreferencePrefix = 'doorka.calendar_layout';
const _calendarConfiguredPreferencePrefix = 'doorka.calendar_configured.v2';
const _contactSortModePreferenceKey = 'doorka.contact_sort_mode';
const _contactOrderPreferenceKey = 'doorka.contact_order';
const _waitingContactOrderPreferenceKey = 'doorka.waiting_contact_order';
const _meetingOrderPreferenceKey = 'doorka.meeting_order';
const _businessCardPathPreferenceKey = 'doorka.business_card_path';
const _businessCardFileNamePreferenceKey = 'doorka.business_card_file_name';
const _businessCardStorageBucket = 'business-cards';
const _rememberLoginPreferenceKey = 'doorka.remember_login';
const _rememberedEmailPreferenceKey = 'doorka.remembered_email';
const _rememberedPasswordPreferenceKey = 'doorka.remembered_password';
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
