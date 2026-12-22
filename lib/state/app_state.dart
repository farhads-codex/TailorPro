import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/strings.dart';
import '../security/kv_store.dart';
import '../security/security_controller.dart';

/// App-wide settings (language, pricing rules). Lock state, PIN and account live in SecurityController.
class AppState extends ChangeNotifier {
  final KeyValueStore? kv;
  AppState({this.kv});

  String lang = 'en'; // 'en' | 'ur'
  int urgentCharge = 500;
  int extendedDiscount = 300;

  bool get isUrdu => lang == 'ur';

  String tr(String key) => Strings.get(key, lang);

  Future<void> loadPrefs() async {
    final store = kv;
    if (store == null) return;
    final l = await store.read(KvKeys.lang);
    if (l == 'ur' || l == 'en') {
      lang = l!;
      notifyListeners();
    }
  }

  void setLang(String l) {
    lang = l;
    notifyListeners();
    kv?.write(KvKeys.lang, l);
  }

  void setUrgentCharge(int v) {
    urgentCharge = v;
    notifyListeners();
  }

  void setExtendedDiscount(int v) {
    extendedDiscount = v;
    notifyListeners();
  }
}

extension TrX on BuildContext {
  /// Translate inside build() methods (rebuilds when the language changes).
  String tr(String key) => watch<AppState>().tr(key);

  /// Translate inside button handlers / async code (does not listen).
  String trNow(String key) => read<AppState>().tr(key);

  String get lang => watch<AppState>().lang;

  SecurityController get sec => read<SecurityController>();
}
