import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudException implements Exception {
  /// network | denied (rules/database not ready) | unknown
  final String code;
  const CloudException(this.code);

  @override
  String toString() => 'CloudException($code)';
}

/// Keeps the backup key in the owner's own Firestore document  tailors/{uid}  (Firestore REST API).
/// The security rules allow only that signed-in owner to read or write it.
class CloudKeyStore {
  final String projectId;
  final http.Client _http;
  final Duration timeout;

  CloudKeyStore({required this.projectId, http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _http = client ?? http.Client();

  Uri _doc(String uid, [String query = '']) => Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/tailors/$uid$query');

  Map<String, String> _headers(String idToken) => {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      };

  /// Creates the document only if it does not exist yet. Returns true if it was created,
  /// false if the owner already had a backup key (it must never be overwritten).
  Future<bool> saveBackupKeyIfAbsent({required String uid, required String idToken, required String backupKeyHex}) async {
    final uri = _doc(uid, '?currentDocument.exists=false');
    final body = jsonEncode({
      'fields': {
        'backupKey': {'stringValue': backupKeyHex},
        'createdAt': {'integerValue': DateTime.now().millisecondsSinceEpoch.toString()},
      }
    });
    final r = await _call(() => _http.patch(uri, headers: _headers(idToken), body: body));
    if (r.statusCode == 200) return true;
    final already = r.statusCode == 409 ||
        r.body.contains('ALREADY_EXISTS') ||
        (r.statusCode == 400 && r.body.contains('FAILED_PRECONDITION'));
    if (already) return false;
    throw CloudException(_codeFor(r.statusCode));
  }

  /// Returns the stored backup key, or null if the owner has none yet.
  Future<String?> fetchBackupKey({required String uid, required String idToken}) async {
    final r = await _call(() => _http.get(_doc(uid), headers: _headers(idToken)));
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw CloudException(_codeFor(r.statusCode));
    final j = jsonDecode(r.body);
    if (j is Map) {
      final f = j['fields'];
      if (f is Map && f['backupKey'] is Map) {
        final v = (f['backupKey'] as Map)['stringValue'];
        if (v is String && v.isNotEmpty) return v;
      }
    }
    return null;
  }

  String _codeFor(int status) => (status == 401 || status == 403) ? 'denied' : 'unknown';

  Future<http.Response> _call(Future<http.Response> Function() f) async {
    try {
      return await f().timeout(timeout);
    } on TimeoutException {
      throw const CloudException('network');
    } on SocketException {
      throw const CloudException('network');
    } on http.ClientException {
      throw const CloudException('network');
    }
  }
}
