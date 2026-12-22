import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tailorpro/security/crypto_utils.dart';
import 'package:tailorpro/security/pin_hasher.dart';

void main() {
  Uint8List salt() => Uint8List.fromList(utf8.encode('salt'));

  test('PBKDF2-HMAC-SHA256 known vectors', () {
    expect(toHex(pbkdf2Sha256('password', salt(), 1, 32)), '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(toHex(pbkdf2Sha256('password', salt(), 2, 32)), 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43');
    expect(toHex(pbkdf2Sha256('password', salt(), 4096, 32)), 'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
  });

  test('create and verify a PIN', () async {
    const h = PinHasher(iterations: 10, useIsolate: false);
    final stored = await h.create('1234');
    expect(stored.startsWith('pbkdf2-sha256:10:'), isTrue);
    expect(await h.verify('1234', stored), isTrue);
    expect(await h.verify('1235', stored), isFalse);
    expect(await h.verify('1234', 'garbage'), isFalse);
  });

  test('two hashes of the same PIN differ (random salt)', () async {
    const h = PinHasher(iterations: 5, useIsolate: false);
    expect(await h.create('0000') == await h.create('0000'), isFalse);
  });
}
