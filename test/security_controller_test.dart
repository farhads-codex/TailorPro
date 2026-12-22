import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tailorpro/data/db/app_database.dart';
import 'package:tailorpro/security/cloud_keys.dart';
import 'package:tailorpro/security/firebase_auth_client.dart';
import 'package:tailorpro/security/kv_store.dart';
import 'package:tailorpro/security/pin_hasher.dart';
import 'package:tailorpro/security/security_controller.dart';

class FakeDb implements DbGateway {
  bool open_ = false;
  bool created = false;
  @override
  bool get isOpen => open_;
  @override
  Future<void> createNew(String keyHex) async {
    created = true;
    open_ = true;
  }

  @override
  Future<void> open(String keyHex) async => open_ = true;
  @override
  Future<void> close() async => open_ = false;
  @override
  Future<void> deleteFile() async => created = false;
  @override
  Future<DbHealth> health() async =>
      DbHealth(fileExists: created, encryptedOnDisk: true, tables: 11, views: 2, triggers: 7);
}

http.Response _json(Object o, [int code = 200]) => http.Response(jsonEncode(o), code, headers: {'content-type': 'application/json'});

MockClient _server({bool authFails = false, bool firestoreOk = true}) {
  return MockClient((req) async {
    final u = req.url.toString();
    if (u.contains('accounts:signUp') || u.contains('accounts:signInWithPassword')) {
      if (authFails) return _json({'error': {'message': 'INVALID_LOGIN_CREDENTIALS'}}, 400);
      return _json({'localId': 'u1', 'email': 'a@b.com', 'idToken': 't', 'refreshToken': 'r'});
    }
    if (u.contains('accounts:sendOobCode')) return _json({});
    if (u.contains('securetoken')) return _json({'user_id': 'u1', 'id_token': 't2', 'refresh_token': 'r2'});
    if (u.contains('firestore.googleapis.com')) {
      return firestoreOk ? _json({}) : _json({'error': 'denied'}, 403);
    }
    return _json({}, 404);
  });
}

SecurityController make(MemoryKv kv, FakeDb db, {DateTime Function()? now, MockClient? server}) {
  final c = server ?? _server();
  return SecurityController(
    kv: kv,
    auth: FirebaseAuthClient(apiKey: 'key', client: c),
    cloud: CloudKeyStore(projectId: 'p', client: c),
    db: db,
    hasher: const PinHasher(iterations: 5, useIsolate: false),
    now: now,
  );
}

void main() {
  test('fresh install needs an account', () async {
    final s = make(MemoryKv(), FakeDb());
    await s.init();
    expect(s.phase, SecPhase.needAccount);
  });

  test('sign-up, set PIN, lock, unlock', () async {
    final kv = MemoryKv();
    final db = FakeDb();
    final s = make(kv, db);
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    expect(s.phase, SecPhase.needPin);
    expect(s.cloudKeySynced, isTrue);
    expect(kv.data[KvKeys.dbKey]!.length, 64);
    await s.setPin('1234');
    expect(s.phase, SecPhase.unlocked);
    await s.lock();
    expect(s.phase, SecPhase.locked);
    expect(db.isOpen, isFalse);
    expect(await s.unlock('9999'), UnlockResult.wrong);
    expect(await s.unlock('1234'), UnlockResult.ok);
    expect(s.phase, SecPhase.unlocked);
  });

  test('wrong PIN lockout survives a restart', () async {
    final kv = MemoryKv();
    final db = FakeDb();
    var t = DateTime(2026, 1, 1, 12);
    final s = make(kv, db, now: () => t);
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    await s.setPin('1234');
    await s.lock();
    for (int i = 0; i < 4; i++) {
      expect(await s.unlock('0000'), UnlockResult.wrong);
    }
    expect(await s.unlock('0000'), UnlockResult.lockedOut);
    expect(await s.unlock('1234'), UnlockResult.lockedOut);

    final s2 = make(kv, db, now: () => t);
    await s2.init();
    expect(s2.phase, SecPhase.locked);
    expect(s2.isLockedOut, isTrue);
    expect(await s2.unlock('1234'), UnlockResult.lockedOut);

    t = t.add(const Duration(seconds: 31));
    expect(await s2.unlock('1234'), UnlockResult.ok);
    expect(s2.failedPins, 0);
  });

  test('change PIN', () async {
    final s = make(MemoryKv(), FakeDb());
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    await s.setPin('1234');
    expect(await s.changePin('0000', '5555'), isFalse);
    expect(await s.changePin('1234', '5555'), isTrue);
    await s.lock();
    expect(await s.unlock('1234'), UnlockResult.wrong);
    expect(await s.unlock('5555'), UnlockResult.ok);
  });

  test('forgot PIN needs the account password', () async {
    final kv = MemoryKv();
    final s = make(kv, FakeDb());
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    await s.setPin('1234');
    await s.lock();
    final bad = make(kv, FakeDb(), server: _server(authFails: true));
    await bad.init();
    await expectLater(bad.startPinResetWithPassword('nope'), throwsA(isA<AuthException>()));
    expect(bad.phase, SecPhase.locked);
    await s.startPinResetWithPassword('password1');
    expect(s.phase, SecPhase.needPin);
    expect(s.pinResetMode, isTrue);
    await s.setPin('4321');
    expect(s.phase, SecPhase.unlocked);
    expect(s.pinResetMode, isFalse);
  });

  test('cloud rules not ready: sign-up still works, key marked pending', () async {
    final s = make(MemoryKv(), FakeDb(), server: _server(firestoreOk: false));
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    expect(s.phase, SecPhase.needPin);
    expect(s.cloudKeySynced, isFalse);
  });

  test('sign out erases local data', () async {
    final kv = MemoryKv();
    final db = FakeDb();
    final s = make(kv, db);
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    await s.setPin('1234');
    await s.signOutAndErase();
    expect(kv.data, isEmpty);
    expect(db.created, isFalse);
    expect(s.phase, SecPhase.needAccount);
  });

  test('auto-lock after the chosen time in background', () async {
    var t = DateTime(2026, 1, 1, 12);
    final s = make(MemoryKv(), FakeDb(), now: () => t);
    await s.init();
    await s.createAccount('a@b.com', 'password1');
    await s.setPin('1234');
    await s.setLockSeconds(30);
    s.onBackgrounded();
    t = t.add(const Duration(seconds: 10));
    await s.onResumed();
    expect(s.phase, SecPhase.unlocked);
    s.onBackgrounded();
    t = t.add(const Duration(seconds: 40));
    await s.onResumed();
    expect(s.phase, SecPhase.locked);
  });
}
