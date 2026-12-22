import 'package:flutter_test/flutter_test.dart';
import 'package:tailorpro/security/lockout.dart';

void main() {
  test('lockout schedule', () {
    for (int i = 0; i < 5; i++) {
      expect(lockSecondsForFailures(i), 0);
    }
    expect(lockSecondsForFailures(5), 30);
    expect(lockSecondsForFailures(6), 60);
    expect(lockSecondsForFailures(7), 120);
    expect(lockSecondsForFailures(8), 240);
    expect(lockSecondsForFailures(50), 3600);
  });
}
