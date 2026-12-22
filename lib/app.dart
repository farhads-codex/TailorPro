import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/design.dart';
import 'core/theme.dart';
import 'data/db/app_database.dart';
import 'data/demo_store.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/lock_screen.dart';
import 'screens/pin_setup_screen.dart';
import 'security/cloud_keys.dart';
import 'security/firebase_auth_client.dart';
import 'security/kv_store.dart';
import 'security/security_controller.dart';
import 'state/app_state.dart';

class TailorProApp extends StatefulWidget {
  const TailorProApp({super.key});

  @override
  State<TailorProApp> createState() => _TailorProAppState();
}

class _TailorProAppState extends State<TailorProApp> {
  late final SecureKv _kv = SecureKv();
  late final AppState _app = AppState(kv: _kv)..loadPrefs();
  late final SecurityController _sec = SecurityController(
    kv: _kv,
    auth: FirebaseAuthClient(apiKey: AppConfig.firebaseApiKey),
    cloud: CloudKeyStore(projectId: AppConfig.firebaseProjectId),
    db: SqlCipherGateway(),
  )..init();

  @override
  void dispose() {
    _app.dispose();
    _sec.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: _app),
        ChangeNotifierProvider<SecurityController>.value(value: _sec),
        ChangeNotifierProvider<DemoStore>(create: (_) => DemoStore()),
      ],
      child: const _Root(),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _nav = GlobalKey<NavigatorState>();
  SecPhase? _lastPhase;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final sec = context.read<SecurityController>();
    if (state == AppLifecycleState.paused) {
      sec.onBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      sec.onResumed();
    }
  }

  Widget _splash() => const Scaffold(
        backgroundColor: AppColors.emerald950,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final sec = context.watch<SecurityController>();

    // When the app leaves the unlocked state, remove every pushed screen/dialog so nothing stays visible.
    if (_lastPhase == SecPhase.unlocked && sec.phase != SecPhase.unlocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _nav.currentState?.popUntil((r) => r.isFirst);
      });
    }
    _lastPhase = sec.phase;

    final Widget home;
    switch (sec.phase) {
      case SecPhase.loading:
        home = _splash();
        break;
      case SecPhase.needAccount:
        home = const AuthScreen();
        break;
      case SecPhase.needPin:
        home = const PinSetupScreen();
        break;
      case SecPhase.locked:
        home = const LockScreen();
        break;
      case SecPhase.unlocked:
        home = const HomeShell();
        break;
    }

    return MaterialApp(
      navigatorKey: _nav,
      title: 'TailorPro',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) {
        return Directionality(
          textDirection: app.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: home,
    );
  }
}
