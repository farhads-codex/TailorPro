import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/db/app_database.dart';
import 'cloud_keys.dart';
import 'crypto_utils.dart';
import 'firebase_auth_client.dart';
import 'kv_store.dart';
import 'lockout.dart';
import 'pin_hasher.dart';

enum SecPhase { loading, needAccount, needPin, locked, unlocked }

enum UnlockResult { ok, wrong, lockedOut, dbError }

/// Owns everything about "who may open the app":
/// account (Firebase email + password), PIN (PBKDF2 hash, persisted lockout), the Keystore-held database key,
/// the encrypted database and auto-lock. Screens only call these methods.
class SecurityController extends ChangeNotifier {
  final KeyValueStore kv;
  final FirebaseAuthClient auth;
  final CloudKeyStore cloud;
  final DbGateway db;
  final PinHasher hasher;
  final DateTime Function() now;

  SecurityController({
    required this.kv,
    required this.auth,
    required this.cloud,
    required this.db,
    this.hasher = const PinHasher(),
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  SecPhase phase = SecPhase.loading;
  String email = '';
  int pinLength = 4;
  int failedPins = 0;
  DateTime? lockedUntil;
  int lockSeconds = 60; // 0 = never
  bool busy = false;
  bool cloudKeySynced = false;
  bool? emailVerified; // null = unknown (offline or not checked yet)

  /// true while the owner is choosing a new PIN after "forgot PIN" (old hash stays until the new one is saved)
  bool pinResetMode = false;

  DateTime? _backgroundedAt;

  bool get isLockedOut {
    final u = lockedUntil;
    return u != null && now().isBefore(u);
  }

  int get lockedSecondsLeft {
    final u = lockedUntil;
    if (u == null) return 0;
    final s = u.difference(now()).inSeconds + 1;
    return s < 0 ? 0 : s;
  }

  // ------------------------------------------------------------------ start

  Future<void> init() async {
    email = await kv.read(KvKeys.email) ?? '';
    final dbKey = await kv.read(KvKeys.dbKey);
    final pinHash = await kv.read(KvKeys.pinHash);
    pinLength = int.tryParse(await kv.read(KvKeys.pinLength) ?? '') ?? 4;
    failedPins = int.tryParse(await kv.read(KvKeys.failedPins) ?? '') ?? 0;
    final lu = int.tryParse(await kv.read(KvKeys.lockedUntil) ?? '');
    lockedUntil = lu == null ? null : DateTime.fromMillisecondsSinceEpoch(lu);
    lockSeconds = int.tryParse(await kv.read(KvKeys.lockSeconds) ?? '') ?? 60;
    cloudKeySynced = (await kv.read(KvKeys.backupKeySynced)) == '1';

    if (email.isEmpty || dbKey == null) {
      phase = SecPhase.needAccount;
    } else if (pinHash == null) {
      phase = SecPhase.needPin;
    } else {
      phase = SecPhase.locked;
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- account

  /// First sign-up (internet needed). Creates the Firebase account, the database key, the encrypted
  /// database and the backup key, then asks for a PIN.
  Future<void> createAccount(String email, String password) async {
    await _guard(() async {
      final s = await auth.signUp(email.trim(), password);
      await _provision(s, sendVerification: true);
    });
  }

  /// Existing account on this phone (internet needed). Restoring the cloud backup arrives on Day 14;
  /// until then this starts an empty encrypted database.
  Future<void> signInExisting(String email, String password) async {
    await _guard(() async {
      final s = await auth.signIn(email.trim(), password);
      await _provision(s, sendVerification: false);
    });
  }

  Future<void> sendPasswordReset(String email) => _guard(() => auth.sendPasswordReset(email.trim()));

  Future<void> _provision(AuthSession s, {required bool sendVerification}) async {
    final dbKey = toHex(randomBytes(32));
    try {
      await db.createNew(dbKey);
    } catch (_) {
      throw const AuthException('DB_ERROR');
    }
    await kv.write(KvKeys.dbKey, dbKey);
    await kv.write(KvKeys.uid, s.uid);
    await kv.write(KvKeys.refreshToken, s.refreshToken);
    await kv.write(KvKeys.email, s.email);
    email = s.email;

    await _ensureBackupKey(s);

    if (sendVerification) {
      try {
        await auth.sendVerificationEmail(s.idToken);
      } on AuthException {
        // best effort: it can be re-sent later from Settings
      }
    }
    phase = SecPhase.needPin;
    notifyListeners();
  }

  /// Backup key: 256-bit random, kept in the owner's own Firestore document and cached here.
  /// If the owner already has one (second phone), that key is used and never overwritten.
  Future<void> _ensureBackupKey(AuthSession s) async {
    String key = await kv.read(KvKeys.backupKey) ?? toHex(randomBytes(32));
    bool synced = false;
    try {
      final created = await cloud.saveBackupKeyIfAbsent(uid: s.uid, idToken: s.idToken, backupKeyHex: key);
      if (!created) {
        final existing = await cloud.fetchBackupKey(uid: s.uid, idToken: s.idToken);
        if (existing != null) key = existing;
      }
      synced = true;
    } on CloudException {
      synced = false; // rules or network not ready; retried later
    }
    await kv.write(KvKeys.backupKey, key);
    await kv.write(KvKeys.backupKeySynced, synced ? '1' : '0');
    cloudKeySynced = synced;
  }

  /// Retries saving the backup key to the cloud (no error if offline).
  Future<void> syncBackupKey() async {
    if (cloudKeySynced) return;
    try {
      final s = await _freshSession();
      if (s == null) return;
      await _ensureBackupKey(s);
      notifyListeners();
    } on AuthException {
      // offline
    }
  }

  Future<AuthSession?> _freshSession() async {
    final rt = await kv.read(KvKeys.refreshToken);
    if (rt == null || email.isEmpty) return null;
    final s = await auth.refresh(rt, email);
    if (s.refreshToken.isNotEmpty) await kv.write(KvKeys.refreshToken, s.refreshToken);
    return AuthSession(uid: s.uid, email: email, idToken: s.idToken, refreshToken: s.refreshToken);
  }

  Future<void> checkEmailVerified() async {
    try {
      final s = await _freshSession();
      if (s == null) return;
      emailVerified = await auth.isEmailVerified(s.idToken);
    } on AuthException {
      emailVerified = null;
    }
    notifyListeners();
  }

  Future<void> resendVerificationEmail() => _guard(() async {
        final s = await _freshSession();
        if (s == null) throw const AuthException('network');
        await auth.sendVerificationEmail(s.idToken);
      });

  // -------------------------------------------------------------------- PIN

  static bool validPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

  /// Saves a new PIN (first setup, change or reset) and opens the app.
  Future<void> setPin(String pin) async {
    if (!validPin(pin)) throw const AuthException('BAD_PIN');
    await _guard(() async {
      final hash = await hasher.create(pin);
      await kv.write(KvKeys.pinHash, hash);
      await kv.write(KvKeys.pinLength, pin.length.toString());
      pinLength = pin.length;
      await _clearFailures();
      pinResetMode = false;
      if (!db.isOpen) {
        final key = await kv.read(KvKeys.dbKey);
        if (key == null) throw const AuthException('DB_ERROR');
        try {
          await db.open(key);
        } catch (_) {
          throw const AuthException('DB_ERROR');
        }
      }
      phase = SecPhase.unlocked;
      notifyListeners();
    });
  }

  Future<UnlockResult> unlock(String pin) async {
    if (busy) return UnlockResult.wrong;
    if (isLockedOut) return UnlockResult.lockedOut;
    busy = true;
    notifyListeners();
    try {
      final stored = await kv.read(KvKeys.pinHash);
      final ok = stored != null && await hasher.verify(pin, stored);
      if (!ok) {
        failedPins += 1;
        await kv.write(KvKeys.failedPins, failedPins.toString());
        final secs = lockSecondsForFailures(failedPins);
        if (secs > 0) {
          lockedUntil = now().add(Duration(seconds: secs));
          await kv.write(KvKeys.lockedUntil, lockedUntil!.millisecondsSinceEpoch.toString());
        }
        return isLockedOut ? UnlockResult.lockedOut : UnlockResult.wrong;
      }
      await _clearFailures();
      final key = await kv.read(KvKeys.dbKey);
      try {
        if (key == null) throw StateError('no key');
        await db.open(key);
      } catch (_) {
        return UnlockResult.dbError;
      }
      phase = SecPhase.unlocked;
      unawaited(syncBackupKey());
      return UnlockResult.ok;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _clearFailures() async {
    failedPins = 0;
    lockedUntil = null;
    await kv.delete(KvKeys.failedPins);
    await kv.delete(KvKeys.lockedUntil);
  }

  /// Change PIN while unlocked. Returns false when the old PIN is wrong.
  Future<bool> changePin(String oldPin, String newPin) async {
    final stored = await kv.read(KvKeys.pinHash);
    if (stored == null || !await hasher.verify(oldPin, stored)) return false;
    await setPin(newPin);
    return true;
  }

  /// "Forgot PIN": needs internet. The account password is checked with Firebase; data is untouched.
  Future<void> startPinResetWithPassword(String password) async {
    await _guard(() async {
      await auth.signIn(email, password);
      pinResetMode = true;
      phase = SecPhase.needPin;
      notifyListeners();
    });
  }

  void cancelPinReset() {
    pinResetMode = false;
    phase = SecPhase.locked;
    notifyListeners();
  }

  // ------------------------------------------------------------ lock / misc

  Future<void> lock() async {
    if (phase != SecPhase.unlocked) return;
    phase = SecPhase.locked;
    notifyListeners();
    try {
      await db.close();
    } catch (_) {
      // closing is best effort
    }
  }

  void onBackgrounded() {
    _backgroundedAt = now();
  }

  Future<void> onResumed() async {
    final t = _backgroundedAt;
    _backgroundedAt = null;
    if (t == null || phase != SecPhase.unlocked || lockSeconds <= 0) return;
    if (now().difference(t).inSeconds >= lockSeconds) {
      await lock();
    }
  }

  Future<void> setLockSeconds(int v) async {
    lockSeconds = v;
    await kv.write(KvKeys.lockSeconds, v.toString());
    notifyListeners();
  }

  /// Deletes this phone's keys and database. Data can only come back from a cloud backup.
  Future<void> signOutAndErase() async {
    await db.close();
    await db.deleteFile();
    await kv.clear();
    email = '';
    failedPins = 0;
    lockedUntil = null;
    emailVerified = null;
    cloudKeySynced = false;
    pinResetMode = false;
    phase = SecPhase.needAccount;
    notifyListeners();
  }

  Future<DbHealth> databaseHealth() => db.health();

  Future<T> _guard<T>(Future<T> Function() f) async {
    busy = true;
    notifyListeners();
    try {
      return await f();
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
