import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/demo_store.dart';
import 'screens/home_shell.dart';
import 'screens/lock_screen.dart';
import 'state/app_state.dart';

class TailorProApp extends StatelessWidget {
  const TailorProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>(create: (_) => AppState()),
        ChangeNotifierProvider<DemoStore>(create: (_) => DemoStore()),
      ],
      child: const _Root(),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      title: 'TailorPro',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) {
        return Directionality(
          textDirection: app.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: app.unlocked ? const HomeShell() : const LockScreen(),
    );
  }
}
