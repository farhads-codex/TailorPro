import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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

  Widget _key(String label, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        width: 76,
        height: 64,
        child: onTap == null
            ? const SizedBox.shrink()
            : FilledButton.tonal(
                onPressed: onTap,
                child: Text(label, style: const TextStyle(fontSize: 24)),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(value: 'en', label: Text('English')),
                    ButtonSegment<String>(value: 'ur', label: Text('اردو')),
                  ],
                  selected: {app.lang},
                  onSelectionChanged: (s) => context.read<AppState>().setLang(s.first),
                ),
                const SizedBox(height: 28),
                Icon(Icons.content_cut, size: 56, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 8),
                Text(app.tr('app_name'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(app.tr('enter_pin')),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(4, (i) {
                    final filled = i < pin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? Theme.of(context).colorScheme.primary : Colors.transparent,
                        border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                    );
                  }),
                ),
                SizedBox(
                  height: 34,
                  child: Center(
                    child: Text(message, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                  ),
                ),
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (final d in row) _key(d, () => _press(d))],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _key('', null),
                    _key('0', () => _press('0')),
                    _key('⌫', _back),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(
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
                const SizedBox(height: 4),
                Text(app.tr('demo_pin_hint'), style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
