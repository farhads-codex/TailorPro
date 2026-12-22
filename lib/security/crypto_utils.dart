import 'dart:math';
import 'dart:typed_data';

final Random _rng = Random.secure();

/// Cryptographically secure random bytes (Dart's Random.secure uses the OS generator).
Uint8List randomBytes(int n) {
  final b = Uint8List(n);
  for (int i = 0; i < n; i++) {
    b[i] = _rng.nextInt(256);
  }
  return b;
}

String toHex(List<int> bytes) {
  final sb = StringBuffer();
  for (final b in bytes) {
    sb.write(b.toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}

Uint8List fromHex(String hex) {
  if (hex.length.isOdd) throw const FormatException('odd hex length');
  final out = Uint8List(hex.length ~/ 2);
  for (int i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

/// Compares without stopping at the first difference.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  int r = 0;
  for (int i = 0; i < a.length; i++) {
    r |= a[i] ^ b[i];
  }
  return r == 0;
}
