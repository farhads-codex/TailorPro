import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/measure_keypad.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/garments.dart';
import '../data/models.dart';
import '../state/app_state.dart';

/// Add or update a person's measurements for one garment. Saving always creates a NEW dated version.
class MeasurementScreen extends StatefulWidget {
  final Customer customer;
  final Person person;
  final String garmentKey;
  const MeasurementScreen({
    super.key,
    required this.customer,
    required this.person,
    required this.garmentKey,
  });

  @override
  State<MeasurementScreen> createState() => _MeasurementScreenState();
}

class _MeasurementScreenState extends State<MeasurementScreen> {
  late String garmentKey;
  Map<String, int> values = <String, int>{};
  Map<String, String> styles = <String, String>{};
  String fit = 'normal';
  MeasurementRecord? loadedFrom;

  @override
  void initState() {
    super.initState();
    garmentKey = widget.garmentKey;
    _load();
  }

  void _load() {
    final store = context.read<DemoStore>();
    final m = store.latestMeasurement(widget.person.id, garmentKey);
    loadedFrom = m;
    values = m == null ? <String, int>{} : Map<String, int>.from(m.values);
    styles = m == null ? <String, String>{} : Map<String, String>.from(m.styles);
    fit = m?.fit ?? 'normal';
  }

  Future<void> _edit(FieldDef f) async {
    final lang = context.read<AppState>().lang;
    final v = await showMeasureKeypad(
      context,
      title: biLabel(f.ru, f.ur, lang),
      initial: values[f.key],
    );
    if (v != null) setState(() => values[f.key] = v);
  }

  void _save() {
    if (values.isEmpty) {
      snack(context, context.trNow('enter_one_value'));
      return;
    }
    final store = context.read<DemoStore>();
    final rec = store.addMeasurement(
      person: widget.person,
      garmentKey: garmentKey,
      values: values,
      styles: styles,
      fit: fit,
    );
    snack(context, '${context.trNow('saved')}: v${rec.version}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final lang = context.lang;
    final g = garmentByKey(garmentKey);
    final hist = store.history(widget.person.id, garmentKey);

    return Scaffold(
      appBar: AppBar(title: Text('${widget.person.name}  ·  ${lang == 'ur' ? g.ur : g.ru}')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: Text(context.tr('save_new_version')),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final x in kGarments)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(lang == 'ur' ? x.ur : x.ru),
                      selected: garmentKey == x.key,
                      onSelected: (_) => setState(() {
                        garmentKey = x.key;
                        _load();
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: loadedFrom == null ? const Color(0xFFFFF7ED) : const Color(0xFFECFDF5),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(loadedFrom == null ? Icons.info_outline : Icons.history,
                      color: loadedFrom == null ? const Color(0xFFD97706) : kGreen),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(loadedFrom == null
                        ? context.tr('no_previous_measurement')
                        : '${context.tr('loaded_from')} v${loadedFrom!.version}  (${dateText(loadedFrom!.date, lang)})'),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('measurements_in_inches')),
          for (final f in g.fields)
            Card(
              child: ListTile(
                title: Text(biLabel(f.ru, f.ur, lang)),
                trailing: Text(
                  values[f.key] == null ? '—' : '${inchText(values[f.key]!)} ${context.tr('inch')}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                onTap: () => _edit(f),
              ),
            ),
          SectionTitle(context.tr('style_options')),
          for (final sg in g.styles)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(biLabel(sg.ru, sg.ur, lang), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final ch in sg.choices)
                        ChoiceChip(
                          label: Text(lang == 'ur' ? ch.ur : ch.ru),
                          selected: styles[sg.key] == ch.key,
                          onSelected: (sel) => setState(() {
                            if (sel) {
                              styles[sg.key] = ch.key;
                            } else {
                              styles.remove(sg.key);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          SectionTitle(context.tr('fit')),
          SegmentedButton<String>(
            segments: [
              ButtonSegment<String>(value: 'tang', label: Text(context.tr('tang'))),
              ButtonSegment<String>(value: 'normal', label: Text(context.tr('normal_fit'))),
              ButtonSegment<String>(value: 'dheela', label: Text(context.tr('dheela'))),
            ],
            selected: {fit},
            onSelectionChanged: (s) => setState(() => fit = s.first),
          ),
          if (hist.isNotEmpty) ...[
            SectionTitle(context.tr('history')),
            for (final h in hist)
              ListTile(
                dense: true,
                leading: const Icon(Icons.history),
                title: Text('v${h.version}  ·  ${dateText(h.date, lang)}'),
                subtitle: Text(
                  g.fields
                      .where((f) => h.values.containsKey(f.key))
                      .take(4)
                      .map((f) => '${lang == 'ur' ? f.ur : f.ru} ${inchText(h.values[f.key]!)}')
                      .join('  ·  '),
                ),
              ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
