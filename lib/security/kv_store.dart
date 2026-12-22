import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small secret store. On the phone it is backed by the Android Keystore (flutter_secure_storage).
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> clear();
}

class KvKeys {
  static const email = 'account_email';
  static const uid = 'account_uid';
  static const refreshToken = 'account_refresh_token';
  static const dbKey = 'db_key_hex';
  static const backupKey = 'backup_key_hex';
  static const backupKeySynced = 'backup_key_synced';
  static const pinHash = 'pin_hash';
  static const pinLength = 'pin_length';
  static const failedPins = 'pin_failed_count';
  static const lockedUntil = 'pin_locked_until_ms';
  static const lockSeconds = 'auto_lock_seconds';
  static const lang = 'pref_lang';
}

class SecureKv implements KeyValueStore {
  final FlutterSecureStorage _s = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _s.read(key: key);

  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _s.delete(key: key);

  @override
  Future<void> clear() => _s.deleteAll();
}

/// For tests.
class MemoryKv implements KeyValueStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<void> clear() async => data.clear();
}
