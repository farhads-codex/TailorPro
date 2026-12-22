import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'design.dart';

/// Language switch used on the dark emerald screens (lock, sign-up, PIN setup).
class LangPill extends StatelessWidget {
  final String lang;
  final void Function(String) onChanged;
  const LangPill({super.key, required this.lang, required this.onChanged});

  Widget _item(String code, String label) {
    final sel = lang == code;
    return GestureDetector(
      onTap: () => onChanged(code),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withAlpha(34)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [_item('en', 'English'), _item('ur', 'اردو')]),
    );
  }
}

/// Full-screen emerald background with gold rings.
class EmeraldBackdrop extends StatelessWidget {
  final Widget child;
  const EmeraldBackdrop({super.key, required this.child});

  Widget _ring(double size, int alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.gold.withAlpha(alpha), width: 1.4),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppGradients.hero),
      child: Stack(
        children: [
          PositionedDirectional(end: -90, top: -90, child: _ring(300, 60)),
          PositionedDirectional(start: -110, bottom: -110, child: _ring(320, 40)),
          child,
        ],
      ),
    );
  }
}

class GoldLogo extends StatelessWidget {
  final double size;
  const GoldLogo({super.key, this.size = 84});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.gold,
        boxShadow: [BoxShadow(color: AppColors.gold.withAlpha(90), blurRadius: 28, offset: const Offset(0, 10))],
      ),
      child: Icon(Icons.content_cut, size: size * 0.45, color: AppColors.emerald950),
    );
  }
}

/// Dots + round keypad. The parent owns the digits and decides what to do when they are complete.
class PinPad extends StatelessWidget {
  final String pin;
  final int length;
  final bool enabled;
  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;
  const PinPad({
    super.key,
    required this.pin,
    required this.length,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
  });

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
                child: InkWell(customBorder: const CircleBorder(), onTap: enabled ? onTap : null, child: Center(child: content)),
              ),
      ),
    );
  }

  Widget _digit(String d) => _key(
        Text(d, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500, color: Colors.white)),
        () => onDigit(d),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(length, (i) {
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
        const SizedBox(height: 18),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(mainAxisSize: MainAxisSize.min, children: [for (final d in row) _digit(d)]),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _key(const SizedBox.shrink(), null),
            _digit('0'),
            _key(const Icon(Icons.backspace_outlined, color: Colors.white, size: 26), onBackspace),
          ],
        ),
      ],
    );
  }
}

/// Translated message for an error code from the auth/cloud layer.
String authErrorText(AppState app, String code) {
  final key = 'err_$code';
  final t = app.tr(key);
  return t == key ? app.tr('err_unknown') : t;
}
