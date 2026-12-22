/// Seconds the PIN screen stays locked after [failures] wrong attempts in a row.
/// 0-4 failures: no lock. 5 -> 30 s, then doubling (60, 120, 240 ...) capped at 1 hour.
int lockSecondsForFailures(int failures) {
  if (failures < 5) return 0;
  int secs = 30;
  for (int i = 5; i < failures && secs < 3600; i++) {
    secs *= 2;
  }
  return secs > 3600 ? 3600 : secs;
}
