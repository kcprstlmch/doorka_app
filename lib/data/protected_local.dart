import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:synchronized/synchronized.dart';

/// Device key in Keychain/Keystore. Bind encrypted values to their individual slots.
class ProtectedLocal {
  static const _vault = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    aOptions: AndroidOptions(resetOnError: false),
  );
  static const _keyName = 'doorka.device.v1';
  static const _prefix = 'doorka.protected.v1.';
  static final _cipher = AesGcm.with256bits();
  static final _guard = Lock();
  static final _keyGuard = Lock();

  static Future<SecretKey> _key({required bool create}) =>
      _keyGuard.synchronized(() async {
        var stored = await _vault.read(key: _keyName);
        if (stored == null) {
          final prefs = await SharedPreferences.getInstance();
          if (!create || prefs.getKeys().any((k) => k.startsWith(_prefix))) {
            throw StateError('Brak klucza urządzenia.');
          }
          final generated = await _cipher.newSecretKey();
          stored = base64Encode(await generated.extractBytes());
          await _vault.write(key: _keyName, value: stored);
          if (await _vault.read(key: _keyName) != stored) {
            throw StateError('Nie zapisano klucza urządzenia.');
          }
        }
        return SecretKey(base64Decode(stored));
      });

  static Future<Uint8List> seal(String slot, List<int> bytes) async {
    final box = await _cipher.encrypt(
      bytes,
      secretKey: await _key(create: true),
      aad: utf8.encode(slot),
    );
    return box.concatenation();
  }

  static Future<Uint8List> open(String slot, List<int> bytes) async {
    final box = SecretBox.fromConcatenation(
      bytes,
      nonceLength: _cipher.nonceLength,
      macLength: _cipher.macAlgorithm.macLength,
    );
    final plain = await _cipher.decrypt(
      box,
      secretKey: await _key(create: false),
      aad: utf8.encode(slot),
    );
    return Uint8List.fromList(plain);
  }

  static Future<void> _write(
    SharedPreferences prefs,
    String key,
    String raw,
  ) async {
    final slot = '$_prefix$key';
    final encoded = base64Encode(await seal(slot, utf8.encode(raw)));
    if (!await prefs.setString(slot, encoded)) {
      await prefs.reload();
      throw StateError('Nie zapisano danych offline.');
    }
    if (prefs.containsKey(key)) {
      await prefs.reload();
      final readBack = prefs.getString(slot);
      if (readBack != encoded ||
          utf8.decode(await open(slot, base64Decode(readBack!))) != raw) {
        throw StateError('Nie potwierdzono zapisu offline.');
      }
      if (!await prefs.remove(key)) throw StateError('Błąd migracji.');
    }
  }

  static Future<String?> _read(SharedPreferences prefs, String key) async {
    final slot = '$_prefix$key';
    final encrypted = prefs.getString(slot);
    if (encrypted != null) {
      final raw = utf8.decode(await open(slot, base64Decode(encrypted)));
      if (prefs.containsKey(key) && !await prefs.remove(key)) {
        throw StateError('Błąd migracji.');
      }
      return raw;
    }
    final old = prefs.get(key);
    if (old == null) return null;
    final raw = old is String ? old : jsonEncode(old);
    await _write(prefs, key, raw);
    return raw;
  }

  static Future<String?> read(String key) => _guard.synchronized(
    () async => _read(await SharedPreferences.getInstance(), key),
  );

  static Future<void> write(String key, String value) => _guard.synchronized(
    () async => _write(await SharedPreferences.getInstance(), key, value),
  );

  static Future<void> remove(String key) => _guard.synchronized(() async {
    final prefs = await SharedPreferences.getInstance();
    for (final name in [key, '$_prefix$key']) {
      if (prefs.containsKey(name) && !await prefs.remove(name)) {
        throw StateError('Błąd usuwania danych lokalnych.');
      }
    }
  });

  static List<String> _decode(String? raw) =>
      raw == null ? [] : List<String>.from(jsonDecode(raw) as List);

  static Future<List<String>> list(String key) async =>
      _decode(await read(key));

  static Future<void> edit(String key, void Function(List<String>) change) =>
      _guard.synchronized(() async {
        final prefs = await SharedPreferences.getInstance();
        final items = _decode(await _read(prefs, key));
        change(items);
        await _write(prefs, key, jsonEncode(items));
      });
}

class ProtectedSession extends LocalStorage {
  ProtectedSession(String url)
    : key = 'sb-${Uri.parse(url).host.split(".").first}-auth-token';
  final String key;
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;
  @override
  Future<String?> accessToken() => ProtectedLocal.read(key);
  @override
  Future<void> removePersistedSession() => ProtectedLocal.remove(key);
  @override
  Future<void> persistSession(String persistSessionString) =>
      ProtectedLocal.write(key, persistSessionString);
}
