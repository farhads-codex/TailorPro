import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:pointycastle/export.dart';

import '../core/app_config.dart';
import 'crypto_utils.dart';

/// PBKDF2-HMAC-SHA256 (RFC 8018).
Uint8List pbkdf2Sha256(String secret, Uint8List salt, int iterations, int length) {
  final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
  derivator.init(Pbkdf2Parameters(salt, iterations, length));
  return derivator.process(Uint8List.fromList(utf8.encode(secret)));
}

class _HashArgs {
  final String secret;
  final Uint8List salt;
  final int iterations;
  const _HashArgs(this.secret, this.salt, this.iterations);
}

Uint8List _hashInIsolate(_HashArgs a) => pbkdf2Sha256(a.secret, a.salt, a.iterations, 32);

/// Stores a PIN as  pbkdf2-sha256:<iterations>:<salt hex>:<hash hex>.
/// The heavy work runs in a background isolate so the screen does not freeze.
class PinHasher {
  final int iterations;
  final bool useIsolate;
  const PinHasher({this.iterations = AppConfig.pinIterations, this.useIsolate = true});

  Future<Uint8List> _run(String pin, Uint8List salt, int iters) {
    if (!useIsolate) return Future<Uint8List>.value(pbkdf2Sha256(pin, salt, iters, 32));
    return compute(_hashInIsolate, _HashArgs(pin, salt, iters));
  }

  Future<String> create(String pin) async {
    final salt = randomBytes(16);
    final hash = await _run(pin, salt, iterations);
    return 'pbkdf2-sha256:$iterations:${toHex(salt)}:${toHex(hash)}';
  }

  Future<bool> verify(String pin, String stored) async {
    final parts = stored.split(':');
    if (parts.length != 4 || parts[0] != 'pbkdf2-sha256') return false;
    final iters = int.tryParse(parts[1]);
    if (iters == null || iters < 1) return false;
    try {
      final salt = fromHex(parts[2]);
      final expected = fromHex(parts[3]);
      final actual = await _run(pin, salt, iters);
      return constantTimeEquals(actual, expected);
    } on FormatException {
      return false;
    }
  }
}
