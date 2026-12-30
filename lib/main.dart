import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:doorka/doorka_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_ios/google_sign_in_ios.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart' as apple;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:flutter/services.dart';
import 'package:excel/excel.dart' as excel;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_design.dart';
import 'data/protected_local.dart';
import 'data/route_planning.dart';
import 'app_models.dart';
import 'features/auth/two_factor.dart';
import 'features/auth/google_ios_auth.dart';
import 'features/auth/apple_auth.dart';
import 'features/contacts/contact_inline_field.dart';
import 'features/contacts/contact_history_list.dart';
import 'features/settings/calculator_math.dart';
import 'features/dashboard/voice_notes.dart';
import 'features/dashboard/text_notes.dart';

part 'data/local_app_data.dart';
part 'shared/helpers/app_helpers.dart';
part 'features/auth/auth.dart';
part 'shared/widgets/navigation_widgets.dart';
part 'data/contact_data.dart';
part 'data/contact_icons.dart';
part 'features/dashboard/dashboard.dart';
part 'features/field/field.dart';
part 'features/field/planner.dart';
part 'features/contacts/contacts_page.dart';
part 'features/search/search_page.dart';
part 'features/meetings/meetings.dart';
part 'features/contacts/contact_widgets.dart';
part 'features/statistics/statistics.dart';
part 'features/settings/settings.dart';
part 'features/settings/app_preferences.dart';
part 'features/contacts/add_contact_sheet.dart';

const _supabaseUrl = 'https://xcroireqjttpofihfnql.supabase.co';
const _supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inhjcm9pcmVxanR0cG9maWhmbnFsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODAxNjAzODQsImV4cCI6MjA5NTczNjM4NH0.oqZ8J2BiT8A2tw3rvGfXOlF5ZaHY_EQk7S0dF5cridw';
const _adminEmail = 'kcprstlmch@gmail.com';
const _mobileRedirectUrl = 'io.doorka.app://login-callback';

Future<void> main() async {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/tabler/LICENSE.txt');
    yield LicenseEntryWithLineBreaks(const ['Tabler Icons'], text);
  });
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabaseAnonKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: ProtectedSession(_supabaseUrl),
    ),
  );
  await _loadAppearancePreferences();
  final session = _supabase.auth.currentSession;
  if (session != null && !requiresTotp(session)) {
    unawaited(_syncPendingOfflineContacts());
  }

  runApp(const DoorkaApp());
}

SupabaseClient get _supabase => Supabase.instance.client;

Future<SharedPreferences> _sharedPreferences() =>
    SharedPreferences.getInstance();
