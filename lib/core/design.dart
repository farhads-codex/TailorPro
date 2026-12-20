import 'package:flutter/material.dart';

/// TailorPro design tokens: "emerald & gold" atelier look.
class AppColors {
  static const Color ivory = Color(0xFFF7F4EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceWarm = Color(0xFFFBF8F1);
  static const Color ink = Color(0xFF14211C);
  static const Color inkSoft = Color(0xFF5B6861);
  static const Color line = Color(0xFFE8E2D4);

  static const Color emerald950 = Color(0xFF032A21);
  static const Color emerald900 = Color(0xFF053B2E);
  static const Color emerald800 = Color(0xFF07483A);
  static const Color emerald700 = Color(0xFF0B5D4B);
  static const Color emerald500 = Color(0xFF17896E);
  static const Color emerald100 = Color(0xFFDDF0E8);
  static const Color emerald50 = Color(0xFFEEF7F2);

  static const Color gold = Color(0xFFC9A24B);
  static const Color goldDeep = Color(0xFFA9822F);
  static const Color goldLight = Color(0xFFE6CF8F);
  static const Color goldSoft = Color(0xFFF5EACB);

  static const Color danger = Color(0xFFB3261E);
  static const Color dangerSoft = Color(0xFFFCE9E7);
  static const Color success = Color(0xFF1B7F4B);
  static const Color successSoft = Color(0xFFE3F3EA);
  static const Color warning = Color(0xFFB7791F);
  static const Color warningSoft = Color(0xFFFBF0DA);
  static const Color info = Color(0xFF2C6E9B);
  static const Color infoSoft = Color(0xFFE4EFF6);
}

class AppGradients {
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.emerald950, AppColors.emerald800, AppColors.emerald700],
  );

  static const LinearGradient emerald = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.emerald700, AppColors.emerald500],
  );

  static const LinearGradient gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.goldLight, AppColors.gold],
  );
}

class AppShadows {
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x120B5D4B), blurRadius: 22, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> lifted = [
    BoxShadow(color: Color(0x1F053B2E), blurRadius: 30, offset: Offset(0, 14)),
    BoxShadow(color: Color(0x0F000000), blurRadius: 6, offset: Offset(0, 2)),
  ];
}

class AppRadius {
  static const double card = 20;
  static const double control = 16;
  static const double pill = 40;
}
