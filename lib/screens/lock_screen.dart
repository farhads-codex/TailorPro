import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/design.dart';
import '../state/app_state.dart';

/// PIN lock screen. Day 4 = look and feel only (demo PIN 1234).
/// Real PIN hashing, Keystore and persisted lockout arrive on Day 6.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String pin = '';
  String message = '';

  void _press(String d) {
    final app = context.read<AppState>();
    if (app.lockedNow) {
      setState(() => message = app.tr('pin_locked'));
      return;
    }
    if (pin.length >= 4) return;
    setState(() {
      pin += d;
      message = '';
    });
    if (pin.length == 4) {
      final ok = app.tryUnlock(pin);
      if (!ok) {
        setState(() {
          pin = '';
          message = app.lockedNow ? app.tr('pin_locked') : app.tr('wrong_pin');
        });
      }
    }
  }

  void _back() {
    if (pin.isEmpty) return;
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  Widget _key(Widget content, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: SizedBox(
        width: 74,
        height: 74,
        child: onTap == null
            ? const SizedBox.shrink()
            : Material(
                color: Colors.white.withAlpha(24),
                shape: CircleBorder(side: BorderSide(color: Colors.white.withAlpha(34))),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: Center(child: content),
                ),
              ),
      ),
    );
  }

  Widget _digit(String d) {
    return _key(
      Text(d, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500, color: Colors.white)),
      () => _press(d),
    );
  }

  Widget _langPill(AppState app) {
    Widget item(String code, String label) {
      final sel = app.lang == code;
      return GestureDetector(
        onTap: () => context.read<AppState>().setLang(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: sel ? AppGradients.gold : null,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: sel ? AppColors.emerald950 : Colors.white70,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withAlpha(34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [item('en', 'English'), item('ur', 'اردو')],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.emerald950,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppGradients.hero),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -90,
              top: -90,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold.withAlpha(60), width: 1.4),
                ),
              ),
            ),
            PositionedDirectional(
              start: -110,
              bottom: -110,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold.withAlpha(40), width: 1.4),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _langPill(app),
                      const SizedBox(height: 26),
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppGradients.gold,
                          boxShadow: [
                            BoxShadow(color: AppColors.gold.withAlpha(90), blurRadius: 28, offset: const Offset(0, 10)),
                          ],
                        ),
                        child: const Icon(Icons.content_cut, size: 38, color: AppColors.emerald950),
                      ),
                      const SizedBox(height: 16),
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
                      Text(
                        app.tr('tagline'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.goldLight, fontSize: 13.5),
                      ),
                      const SizedBox(height: 28),
                      Text(app.tr('enter_pin'), style: const TextStyle(color: Colors.white70, fontSize: 15)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(4, (i) {
                          final filled = i < pin.length;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            margin: const EdgeInsets.symmetric(horizontal: 9),
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled ? AppColors.gold : Colors.transparent,
                              border: Border.all(color: filled ? AppColors.gold : Colors.white54, width: 1.8),
                            ),
                          );
                        }),
                      ),
                      SizedBox(
                        height: 36,
                        child: Center(
                          child: Text(
                            message,
                            style: const TextStyle(color: Color(0xFFFFB4AB), fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      for (final row in const [
                        ['1', '2', '3'],
                        ['4', '5', '6'],
                        ['7', '8', '9'],
                      ])
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [for (final d in row) _digit(d)],
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _key(const SizedBox.shrink(), null),
                          _digit('0'),
                          _key(const Icon(Icons.backspace_outlined, color: Colors.white, size: 26), _back),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: AppColors.goldLight),
                        onPressed: () {
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(app.tr('forgot_pin')),
                              content: Text(app.tr('forgot_pin_info')),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('ok'))),
                              ],
                            ),
                          );
                        },
                        child: Text(app.tr('forgot_pin')),
                      ),
                      const SizedBox(height: 2),
                      Text(app.tr('demo_pin_hint'), style: const TextStyle(color: Colors.white38, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
