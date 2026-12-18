import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/strings.dart';

/// App-wide settings and lock state.
/// Day 4: PIN is a demo value (1234). Real PIN hashing, Keystore and lockout come on Day 6.
class AppState extends ChangeNotifier {
  String lang = 'en'; // 'en' | 'ur'
  bool unlocked = false;
  int urgentCharge = 500;
  int extendedDiscount = 300;
  int lockSeconds = 60; // 0 = never
  int failedPins = 0;
  DateTime? lockedUntil;

  static const String demoPin = '1234';

  bool get isUrdu => lang == 'ur';

  String tr(String key) => Strings.get(key, lang);

  void setLang(String l) {
    lang = l;
    notifyListeners();
  }

  bool get lockedNow {
    final u = lockedUntil;
    return u != null && DateTime.now().isBefore(u);
  }

  /// returns true when unlocked
  bool tryUnlock(String pin) {
    if (lockedNow) return false;
    if (pin == demoPin) {
      failedPins = 0;
      lockedUntil = null;
      unlocked = true;
      notifyListeners();
      return true;
    }
    failedPins += 1;
    if (failedPins >= 5) {
      // 30 s, doubling for every further failure (cap 1 hour) - same rule as the security design
      final extra = failedPins - 5;
      int secs = 30;
      for (int i = 0; i < extra && secs < 3600; i++) {
        secs *= 2;
      }
      if (secs > 3600) secs = 3600;
      lockedUntil = DateTime.now().add(Duration(seconds: secs));
    }
    notifyListeners();
    return false;
  }

  void lock() {
    unlocked = false;
    notifyListeners();
  }

  void setUrgentCharge(int v) {
    urgentCharge = v;
    notifyListeners();
  }

  void setExtendedDiscount(int v) {
    extendedDiscount = v;
    notifyListeners();
  }

  void setLockSeconds(int v) {
    lockSeconds = v;
    notifyListeners();
  }
}

extension TrX on BuildContext {
  /// Translate inside build() methods (rebuilds when the language changes).
  String tr(String key) => watch<AppState>().tr(key);

  /// Translate inside button handlers / async code (does not listen).
  String trNow(String key) => read<AppState>().tr(key);

  String get lang => watch<AppState>().lang;
}
