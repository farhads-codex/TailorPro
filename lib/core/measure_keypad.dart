import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'format.dart';

/// Numeric keypad for lengths in inches with quarter / half / three-quarter buttons.
/// Returns the value in quarter-inches (10½ in = 42), or null if dismissed.
Future<int?> showMeasureKeypad(BuildContext context, {required String title, int? initial}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _KeypadSheet(title: title, initial: initial),
  );
}

class _KeypadSheet extends StatefulWidget {
  final String title;
  final int? initial;
  const _KeypadSheet({required this.title, this.initial});

  @override
  State<_KeypadSheet> createState() => _KeypadSheetState();
}

class _KeypadSheetState extends State<_KeypadSheet> {
  String whole = '';
  int frac = 0; // 0..3 quarters

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i != null) {
      whole = (i ~/ 4).toString();
      frac = i % 4;
    }
  }

  int get quarters => (int.tryParse(whole) ?? 0) * 4 + frac;

  void _digit(String d) {
    if (whole.length >= 3) return;
    setState(() => whole = whole == '0' ? d : whole + d);
  }

  void _back() {
    setState(() {
      if (frac != 0) {
        frac = 0;
      } else if (whole.isNotEmpty) {
        whole = whole.substring(0, whole.length - 1);
      }
    });
  }

  Widget _key(String label, VoidCallback onTap, {bool tonal = true, bool selected = false}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 58,
          child: selected
              ? FilledButton(onPressed: onTap, child: Text(label, style: const TextStyle(fontSize: 22)))
              : FilledButton.tonal(onPressed: onTap, child: Text(label, style: const TextStyle(fontSize: 22))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = (whole.isEmpty && frac == 0) ? '—' : inchText(quarters);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text('$shown ${context.tr('inch')}',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(children: [
            _key('1', () => _digit('1')),
            _key('2', () => _digit('2')),
            _key('3', () => _digit('3')),
          ]),
          Row(children: [
            _key('4', () => _digit('4')),
            _key('5', () => _digit('5')),
            _key('6', () => _digit('6')),
          ]),
          Row(children: [
            _key('7', () => _digit('7')),
            _key('8', () => _digit('8')),
            _key('9', () => _digit('9')),
          ]),
          Row(children: [
            _key('⌫', _back),
            _key('0', () => _digit('0')),
            _key('C', () => setState(() {
                  whole = '';
                  frac = 0;
                })),
          ]),
          Row(children: [
            _key('¼', () => setState(() => frac = frac == 1 ? 0 : 1), selected: frac == 1),
            _key('½', () => setState(() => frac = frac == 2 ? 0 : 2), selected: frac == 2),
            _key('¾', () => setState(() => frac = frac == 3 ? 0 : 3), selected: frac == 3),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.tr('cancel')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: (whole.isEmpty && frac == 0) ? null : () => Navigator.pop(context, quarters),
                child: Text(context.tr('ok')),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
