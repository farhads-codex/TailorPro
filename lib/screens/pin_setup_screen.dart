import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_widgets.dart';
import '../core/design.dart';
import '../security/firebase_auth_client.dart';
import '../security/security_controller.dart';
import '../state/app_state.dart';

/// Choose a 4 or 6 digit PIN (twice). Also used after "forgot PIN".
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  int length = 4;
  String first = '';
  String pin = '';
  String message = '';

  Future<void> _digit(String d) async {
    final sec = context.read<SecurityController>();
    final app = context.read<AppState>();
    if (sec.busy || pin.length >= length) return;
    setState(() {
      pin += d;
      message = '';
    });
    if (pin.length != length) return;
    if (first.isEmpty) {
      setState(() {
        first = pin;
        pin = '';
      });
      return;
    }
    if (pin != first) {
      setState(() {
        pin = '';
        first = '';
        message = app.tr('pins_mismatch');
      });
      return;
    }
    try {
      await sec.setPin(pin);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          pin = '';
          first = '';
          message = authErrorText(app, e.code);
        });
      }
    }
  }

  void _back() {
    if (pin.isEmpty) return;
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  Widget _lenPill(int n, String label) {
    final sel = length == n;
    return GestureDetector(
      onTap: first.isNotEmpty || pin.isNotEmpty ? null : () => setState(() => length = n),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(gradient: sel ? AppGradients.gold : null, borderRadius: BorderRadius.circular(30)),
        child: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: sel ? AppColors.emerald950 : Colors.white70),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final sec = context.watch<SecurityController>();
    final title = sec.pinResetMode ? app.tr('new_pin_title') : app.tr('set_pin_title');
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
                  const SizedBox(height: 22),
                  const GoldLogo(size: 68),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'CrimsonPro', fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    first.isEmpty ? app.tr('set_pin_sub') : app.tr('confirm_pin'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.goldLight, fontSize: 14),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(20),
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(color: Colors.white.withAlpha(34)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [_lenPill(4, app.tr('digits_4')), _lenPill(6, app.tr('digits_6'))]),
                  ),
                  const SizedBox(height: 20),
                  PinPad(pin: pin, length: length, enabled: !sec.busy, onDigit: _digit, onBackspace: _back),
                  SizedBox(
                    height: 40,
                    child: Center(
                      child: Text(
                        sec.busy ? app.tr('checking') : message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFFFB4AB), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (sec.pinResetMode)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: AppColors.goldLight),
                      onPressed: () => context.read<SecurityController>().cancelPinReset(),
                      child: Text(app.tr('cancel')),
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
