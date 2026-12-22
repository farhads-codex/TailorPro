import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tailorpro/security/firebase_auth_client.dart';

void main() {
  test('missing API key reports NOT_CONFIGURED', () async {
    final c = FirebaseAuthClient(apiKey: '');
    expect(c.configured, isFalse);
    await expectLater(c.signIn('a@b.com', 'x'), throwsA(predicate((e) => e is AuthException && e.code == 'NOT_CONFIGURED')));
  });

  test('error message maps to its first token', () async {
    final c = FirebaseAuthClient(
      apiKey: 'k',
      client: MockClient((_) async => http.Response(jsonEncode({'error': {'message': 'WEAK_PASSWORD : Password should be at least 6 characters'}}), 400)),
    );
    await expectLater(c.signUp('a@b.com', '1'), throwsA(predicate((e) => e is AuthException && e.code == 'WEAK_PASSWORD')));
  });

  test('success returns a session', () async {
    final c = FirebaseAuthClient(
      apiKey: 'k',
      client: MockClient((_) async => http.Response(jsonEncode({'localId': 'u', 'email': 'a@b.com', 'idToken': 'i', 'refreshToken': 'r'}), 200)),
    );
    final s = await c.signIn('a@b.com', 'pw');
    expect(s.uid, 'u');
    expect(s.refreshToken, 'r');
  });

  test('network failure maps to network', () async {
    final c = FirebaseAuthClient(apiKey: 'k', client: MockClient((_) async => throw http.ClientException('offline')));
    await expectLater(c.signIn('a@b.com', 'pw'), throwsA(predicate((e) => e is AuthException && e.code == 'network')));
  });
}
