import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Error with a short code such as EMAIL_EXISTS, INVALID_LOGIN_CREDENTIALS, WEAK_PASSWORD,
/// network, NOT_CONFIGURED or unknown. The screens translate the code.
class AuthException implements Exception {
  final String code;
  const AuthException(this.code);

  @override
  String toString() => 'AuthException($code)';
}

class AuthSession {
  final String uid;
  final String email;
  final String idToken;
  final String refreshToken;
  const AuthSession({required this.uid, required this.email, required this.idToken, required this.refreshToken});
}

/// Firebase Authentication through its public REST API (email + password). No native plugin or
/// Gradle setup is needed, and the same tokens are used later for Firestore backup.
class FirebaseAuthClient {
  final String apiKey;
  final http.Client _http;
  final Duration timeout;

  FirebaseAuthClient({required this.apiKey, http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _http = client ?? http.Client();

  bool get configured => apiKey.isNotEmpty;

  Future<AuthSession> signUp(String email, String password) async {
    final j = await _post('accounts:signUp', {'email': email, 'password': password, 'returnSecureToken': true});
    return _session(j, email);
  }

  Future<AuthSession> signIn(String email, String password) async {
    final j = await _post('accounts:signInWithPassword', {'email': email, 'password': password, 'returnSecureToken': true});
    return _session(j, email);
  }

  Future<void> sendVerificationEmail(String idToken) async {
    await _post('accounts:sendOobCode', {'requestType': 'VERIFY_EMAIL', 'idToken': idToken});
  }

  Future<void> sendPasswordReset(String email) async {
    await _post('accounts:sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': email});
  }

  Future<bool> isEmailVerified(String idToken) async {
    final j = await _post('accounts:lookup', {'idToken': idToken});
    final users = j['users'];
    if (users is List && users.isNotEmpty && users.first is Map) {
      return (users.first as Map)['emailVerified'] == true;
    }
    return false;
  }

  /// Exchanges a refresh token for a fresh ID token.
  Future<AuthSession> refresh(String refreshToken, String email) async {
    final uri = Uri.parse('https://securetoken.googleapis.com/v1/token?key=$apiKey');
    final j = await _send(() => _http.post(
          uri,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
        ));
    return AuthSession(
      uid: (j['user_id'] ?? '') as String,
      email: email,
      idToken: (j['id_token'] ?? '') as String,
      refreshToken: (j['refresh_token'] ?? refreshToken) as String,
    );
  }

  AuthSession _session(Map<String, dynamic> j, String email) {
    return AuthSession(
      uid: (j['localId'] ?? '') as String,
      email: (j['email'] ?? email) as String,
      idToken: (j['idToken'] ?? '') as String,
      refreshToken: (j['refreshToken'] ?? '') as String,
    );
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) {
    if (!configured) throw const AuthException('NOT_CONFIGURED');
    final uri = Uri.parse('https://identitytoolkit.googleapis.com/v1/$path?key=$apiKey');
    return _send(() => _http.post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)));
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() call) async {
    if (!configured) throw const AuthException('NOT_CONFIGURED');
    http.Response r;
    try {
      r = await call().timeout(timeout);
    } on TimeoutException {
      throw const AuthException('network');
    } on SocketException {
      throw const AuthException('network');
    } on http.ClientException {
      throw const AuthException('network');
    }
    Map<String, dynamic> j = <String, dynamic>{};
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) j = d;
    } on FormatException {
      // keep empty map
    }
    if (r.statusCode != 200) {
      throw AuthException(_errorCode(j));
    }
    return j;
  }

  static String _errorCode(Map<String, dynamic> j) {
    final err = j['error'];
    if (err is Map) {
      final m = err['message'];
      if (m is String && m.isNotEmpty) {
        // "WEAK_PASSWORD : Password should be at least 6 characters"  ->  WEAK_PASSWORD
        return m.split(' ').first.trim();
      }
    }
    return 'unknown';
  }
}
