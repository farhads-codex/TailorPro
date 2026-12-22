import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_widgets.dart';
import '../core/design.dart';
import '../security/firebase_auth_client.dart';
import '../security/security_controller.dart';
import '../state/app_state.dart';

/// Unlock screen: real PIN check (PBKDF2), persisted lockout, forgot-PIN through the account password.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String pin = '';
  String message = '';
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final sec = context.read<SecurityController>();
      if (sec.lockedUntil != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _digit(String d) async {
    final sec = context.read<SecurityController>();
    final app = context.read<AppState>();
    if (sec.busy || sec.isLockedOut || pin.length >= sec.pinLength) return;
    setState(() {
      pin += d;
      message = '';
    });
    if (pin.length == sec.pinLength) {
      final entered = pin;
      final r = await sec.unlock(entered);
      if (!mounted) return;
      setState(() {
        pin = '';
        switch (r) {
          case UnlockResult.ok:
            message = '';
            break;
          case UnlockResult.wrong:
            message = app.tr('wrong_pin');
            break;
          case UnlockResult.lockedOut:
            message = app.tr('pin_locked');
            break;
          case UnlockResult.dbError:
            message = app.tr('db_open_error');
            break;
        }
      });
    }
  }

  void _back() {
    if (pin.isEmpty) return;
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  Future<void> _forgotPin() async {
    final app = context.read<AppState>();
    final sec = context.read<SecurityController>();
    final pw = TextEditingController();
    String error = '';
    bool working = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(app.tr('forgot_pin')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(app.tr('forgot_pin_password')),
              const SizedBox(height: 12),
              TextField(controller: pw, obscureText: true, decoration: InputDecoration(labelText: app.tr('password'))),
              if (error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: working ? null : () => Navigator.pop(ctx), child: Text(app.tr('cancel'))),
            FilledButton(
              onPressed: working
                  ? null
                  : () async {
                      setD(() {
                        working = true;
                        error = '';
                      });
                      try {
                        await sec.startPinResetWithPassword(pw.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } on AuthException catch (e) {
                        setD(() {
                          working = false;
                          error = authErrorText(app, e.code);
                        });
                      }
                    },
              child: Text(app.tr('verify')),
            ),
          ],
        ),
      ),
    );
    pw.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final sec = context.watch<SecurityController>();
    final locked = sec.isLockedOut;
    final status = locked ? '${app.tr('try_again_in')} ${sec.lockedSecondsLeft} ${app.tr('seconds_short')}' : (sec.busy ? app.tr('checking') : message);
    return Scaffold(
      backgroundColor: AppColors.emerald950,
      body: EmeraldBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LangPill(lang: app.lang, onChanged: (l) => context.read<AppState>().setLang(l)),
                  const SizedBox(height: 24),
                  const GoldLogo(),
                  const SizedBox(height: 14),
                  Text(
                    app.tr('app_name'),
                    style: const TextStyle(
                      fontFamily: 'CrimsonPro',
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(app.tr('tagline'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.goldLight, fontSize: 13.5)),
                  const SizedBox(height: 24),
                  Text(app.tr('enter_pin'), style: const TextStyle(color: Colors.white70, fontSize: 15)),
                  const SizedBox(height: 14),
                  PinPad(
                    pin: pin,
                    length: sec.pinLength,
                    enabled: !sec.busy && !locked,
                    onDigit: _digit,
                    onBackspace: _back,
                  ),
                  SizedBox(
                    height: 40,
                    child: Center(
                      child: Text(
                        status,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: locked || message.isNotEmpty ? const Color(0xFFFFB4AB) : Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.goldLight),
                    onPressed: sec.busy ? null : _forgotPin,
                    child: Text(app.tr('forgot_pin')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
