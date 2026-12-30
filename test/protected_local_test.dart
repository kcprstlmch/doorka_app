import 'package:doorka/data/protected_local.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  test(
    'legacy values migrate once and encrypted data is bound to the slot',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('a', ['prywatny tekst']);
      expect(await ProtectedLocal.list('a'), ['prywatny tekst']);
      expect(prefs.containsKey('a'), isFalse);
      final sealed = prefs.getString('doorka.protected.v1.a')!;
      expect(sealed, isNot(contains('prywatny tekst')));
      await prefs.setString('doorka.protected.v1.b', sealed);
      await expectLater(ProtectedLocal.read('b'), throwsA(anything));
      expect(await ProtectedLocal.list('a'), ['prywatny tekst']);
    },
  );
  test('a missing key does not reset or overwrite queued changes', () async {
    await ProtectedLocal.write('offline', '[]');
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(ProtectedLocal.read('offline'), throwsStateError);
    await expectLater(
      ProtectedLocal.write('offline', '["new"]'),
      throwsStateError,
    );
  });
  test('concurrent changes are not dropped', () async {
    await Future.wait(
      List.generate(
        5,
        (i) => ProtectedLocal.edit('q', (items) => items.add('$i')),
      ),
    );
    expect(await ProtectedLocal.list('q'), hasLength(5));
  });
  test(
    'existing session migrates, persists and is removed on sign-out',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = ProtectedSession('https://example.supabase.co');
      await prefs.setString('sb-example-auth-token', 'prior');
      expect(await storage.accessToken(), 'prior');
      expect(prefs.containsKey('sb-example-auth-token'), isFalse);
      await storage.persistSession('new-session');
      expect(await storage.accessToken(), 'new-session');
      await storage.removePersistedSession();
      expect(await storage.hasAccessToken(), isFalse);
    },
  );
}
